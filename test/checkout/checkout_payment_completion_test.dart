import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/checkout_settlement.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/reports_screens.dart';
import 'package:storely/screens/scan_screen.dart';
import 'package:storely/screens/shared/bill_quick_sheet.dart';
import 'package:storely/screens/shared/record_payment_dialog.dart';
import 'package:storely/utils/bill_pdf_generator.dart';
import 'package:storely/utils/test_keys.dart';

import '../support/create_bill_actions.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

Future<void> waitForCompletion(WidgetTester tester) async {
  // The confirmation can appear before the old sheet has finished popping.
  await waitForIo(
    tester,
    () =>
        find.text('Bill Created!').evaluate().isNotEmpty &&
        billKey('checkout-close').evaluate().isEmpty,
    reason: 'Expected the bill confirmation to replace the payment sheet',
  );
}

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('checkout-payment-completion.db');
    await db.saveBillSettings(BillSettings());
  });

  tearDown(() async {
    db.onDatabaseChanged = null;
    await disposeTestDatabase();
  });

  group('ScanScreen checkout payment & completion', () {
    Future<Product> seedProductWithDraft(
      WidgetTester tester, {
      double price = 118,
    }) async {
      final product = await tester.runAsync(() async {
        final id = await db.insertProduct(
          Product(
            name: 'Completion Rice',
            sellingPrice: price,
            purchasePrice: 80,
            quantity: 10,
          ),
        );
        final saved = (await db.getProductById(id))!;
        final item = await db.buildBillItemForProduct(saved);
        await db.saveCartDraft([item]);
        return saved;
      });
      return product!;
    }

    Future<void> mountScanScreen(
      WidgetTester tester, {
      Bill? duplicateFromBill,
    }) async {
      tester.view.physicalSize = const Size(1000, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScanScreen(
            initialMode: BillingEntryMode.manual,
            duplicateFromBill: duplicateFromBill,
          ),
        ),
      );
      await settleIo(tester);
      // The empty cart has a different Bill action with the same semantics ID.
      await waitForWidget(tester, billKey('checkout-picker-summary'));
    }

    Future<void> unmountScanScreen(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await settleIo(tester);
    }

    testWidgets(
      'closing while raw writes are queued keeps the final reference and items step',
      (tester) async {
        await seedProductWithDraft(tester);
        await mountScanScreen(tester);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Paid'));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-upi')),
        );
        final close = tester
            .widget<IconButton>(find.byKey(const ValueKey('checkout-close')))
            .onPressed!;
        final reference = tester
            .widget<TextField>(find.byKey(const ValueKey('checkout-reference')))
            .controller!;
        reference.text = 'LAST-QUEUED-REFERENCE';
        close();
        await settleIo(tester);
        final draft = await tester.runAsync(
          () async => db.loadCheckoutCart(await db.captureCheckoutScope()),
        );
        expect(draft!.state['step'], 'items');
        expect(
          (draft.state['raw'] as Map)['reference'],
          'LAST-QUEUED-REFERENCE',
        );
        await unmountScanScreen(tester);
      },
    );

    Future<Party> pickSavedParty(WidgetTester tester) async {
      final party = (await tester.runAsync(
        () => db.saveParty(Party(name: 'Kiran Stores')),
      ))!;
      await tapVisible(tester, find.byKey(const ValueKey('bill-party-bar')));
      await tapVisible(
        tester,
        find.byKey(ValueKey('party-customer-${party.uuid}')),
      );
      return party;
    }

    testWidgets('a picked party without a phone is linked to the bill', (
      tester,
    ) async {
      await seedProductWithDraft(tester);
      await mountScanScreen(tester);
      final party = await pickSavedParty(tester);
      await tapVisible(
        tester,
        find.bySemanticsIdentifier(TestKeys.scanBillBtn),
      );
      await tapVisible(tester, find.text('Paid'));
      await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
      await waitForCompletion(tester);

      final bill = (await tester.runAsync(db.getAllBills))!.single;
      expect(bill.customerName, 'Kiran Stores');
      expect(bill.customerId, party.id);
      expect(
        (await tester.runAsync(() => db.getPartySummary(party.id!)))!.billCount,
        1,
      );
      await unmountScanScreen(tester);
    });

    testWidgets('an unpaid bill for a picked party lands on its balance', (
      tester,
    ) async {
      await seedProductWithDraft(tester, price: 118);
      await mountScanScreen(tester);
      final party = await pickSavedParty(tester);
      await tapVisible(
        tester,
        find.bySemanticsIdentifier(TestKeys.scanBillBtn),
      );
      await tapVisible(tester, find.text('Unpaid'));
      expect(
        find.byKey(const ValueKey('checkout-unassigned-consent')),
        findsNothing,
      );
      await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
      await waitForCompletion(tester);

      final summary = await tester.runAsync(
        () => db.getPartySummary(party.id!),
      );
      expect(summary!.toCollect, 118);
      await unmountScanScreen(tester);
    });

    testWidgets('picking a customer applies their own item price', (
      tester,
    ) async {
      final product = await seedProductWithDraft(tester, price: 118);
      final party = (await tester.runAsync(() async {
        await db.saveItemSettings(
          (await db.getItemSettings()).copyWith(partyWisePrice: true),
        );
        final party = await db.saveParty(Party(name: 'Kiran Stores'));
        await db.setPartyItemPrice(party.id!, product.id!, 100);
        return party;
      }))!;
      await mountScanScreen(tester);
      await tapVisible(tester, find.byKey(const ValueKey('bill-party-bar')));
      await tapVisible(
        tester,
        find.byKey(ValueKey('party-customer-${party.uuid}')),
      );
      expect(find.text("Customer's prices applied to 1 item."), findsOneWidget);
      await tapVisible(
        tester,
        find.bySemanticsIdentifier(TestKeys.scanBillBtn),
      );
      await tapVisible(tester, find.text('Paid'));
      await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
      await waitForCompletion(tester);

      final bill = (await tester.runAsync(db.getAllBills))!.single;
      expect(bill.customerId, party.id);
      expect(bill.totalAmount, 100);
      await unmountScanScreen(tester);
    });

    testWidgets('switching party-wise prices in Billing settings reprices the '
        'open bill', (tester) async {
      final product = await seedProductWithDraft(tester, price: 118);
      final party = (await tester.runAsync(() async {
        final party = await db.saveParty(Party(name: 'Kiran Stores'));
        await db.setPartyItemPrice(party.id!, product.id!, 100);
        return party;
      }))!;
      await mountScanScreen(tester);
      await tapVisible(tester, find.byKey(const ValueKey('bill-party-bar')));
      await tapVisible(
        tester,
        find.byKey(ValueKey('party-customer-${party.uuid}')),
      );
      Future<void> flip({required bool to}) async {
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-more-menu')),
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-settings')),
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('billing-setting-party-price')),
        );
        final saved = await tester.runAsync(db.getItemSettings);
        expect(saved!.partyWisePrice, to);
        await tester.pageBack();
        await settleIo(tester);
      }

      await flip(to: true);
      expect(find.text("Customer's prices applied to 1 item."), findsOneWidget);
      await flip(to: false);
      expect(find.text('Normal prices restored for 1 item.'), findsOneWidget);
      await unmountScanScreen(tester);
    });

    testWidgets('staff see the party-wise price switch but cannot change it', (
      tester,
    ) async {
      final allowed = db.isAdminMutationAllowed;
      addTearDown(() => db.isAdminMutationAllowed = allowed);
      await seedProductWithDraft(tester);
      db.isAdminMutationAllowed = () => false;
      await mountScanScreen(tester);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('checkout-more-menu')),
      );
      await tapVisible(tester, find.byKey(const ValueKey('checkout-settings')));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('billing-setting-party-price')),
      );
      final saved = await tester.runAsync(db.getItemSettings);
      expect(saved!.partyWisePrice, isFalse);
      await unmountScanScreen(tester);
    });

    testWidgets('selecting a new party drops the former party link', (
      tester,
    ) async {
      await seedProductWithDraft(tester);
      await mountScanScreen(tester);
      await pickSavedParty(tester);
      await pickNewBillParty(tester, 'Someone Else', settleIo);
      await tapVisible(
        tester,
        find.bySemanticsIdentifier(TestKeys.scanBillBtn),
      );
      await tapVisible(tester, find.text('Paid'));
      await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
      await waitForCompletion(tester);

      final bill = (await tester.runAsync(db.getAllBills))!.single;
      expect(bill.customerName, 'Someone Else');
      expect(bill.customerId, isNull);
      await unmountScanScreen(tester);
    });

    testWidgets(
      'cash change UI formats large accepted amounts without losing paise',
      (tester) async {
        await seedProductWithDraft(tester);
        await mountScanScreen(tester);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Paid'));
        await tapVisible(tester, billKey('checkout-payment-details'));
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-cash-received')),
          '123456789012345678901234567890.99',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('checkout-change-due')))
              .data,
          'Change to return ₹1,23,45,67,89,01,23,45,67,89,01,23,45,67,772.99',
        );
        await unmountScanScreen(tester);
      },
    );

    testWidgets(
      'supports all 5 methods, strips UPI reference on Cash switch, and shows exact change',
      (tester) async {
        await seedProductWithDraft(tester, price: 118);
        await mountScanScreen(tester);

        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Paid'));

        await tapVisible(tester, billKey('checkout-payment-details'));
        for (final method in checkoutPaymentMethods) {
          expect(
            find.byKey(ValueKey('checkout-method-$method')),
            findsOneWidget,
          );
          expect(find.text(paymentMethodLabel(method)), findsOneWidget);
        }

        const hintText =
            'Storely records the payment method and reference on the invoice; it does not collect the payment itself.';

        for (final method in ['upi', 'card', 'bank', 'online']) {
          await tapVisible(
            tester,
            find.byKey(ValueKey('checkout-method-$method')),
          );
          final refFinder = find.byKey(const ValueKey('checkout-reference'));
          expect(refFinder, findsOneWidget);
          expect(tester.widget<TextField>(refFinder).maxLength, 100);
          expect(find.text(hintText), findsOneWidget);
          expect(
            find.byKey(const ValueKey('checkout-cash-received')),
            findsNothing,
          );
        }

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-upi')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-reference')),
          'UPI-999',
        );

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-cash')),
        );
        expect(find.byKey(const ValueKey('checkout-reference')), findsNothing);
        final cashField = find.byKey(const ValueKey('checkout-cash-received'));
        expect(cashField, findsOneWidget);

        await enterField(tester, cashField, '118');
        expect(find.byKey(const ValueKey('checkout-change-due')), findsNothing);

        await enterField(tester, cashField, '200.50');
        final changeText = tester.widget<Text>(
          find.byKey(const ValueKey('checkout-change-due')),
        );
        expect(changeText.data, 'Change to return ₹82.50');

        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
        await waitForCompletion(tester);
        expect(
          find.text('Bill Created!'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((widget) => widget.data)
              .join(' | '),
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-total')),
              )
              .data,
          '₹118.00',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-received')),
              )
              .data,
          '₹118.00',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-balance')),
              )
              .data,
          '₹0.00',
        );
        expect(find.textContaining('Paid'), findsWidgets);

        final bills = (await tester.runAsync(db.getAllBills))!;
        expect(bills, hasLength(1));
        expect(bills.single.paymentMethod, 'cash');
        expect(bills.single.transactionReference, isNull);
        expect(bills.single.paidAmount, 118.0);
        expect(bills.single.balanceDue, 0.0);

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-completion-done')),
        );
        await unmountScanScreen(tester);
      },
    );

    Future<CheckoutCart> loadActiveCart(WidgetTester tester) async {
      final cart = await tester.runAsync(
        () async => db.loadCheckoutCart(await db.captureCheckoutScope()),
      );
      return cart!;
    }

    testWidgets(
      'persists raw cash, method, reference, and checkout/items step across close and DB reopen',
      (tester) async {
        await seedProductWithDraft(tester, price: 118);
        await mountScanScreen(tester);

        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        var cart = await loadActiveCart(tester);
        expect(cart.state['step'], 'checkout');

        await tapVisible(tester, find.text('Paid'));
        await tapVisible(tester, billKey('checkout-payment-details'));
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-cash-received')),
          '500.25',
        );
        cart = await loadActiveCart(tester);
        expect(cart.state['raw']['cash'], '500.25');
        expect(cart.state['raw']['method'], 'cash');

        await tapVisible(tester, find.byKey(const ValueKey('checkout-close')));
        expect(billKey('checkout-close'), findsNothing);
        cart = await loadActiveCart(tester);
        expect(cart.state['step'], 'items');
        expect(cart.state['raw']['cash'], '500.25');

        await unmountScanScreen(tester);
        await tester.runAsync(db.close);
        await mountScanScreen(tester);

        // Must not auto-open modal sheet on mount; scanBillBtn remains clickable.
        expect(billKey('checkout-close'), findsNothing);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await waitForWidget(tester, billKey('checkout-close'));
        expect(billKey('checkout-close'), findsOneWidget);
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('checkout-cash-received')),
              )
              .controller!
              .text,
          '500.25',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('checkout-change-due')))
              .data,
          'Change to return ₹382.25',
        );

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-bank')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-reference')),
          'NEFT-789',
        );
        await tapVisible(tester, find.byKey(const ValueKey('checkout-close')));
        cart = await loadActiveCart(tester);
        expect(cart.state['step'], 'items');
        expect(cart.state['raw']['method'], 'bank');
        expect(cart.state['raw']['reference'], 'NEFT-789');

        await unmountScanScreen(tester);
        await tester.runAsync(db.close);
        await mountScanScreen(tester);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );

        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('checkout-method-bank')),
              )
              .selected,
          isTrue,
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('checkout-reference')),
              )
              .controller!
              .text,
          'NEFT-789',
        );
        await unmountScanScreen(tester);
      },
    );

    testWidgets(
      'partial bank checkout shows Partial status, totals, and View invoice opens quick sheet',
      (tester) async {
        await seedProductWithDraft(tester, price: 118);
        await mountScanScreen(tester);

        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Partial'));
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-partial-amount')),
          '50.00',
        );
        await tapVisible(tester, billKey('checkout-payment-details'));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-bank')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-reference')),
          'NEFT-500',
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-unassigned-consent')),
        );
        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));

        await waitForCompletion(tester);
        expect(
          find.text('Bill Created!'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((widget) => widget.data)
              .join(' | '),
        );
        expect(find.textContaining('Partial'), findsOneWidget);
        expect(find.textContaining('Bank transfer'), findsOneWidget);
        expect(find.textContaining('Unpaid'), findsNothing);
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-total')),
              )
              .data,
          '₹118.00',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-received')),
              )
              .data,
          '₹50.00',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('checkout-completion-balance')),
              )
              .data,
          '₹68.00',
        );

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-completion-done')),
        );
        expect(find.text('Bill Created!'), findsNothing);
        final unpaid = (await tester.runAsync(db.getAllBills))!.single;
        unawaited(
          showBillQuickSheet(tester.element(find.byType(ScanScreen)), unpaid),
        );
        await settleIo(tester);
        expect(find.text('Record payment'), findsOneWidget);
        expect(find.text('Share bill'), findsOneWidget);
        expect(find.text('₹68.00'), findsOneWidget);

        await tapVisible(
          tester,
          find.byKey(const ValueKey('quick-record-payment')),
        );
        for (final method in checkoutPaymentMethods) {
          expect(
            find.byKey(ValueKey('payment-method-$method')),
            findsOneWidget,
          );
        }
        await tapVisible(
          tester,
          find.byKey(const ValueKey('payment-method-card')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('payment-reference')),
          'CARD-AUTH-42',
        );
        await tapVisible(tester, find.bySemanticsIdentifier(TestKeys.saveBtn));

        final bills = (await tester.runAsync(db.getAllBills))!;
        expect(bills, hasLength(1));
        expect(bills.single.paidAmount, 118.0);
        expect(bills.single.balanceDue, 0.0);
        expect(bills.single.paymentStatus, Bill.statusPaid);
        expect(bills.single.transactionReference, 'CARD-AUTH-42');

        await unmountScanScreen(tester);
      },
    );

    testWidgets(
      'New Bill after duplicate clears cart, draft, settlement, method, cash/ref, and duplicate lineage',
      (tester) async {
        final productId = await tester.runAsync(
          () => db.insertProduct(
            Product(
              name: 'Fresh Milk',
              sellingPrice: 60,
              purchasePrice: 40,
              quantity: 20,
            ),
          ),
        );
        final sourceBill = Bill(
          uuid: 'dup-source-uuid',
          totalAmount: 60,
          itemCount: 1,
          paidAmount: 60,
          customerName: 'Original Duplicate Customer',
          discountPercent: 10,
          items: [
            BillItem(
              productName: 'Fresh Milk',
              quantity: 1,
              sellingPriceSnapshot: 60,
            ),
          ],
        );

        await mountScanScreen(tester, duplicateFromBill: sourceBill);
        expect(find.text('Duplicate Bill'), findsOneWidget);

        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Paid'));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-upi')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-reference')),
          'DUP-UPI-01',
        );
        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
        await waitForCompletion(tester);
        expect(
          find.text('Bill Created!'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((widget) => widget.data)
              .join(' | '),
        );

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-completion-new')),
        );
        expect(find.text('Bill Created!'), findsNothing);
        expect(find.text('Create Bill / Invoice'), findsOneWidget);
        expect(await tester.runAsync(db.loadCartDraft), isEmpty);

        // Start a brand-new bill from the item picker.
        await tapVisible(tester, billKey('checkout-add-items'));
        await enterField(
          tester,
          billKey('checkout-product-search'),
          'Fresh Milk',
        );
        await tapVisible(tester, billKey('checkout-product-add-$productId'));
        await closeItemPicker(tester);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );

        expect(
          tester.widget<Text>(billKey('checkout-party-summary')).data,
          'Walk-in / Cash',
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('checkout-discount')),
              )
              .controller!
              .text,
          isEmpty,
        );
        final settlement = tester
            .widgetList<SegmentedButton<String>>(
              find.byType(SegmentedButton<String>),
            )
            .where(
              (widget) => widget.segments.any(
                (segment) => segment.value == Bill.statusPaid,
              ),
            )
            .single;
        expect(settlement.selected, {Bill.statusPaid});

        await tapVisible(tester, billKey('checkout-payment-details'));
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const ValueKey('checkout-method-cash')),
              )
              .selected,
          isTrue,
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('checkout-cash-received')),
              )
              .controller!
              .text,
          isEmpty,
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-upi')),
        );
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('checkout-reference')),
              )
              .controller!
              .text,
          isEmpty,
        );
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-cash')),
        );
        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
        await waitForCompletion(tester);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-completion-done')),
        );

        final bills = (await tester.runAsync(db.getAllBills))!;
        expect(bills, hasLength(2));
        final firstBill = bills.singleWhere(
          (b) => b.duplicatedFromBillUuid == 'dup-source-uuid',
        );
        final secondBill = bills.singleWhere(
          (b) => b.duplicatedFromBillUuid == null,
        );
        expect(firstBill.paymentMethod, 'upi');
        expect(firstBill.transactionReference, 'DUP-UPI-01');
        expect(secondBill.customerName, 'Walk-in Customer');
        expect(secondBill.paymentMethod, 'cash');
        expect(secondBill.transactionReference, isNull);

        await unmountScanScreen(tester);
      },
    );

    testWidgets(
      'editing items cancels the bill and reopens them in a new one',
      (tester) async {
        await seedProductWithDraft(tester);
        await mountScanScreen(tester);
        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Paid'));
        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));
        await waitForCompletion(tester);

        await tapVisible(tester, billKey('bill-ready-edit'));
        await tapVisible(tester, billKey('bill-ready-edit-items'));
        await tapVisible(tester, billKey('bill-ready-edit-items-confirm'));
        await waitForWidget(tester, find.text('Duplicate Bill'));
        await waitForWidget(tester, find.text('Completion Rice'));

        // getAllBills leaves cancelled bills out.
        expect(await tester.runAsync(db.getAllBills), isEmpty);
        final old = (await tester.runAsync(() => db.getBillById(1)))!;
        expect(old.isCancelled, isTrue);
        final stock = (await tester.runAsync(db.getAllProducts))!.single;
        expect(stock.quantity, 10, reason: 'cancelling puts the stock back');
        await unmountScanScreen(tester);
      },
    );

    testWidgets(
      'unpaid checkout normalizes method to cash and reference to null',
      (tester) async {
        await seedProductWithDraft(tester, price: 118);
        await mountScanScreen(tester);

        await tapVisible(
          tester,
          find.bySemanticsIdentifier(TestKeys.scanBillBtn),
        );
        await tapVisible(tester, find.text('Partial'));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-method-upi')),
        );
        await enterField(
          tester,
          find.byKey(const ValueKey('checkout-reference')),
          'SHOULD-STRIP',
        );
        await tapVisible(tester, find.text('Unpaid'));
        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-unassigned-consent')),
        );
        await tapVisible(tester, find.byKey(const ValueKey('checkout-save')));

        await waitForCompletion(tester);
        expect(
          find.text('Bill Created!'),
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((widget) => widget.data)
              .join(' | '),
        );
        expect(find.textContaining('Unpaid'), findsOneWidget);

        final bills = (await tester.runAsync(db.getAllBills))!;
        expect(bills, hasLength(1));
        expect(bills.single.paymentStatus, Bill.statusUnpaid);
        expect(bills.single.paidAmount, 0.0);
        expect(bills.single.paymentMethod, 'cash');
        expect(bills.single.transactionReference, isNull);

        await tapVisible(
          tester,
          find.byKey(const ValueKey('checkout-completion-done')),
        );
        await unmountScanScreen(tester);
      },
    );
  });

  group('Shared payment UI and formatters consistency', () {
    testWidgets(
      'RecordPaymentDialog offers all 5 methods and strips reference on cash',
      (tester) async {
        PaymentEntry? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<PaymentEntry>(
                    context: context,
                    builder: (_) => const RecordPaymentDialog(balanceDue: 250),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        for (final method in checkoutPaymentMethods) {
          expect(
            find.byKey(ValueKey('payment-method-$method')),
            findsOneWidget,
          );
          expect(find.text(paymentMethodLabel(method)), findsOneWidget);
        }

        await tester.tap(find.byKey(const ValueKey('payment-method-bank')));
        await tester.pumpAndSettle();
        final refField = find.byKey(const ValueKey('payment-reference'));
        expect(refField, findsOneWidget);
        expect(tester.widget<TextField>(refField).maxLength, 100);
        await tester.enterText(refField, '  UTR-123  ');
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey('payment-method-cash')));
        await tester.pumpAndSettle();
        expect(refField, findsNothing);

        await tester.tap(find.bySemanticsIdentifier(TestKeys.saveBtn));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.method, 'cash');
        expect(result!.reference, isNull);
        expect(result!.amount, 250);
      },
    );

    test('BillPdfGenerator accepts all 5 canonical payment methods', () async {
      final shop = ShopProfile(name: 'Storely Hardware');
      for (final method in checkoutPaymentMethods) {
        final bill = Bill(
          billNumber: 'INV-$method',
          customerName: 'Asha',
          totalAmount: 100,
          paidAmount: 100,
          itemCount: 1,
          paymentMethod: method,
          items: [
            BillItem(
              productName: 'Paint',
              quantity: 1,
              sellingPriceSnapshot: 100,
            ),
          ],
        );
        final bytes = await BillPdfGenerator.generate(bill: bill, shop: shop);
        expect(bytes.length, greaterThan(1000), reason: method);
      }
    });

    testWidgets('DayBookScreen formats all 5 canonical payment methods', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final method in checkoutPaymentMethods) {
          await db.insertBill(
            Bill(
              customerName: 'Customer $method',
              totalAmount: 100,
              paidAmount: 100,
              itemCount: 1,
              paymentMethod: method,
              items: [
                BillItem(
                  productName: 'Item $method',
                  quantity: 1,
                  sellingPriceSnapshot: 100,
                ),
              ],
            ),
            [
              BillItem(
                productName: 'Item $method',
                quantity: 1,
                sellingPriceSnapshot: 100,
              ),
            ],
          );
        }
      });

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DayBookScreen(),
        ),
      );
      await settleIo(tester);

      // The card for money that came in names every method with its amount.
      for (final label in ['Cash', 'UPI', 'Card', 'Bank transfer', 'Online']) {
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('day-book-in')),
            matching: find.textContaining('$label ₹100'),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });
  });
}

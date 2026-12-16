import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProducts.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get navProducts;

  /// No description provided for @navBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get navBills;

  /// No description provided for @navParties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get navParties;

  /// No description provided for @navStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get navStore;

  /// No description provided for @navScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @navStartABill.
  ///
  /// In en, this message translates to:
  /// **'Start a bill'**
  String get navStartABill;

  /// No description provided for @navSpeakABill.
  ///
  /// In en, this message translates to:
  /// **'Speak a bill'**
  String get navSpeakABill;

  /// No description provided for @navComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get navComingSoon;

  /// No description provided for @navNewBillHint.
  ///
  /// In en, this message translates to:
  /// **'New Bill, long press for more options'**
  String get navNewBillHint;

  /// No description provided for @navDraftWaiting.
  ///
  /// In en, this message translates to:
  /// **'A draft bill is waiting'**
  String get navDraftWaiting;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @scanAndBill.
  ///
  /// In en, this message translates to:
  /// **'Scan & Bill'**
  String get scanAndBill;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addProduct;

  /// No description provided for @labels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labels;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @workspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get workspace;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @suppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// No description provided for @pricing.
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get pricing;

  /// No description provided for @gstAndRates.
  ///
  /// In en, this message translates to:
  /// **'GST & rates'**
  String get gstAndRates;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @rentSalary.
  ///
  /// In en, this message translates to:
  /// **'Rent, salary'**
  String get rentSalary;

  /// No description provided for @unpaidBills.
  ///
  /// In en, this message translates to:
  /// **'Unpaid Bills'**
  String get unpaidBills;

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs Attention'**
  String get needsAttention;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All →'**
  String get viewAll;

  /// No description provided for @billsToday.
  ///
  /// In en, this message translates to:
  /// **'Bills Today'**
  String get billsToday;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get products;

  /// No description provided for @searchItems.
  ///
  /// In en, this message translates to:
  /// **'Search items...'**
  String get searchItems;

  /// No description provided for @searchEverything.
  ///
  /// In en, this message translates to:
  /// **'Search items, bills, customers...'**
  String get searchEverything;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @savedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved'**
  String savedCount(int count);

  /// No description provided for @searchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get searchProducts;

  /// No description provided for @addItems.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get addItems;

  /// No description provided for @completeBill.
  ///
  /// In en, this message translates to:
  /// **'Complete bill'**
  String get completeBill;

  /// No description provided for @holdBill.
  ///
  /// In en, this message translates to:
  /// **'Hold bill'**
  String get holdBill;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @discardBillQ.
  ///
  /// In en, this message translates to:
  /// **'Discard this bill?'**
  String get discardBillQ;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerName;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get phoneOptional;

  /// No description provided for @discountPercent.
  ///
  /// In en, this message translates to:
  /// **'Discount percentage'**
  String get discountPercent;

  /// No description provided for @amountReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get amountReceived;

  /// No description provided for @generateBill.
  ///
  /// In en, this message translates to:
  /// **'Generate Bill'**
  String get generateBill;

  /// No description provided for @grandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get grandTotal;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @roundOff.
  ///
  /// In en, this message translates to:
  /// **'Round off'**
  String get roundOff;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @txnIdOptional.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID (optional)'**
  String get txnIdOptional;

  /// No description provided for @billCreated.
  ///
  /// In en, this message translates to:
  /// **'Bill Created!'**
  String get billCreated;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get printReceipt;

  /// No description provided for @sharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF (WhatsApp, print…)'**
  String get sharePdf;

  /// No description provided for @newBill.
  ///
  /// In en, this message translates to:
  /// **'New Bill'**
  String get newBill;

  /// No description provided for @createBill.
  ///
  /// In en, this message translates to:
  /// **'Create Bill'**
  String get createBill;

  /// No description provided for @noBillsYet.
  ///
  /// In en, this message translates to:
  /// **'No bills yet'**
  String get noBillsYet;

  /// No description provided for @createFirstBill.
  ///
  /// In en, this message translates to:
  /// **'Create your first bill to get started'**
  String get createFirstBill;

  /// No description provided for @searchBills.
  ///
  /// In en, this message translates to:
  /// **'Search bills...'**
  String get searchBills;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @duplicateAsNew.
  ///
  /// In en, this message translates to:
  /// **'Duplicate as New'**
  String get duplicateAsNew;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @returnItems.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get returnItems;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark Paid'**
  String get markPaid;

  /// No description provided for @markUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Mark Unpaid'**
  String get markUnpaid;

  /// No description provided for @recordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record Payment'**
  String get recordPayment;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @viewProfit.
  ///
  /// In en, this message translates to:
  /// **'View Profit'**
  String get viewProfit;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @partial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get partial;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @creditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note'**
  String get creditNote;

  /// No description provided for @waitingToSync.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone · waiting to sync'**
  String get waitingToSync;

  /// No description provided for @quickAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get quickAddProduct;

  /// No description provided for @productNameReq.
  ///
  /// In en, this message translates to:
  /// **'Item name *'**
  String get productNameReq;

  /// No description provided for @sellingPriceReq.
  ///
  /// In en, this message translates to:
  /// **'Selling price *'**
  String get sellingPriceReq;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @openingStock.
  ///
  /// In en, this message translates to:
  /// **'Opening stock'**
  String get openingStock;

  /// No description provided for @notTracked.
  ///
  /// In en, this message translates to:
  /// **'Not tracked'**
  String get notTracked;

  /// No description provided for @costPrice.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get costPrice;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @barcodeOptional.
  ///
  /// In en, this message translates to:
  /// **'Barcode (optional)'**
  String get barcodeOptional;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcode;

  /// No description provided for @trackStock.
  ///
  /// In en, this message translates to:
  /// **'Track stock'**
  String get trackStock;

  /// No description provided for @trackStockHint.
  ///
  /// In en, this message translates to:
  /// **'Turn off for services and loose items'**
  String get trackStockHint;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Save & add another'**
  String get saveAndAddAnother;

  /// No description provided for @fullPurchaseEntry.
  ///
  /// In en, this message translates to:
  /// **'Full purchase entry (supplier, import)'**
  String get fullPurchaseEntry;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get lowStock;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get outOfStock;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @adjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust stock'**
  String get adjustStock;

  /// No description provided for @stockHistory.
  ///
  /// In en, this message translates to:
  /// **'Stock history'**
  String get stockHistory;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @stockNotTracked.
  ///
  /// In en, this message translates to:
  /// **'Stock not tracked'**
  String get stockNotTracked;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get noProductsYet;

  /// No description provided for @addProductsHint.
  ///
  /// In en, this message translates to:
  /// **'Add items one by one, or enter a purchase to import a list'**
  String get addProductsHint;

  /// No description provided for @newPurchaseImport.
  ///
  /// In en, this message translates to:
  /// **'New purchase / import'**
  String get newPurchaseImport;

  /// No description provided for @addProductLower.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addProductLower;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @todaysBookedSales.
  ///
  /// In en, this message translates to:
  /// **'TODAY\'S BOOKED SALES'**
  String get todaysBookedSales;

  /// No description provided for @noBillsToday.
  ///
  /// In en, this message translates to:
  /// **'No bills yet today'**
  String get noBillsToday;

  /// No description provided for @collectedBills.
  ///
  /// In en, this message translates to:
  /// **'{amount} collected, {count} bills created'**
  String collectedBills(String amount, int count);

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// No description provided for @allBillsPaid.
  ///
  /// In en, this message translates to:
  /// **'All bills are paid!'**
  String get allBillsPaid;

  /// No description provided for @allStockedUp.
  ///
  /// In en, this message translates to:
  /// **'All stocked up!'**
  String get allStockedUp;

  /// No description provided for @walkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get walkIn;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @createBillInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create Bill / Invoice'**
  String get createBillInvoice;

  /// No description provided for @billEntryCreated.
  ///
  /// In en, this message translates to:
  /// **'Use Create Bill / Invoice to search or scan item labels.'**
  String get billEntryCreated;

  /// No description provided for @billItemSearchHelp.
  ///
  /// In en, this message translates to:
  /// **'Search by item name, code, barcode, HSN, or category.'**
  String get billItemSearchHelp;

  /// No description provided for @duplicateBill.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Bill'**
  String get duplicateBill;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @bill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get bill;

  /// No description provided for @keepBilling.
  ///
  /// In en, this message translates to:
  /// **'Keep Billing'**
  String get keepBilling;

  /// No description provided for @noItemsYet.
  ///
  /// In en, this message translates to:
  /// **'No items added yet'**
  String get noItemsYet;

  /// No description provided for @itemAdded.
  ///
  /// In en, this message translates to:
  /// **'Item added!'**
  String get itemAdded;

  /// No description provided for @addProductsFirst.
  ///
  /// In en, this message translates to:
  /// **'Add items first'**
  String get addProductsFirst;

  /// No description provided for @noMatchingProducts.
  ///
  /// In en, this message translates to:
  /// **'No matching items'**
  String get noMatchingProducts;

  /// No description provided for @pointCamera.
  ///
  /// In en, this message translates to:
  /// **'Point camera at item QR code'**
  String get pointCamera;

  /// No description provided for @heldBills.
  ///
  /// In en, this message translates to:
  /// **'Held bills'**
  String get heldBills;

  /// No description provided for @noHeldBills.
  ///
  /// In en, this message translates to:
  /// **'No held bills'**
  String get noHeldBills;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @paidFull.
  ///
  /// In en, this message translates to:
  /// **'Paid full'**
  String get paidFull;

  /// No description provided for @searchItemsBtn.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get searchItemsBtn;

  /// No description provided for @heldCount.
  ///
  /// In en, this message translates to:
  /// **'Held ({count})'**
  String heldCount(int count);

  /// No description provided for @itemsInBill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item in bill} other{{count} items in bill}}'**
  String itemsInBill(int count);

  /// No description provided for @customerGstin.
  ///
  /// In en, this message translates to:
  /// **'Customer GSTIN'**
  String get customerGstin;

  /// No description provided for @legalName.
  ///
  /// In en, this message translates to:
  /// **'Legal business name'**
  String get legalName;

  /// No description provided for @tradeNameOpt.
  ///
  /// In en, this message translates to:
  /// **'Trade name (optional)'**
  String get tradeNameOpt;

  /// No description provided for @businessAddress.
  ///
  /// In en, this message translates to:
  /// **'Business address'**
  String get businessAddress;

  /// No description provided for @placeOfSupplyCode.
  ///
  /// In en, this message translates to:
  /// **'Place of supply state code'**
  String get placeOfSupplyCode;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Storely'**
  String get welcomeTitle;

  /// No description provided for @welcomeChoice.
  ///
  /// In en, this message translates to:
  /// **'Start a new shop or join an existing cloud shop'**
  String get welcomeChoice;

  /// No description provided for @welcomeCreate.
  ///
  /// In en, this message translates to:
  /// **'Add your shop name to get started'**
  String get welcomeCreate;

  /// No description provided for @welcomeJoin.
  ///
  /// In en, this message translates to:
  /// **'Sign in to join a shop you were added to'**
  String get welcomeJoin;

  /// No description provided for @startFresh.
  ///
  /// In en, this message translates to:
  /// **'Start Fresh'**
  String get startFresh;

  /// No description provided for @joinExistingShop.
  ///
  /// In en, this message translates to:
  /// **'Join Existing Shop'**
  String get joinExistingShop;

  /// No description provided for @shopName.
  ///
  /// In en, this message translates to:
  /// **'Store Name'**
  String get shopName;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @addSampleProducts.
  ///
  /// In en, this message translates to:
  /// **'Add a few sample items'**
  String get addSampleProducts;

  /// No description provided for @sampleProductsHint.
  ///
  /// In en, this message translates to:
  /// **'Try billing straight away. Delete them any time.'**
  String get sampleProductsHint;

  /// No description provided for @bsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill Settings'**
  String get bsTitle;

  /// No description provided for @bsSave.
  ///
  /// In en, this message translates to:
  /// **'Save Bill Settings'**
  String get bsSave;

  /// No description provided for @bsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get bsSaving;

  /// No description provided for @bsPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get bsPreview;

  /// No description provided for @bsFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get bsFullScreen;

  /// No description provided for @bsPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get bsPreviewUnavailable;

  /// No description provided for @bsPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String bsPageOf(int page, int count);

  /// No description provided for @bsDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get bsDiscardTitle;

  /// No description provided for @bsDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your bill settings changes are not saved yet.'**
  String get bsDiscardBody;

  /// No description provided for @bsKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get bsKeepEditing;

  /// No description provided for @bsImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image must be below 400 KB'**
  String get bsImageTooLarge;

  /// No description provided for @bsDesign.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get bsDesign;

  /// No description provided for @bsDesignHint.
  ///
  /// In en, this message translates to:
  /// **'Paper and invoice template'**
  String get bsDesignHint;

  /// No description provided for @bsDesignThermalHint.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer roll and receipt style'**
  String get bsDesignThermalHint;

  /// No description provided for @bsPaperA4.
  ///
  /// In en, this message translates to:
  /// **'A4'**
  String get bsPaperA4;

  /// No description provided for @bsPaperA5.
  ///
  /// In en, this message translates to:
  /// **'A5'**
  String get bsPaperA5;

  /// No description provided for @bsPaperThermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal'**
  String get bsPaperThermal;

  /// No description provided for @bsRollWidth.
  ///
  /// In en, this message translates to:
  /// **'Roll width'**
  String get bsRollWidth;

  /// No description provided for @bsThemeColor.
  ///
  /// In en, this message translates to:
  /// **'Theme colour'**
  String get bsThemeColor;

  /// No description provided for @bsColorDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get bsColorDefault;

  /// No description provided for @bsColorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get bsColorCustom;

  /// No description provided for @bsColorCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get bsColorCustomTitle;

  /// No description provided for @bsColorHex.
  ///
  /// In en, this message translates to:
  /// **'Hex colour'**
  String get bsColorHex;

  /// No description provided for @bsColorHexProblem.
  ///
  /// In en, this message translates to:
  /// **'Enter 6 hex digits, like 1F3A5F'**
  String get bsColorHexProblem;

  /// No description provided for @bsColorHue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get bsColorHue;

  /// No description provided for @bsColorUse.
  ///
  /// In en, this message translates to:
  /// **'Use colour'**
  String get bsColorUse;

  /// No description provided for @bsInvoiceNumbering.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get bsInvoiceNumbering;

  /// No description provided for @bsNextInvoice.
  ///
  /// In en, this message translates to:
  /// **'Next invoice'**
  String get bsNextInvoice;

  /// No description provided for @bsPrefix.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get bsPrefix;

  /// No description provided for @bsPrefixChars.
  ///
  /// In en, this message translates to:
  /// **'Use only letters, numbers and \"-\"'**
  String get bsPrefixChars;

  /// No description provided for @bsNextNumber.
  ///
  /// In en, this message translates to:
  /// **'Next number'**
  String get bsNextNumber;

  /// No description provided for @bsNextNumberProblem.
  ///
  /// In en, this message translates to:
  /// **'Next invoice number must be 1 or more'**
  String get bsNextNumberProblem;

  /// No description provided for @bsResetYearly.
  ///
  /// In en, this message translates to:
  /// **'Reset every financial year'**
  String get bsResetYearly;

  /// No description provided for @bsResetYearlyHint.
  ///
  /// In en, this message translates to:
  /// **'Numbers start again at 1 on 1 April'**
  String get bsResetYearlyHint;

  /// No description provided for @bsCustomPattern.
  ///
  /// In en, this message translates to:
  /// **'Custom pattern in use: {pattern}. Change it under Advanced.'**
  String bsCustomPattern(String pattern);

  /// No description provided for @bsUseSimpleFormat.
  ///
  /// In en, this message translates to:
  /// **'Use simple format'**
  String get bsUseSimpleFormat;

  /// No description provided for @bsAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get bsAdvanced;

  /// No description provided for @bsAdvancedHint.
  ///
  /// In en, this message translates to:
  /// **'Pattern, digits, reset and series name'**
  String get bsAdvancedHint;

  /// No description provided for @bsSeriesName.
  ///
  /// In en, this message translates to:
  /// **'Series name'**
  String get bsSeriesName;

  /// No description provided for @bsPattern.
  ///
  /// In en, this message translates to:
  /// **'Bill number pattern'**
  String get bsPattern;

  /// No description provided for @bsPatternTokens.
  ///
  /// In en, this message translates to:
  /// **'Tokens: {tokens}'**
  String bsPatternTokens(String tokens);

  /// No description provided for @bsSequenceDigits.
  ///
  /// In en, this message translates to:
  /// **'Sequence digits'**
  String get bsSequenceDigits;

  /// No description provided for @bsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get bsReset;

  /// No description provided for @bsResetDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get bsResetDaily;

  /// No description provided for @bsResetMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get bsResetMonthly;

  /// No description provided for @bsResetFinancialYear.
  ///
  /// In en, this message translates to:
  /// **'Financial year'**
  String get bsResetFinancialYear;

  /// No description provided for @bsResetNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get bsResetNever;

  /// No description provided for @bsDeviceNote.
  ///
  /// In en, this message translates to:
  /// **'On a second phone a letter is added before the number (INV/2627/B0001), so two phones never issue the same number. GST allows 16 characters.'**
  String get bsDeviceNote;

  /// No description provided for @bsBusinessDetails.
  ///
  /// In en, this message translates to:
  /// **'Business details'**
  String get bsBusinessDetails;

  /// No description provided for @bsShopLogo.
  ///
  /// In en, this message translates to:
  /// **'Store logo'**
  String get bsShopLogo;

  /// No description provided for @bsShopName.
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get bsShopName;

  /// No description provided for @bsShopAddress.
  ///
  /// In en, this message translates to:
  /// **'Store address'**
  String get bsShopAddress;

  /// No description provided for @bsShopPhone.
  ///
  /// In en, this message translates to:
  /// **'Store phone'**
  String get bsShopPhone;

  /// No description provided for @bsShopEmail.
  ///
  /// In en, this message translates to:
  /// **'Store email'**
  String get bsShopEmail;

  /// No description provided for @bsShopGstin.
  ///
  /// In en, this message translates to:
  /// **'Store GSTIN'**
  String get bsShopGstin;

  /// No description provided for @bsSignature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get bsSignature;

  /// No description provided for @bsImageAdded.
  ///
  /// In en, this message translates to:
  /// **'Image added'**
  String get bsImageAdded;

  /// No description provided for @bsImageNone.
  ///
  /// In en, this message translates to:
  /// **'No image yet'**
  String get bsImageNone;

  /// No description provided for @bsImageChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get bsImageChoose;

  /// No description provided for @bsImageChange.
  ///
  /// In en, this message translates to:
  /// **'Change image'**
  String get bsImageChange;

  /// No description provided for @bsImageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get bsImageRemove;

  /// No description provided for @bsPartyDetails.
  ///
  /// In en, this message translates to:
  /// **'Party details'**
  String get bsPartyDetails;

  /// No description provided for @bsCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get bsCustomerName;

  /// No description provided for @bsCustomerPhone.
  ///
  /// In en, this message translates to:
  /// **'Customer phone'**
  String get bsCustomerPhone;

  /// No description provided for @bsCustomerAddress.
  ///
  /// In en, this message translates to:
  /// **'Customer address'**
  String get bsCustomerAddress;

  /// No description provided for @bsCustomerGstin.
  ///
  /// In en, this message translates to:
  /// **'Customer GSTIN'**
  String get bsCustomerGstin;

  /// No description provided for @bsLegalName.
  ///
  /// In en, this message translates to:
  /// **'Legal business name'**
  String get bsLegalName;

  /// No description provided for @bsTradeName.
  ///
  /// In en, this message translates to:
  /// **'Trade name'**
  String get bsTradeName;

  /// No description provided for @bsCustomerPlaceOfSupply.
  ///
  /// In en, this message translates to:
  /// **'Customer place of supply'**
  String get bsCustomerPlaceOfSupply;

  /// No description provided for @bsInvoiceInfo.
  ///
  /// In en, this message translates to:
  /// **'Invoice details'**
  String get bsInvoiceInfo;

  /// No description provided for @bsInvoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get bsInvoiceNumber;

  /// No description provided for @bsInvoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Invoice date'**
  String get bsInvoiceDate;

  /// No description provided for @bsInvoicePlaceOfSupply.
  ///
  /// In en, this message translates to:
  /// **'Place of supply'**
  String get bsInvoicePlaceOfSupply;

  /// No description provided for @bsSupplyType.
  ///
  /// In en, this message translates to:
  /// **'Supply type'**
  String get bsSupplyType;

  /// No description provided for @bsItemColumns.
  ///
  /// In en, this message translates to:
  /// **'Item columns'**
  String get bsItemColumns;

  /// No description provided for @bsColSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get bsColSerial;

  /// No description provided for @bsColItemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get bsColItemName;

  /// No description provided for @bsColHsn.
  ///
  /// In en, this message translates to:
  /// **'HSN'**
  String get bsColHsn;

  /// No description provided for @bsColQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get bsColQuantity;

  /// No description provided for @bsColRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get bsColRate;

  /// No description provided for @bsColGstPercent.
  ///
  /// In en, this message translates to:
  /// **'GST %'**
  String get bsColGstPercent;

  /// No description provided for @bsColGstAmount.
  ///
  /// In en, this message translates to:
  /// **'GST amount'**
  String get bsColGstAmount;

  /// No description provided for @bsColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get bsColAmount;

  /// No description provided for @bsTotalsTax.
  ///
  /// In en, this message translates to:
  /// **'Totals & tax'**
  String get bsTotalsTax;

  /// No description provided for @bsSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get bsSubtotal;

  /// No description provided for @bsDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get bsDiscount;

  /// No description provided for @bsTaxableAmount.
  ///
  /// In en, this message translates to:
  /// **'Taxable amount'**
  String get bsTaxableAmount;

  /// No description provided for @bsCgstSgstIgst.
  ///
  /// In en, this message translates to:
  /// **'CGST / SGST / IGST'**
  String get bsCgstSgstIgst;

  /// No description provided for @bsGstTotal.
  ///
  /// In en, this message translates to:
  /// **'GST total'**
  String get bsGstTotal;

  /// No description provided for @bsGrandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand total'**
  String get bsGrandTotal;

  /// No description provided for @bsGstBreakdown.
  ///
  /// In en, this message translates to:
  /// **'GST breakdown'**
  String get bsGstBreakdown;

  /// No description provided for @bsHsnSummary.
  ///
  /// In en, this message translates to:
  /// **'HSN tax summary (GST bills)'**
  String get bsHsnSummary;

  /// No description provided for @bsAmountInWords.
  ///
  /// In en, this message translates to:
  /// **'Amount in words'**
  String get bsAmountInWords;

  /// No description provided for @bsDefaultTaxMode.
  ///
  /// In en, this message translates to:
  /// **'Default tax mode for new bills'**
  String get bsDefaultTaxMode;

  /// No description provided for @bsTaxInclusive.
  ///
  /// In en, this message translates to:
  /// **'GST inclusive'**
  String get bsTaxInclusive;

  /// No description provided for @bsTaxExclusive.
  ///
  /// In en, this message translates to:
  /// **'GST exclusive'**
  String get bsTaxExclusive;

  /// No description provided for @bsRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Round off'**
  String get bsRoundOff;

  /// No description provided for @bsRoundNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get bsRoundNone;

  /// No description provided for @bsRoundNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get bsRoundNearest;

  /// No description provided for @bsRoundUp.
  ///
  /// In en, this message translates to:
  /// **'Round up'**
  String get bsRoundUp;

  /// No description provided for @bsRoundDown.
  ///
  /// In en, this message translates to:
  /// **'Round down'**
  String get bsRoundDown;

  /// No description provided for @bsRoundOffTo.
  ///
  /// In en, this message translates to:
  /// **'Round to'**
  String get bsRoundOffTo;

  /// No description provided for @bsPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get bsPayment;

  /// No description provided for @bsPaymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Payment details'**
  String get bsPaymentDetails;

  /// No description provided for @bsPaymentDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Paid, balance and payment mode'**
  String get bsPaymentDetailsHint;

  /// No description provided for @bsUpiQr.
  ///
  /// In en, this message translates to:
  /// **'UPI QR on unpaid bills'**
  String get bsUpiQr;

  /// No description provided for @bsUpiQrHint.
  ///
  /// In en, this message translates to:
  /// **'A QR for the balance due'**
  String get bsUpiQrHint;

  /// No description provided for @bsUpiId.
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get bsUpiId;

  /// No description provided for @bsUpiProblem.
  ///
  /// In en, this message translates to:
  /// **'Enter a UPI ID like shopname@okicici'**
  String get bsUpiProblem;

  /// No description provided for @bsBankDetails.
  ///
  /// In en, this message translates to:
  /// **'Bank details (optional)'**
  String get bsBankDetails;

  /// No description provided for @bsBankDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'A/c name, A/c no, IFSC, Bank'**
  String get bsBankDetailsHint;

  /// No description provided for @bsFooter.
  ///
  /// In en, this message translates to:
  /// **'Footer'**
  String get bsFooter;

  /// No description provided for @bsShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Show invoice title'**
  String get bsShowTitle;

  /// No description provided for @bsInvoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice title'**
  String get bsInvoiceTitle;

  /// No description provided for @bsInvoiceTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Keep TAX INVOICE to switch automatically to BILL OF SUPPLY or BILL when a bill has no GST'**
  String get bsInvoiceTitleHint;

  /// No description provided for @bsShowFooter.
  ///
  /// In en, this message translates to:
  /// **'Show footer text'**
  String get bsShowFooter;

  /// No description provided for @bsFooterText.
  ///
  /// In en, this message translates to:
  /// **'Footer text'**
  String get bsFooterText;

  /// No description provided for @bsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms & conditions'**
  String get bsTerms;

  /// No description provided for @bsTermsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Goods once sold are exchanged within 7 days'**
  String get bsTermsHint;

  /// No description provided for @bsPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get bsPrint;

  /// No description provided for @bsCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get bsCopies;

  /// No description provided for @bsCopyLabels.
  ///
  /// In en, this message translates to:
  /// **'Label copies'**
  String get bsCopyLabels;

  /// No description provided for @bsCopyLabelsHint.
  ///
  /// In en, this message translates to:
  /// **'Original for Recipient, Duplicate for Transporter, Triplicate for Supplier. Shown when you print 2 or 3 copies.'**
  String get bsCopyLabelsHint;

  /// No description provided for @ioButton.
  ///
  /// In en, this message translates to:
  /// **'Invoice options'**
  String get ioButton;

  /// No description provided for @ioTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice options'**
  String get ioTitle;

  /// No description provided for @ioHint.
  ///
  /// In en, this message translates to:
  /// **'For this bill only. Your saved bill settings don\'t change.'**
  String get ioHint;

  /// No description provided for @ioPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get ioPaper;

  /// No description provided for @ioDesign.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get ioDesign;

  /// No description provided for @ioCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies'**
  String get ioCopies;

  /// No description provided for @ioApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get ioApply;

  /// No description provided for @ioUseSaved.
  ///
  /// In en, this message translates to:
  /// **'Use saved settings'**
  String get ioUseSaved;

  /// No description provided for @ioSummary.
  ///
  /// In en, this message translates to:
  /// **'{paper} · {design} · {copies, plural, =1{1 copy} other{{copies} copies}}'**
  String ioSummary(String paper, String design, int copies);

  /// No description provided for @printDialogAction.
  ///
  /// In en, this message translates to:
  /// **'Print (A4/A5 printer or Save as PDF)'**
  String get printDialogAction;

  /// No description provided for @printDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the Android print dialog'**
  String get printDialogHint;

  /// No description provided for @printDialogFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the print dialog. Try again.'**
  String get printDialogFailed;

  /// No description provided for @prTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get prTitle;

  /// No description provided for @prConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get prConnection;

  /// No description provided for @prConnectionHint.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s printer. It is not synced to other devices.'**
  String get prConnectionHint;

  /// No description provided for @prBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get prBluetooth;

  /// No description provided for @prUsb.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get prUsb;

  /// No description provided for @prBluetoothHint.
  ///
  /// In en, this message translates to:
  /// **'Pair the printer in Android Bluetooth settings first, then find it here.'**
  String get prBluetoothHint;

  /// No description provided for @prUsbHint.
  ///
  /// In en, this message translates to:
  /// **'Connect the printer with a USB OTG cable and turn it on, then find it here.'**
  String get prUsbHint;

  /// No description provided for @prPrintingTo.
  ///
  /// In en, this message translates to:
  /// **'Printing to {name}'**
  String prPrintingTo(String name);

  /// No description provided for @prNotChosen.
  ///
  /// In en, this message translates to:
  /// **'No printer chosen'**
  String get prNotChosen;

  /// No description provided for @prFind.
  ///
  /// In en, this message translates to:
  /// **'Find printers'**
  String get prFind;

  /// No description provided for @prNoBluetooth.
  ///
  /// In en, this message translates to:
  /// **'No paired printers. Pair the printer in Android Bluetooth settings, then try again.'**
  String get prNoBluetooth;

  /// No description provided for @prNoUsb.
  ///
  /// In en, this message translates to:
  /// **'No USB printer found. Check the OTG cable and that the printer is on.'**
  String get prNoUsb;

  /// No description provided for @prPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get prPaper;

  /// No description provided for @prPaper58.
  ///
  /// In en, this message translates to:
  /// **'58 mm (2\")'**
  String get prPaper58;

  /// No description provided for @prPaper80.
  ///
  /// In en, this message translates to:
  /// **'80 mm (3\")'**
  String get prPaper80;

  /// No description provided for @prStyle.
  ///
  /// In en, this message translates to:
  /// **'Receipt style'**
  String get prStyle;

  /// No description provided for @prStyleHint.
  ///
  /// In en, this message translates to:
  /// **'Saved in Bill Settings, so every device prints the same style.'**
  String get prStyleHint;

  /// No description provided for @prStyleSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt style saved.'**
  String get prStyleSaved;

  /// No description provided for @prStyleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the receipt style.'**
  String get prStyleFailed;

  /// No description provided for @prTest.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get prTest;

  /// No description provided for @prTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test receipt sent.'**
  String get prTestSent;

  /// No description provided for @prForget.
  ///
  /// In en, this message translates to:
  /// **'Forget printer'**
  String get prForget;

  /// No description provided for @prUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Printer not reachable. Try again.'**
  String get prUnreachable;

  /// No description provided for @homeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load Home'**
  String get homeLoadFailed;

  /// No description provided for @homeSearchLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load search'**
  String get homeSearchLoadFailed;

  /// No description provided for @billsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load bills'**
  String get billsLoadFailed;

  /// No description provided for @billDetailLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load bill details'**
  String get billDetailLoadFailed;

  /// No description provided for @genericLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this'**
  String get genericLoadFailed;

  /// No description provided for @tryAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'Your data is safe. Please try again.'**
  String get tryAgainMessage;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @actionFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get actionFailed;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @noMatchingBills.
  ///
  /// In en, this message translates to:
  /// **'No bills match your search'**
  String get noMatchingBills;

  /// No description provided for @noCancelledBills.
  ///
  /// In en, this message translates to:
  /// **'No cancelled bills'**
  String get noCancelledBills;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @unpaidBillsSummary.
  ///
  /// In en, this message translates to:
  /// **'Unpaid bills summary'**
  String get unpaidBillsSummary;

  /// No description provided for @pendingBillsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pending bill} other{{count} pending bills}}'**
  String pendingBillsCount(int count);

  /// No description provided for @dueByCustomer.
  ///
  /// In en, this message translates to:
  /// **'Due by customer'**
  String get dueByCustomer;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @cardPayment.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get cardPayment;

  /// No description provided for @creditPayment.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get creditPayment;

  /// No description provided for @mixedPayment.
  ///
  /// In en, this message translates to:
  /// **'Mixed payment'**
  String get mixedPayment;

  /// No description provided for @bankPayment.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get bankPayment;

  /// No description provided for @howWasBillPaid.
  ///
  /// In en, this message translates to:
  /// **'How was this bill paid?'**
  String get howWasBillPaid;

  /// No description provided for @markUnpaidQuestion.
  ///
  /// In en, this message translates to:
  /// **'Mark as unpaid?'**
  String get markUnpaidQuestion;

  /// No description provided for @markUnpaidWarning.
  ///
  /// In en, this message translates to:
  /// **'This removes all recorded payments on this bill ({amount}). Use this to correct a mistake.'**
  String markUnpaidWarning(String amount);

  /// No description provided for @keepPaid.
  ///
  /// In en, this message translates to:
  /// **'Keep paid'**
  String get keepPaid;

  /// No description provided for @transactionId.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID'**
  String get transactionId;

  /// No description provided for @billPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Printing failed. Try again.'**
  String get billPrintFailed;

  /// No description provided for @billCancelledOn.
  ///
  /// In en, this message translates to:
  /// **'Cancelled {date}'**
  String billCancelledOn(String date);

  /// No description provided for @billCancelReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String billCancelReason(String reason);

  /// No description provided for @cancelBill.
  ///
  /// In en, this message translates to:
  /// **'Cancel bill'**
  String get cancelBill;

  /// No description provided for @cancelBillQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel {billNumber}? Stock and customer ledger will be reversed.'**
  String cancelBillQuestion(String billNumber);

  /// No description provided for @keepBill.
  ///
  /// In en, this message translates to:
  /// **'Keep bill'**
  String get keepBill;

  /// No description provided for @cancelReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get cancelReasonLabel;

  /// No description provided for @correctionRequired.
  ///
  /// In en, this message translates to:
  /// **'Correction required'**
  String get correctionRequired;

  /// No description provided for @againstInvoice.
  ///
  /// In en, this message translates to:
  /// **'Against {billNumber}'**
  String againstInvoice(String billNumber);

  /// No description provided for @creditNoteIssued.
  ///
  /// In en, this message translates to:
  /// **'Credit note {billNumber} issued'**
  String creditNoteIssued(String billNumber);

  /// No description provided for @buyerDetailsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Buyer details updated'**
  String get buyerDetailsUpdated;

  /// No description provided for @whatsappOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open WhatsApp'**
  String get whatsappOpenFailed;

  /// No description provided for @cessAmount.
  ///
  /// In en, this message translates to:
  /// **'Cess'**
  String get cessAmount;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @editBuyerDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit buyer details'**
  String get editBuyerDetails;

  /// No description provided for @editBuyerDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Only buyer details can be changed. Items, amounts, and GST stay locked.'**
  String get editBuyerDetailsHint;

  /// No description provided for @billNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get billNotesOptional;

  /// No description provided for @storeShopProfile.
  ///
  /// In en, this message translates to:
  /// **'Store Profile'**
  String get storeShopProfile;

  /// No description provided for @storeShop.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get storeShop;

  /// No description provided for @storeNoShopName.
  ///
  /// In en, this message translates to:
  /// **'No store name'**
  String get storeNoShopName;

  /// No description provided for @storeEditShop.
  ///
  /// In en, this message translates to:
  /// **'Edit store profile'**
  String get storeEditShop;

  /// No description provided for @storeEditShopRestricted.
  ///
  /// In en, this message translates to:
  /// **'Only admin or owner can edit'**
  String get storeEditShopRestricted;

  /// No description provided for @storeRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get storeRoleOwner;

  /// No description provided for @storeRoleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get storeRoleAdmin;

  /// No description provided for @storeRoleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get storeRoleStaff;

  /// No description provided for @storeGstRegular.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get storeGstRegular;

  /// No description provided for @storeGstComposition.
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get storeGstComposition;

  /// No description provided for @storeGstUnregistered.
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get storeGstUnregistered;

  /// No description provided for @storeGstRegularStatus.
  ///
  /// In en, this message translates to:
  /// **'GST registered'**
  String get storeGstRegularStatus;

  /// No description provided for @storeGstCompositionStatus.
  ///
  /// In en, this message translates to:
  /// **'Composition scheme'**
  String get storeGstCompositionStatus;

  /// No description provided for @storeGstUnregisteredStatus.
  ///
  /// In en, this message translates to:
  /// **'Not GST registered'**
  String get storeGstUnregisteredStatus;

  /// No description provided for @storeGstRegularHint.
  ///
  /// In en, this message translates to:
  /// **'Bills are TAX INVOICES with CGST/SGST or IGST'**
  String get storeGstRegularHint;

  /// No description provided for @storeGstCompositionHint.
  ///
  /// In en, this message translates to:
  /// **'Bills are BILLS OF SUPPLY with no tax. Purchase GST is included in cost'**
  String get storeGstCompositionHint;

  /// No description provided for @storeGstUnregisteredHint.
  ///
  /// In en, this message translates to:
  /// **'Bills show no GST. Purchase GST is included in cost'**
  String get storeGstUnregisteredHint;

  /// No description provided for @storeGstinRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a GSTIN to mark the store as GST registered'**
  String get storeGstinRequired;

  /// No description provided for @storeGstinFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a GSTIN above first'**
  String get storeGstinFirst;

  /// No description provided for @storeInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get storeInvalidEmail;

  /// No description provided for @storeSaveShop.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get storeSaveShop;

  /// No description provided for @storeBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get storeBilling;

  /// No description provided for @storeTaxPricing.
  ///
  /// In en, this message translates to:
  /// **'Tax & pricing'**
  String get storeTaxPricing;

  /// No description provided for @storeTaxPricingHint.
  ///
  /// In en, this message translates to:
  /// **'GST, tax mode and pricing defaults'**
  String get storeTaxPricingHint;

  /// No description provided for @storeCatalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get storeCatalog;

  /// No description provided for @storeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get storeCategories;

  /// No description provided for @storeCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category Name'**
  String get storeCategoryName;

  /// No description provided for @storeAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add Category'**
  String get storeAddCategory;

  /// No description provided for @storeUpdateCategory.
  ///
  /// In en, this message translates to:
  /// **'Update Category'**
  String get storeUpdateCategory;

  /// No description provided for @storeNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get storeNoCategories;

  /// No description provided for @storeDeleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete Category'**
  String get storeDeleteCategory;

  /// No description provided for @storeDeleteCategoryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”? Items in this category will be unassigned.'**
  String storeDeleteCategoryQuestion(String name);

  /// No description provided for @storePurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get storePurchases;

  /// No description provided for @storePurchasesHint.
  ///
  /// In en, this message translates to:
  /// **'Purchase bills, returns & stock-in'**
  String get storePurchasesHint;

  /// No description provided for @storeLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert'**
  String get storeLowStock;

  /// No description provided for @storeLowStockHint.
  ///
  /// In en, this message translates to:
  /// **'Show stock at {threshold} or below'**
  String storeLowStockHint(String threshold);

  /// No description provided for @storeMinimumStock.
  ///
  /// In en, this message translates to:
  /// **'Minimum Stock'**
  String get storeMinimumStock;

  /// No description provided for @storeStockUnits.
  ///
  /// In en, this message translates to:
  /// **'units'**
  String get storeStockUnits;

  /// No description provided for @storeInvalidThreshold.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from 0 to 999999999 with up to 4 decimal places'**
  String get storeInvalidThreshold;

  /// No description provided for @storeDataSecurity.
  ///
  /// In en, this message translates to:
  /// **'Data & security'**
  String get storeDataSecurity;

  /// No description provided for @storeAudit.
  ///
  /// In en, this message translates to:
  /// **'Activity & audit'**
  String get storeAudit;

  /// No description provided for @storeAuditHint.
  ///
  /// In en, this message translates to:
  /// **'Bills, product edits, and stock changes'**
  String get storeAuditHint;

  /// No description provided for @storeBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get storeBackup;

  /// No description provided for @storeBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Save all data to one file'**
  String get storeBackupHint;

  /// No description provided for @storeAppSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get storeAppSettings;

  /// No description provided for @storeAppearanceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance & language'**
  String get storeAppearanceLanguage;

  /// No description provided for @storeSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get storeSecurity;

  /// No description provided for @storeAppSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Theme: {theme} • Lock: {lock} • {language}'**
  String storeAppSettingsHint(String theme, String lock, String language);

  /// No description provided for @storeTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get storeTheme;

  /// No description provided for @storeThemeHint.
  ///
  /// In en, this message translates to:
  /// **'Use system, light, or dark mode.'**
  String get storeThemeHint;

  /// No description provided for @storeThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get storeThemeSystem;

  /// No description provided for @storeThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get storeThemeLight;

  /// No description provided for @storeThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get storeThemeDark;

  /// No description provided for @storeLanguageAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get storeLanguageAuto;

  /// No description provided for @storePhoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get storePhoneLanguage;

  /// No description provided for @storeLock.
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get storeLock;

  /// No description provided for @storeLockOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get storeLockOn;

  /// No description provided for @storeLockOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get storeLockOff;

  /// No description provided for @storeLockActiveHint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint or device lock is required.'**
  String get storeLockActiveHint;

  /// No description provided for @storeLockInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint, PIN, pattern, or passcode.'**
  String get storeLockInactiveHint;

  /// No description provided for @storeLockSetup.
  ///
  /// In en, this message translates to:
  /// **'Set a device PIN, pattern, password, or biometric first.'**
  String get storeLockSetup;

  /// No description provided for @storeLockEnable.
  ///
  /// In en, this message translates to:
  /// **'Confirm your device lock to enable Storely App Lock'**
  String get storeLockEnable;

  /// No description provided for @storeLockDisable.
  ///
  /// In en, this message translates to:
  /// **'Confirm your device lock to turn off Storely App Lock'**
  String get storeLockDisable;

  /// No description provided for @storeLockVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify the device lock. Try again.'**
  String get storeLockVerifyFailed;

  /// No description provided for @storeAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get storeAccount;

  /// No description provided for @storeSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get storeSignIn;

  /// No description provided for @storeSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to back up and sync your data'**
  String get storeSignInHint;

  /// No description provided for @storeCloudSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup & Sync'**
  String get storeCloudSync;

  /// No description provided for @storeSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get storeSyncing;

  /// No description provided for @storeSyncSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to enable backup & sync'**
  String get storeSyncSignIn;

  /// No description provided for @storeSyncLast.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String storeSyncLast(String time);

  /// No description provided for @storeSyncPending.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String storeSyncPending(int count);

  /// No description provided for @storeSyncConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count} not synced'**
  String storeSyncConflicts(int count);

  /// No description provided for @storeSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Tap to sync now'**
  String get storeSyncNow;

  /// No description provided for @storeFreePlanFull.
  ///
  /// In en, this message translates to:
  /// **'Free plan full'**
  String get storeFreePlanFull;

  /// No description provided for @storeOtherPhone.
  ///
  /// In en, this message translates to:
  /// **'Another phone'**
  String get storeOtherPhone;

  /// No description provided for @storeSyncHeldBack.
  ///
  /// In en, this message translates to:
  /// **'{count} on this phone only'**
  String storeSyncHeldBack(int count);

  /// No description provided for @storeSyncOtherPhone.
  ///
  /// In en, this message translates to:
  /// **'Syncing on another phone'**
  String get storeSyncOtherPhone;

  /// No description provided for @storeSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. Tap for details.'**
  String get storeSyncFailed;

  /// No description provided for @storeMembers.
  ///
  /// In en, this message translates to:
  /// **'Team Members'**
  String get storeMembers;

  /// No description provided for @storeMembersHint.
  ///
  /// In en, this message translates to:
  /// **'Invite and manage staff access'**
  String get storeMembersHint;

  /// No description provided for @storeHelpAbout.
  ///
  /// In en, this message translates to:
  /// **'Help & about'**
  String get storeHelpAbout;

  /// No description provided for @storeReportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get storeReportProblem;

  /// No description provided for @storeReportProblemHint.
  ///
  /// In en, this message translates to:
  /// **'Send app details and recent errors to support'**
  String get storeReportProblemHint;

  /// No description provided for @storeReportNote.
  ///
  /// In en, this message translates to:
  /// **'What happened? (optional)'**
  String get storeReportNote;

  /// No description provided for @storeReportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The report has the app version, Android version, record counts, sync status and recent errors. No customer names, numbers or amounts.'**
  String get storeReportPrivacy;

  /// No description provided for @storeShareReport.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get storeShareReport;

  /// No description provided for @storePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get storePrivacy;

  /// No description provided for @storePrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy and data usage details'**
  String get storePrivacyHint;

  /// No description provided for @storeAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get storeAbout;

  /// No description provided for @storeAboutHint.
  ///
  /// In en, this message translates to:
  /// **'App information and version'**
  String get storeAboutHint;

  /// No description provided for @storeAboutVersion.
  ///
  /// In en, this message translates to:
  /// **'App information and version {version}'**
  String storeAboutVersion(String version);

  /// No description provided for @storeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get storeSearch;

  /// No description provided for @storeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Invoice, tax, stock, theme…'**
  String get storeSearchHint;

  /// No description provided for @storeClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear settings search'**
  String get storeClearSearch;

  /// No description provided for @storeNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching settings'**
  String get storeNoMatches;

  /// No description provided for @storeScopeChanged.
  ///
  /// In en, this message translates to:
  /// **'Shop changed. Search settings again.'**
  String get storeScopeChanged;

  /// No description provided for @storeHelp.
  ///
  /// In en, this message translates to:
  /// **'Store Help'**
  String get storeHelp;

  /// No description provided for @storeHelpIntro.
  ///
  /// In en, this message translates to:
  /// **'Store is where you set the business rules used by products, bills, and sync.'**
  String get storeHelpIntro;

  /// No description provided for @storeHelpSetup.
  ///
  /// In en, this message translates to:
  /// **'Before daily use'**
  String get storeHelpSetup;

  /// No description provided for @storeHelpProfile.
  ///
  /// In en, this message translates to:
  /// **'Fill Store Profile first so bills show the right business details.'**
  String get storeHelpProfile;

  /// No description provided for @storeHelpSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Add suppliers in Parties before purchases for supplier-wise stock history.'**
  String get storeHelpSuppliers;

  /// No description provided for @storeHelpPricing.
  ///
  /// In en, this message translates to:
  /// **'Open Tax & pricing to set category GST and units.'**
  String get storeHelpPricing;

  /// No description provided for @storeHelpSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get storeHelpSettings;

  /// No description provided for @storeHelpInvoice.
  ///
  /// In en, this message translates to:
  /// **'Bill Settings controls invoice numbering, logo, signature, footer, and visible bill fields.'**
  String get storeHelpInvoice;

  /// No description provided for @storeHelpStock.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert controls the stock warning threshold.'**
  String get storeHelpStock;

  /// No description provided for @storeHelpSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync is optional and should be configured only by the shop owner or admin.'**
  String get storeHelpSync;

  /// No description provided for @storePrinterFallback.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get storePrinterFallback;

  /// No description provided for @storeDesignClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get storeDesignClassic;

  /// No description provided for @storeDesignAdvancedGst.
  ///
  /// In en, this message translates to:
  /// **'Advanced GST'**
  String get storeDesignAdvancedGst;

  /// No description provided for @storeDesignTally.
  ///
  /// In en, this message translates to:
  /// **'Tally style'**
  String get storeDesignTally;

  /// No description provided for @storeDesignModern.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get storeDesignModern;

  /// No description provided for @storeDesignSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get storeDesignSimple;

  /// No description provided for @storeDesignCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get storeDesignCompact;

  /// No description provided for @storeDesignAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get storeDesignAdvanced;

  /// No description provided for @helpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTooltip;

  /// No description provided for @helpGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get helpGotIt;

  /// No description provided for @billsHelp.
  ///
  /// In en, this message translates to:
  /// **'Bills Help'**
  String get billsHelp;

  /// No description provided for @billsHelpIntro.
  ///
  /// In en, this message translates to:
  /// **'Bills keep the sale record, payment status, and printable invoice together.'**
  String get billsHelpIntro;

  /// No description provided for @billsHelpCreate.
  ///
  /// In en, this message translates to:
  /// **'Create bills'**
  String get billsHelpCreate;

  /// No description provided for @billsHelpEntry.
  ///
  /// In en, this message translates to:
  /// **'Use Create Bill / Invoice to search or scan item labels.'**
  String get billsHelpEntry;

  /// No description provided for @billsHelpDraft.
  ///
  /// In en, this message translates to:
  /// **'Until Generate Bill, the billing screen is an editable draft.'**
  String get billsHelpDraft;

  /// No description provided for @billsHelpPrices.
  ///
  /// In en, this message translates to:
  /// **'Products added to a bill use price snapshots so old bills do not change when product prices change later.'**
  String get billsHelpPrices;

  /// No description provided for @billsHelpSettings.
  ///
  /// In en, this message translates to:
  /// **'Bill settings in Store control invoice title, numbering, logo, signature, and visible fields.'**
  String get billsHelpSettings;

  /// No description provided for @billsHelpAfter.
  ///
  /// In en, this message translates to:
  /// **'After saving'**
  String get billsHelpAfter;

  /// No description provided for @billsHelpLocked.
  ///
  /// In en, this message translates to:
  /// **'Final bills keep their saved amounts, GST, items, and customer details.'**
  String get billsHelpLocked;

  /// No description provided for @billsHelpCorrection.
  ///
  /// In en, this message translates to:
  /// **'For mistakes, cancel the old bill with a reason and duplicate it as a new bill.'**
  String get billsHelpCorrection;

  /// No description provided for @billsHelpPayment.
  ///
  /// In en, this message translates to:
  /// **'Unpaid and partial bills can be updated with Record Payment.'**
  String get billsHelpPayment;

  /// No description provided for @billsHelpPdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF creates a printable invoice from the saved bill data.'**
  String get billsHelpPdf;

  /// No description provided for @billsHelpWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp sharing uses the customer phone saved on the bill.'**
  String get billsHelpWhatsApp;

  /// No description provided for @booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get booked;

  /// No description provided for @collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collected;

  /// No description provided for @homeSevenDays.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get homeSevenDays;

  /// No description provided for @homeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get homeMonth;

  /// No description provided for @homeAllBills.
  ///
  /// In en, this message translates to:
  /// **'All bills'**
  String get homeAllBills;

  /// No description provided for @homeGrossProfit.
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get homeGrossProfit;

  /// No description provided for @paymentUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get paymentUpi;

  /// No description provided for @homeOtherPayments.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get homeOtherPayments;

  /// No description provided for @homeChangeFromYesterday.
  ///
  /// In en, this message translates to:
  /// **'{amount} vs yesterday'**
  String homeChangeFromYesterday(String amount);

  /// No description provided for @homeChangeFromPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'{amount} vs previous 7 days'**
  String homeChangeFromPreviousWeek(String amount);

  /// No description provided for @homeChangeFromPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} vs same days last month'**
  String homeChangeFromPreviousMonth(String amount);

  /// No description provided for @homeSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get homeSales;

  /// No description provided for @homeBillCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill} other{{count} bills}}'**
  String homeBillCount(int count);

  /// No description provided for @homeVsYesterday.
  ///
  /// In en, this message translates to:
  /// **'vs yesterday'**
  String get homeVsYesterday;

  /// No description provided for @homeVsPrevious7Days.
  ///
  /// In en, this message translates to:
  /// **'vs previous 7 days'**
  String get homeVsPrevious7Days;

  /// No description provided for @homeVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'vs same days last month'**
  String get homeVsLastMonth;

  /// No description provided for @homeChangeUp.
  ///
  /// In en, this message translates to:
  /// **'Up {percent} percent'**
  String homeChangeUp(int percent);

  /// No description provided for @homeChangeDown.
  ///
  /// In en, this message translates to:
  /// **'Down {percent} percent'**
  String homeChangeDown(int percent);

  /// No description provided for @homeMoneyReceived.
  ///
  /// In en, this message translates to:
  /// **'Money received'**
  String get homeMoneyReceived;

  /// No description provided for @homeNotYetPaid.
  ///
  /// In en, this message translates to:
  /// **'Not yet paid'**
  String get homeNotYetPaid;

  /// No description provided for @homeSwitchShopHint.
  ///
  /// In en, this message translates to:
  /// **'Switch shop or see all your businesses'**
  String get homeSwitchShopHint;

  /// No description provided for @homeMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get homeMoreOptions;

  /// No description provided for @homeBackupSync.
  ///
  /// In en, this message translates to:
  /// **'Backup & sync'**
  String get homeBackupSync;

  /// No description provided for @homeShopSettings.
  ///
  /// In en, this message translates to:
  /// **'Shop settings'**
  String get homeShopSettings;

  /// No description provided for @homeQaRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get homeQaRecordPayment;

  /// No description provided for @homeQaAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get homeQaAddItem;

  /// No description provided for @homeQaAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get homeQaAddExpense;

  /// No description provided for @homeQaDayBook.
  ///
  /// In en, this message translates to:
  /// **'Day book'**
  String get homeQaDayBook;

  /// No description provided for @homeQaBarcodeLabels.
  ///
  /// In en, this message translates to:
  /// **'Barcode labels'**
  String get homeQaBarcodeLabels;

  /// No description provided for @homeLatestBills.
  ///
  /// In en, this message translates to:
  /// **'Latest bills'**
  String get homeLatestBills;

  /// No description provided for @homeNoBillsYet.
  ///
  /// In en, this message translates to:
  /// **'No bills yet. Your newest bills show here.'**
  String get homeNoBillsYet;

  /// No description provided for @homeWalkInCustomer.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get homeWalkInCustomer;

  /// No description provided for @homeAssistSayABill.
  ///
  /// In en, this message translates to:
  /// **'Say a bill'**
  String get homeAssistSayABill;

  /// No description provided for @homeAssistAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get homeAssistAsk;

  /// No description provided for @homeAssistExample1.
  ///
  /// In en, this message translates to:
  /// **'“Do kilo chini, ek Amul butter”'**
  String get homeAssistExample1;

  /// No description provided for @homeAssistExample2.
  ///
  /// In en, this message translates to:
  /// **'“3 Maggi and 2 Parle-G for Ramesh”'**
  String get homeAssistExample2;

  /// No description provided for @homeAssistExample3.
  ///
  /// In en, this message translates to:
  /// **'“How much did I sell this week?”'**
  String get homeAssistExample3;

  /// No description provided for @homeAssistLabel.
  ///
  /// In en, this message translates to:
  /// **'Storely Assist. Speak or type a bill. Preview'**
  String get homeAssistLabel;

  /// No description provided for @homeAssistComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Billing by voice is coming soon.'**
  String get homeAssistComingSoon;

  /// No description provided for @homeStorelyAi.
  ///
  /// In en, this message translates to:
  /// **'Storely AI'**
  String get homeStorelyAi;

  /// No description provided for @homeBillByVoice.
  ///
  /// In en, this message translates to:
  /// **'Bill by voice'**
  String get homeBillByVoice;

  /// No description provided for @homePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get homePreview;

  /// No description provided for @homeAiBannerLabel.
  ///
  /// In en, this message translates to:
  /// **'Storely AI: Bill by voice. Preview'**
  String get homeAiBannerLabel;

  /// No description provided for @homeHideBanner.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get homeHideBanner;

  /// No description provided for @homeAiBannerHidden.
  ///
  /// In en, this message translates to:
  /// **'Banner hidden.'**
  String get homeAiBannerHidden;

  /// No description provided for @homeYourBusinesses.
  ///
  /// In en, this message translates to:
  /// **'Your businesses'**
  String get homeYourBusinesses;

  /// No description provided for @homeAddBusiness.
  ///
  /// In en, this message translates to:
  /// **'Add a business'**
  String get homeAddBusiness;

  /// No description provided for @homeAddBusinessHint.
  ///
  /// In en, this message translates to:
  /// **'Run another shop from the same phone'**
  String get homeAddBusinessHint;

  /// No description provided for @homeMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeMenuTitle;

  /// No description provided for @homeShopSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Name, address, GST'**
  String get homeShopSettingsHint;

  /// No description provided for @homeSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Sign in to back up'**
  String get homeSyncOff;

  /// No description provided for @homeSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get homeSyncing;

  /// No description provided for @homeSyncProblem.
  ///
  /// In en, this message translates to:
  /// **'Sync problem. Tap to see'**
  String get homeSyncProblem;

  /// No description provided for @homeSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String homeSyncWaiting(int count);

  /// No description provided for @homeSyncAllSynced.
  ///
  /// In en, this message translates to:
  /// **'All synced'**
  String get homeSyncAllSynced;

  /// No description provided for @homeCustomersOwe.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get homeCustomersOwe;

  /// No description provided for @homeRunningLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get homeRunningLow;

  /// No description provided for @homeLowStockFilter.
  ///
  /// In en, this message translates to:
  /// **'Low Stock'**
  String get homeLowStockFilter;

  /// No description provided for @homeShareBill.
  ///
  /// In en, this message translates to:
  /// **'Share bill'**
  String get homeShareBill;

  /// No description provided for @shareNamedBill.
  ///
  /// In en, this message translates to:
  /// **'Share {number}'**
  String shareNamedBill(String number);

  /// No description provided for @shareInvoice.
  ///
  /// In en, this message translates to:
  /// **'Share invoice'**
  String get shareInvoice;

  /// No description provided for @shareAsPdf.
  ///
  /// In en, this message translates to:
  /// **'Share as PDF'**
  String get shareAsPdf;

  /// No description provided for @shareAsImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image (WhatsApp-ready)'**
  String get shareAsImage;

  /// No description provided for @shareWhatsAppSummary.
  ///
  /// In en, this message translates to:
  /// **'Send WhatsApp text summary'**
  String get shareWhatsAppSummary;

  /// No description provided for @sharePaperFormat.
  ///
  /// In en, this message translates to:
  /// **'Paper: {paper}'**
  String sharePaperFormat(String paper);

  /// No description provided for @billFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get billFilters;

  /// No description provided for @billDateRange.
  ///
  /// In en, this message translates to:
  /// **'Bill date'**
  String get billDateRange;

  /// No description provided for @billThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get billThisMonth;

  /// No description provided for @billCustomDates.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get billCustomDates;

  /// No description provided for @billAllDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get billAllDates;

  /// No description provided for @billPaymentStatus.
  ///
  /// In en, this message translates to:
  /// **'Payment status'**
  String get billPaymentStatus;

  /// No description provided for @billAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get billAllStatuses;

  /// No description provided for @billAllMethods.
  ///
  /// In en, this message translates to:
  /// **'Any method'**
  String get billAllMethods;

  /// No description provided for @noBillsMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No bills match these filters'**
  String get noBillsMatchFilters;

  /// No description provided for @billDayTotals.
  ///
  /// In en, this message translates to:
  /// **'{date} · {count, plural, =1{1 bill} other{{count} bills}} · {total}'**
  String billDayTotals(String date, int count, String total);

  /// No description provided for @billFiltersCount.
  ///
  /// In en, this message translates to:
  /// **'Filters · {count} active'**
  String billFiltersCount(int count);

  /// No description provided for @searchBillItemHint.
  ///
  /// In en, this message translates to:
  /// **'Search items by name, code or barcode'**
  String get searchBillItemHint;

  /// No description provided for @searchOrAddParty.
  ///
  /// In en, this message translates to:
  /// **'Search or add party'**
  String get searchOrAddParty;

  /// No description provided for @walkInCash.
  ///
  /// In en, this message translates to:
  /// **'Walk-in / Cash'**
  String get walkInCash;

  /// No description provided for @saveAndNewBill.
  ///
  /// In en, this message translates to:
  /// **'Save & New'**
  String get saveAndNewBill;

  /// No description provided for @addBillItem.
  ///
  /// In en, this message translates to:
  /// **'ADD'**
  String get addBillItem;

  /// No description provided for @enterBillAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter amount instead'**
  String get enterBillAmount;

  /// No description provided for @billSaleDescription.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get billSaleDescription;

  /// No description provided for @billAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get billAmount;

  /// No description provided for @saleDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get saleDescriptionOptional;

  /// No description provided for @saveToMyItems.
  ///
  /// In en, this message translates to:
  /// **'Save to my items'**
  String get saveToMyItems;

  /// No description provided for @billItemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get billItemName;

  /// No description provided for @billUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get billUnitPrice;

  /// No description provided for @billOpeningStock.
  ///
  /// In en, this message translates to:
  /// **'Opening stock'**
  String get billOpeningStock;

  /// No description provided for @billItemCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get billItemCost;

  /// No description provided for @billItemBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get billItemBarcode;

  /// No description provided for @billItemMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get billItemMore;

  /// No description provided for @billNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get billNotes;

  /// No description provided for @billDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Bill date'**
  String get billDateLabel;

  /// No description provided for @billToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get billToday;

  /// No description provided for @billEditDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit for this bill'**
  String get billEditDetails;

  /// No description provided for @billUseExactCode.
  ///
  /// In en, this message translates to:
  /// **'Use exact code'**
  String get billUseExactCode;

  /// No description provided for @billItemInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name and valid positive amount.'**
  String get billItemInvalid;

  /// No description provided for @billItemOptionalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the cost and opening stock.'**
  String get billItemOptionalInvalid;

  /// No description provided for @billCustomAdminOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the owner or an admin can bill items outside the item list.'**
  String get billCustomAdminOnly;

  /// No description provided for @billSaveAnotherSuccess.
  ///
  /// In en, this message translates to:
  /// **'Bill saved'**
  String get billSaveAnotherSuccess;

  /// No description provided for @billItemCreationError.
  ///
  /// In en, this message translates to:
  /// **'Could not add this item.'**
  String get billItemCreationError;

  /// No description provided for @billDetails.
  ///
  /// In en, this message translates to:
  /// **'Bill details'**
  String get billDetails;

  /// No description provided for @billSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search. Please try again.'**
  String get billSearchFailed;

  /// No description provided for @billDefaultGst.
  ///
  /// In en, this message translates to:
  /// **'Default GST rate'**
  String get billDefaultGst;

  /// No description provided for @billEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get billEdit;

  /// No description provided for @billNoItemAccess.
  ///
  /// In en, this message translates to:
  /// **'Only the owner or an admin can add new items.'**
  String get billNoItemAccess;

  /// No description provided for @billPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get billPrice;

  /// No description provided for @billAddNewParty.
  ///
  /// In en, this message translates to:
  /// **'Add new customer'**
  String get billAddNewParty;

  /// No description provided for @billUseForThisBill.
  ///
  /// In en, this message translates to:
  /// **'Use for this bill'**
  String get billUseForThisBill;

  /// No description provided for @billNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get billNameRequired;

  /// No description provided for @billPartyBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get billPartyBalance;

  /// No description provided for @billNoPartyMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching parties'**
  String get billNoPartyMatches;

  /// No description provided for @billBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get billBack;

  /// No description provided for @billPaymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Payment details'**
  String get billPaymentDetails;

  /// No description provided for @billFeeDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get billFeeDiscount;

  /// No description provided for @billPartyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get billPartyPhone;

  /// No description provided for @billAddItemQuery.
  ///
  /// In en, this message translates to:
  /// **'Add “{query}” as new item'**
  String billAddItemQuery(String query);

  /// No description provided for @billCheckoutItems.
  ///
  /// In en, this message translates to:
  /// **'Items ({count})'**
  String billCheckoutItems(int count);

  /// No description provided for @billFooterItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item} other{{count} items}}'**
  String billFooterItemCount(int count);

  /// No description provided for @billShiftedDefaultRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Round off: {rule}'**
  String billShiftedDefaultRoundOff(String rule);

  /// No description provided for @billQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get billQuantity;

  /// No description provided for @billUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get billUnit;

  /// No description provided for @billGstRate.
  ///
  /// In en, this message translates to:
  /// **'GST rate'**
  String get billGstRate;

  /// No description provided for @billHsn.
  ///
  /// In en, this message translates to:
  /// **'HSN'**
  String get billHsn;

  /// No description provided for @billPaidInFull.
  ///
  /// In en, this message translates to:
  /// **'Paid in full'**
  String get billPaidInFull;

  /// No description provided for @billNoStock.
  ///
  /// In en, this message translates to:
  /// **'Item saved. Add stock before adding it to this bill.'**
  String get billNoStock;

  /// No description provided for @billItemSaved.
  ///
  /// In en, this message translates to:
  /// **'Item saved'**
  String get billItemSaved;

  /// No description provided for @billCheckoutInvalidItem.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price, quantity and discount.'**
  String get billCheckoutInvalidItem;

  /// No description provided for @billUpcomingNumber.
  ///
  /// In en, this message translates to:
  /// **'Next invoice number'**
  String get billUpcomingNumber;

  /// No description provided for @billOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get billOutOfStock;

  /// No description provided for @billPaymentCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get billPaymentCash;

  /// No description provided for @billPaymentUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get billPaymentUpi;

  /// No description provided for @billPaymentCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get billPaymentCard;

  /// No description provided for @billPaymentBank.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get billPaymentBank;

  /// No description provided for @billPaymentOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get billPaymentOnline;

  /// No description provided for @billCashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get billCashReceived;

  /// No description provided for @billPaymentReference.
  ///
  /// In en, this message translates to:
  /// **'Transaction reference'**
  String get billPaymentReference;

  /// No description provided for @billGstTaxPreview.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get billGstTaxPreview;

  /// No description provided for @billPriceMode.
  ///
  /// In en, this message translates to:
  /// **'Tax mode'**
  String get billPriceMode;

  /// No description provided for @billInvoiceNumberUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Invoice number unavailable'**
  String get billInvoiceNumberUnavailable;

  /// No description provided for @billLineTaxDefault.
  ///
  /// In en, this message translates to:
  /// **'Bill default'**
  String get billLineTaxDefault;

  /// No description provided for @billLineInclusive.
  ///
  /// In en, this message translates to:
  /// **'Incl.'**
  String get billLineInclusive;

  /// No description provided for @billLineExclusive.
  ///
  /// In en, this message translates to:
  /// **'Excl.'**
  String get billLineExclusive;

  /// No description provided for @billLineCustomerPrice.
  ///
  /// In en, this message translates to:
  /// **'Price for {customer}'**
  String billLineCustomerPrice(String customer);

  /// No description provided for @billLineRegularPrice.
  ///
  /// In en, this message translates to:
  /// **'Normal price {price}. Leave empty to use it.'**
  String billLineRegularPrice(String price);

  /// No description provided for @billApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get billApply;

  /// No description provided for @billPickerStock.
  ///
  /// In en, this message translates to:
  /// **'Stock: {qty}'**
  String billPickerStock(String qty);

  /// No description provided for @spLogo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get spLogo;

  /// No description provided for @spUploadLogo.
  ///
  /// In en, this message translates to:
  /// **'Upload logo'**
  String get spUploadLogo;

  /// No description provided for @spChangeLogo.
  ///
  /// In en, this message translates to:
  /// **'Change logo'**
  String get spChangeLogo;

  /// No description provided for @spRemoveLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove logo'**
  String get spRemoveLogo;

  /// No description provided for @spContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get spContact;

  /// No description provided for @spTax.
  ///
  /// In en, this message translates to:
  /// **'GST & tax'**
  String get spTax;

  /// No description provided for @spAddress.
  ///
  /// In en, this message translates to:
  /// **'Business address'**
  String get spAddress;

  /// No description provided for @spBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get spBusiness;

  /// No description provided for @spMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get spMoreDetails;

  /// No description provided for @spMoreDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Add details like MSME number or website. They are saved with your profile.'**
  String get spMoreDetailsHint;

  /// No description provided for @spPan.
  ///
  /// In en, this message translates to:
  /// **'PAN'**
  String get spPan;

  /// No description provided for @spInvalidPan.
  ///
  /// In en, this message translates to:
  /// **'PAN looks wrong (e.g. ABCDE1234F)'**
  String get spInvalidPan;

  /// No description provided for @spInvalidGstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN looks wrong (e.g. 22AAAAA0000A1Z5)'**
  String get spInvalidGstin;

  /// No description provided for @spPanFromGstin.
  ///
  /// In en, this message translates to:
  /// **'PAN filled from GSTIN'**
  String get spPanFromGstin;

  /// No description provided for @spStreet.
  ///
  /// In en, this message translates to:
  /// **'Street, building, area'**
  String get spStreet;

  /// No description provided for @spCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get spCity;

  /// No description provided for @spPincode.
  ///
  /// In en, this message translates to:
  /// **'Pincode'**
  String get spPincode;

  /// No description provided for @spInvalidPincode.
  ///
  /// In en, this message translates to:
  /// **'Pincode must be 6 digits'**
  String get spInvalidPincode;

  /// No description provided for @spState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get spState;

  /// No description provided for @spBusinessType.
  ///
  /// In en, this message translates to:
  /// **'Business type'**
  String get spBusinessType;

  /// No description provided for @spIndustry.
  ///
  /// In en, this message translates to:
  /// **'Industry type'**
  String get spIndustry;

  /// No description provided for @spIndustryNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get spIndustryNone;

  /// No description provided for @spTdsTcs.
  ///
  /// In en, this message translates to:
  /// **'TDS / TCS'**
  String get spTdsTcs;

  /// No description provided for @spTds.
  ///
  /// In en, this message translates to:
  /// **'TDS (tax deducted at source)'**
  String get spTds;

  /// No description provided for @spTcs.
  ///
  /// In en, this message translates to:
  /// **'TCS (tax collected at source)'**
  String get spTcs;

  /// No description provided for @spTdsTcsHint.
  ///
  /// In en, this message translates to:
  /// **'Saved on your profile. Adding TDS/TCS to bills and payments is coming soon.'**
  String get spTdsTcsHint;

  /// No description provided for @spDetailName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get spDetailName;

  /// No description provided for @spDetailValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get spDetailValue;

  /// No description provided for @spAddDetail.
  ///
  /// In en, this message translates to:
  /// **'Add detail'**
  String get spAddDetail;

  /// No description provided for @spRemoveDetail.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get spRemoveDetail;

  /// No description provided for @spDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get spDiscardTitle;

  /// No description provided for @spDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your store profile changes are not saved.'**
  String get spDiscardBody;

  /// No description provided for @spDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get spDiscard;

  /// No description provided for @spKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get spKeepEditing;

  /// No description provided for @spSaved.
  ///
  /// In en, this message translates to:
  /// **'Store profile saved'**
  String get spSaved;

  /// No description provided for @btRetailer.
  ///
  /// In en, this message translates to:
  /// **'Retailer'**
  String get btRetailer;

  /// No description provided for @btWholesaler.
  ///
  /// In en, this message translates to:
  /// **'Wholesaler'**
  String get btWholesaler;

  /// No description provided for @btDistributor.
  ///
  /// In en, this message translates to:
  /// **'Distributor'**
  String get btDistributor;

  /// No description provided for @btManufacturer.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get btManufacturer;

  /// No description provided for @btServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get btServices;

  /// No description provided for @indGrocery.
  ///
  /// In en, this message translates to:
  /// **'Grocery / Kirana'**
  String get indGrocery;

  /// No description provided for @indElectronics.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get indElectronics;

  /// No description provided for @indMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile & accessories'**
  String get indMobile;

  /// No description provided for @indHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware & tools'**
  String get indHardware;

  /// No description provided for @indClothing.
  ///
  /// In en, this message translates to:
  /// **'Clothing & apparel'**
  String get indClothing;

  /// No description provided for @indFootwear.
  ///
  /// In en, this message translates to:
  /// **'Footwear'**
  String get indFootwear;

  /// No description provided for @indPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy / Medical'**
  String get indPharmacy;

  /// No description provided for @indCosmetics.
  ///
  /// In en, this message translates to:
  /// **'Cosmetics & beauty'**
  String get indCosmetics;

  /// No description provided for @indStationery.
  ///
  /// In en, this message translates to:
  /// **'Books & stationery'**
  String get indStationery;

  /// No description provided for @indFurniture.
  ///
  /// In en, this message translates to:
  /// **'Furniture & home'**
  String get indFurniture;

  /// No description provided for @indFood.
  ///
  /// In en, this message translates to:
  /// **'Restaurant & food'**
  String get indFood;

  /// No description provided for @indJewellery.
  ///
  /// In en, this message translates to:
  /// **'Jewellery'**
  String get indJewellery;

  /// No description provided for @indAuto.
  ///
  /// In en, this message translates to:
  /// **'Automobile & parts'**
  String get indAuto;

  /// No description provided for @indOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get indOther;

  /// No description provided for @storeGroupSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get storeGroupSettings;

  /// No description provided for @storeGroupInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get storeGroupInventory;

  /// No description provided for @storeGroupAccountData.
  ///
  /// In en, this message translates to:
  /// **'Account & data'**
  String get storeGroupAccountData;

  /// No description provided for @storeGroupAppHelp.
  ///
  /// In en, this message translates to:
  /// **'App & help'**
  String get storeGroupAppHelp;

  /// No description provided for @storePremium.
  ///
  /// In en, this message translates to:
  /// **'Storely Premium'**
  String get storePremium;

  /// No description provided for @storePremiumHint.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup, web app and team access'**
  String get storePremiumHint;

  /// No description provided for @storeHelpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get storeHelpSupport;

  /// No description provided for @storeHelpGuide.
  ///
  /// In en, this message translates to:
  /// **'Store guide'**
  String get storeHelpGuide;

  /// No description provided for @storeSyncFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get storeSyncFailedShort;

  /// No description provided for @storeSyncStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get storeSyncStatus;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remOnCount.
  ///
  /// In en, this message translates to:
  /// **'{count} on'**
  String remOnCount(int count);

  /// No description provided for @remIntro.
  ///
  /// In en, this message translates to:
  /// **'Storely reminds you on this phone at the time you choose. The numbers update each time you open the app.'**
  String get remIntro;

  /// No description provided for @remDailySales.
  ///
  /// In en, this message translates to:
  /// **'Daily sales summary'**
  String get remDailySales;

  /// No description provided for @remDailySalesHint.
  ///
  /// In en, this message translates to:
  /// **'A nudge to check today\'s sales and payments'**
  String get remDailySalesHint;

  /// No description provided for @remDues.
  ///
  /// In en, this message translates to:
  /// **'Payments to collect'**
  String get remDues;

  /// No description provided for @remDuesHint.
  ///
  /// In en, this message translates to:
  /// **'Customers who still owe you money'**
  String get remDuesHint;

  /// No description provided for @remLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get remLowStock;

  /// No description provided for @remLowStockHint.
  ///
  /// In en, this message translates to:
  /// **'Items at or below your low-stock alert'**
  String get remLowStockHint;

  /// No description provided for @remTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get remTime;

  /// No description provided for @remPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications for Storely in your phone settings to get reminders.'**
  String get remPermissionDenied;

  /// No description provided for @remSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not set the reminder. Try again.'**
  String get remSaveFailed;

  /// No description provided for @remSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get remSalesTitle;

  /// No description provided for @remSalesBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to see today\'s sales and payments collected.'**
  String get remSalesBody;

  /// No description provided for @remDuesBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} to collect from 1 customer.} other{{amount} to collect from {count} customers.}}'**
  String remDuesBody(int count, String amount);

  /// No description provided for @remDuesBodyPrivate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer still owes you money.} other{{count} customers still owe you money.}}'**
  String remDuesBodyPrivate(int count);

  /// No description provided for @remLowStockBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item is low on stock.} other{{count} items are low on stock.}}'**
  String remLowStockBody(int count);

  /// No description provided for @remChannel.
  ///
  /// In en, this message translates to:
  /// **'Store reminders'**
  String get remChannel;

  /// No description provided for @remChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Daily sales, payments to collect and low stock'**
  String get remChannelHint;

  /// No description provided for @remExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind at the exact time'**
  String get remExactTitle;

  /// No description provided for @remExactHint.
  ///
  /// In en, this message translates to:
  /// **'Without this, Android may send reminders up to an hour late.'**
  String get remExactHint;

  /// No description provided for @remExactAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get remExactAllow;

  /// No description provided for @hsnSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Find HSN / SAC'**
  String get hsnSearchTitle;

  /// No description provided for @hsnSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Find HSN/SAC code'**
  String get hsnSearchTooltip;

  /// No description provided for @hsnSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Code or item name, e.g. chawal, shoes or 1006'**
  String get hsnSearchHint;

  /// No description provided for @hsnSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type a code or the item\'s name, in English or Hindi.'**
  String get hsnSearchEmpty;

  /// No description provided for @hsnNoResults.
  ///
  /// In en, this message translates to:
  /// **'No code matches. Try fewer or simpler words.'**
  String get hsnNoResults;

  /// No description provided for @hsnUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The HSN list isn\'t in this version of Storely yet. Type the code yourself.'**
  String get hsnUnavailable;

  /// No description provided for @hsnLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the HSN list. Type the code yourself.'**
  String get hsnLoadFailed;

  /// No description provided for @hsnRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested GST rates'**
  String get hsnRatesTitle;

  /// No description provided for @hsnNoRates.
  ///
  /// In en, this message translates to:
  /// **'No rate suggestion for this code. Set GST yourself.'**
  String get hsnNoRates;

  /// No description provided for @hsnUseCodeOnly.
  ///
  /// In en, this message translates to:
  /// **'Use code only'**
  String get hsnUseCodeOnly;

  /// No description provided for @hsnUseRate.
  ///
  /// In en, this message translates to:
  /// **'Use {rate}% GST'**
  String hsnUseRate(String rate);

  /// No description provided for @hsnRateNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Storely can\'t bill at this rate yet'**
  String get hsnRateNotAllowed;

  /// No description provided for @hsnBackToResults.
  ///
  /// In en, this message translates to:
  /// **'Back to results'**
  String get hsnBackToResults;

  /// No description provided for @hsnAsOf.
  ///
  /// In en, this message translates to:
  /// **'Rates as of {date}. Suggestions only: check with your CA.'**
  String hsnAsOf(String date);

  /// No description provided for @hsnUnder.
  ///
  /// In en, this message translates to:
  /// **'Under {code}: {description}'**
  String hsnUnder(String code, String description);

  /// No description provided for @hsnCodesAsOf.
  ///
  /// In en, this message translates to:
  /// **'HSN/SAC list as of {date}. No GST rate suggestions yet: check rates with your CA.'**
  String hsnCodesAsOf(String date);

  /// No description provided for @hsnExempt.
  ///
  /// In en, this message translates to:
  /// **'Tax exempt (nil GST)'**
  String get hsnExempt;

  /// No description provided for @hsnExemptShort.
  ///
  /// In en, this message translates to:
  /// **'Exempt'**
  String get hsnExemptShort;

  /// No description provided for @hsnUseExempt.
  ///
  /// In en, this message translates to:
  /// **'Mark as tax exempt'**
  String get hsnUseExempt;

  /// No description provided for @hsnTaxHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested for {code} (rates as of {date}). Check before billing.'**
  String hsnTaxHint(String code, String date);

  /// No description provided for @hsnOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Connect once to download the HSN list (about 0.5 MB); after that it works offline. You can also type the code yourself.'**
  String get hsnOffline;

  /// No description provided for @decreaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get decreaseQuantity;

  /// No description provided for @increaseQuantity.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get increaseQuantity;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @homeBusinessNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get homeBusinessNamePlaceholder;

  /// No description provided for @homeNameShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Name your shop'**
  String get homeNameShopTitle;

  /// No description provided for @homeNameShopDetail.
  ///
  /// In en, this message translates to:
  /// **'It prints at the top of every bill. You can change it any time.'**
  String get homeNameShopDetail;

  /// No description provided for @homeNameShopAction.
  ///
  /// In en, this message translates to:
  /// **'Add shop name'**
  String get homeNameShopAction;

  /// No description provided for @homeFirstBillTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first bill'**
  String get homeFirstBillTitle;

  /// No description provided for @homeFirstBillDetail.
  ///
  /// In en, this message translates to:
  /// **'Pick your items, take the payment, then share or print the bill.'**
  String get homeFirstBillDetail;

  /// No description provided for @onboardLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get onboardLanguageTitle;

  /// No description provided for @onboardLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'अपनी भाषा चुनें. You can change it later in Store settings.'**
  String get onboardLanguageHint;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to start billing. Bills stay on your phone and work offline.'**
  String get loginSubtitle;

  /// No description provided for @loginWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get loginWithGoogle;

  /// No description provided for @loginJoinBusiness.
  ///
  /// In en, this message translates to:
  /// **'Join a business'**
  String get loginJoinBusiness;

  /// No description provided for @loginNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is not set up in this build of the app.'**
  String get loginNotAvailable;

  /// No description provided for @loginGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in did not work on this phone. Check Google Play services and try again.'**
  String get loginGoogleUnavailable;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Check your internet and try again.'**
  String get loginFailed;

  /// No description provided for @joinBusinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a business as staff'**
  String get joinBusinessTitle;

  /// No description provided for @joinBusinessStep1.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to invite your Gmail address from Store → Team Members.'**
  String get joinBusinessStep1;

  /// No description provided for @joinBusinessStep2.
  ///
  /// In en, this message translates to:
  /// **'Then continue with that Google account here. You join their business automatically.'**
  String get joinBusinessStep2;

  /// No description provided for @joinNoInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'No invitation yet'**
  String get joinNoInviteTitle;

  /// No description provided for @joinNoInviteBody.
  ///
  /// In en, this message translates to:
  /// **'There is no invitation for {email}. Ask the owner to invite this Gmail address from Store → Team Members, then try again.'**
  String joinNoInviteBody(String email);

  /// No description provided for @joinTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get joinTryAgain;

  /// No description provided for @joinStillNoInvite.
  ///
  /// In en, this message translates to:
  /// **'Still no invitation for this address.'**
  String get joinStillNoInvite;

  /// No description provided for @joinUseAnotherAccount.
  ///
  /// In en, this message translates to:
  /// **'Use another Google account'**
  String get joinUseAnotherAccount;

  /// No description provided for @joinStartOwnBusiness.
  ///
  /// In en, this message translates to:
  /// **'Start my own business instead'**
  String get joinStartOwnBusiness;

  /// No description provided for @teamPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Team members need Premium'**
  String get teamPremiumTitle;

  /// No description provided for @teamPremiumBody.
  ///
  /// In en, this message translates to:
  /// **'Staff work in your business from their own phones, so it has to be on Storely Cloud. Premium turns on cloud sync and lets you invite staff.'**
  String get teamPremiumBody;

  /// No description provided for @teamPremiumAction.
  ///
  /// In en, this message translates to:
  /// **'Request Premium'**
  String get teamPremiumAction;

  /// No description provided for @inviteEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Gmail address'**
  String get inviteEmailLabel;

  /// No description provided for @inviteEmailHint.
  ///
  /// In en, this message translates to:
  /// **'They join by continuing with Google using this address.'**
  String get inviteEmailHint;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your Storely account, and the cloud copy of any business where you are the only member. Bills and items on this phone stay. This cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get deleteAccountPassword;

  /// No description provided for @deleteAccountCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your authenticator app'**
  String get deleteAccountCode;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted'**
  String get deleteAccountDone;

  /// No description provided for @bizTitle.
  ///
  /// In en, this message translates to:
  /// **'Businesses'**
  String get bizTitle;

  /// No description provided for @bizRowHint.
  ///
  /// In en, this message translates to:
  /// **'Switch, add or join a business'**
  String get bizRowHint;

  /// No description provided for @bizYours.
  ///
  /// In en, this message translates to:
  /// **'Your businesses'**
  String get bizYours;

  /// No description provided for @bizOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get bizOpenNow;

  /// No description provided for @bizNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Downloads when you open it (needs internet)'**
  String get bizNotOnPhone;

  /// No description provided for @bizOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing the businesses on this phone. Connect to the internet to see all your businesses and invitations.'**
  String get bizOffline;

  /// No description provided for @bizAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a business'**
  String get bizAdd;

  /// No description provided for @bizUsed.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} businesses used'**
  String bizUsed(int used, int limit);

  /// No description provided for @bizNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get bizNameLabel;

  /// No description provided for @bizNeedsPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Another business needs Premium'**
  String get bizNeedsPremiumTitle;

  /// No description provided for @bizNeedsPremiumBody.
  ///
  /// In en, this message translates to:
  /// **'Premium is for your account and covers all your businesses. With Premium you can own up to {limit} businesses.'**
  String bizNeedsPremiumBody(int limit);

  /// No description provided for @bizRequestPremium.
  ///
  /// In en, this message translates to:
  /// **'Request Premium'**
  String get bizRequestPremium;

  /// No description provided for @bizLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Business limit reached'**
  String get bizLimitTitle;

  /// No description provided for @bizLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Your account already owns {limit} businesses, the most Premium allows.'**
  String bizLimitBody(int limit);

  /// No description provided for @bizNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to add or download a business.'**
  String get bizNeedsInternet;

  /// No description provided for @bizJoin.
  ///
  /// In en, this message translates to:
  /// **'Join a business'**
  String get bizJoin;

  /// No description provided for @bizJoinButton.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get bizJoinButton;

  /// No description provided for @bizNoInvites.
  ///
  /// In en, this message translates to:
  /// **'No invitations. Ask the owner to invite your Google email, then pull down to refresh.'**
  String get bizNoInvites;

  /// No description provided for @bizInvitedAs.
  ///
  /// In en, this message translates to:
  /// **'Invited as {role}'**
  String bizInvitedAs(String role);

  /// No description provided for @bizUnnamed.
  ///
  /// In en, this message translates to:
  /// **'A business'**
  String get bizUnnamed;

  /// No description provided for @bizPlanPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get bizPlanPremium;

  /// No description provided for @bizPlanFree.
  ///
  /// In en, this message translates to:
  /// **'Free plan'**
  String get bizPlanFree;

  /// No description provided for @bizPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Which business?'**
  String get bizPickTitle;

  /// No description provided for @bizPickBody.
  ///
  /// In en, this message translates to:
  /// **'Your account has more than one business. Choose the one to open on this phone. You can switch later in Store, Businesses.'**
  String get bizPickBody;

  /// No description provided for @bizInvitations.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get bizInvitations;

  /// No description provided for @bizOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the business…'**
  String get bizOpening;

  /// No description provided for @bizDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bizDone;

  /// No description provided for @bizMine.
  ///
  /// In en, this message translates to:
  /// **'My business'**
  String get bizMine;

  /// No description provided for @bizMineHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to switch or see all your businesses'**
  String get bizMineHint;

  /// No description provided for @premiumUpgradeTitle.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium'**
  String get premiumUpgradeTitle;

  /// No description provided for @premiumUpgradeBody.
  ///
  /// In en, this message translates to:
  /// **'One plan for your account and all your businesses.'**
  String get premiumUpgradeBody;

  /// No description provided for @premiumBenefitBusinesses.
  ///
  /// In en, this message translates to:
  /// **'Multiple businesses, up to {limit}'**
  String premiumBenefitBusinesses(int limit);

  /// No description provided for @premiumBenefitSync.
  ///
  /// In en, this message translates to:
  /// **'Unlimited cloud sync, no 100 item or 500 bill limit'**
  String get premiumBenefitSync;

  /// No description provided for @premiumBenefitStaff.
  ///
  /// In en, this message translates to:
  /// **'Add staff who sign in on their own phones'**
  String get premiumBenefitStaff;

  /// No description provided for @premiumBenefitPhones.
  ///
  /// In en, this message translates to:
  /// **'Use your business on more phones'**
  String get premiumBenefitPhones;

  /// No description provided for @premiumBenefitWeb.
  ///
  /// In en, this message translates to:
  /// **'Add and edit from the web app'**
  String get premiumBenefitWeb;

  /// No description provided for @premiumBenefitMore.
  ///
  /// In en, this message translates to:
  /// **'And more Premium features as they arrive'**
  String get premiumBenefitMore;

  /// No description provided for @premiumUpgradeAction.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium'**
  String get premiumUpgradeAction;

  /// No description provided for @premiumReqTitle.
  ///
  /// In en, this message translates to:
  /// **'Request Premium'**
  String get premiumReqTitle;

  /// No description provided for @premiumReqAbout.
  ///
  /// In en, this message translates to:
  /// **'Premium is for your account: it covers all your businesses. The free plan syncs up to 100 items and 500 bills per business on one phone. Premium removes the limits, adds more phones, staff and web editing, and lets you own up to 5 businesses.'**
  String get premiumReqAbout;

  /// No description provided for @premiumReqOffline.
  ///
  /// In en, this message translates to:
  /// **'Requests need an internet connection and a configured Storely service. You can keep using the app offline.'**
  String get premiumReqOffline;

  /// No description provided for @premiumReqSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to request Premium.'**
  String get premiumReqSignIn;

  /// No description provided for @premiumReqBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get premiumReqBusinessName;

  /// No description provided for @premiumReqBusinessNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter the business name'**
  String get premiumReqBusinessNameError;

  /// No description provided for @premiumReqContactName.
  ///
  /// In en, this message translates to:
  /// **'Contact name'**
  String get premiumReqContactName;

  /// No description provided for @premiumReqContactNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a contact name'**
  String get premiumReqContactNameError;

  /// No description provided for @premiumReqPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone with country code'**
  String get premiumReqPhone;

  /// No description provided for @premiumReqPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Use a country code, for example +919876543210'**
  String get premiumReqPhoneError;

  /// No description provided for @premiumReqConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to be contacted about Storely Premium.'**
  String get premiumReqConsent;

  /// No description provided for @premiumReqSend.
  ///
  /// In en, this message translates to:
  /// **'Send Premium request'**
  String get premiumReqSend;

  /// No description provided for @premiumReqStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Your request'**
  String get premiumReqStatusTitle;

  /// No description provided for @premiumReqStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get premiumReqStatusPending;

  /// No description provided for @premiumReqStatusContacted.
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get premiumReqStatusContacted;

  /// No description provided for @premiumReqStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get premiumReqStatusApproved;

  /// No description provided for @premiumReqStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get premiumReqStatusRejected;

  /// No description provided for @premiumReqStatusActivated.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get premiumReqStatusActivated;

  /// No description provided for @premiumReqOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Our team will contact you on the number you gave.'**
  String get premiumReqOpenBody;

  /// No description provided for @premiumReqRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'The request was declined. Contact our team or send a new request.'**
  String get premiumReqRejectedBody;

  /// No description provided for @premiumReqOnBody.
  ///
  /// In en, this message translates to:
  /// **'Premium is on for your account and all your businesses.'**
  String get premiumReqOnBody;

  /// No description provided for @premiumReqRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get premiumReqRefresh;

  /// No description provided for @premiumReqOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the business owner can request Premium.'**
  String get premiumReqOwnerOnly;

  /// No description provided for @premiumReqAlreadyPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium is already on for your account.'**
  String get premiumReqAlreadyPremium;

  /// No description provided for @premiumReqSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Our team will contact you soon.'**
  String get premiumReqSent;

  /// No description provided for @premiumReqSendError.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request. Check your internet and try again.'**
  String get premiumReqSendError;

  /// No description provided for @premiumReqLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your request. Check your internet and try again.'**
  String get premiumReqLoadError;

  /// No description provided for @googleLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm it is your email'**
  String get googleLinkTitle;

  /// No description provided for @googleLinkBody.
  ///
  /// In en, this message translates to:
  /// **'A Storely account already uses {email}. To add Google sign-in to it, enter the 6-digit code we emailed to that address.'**
  String googleLinkBody(String email);

  /// No description provided for @googleLinkCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get googleLinkCodeLabel;

  /// No description provided for @googleLinkCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from the email.'**
  String get googleLinkCodeHint;

  /// No description provided for @googleLinkContinue.
  ///
  /// In en, this message translates to:
  /// **'Confirm and continue with Google'**
  String get googleLinkContinue;

  /// No description provided for @googleLinkResend.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get googleLinkResend;

  /// No description provided for @googleLinkCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent. It can take a minute to arrive; check spam too.'**
  String get googleLinkCodeSent;

  /// No description provided for @googleLinkCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get googleLinkCancel;

  /// No description provided for @apiErrorBusy.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again in a moment.'**
  String get apiErrorBusy;

  /// No description provided for @apiErrorCodeLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Try again later.'**
  String get apiErrorCodeLocked;

  /// No description provided for @apiErrorTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This is too large to send. Make it smaller and try again.'**
  String get apiErrorTooLarge;

  /// No description provided for @apiErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get apiErrorRateLimited;

  /// No description provided for @apiErrorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get apiErrorInvalidCode;

  /// No description provided for @itemsSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Search 1 item} other{Search {count} items}}'**
  String itemsSearchCount(int count);

  /// No description provided for @itemsChipAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get itemsChipAll;

  /// No description provided for @itemsChipLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get itemsChipLow;

  /// No description provided for @itemsChipOut.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get itemsChipOut;

  /// No description provided for @itemsChipCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get itemsChipCategory;

  /// No description provided for @itemsChipCategories.
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String itemsChipCategories(int count);

  /// No description provided for @itemsChipFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get itemsChipFilter;

  /// No description provided for @itemsAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get itemsAddItem;

  /// No description provided for @itemsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first items'**
  String get itemsEmptyTitle;

  /// No description provided for @itemsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Items make billing fast: tap to add, or scan the barcode.'**
  String get itemsEmptyMessage;

  /// No description provided for @itemsAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first item'**
  String get itemsAddFirst;

  /// No description provided for @itemsMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsMenuTitle;

  /// No description provided for @itemsExportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel'**
  String get itemsExportExcel;

  /// No description provided for @itemsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export to CSV'**
  String get itemsExportCsv;

  /// No description provided for @itemsExportHint.
  ///
  /// In en, this message translates to:
  /// **'Your full item list'**
  String get itemsExportHint;

  /// No description provided for @itemsSelect.
  ///
  /// In en, this message translates to:
  /// **'Select items'**
  String get itemsSelect;

  /// No description provided for @itemsSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Print labels or delete. Tip: long-press an item.'**
  String get itemsSelectHint;

  /// No description provided for @itemsPrintLabels.
  ///
  /// In en, this message translates to:
  /// **'Print barcode labels'**
  String get itemsPrintLabels;

  /// No description provided for @itemsSettings.
  ///
  /// In en, this message translates to:
  /// **'Item settings'**
  String get itemsSettings;

  /// No description provided for @itemsSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Units, categories, GST, godowns'**
  String get itemsSettingsHint;

  /// No description provided for @itemsHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get itemsHelp;

  /// No description provided for @itemsSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String itemsSelectedCount(int count);

  /// No description provided for @itemsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get itemsSelectAll;

  /// No description provided for @itemsClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get itemsClearSelection;

  /// No description provided for @itemsScanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get itemsScanBarcode;

  /// No description provided for @itemsCost.
  ///
  /// In en, this message translates to:
  /// **'Cost {price}'**
  String itemsCost(String price);

  /// No description provided for @itemsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get itemsReset;

  /// No description provided for @itemsShowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Show no items} =1{Show 1 item} other{Show {count} items}}'**
  String itemsShowCount(int count);

  /// No description provided for @itemsCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get itemsCategoryTitle;

  /// No description provided for @itemsSearchCategories.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get itemsSearchCategories;

  /// No description provided for @itemsNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Add one from an item\'s Other tab.'**
  String get itemsNoCategories;

  /// No description provided for @itemsClearCategory.
  ///
  /// In en, this message translates to:
  /// **'Clear category'**
  String get itemsClearCategory;

  /// No description provided for @itemsFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter & sort'**
  String get itemsFilterTitle;

  /// No description provided for @itemsSectionType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get itemsSectionType;

  /// No description provided for @itemsSectionSupplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get itemsSectionSupplier;

  /// No description provided for @itemsSectionPurchaseDate.
  ///
  /// In en, this message translates to:
  /// **'Purchase date'**
  String get itemsSectionPurchaseDate;

  /// No description provided for @itemsSectionSort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get itemsSectionSort;

  /// No description provided for @itemsTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get itemsTypeAll;

  /// No description provided for @itemsTypeProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get itemsTypeProducts;

  /// No description provided for @itemsTypeServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get itemsTypeServices;

  /// No description provided for @itemsSupplierAny.
  ///
  /// In en, this message translates to:
  /// **'Any supplier'**
  String get itemsSupplierAny;

  /// No description provided for @itemsSupplierCount.
  ///
  /// In en, this message translates to:
  /// **'{count} suppliers'**
  String itemsSupplierCount(int count);

  /// No description provided for @itemsNoSuppliers.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get itemsNoSuppliers;

  /// No description provided for @itemsDateAny.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get itemsDateAny;

  /// No description provided for @itemsSortLastAdded.
  ///
  /// In en, this message translates to:
  /// **'Last added'**
  String get itemsSortLastAdded;

  /// No description provided for @itemsSortFirstAdded.
  ///
  /// In en, this message translates to:
  /// **'First added'**
  String get itemsSortFirstAdded;

  /// No description provided for @itemsSortAZ.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get itemsSortAZ;

  /// No description provided for @itemsSortZA.
  ///
  /// In en, this message translates to:
  /// **'Z to A'**
  String get itemsSortZA;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

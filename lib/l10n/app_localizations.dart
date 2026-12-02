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

  /// No description provided for @frequentlySold.
  ///
  /// In en, this message translates to:
  /// **'Frequently sold first'**
  String get frequentlySold;

  /// No description provided for @manualBill.
  ///
  /// In en, this message translates to:
  /// **'Manual Bill'**
  String get manualBill;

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
  /// **'Add items before manual billing'**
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
  /// **'Shop Name'**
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
  /// **'Shop logo'**
  String get bsShopLogo;

  /// No description provided for @bsShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get bsShopName;

  /// No description provided for @bsShopAddress.
  ///
  /// In en, this message translates to:
  /// **'Shop address'**
  String get bsShopAddress;

  /// No description provided for @bsShopPhone.
  ///
  /// In en, this message translates to:
  /// **'Shop phone'**
  String get bsShopPhone;

  /// No description provided for @bsShopEmail.
  ///
  /// In en, this message translates to:
  /// **'Shop email'**
  String get bsShopEmail;

  /// No description provided for @bsShopGstin.
  ///
  /// In en, this message translates to:
  /// **'Shop GSTIN'**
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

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
    Locale.fromSubtags(languageCode: 'hi', scriptCode: 'Latn'),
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

  /// No description provided for @billsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoices & Bills'**
  String get billsTitle;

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

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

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

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @addItems.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get addItems;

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

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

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

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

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

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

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

  /// No description provided for @startFresh.
  ///
  /// In en, this message translates to:
  /// **'Start Fresh'**
  String get startFresh;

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
  /// **'Invoice design & number'**
  String get bsTitle;

  /// No description provided for @bsSave.
  ///
  /// In en, this message translates to:
  /// **'Save invoice settings'**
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
  /// **'Your invoice settings changes are not saved yet.'**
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
  /// **'For this bill only. Your saved invoice settings don\'t change.'**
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
  /// **'Saved in Invoice design & number, so every device prints the same style.'**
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

  /// No description provided for @storeNoShopName.
  ///
  /// In en, this message translates to:
  /// **'No store name'**
  String get storeNoShopName;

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

  /// No description provided for @storeTaxPricing.
  ///
  /// In en, this message translates to:
  /// **'Tax & pricing'**
  String get storeTaxPricing;

  /// No description provided for @storeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get storeCategories;

  /// No description provided for @storePurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get storePurchases;

  /// No description provided for @storeLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low-stock alert'**
  String get storeLowStock;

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

  /// No description provided for @storeAudit.
  ///
  /// In en, this message translates to:
  /// **'Activity & audit'**
  String get storeAudit;

  /// No description provided for @storeBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get storeBackup;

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

  /// No description provided for @storeTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get storeTheme;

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

  /// No description provided for @storeLock.
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get storeLock;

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
  /// **'Log In'**
  String get storeSignIn;

  /// No description provided for @storeSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Log in to back up and sync your data'**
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

  /// No description provided for @storeMembers.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get storeMembers;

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
  /// **'The report has the app version, Android version, record counts, sync status, conflicts and recent error logs. Storely does not intentionally include customer lists or bills, but please review it before sharing because error text may occasionally contain details from a failed record.'**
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

  /// No description provided for @storeAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get storeAbout;

  /// No description provided for @storeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get storeSearch;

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
  /// **'More is where you set the business rules used by products, bills, and sync.'**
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
  /// **'Invoice design & number controls invoice numbering, logo, signature, footer, and visible bill fields.'**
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
  /// **'Invoice design & number in More controls invoice title, numbering, logo, signature, and visible fields.'**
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
  /// **'WhatsApp sends the bill as a PDF. Choose the chat in WhatsApp.'**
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

  /// No description provided for @homeWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get homeWeek;

  /// No description provided for @homeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get homeMonth;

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
  /// **'Invoices'**
  String get homeQaRecordPayment;

  /// No description provided for @homeQaAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get homeQaAddItem;

  /// No description provided for @homeQaAddItemHint.
  ///
  /// In en, this message translates to:
  /// **'Name, price and stock'**
  String get homeQaAddItemHint;

  /// No description provided for @homeQaDayBook.
  ///
  /// In en, this message translates to:
  /// **'Day book'**
  String get homeQaDayBook;

  /// No description provided for @homeQaBarcodeLabels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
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

  /// No description provided for @homeAssistTitle.
  ///
  /// In en, this message translates to:
  /// **'Speak, I’ll bill'**
  String get homeAssistTitle;

  /// No description provided for @homeAssistExample1.
  ///
  /// In en, this message translates to:
  /// **'“Ramesh ke liye 2 aloo”'**
  String get homeAssistExample1;

  /// No description provided for @homeAssistExample2.
  ///
  /// In en, this message translates to:
  /// **'“Add 1 kg rice”'**
  String get homeAssistExample2;

  /// No description provided for @homeAssistExample3.
  ///
  /// In en, this message translates to:
  /// **'“दो पैकेट दूध”'**
  String get homeAssistExample3;

  /// No description provided for @homeAssistLabel.
  ///
  /// In en, this message translates to:
  /// **'Start a bill by voice'**
  String get homeAssistLabel;

  /// No description provided for @homeStorelyAi.
  ///
  /// In en, this message translates to:
  /// **'Storely AI'**
  String get homeStorelyAi;

  /// No description provided for @homePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get homePreview;

  /// No description provided for @homeAssistPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Storely AI: Speak or type a bill. Preview'**
  String get homeAssistPreviewLabel;

  /// No description provided for @homeHideBanner.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get homeHideBanner;

  /// No description provided for @bannerHidden.
  ///
  /// In en, this message translates to:
  /// **'Banner hidden.'**
  String get bannerHidden;

  /// No description provided for @bannerPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a supplier bill from a photo'**
  String get bannerPhotoTitle;

  /// No description provided for @bannerPhotoAction.
  ///
  /// In en, this message translates to:
  /// **'Scan a bill'**
  String get bannerPhotoAction;

  /// No description provided for @bannerAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask about your shop'**
  String get bannerAskTitle;

  /// No description provided for @bannerAskAction.
  ///
  /// In en, this message translates to:
  /// **'“Who owes me money?”'**
  String get bannerAskAction;

  /// No description provided for @bannerPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep every bill safe'**
  String get bannerPremiumTitle;

  /// No description provided for @bannerStaffLabel.
  ///
  /// In en, this message translates to:
  /// **'Your staff'**
  String get bannerStaffLabel;

  /// No description provided for @bannerStaffTitle.
  ///
  /// In en, this message translates to:
  /// **'Let your staff make bills too'**
  String get bannerStaffTitle;

  /// No description provided for @bannerStaffAction.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get bannerStaffAction;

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
  /// **'Log in to back up'**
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

  /// No description provided for @billEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get billEnterAmount;

  /// No description provided for @billAmountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the total amount, or add an item'**
  String get billAmountNeeded;

  /// No description provided for @billAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This amount is too large'**
  String get billAmountTooLarge;

  /// No description provided for @billAddItemOptional.
  ///
  /// In en, this message translates to:
  /// **'Add item (optional)'**
  String get billAddItemOptional;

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

  /// No description provided for @billSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search. Please try again.'**
  String get billSearchFailed;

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

  /// No description provided for @billCheckoutInvalidItem.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price, quantity and discount.'**
  String get billCheckoutInvalidItem;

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

  /// No description provided for @billReviewPayment.
  ///
  /// In en, this message translates to:
  /// **'Review & Payment'**
  String get billReviewPayment;

  /// No description provided for @billPaymentSection.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get billPaymentSection;

  /// No description provided for @billPartCredit.
  ///
  /// In en, this message translates to:
  /// **'Part credit'**
  String get billPartCredit;

  /// No description provided for @billOnCredit.
  ///
  /// In en, this message translates to:
  /// **'On credit'**
  String get billOnCredit;

  /// No description provided for @billCreditNotice.
  ///
  /// In en, this message translates to:
  /// **'Full {amount} will be added to {customer}’s due.'**
  String billCreditNotice(String amount, String customer);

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

  /// No description provided for @storePremium.
  ///
  /// In en, this message translates to:
  /// **'Storely Premium'**
  String get storePremium;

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
  /// **'अपनी भाषा चुनें. You can change it later in More → App settings.'**
  String get onboardLanguageHint;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to start billing. Bills stay on your phone and work offline.'**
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
  /// **'Login is not set up in this build of the app.'**
  String get loginNotAvailable;

  /// No description provided for @loginGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google login did not work on this phone. Check Google Play services and try again.'**
  String get loginGoogleUnavailable;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not log in. Check your internet and try again.'**
  String get loginFailed;

  /// No description provided for @joinBusinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a business as staff'**
  String get joinBusinessTitle;

  /// No description provided for @joinBusinessStep1.
  ///
  /// In en, this message translates to:
  /// **'Ask the owner to invite your Gmail address from More → Staff.'**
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
  /// **'There is no invitation for {email}. Ask the owner to invite this Gmail address from More → Staff, then try again.'**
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
  /// **'Your account has more than one business. Choose the one to open on this phone. You can switch later in More → Store Profile.'**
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
  /// **'Add staff who log in on their own phones'**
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
  /// **'Free includes one signed-in phone and 100 items and 500 bills in the cloud per business. Premium removes cloud limits and adds more phones, staff, web editing and up to 5 businesses.'**
  String get premiumReqAbout;

  /// No description provided for @premiumReqOffline.
  ///
  /// In en, this message translates to:
  /// **'Requests need an internet connection and a configured Storely service. You can keep using the app offline.'**
  String get premiumReqOffline;

  /// No description provided for @premiumReqSignIn.
  ///
  /// In en, this message translates to:
  /// **'Log in to request Premium.'**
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
  /// **'A Storely account already uses {email}. To add Google login to it, enter the 6-digit code we emailed to that address.'**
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

  /// No description provided for @apiErrorMfaLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong verification codes. Wait a while and try again.'**
  String get apiErrorMfaLocked;

  /// No description provided for @apiErrorJsonTooDeep.
  ///
  /// In en, this message translates to:
  /// **'This data is nested too deeply to accept. Simplify it and try again.'**
  String get apiErrorJsonTooDeep;

  /// No description provided for @apiErrorBillingCodesExhausted.
  ///
  /// In en, this message translates to:
  /// **'Billing number series is exhausted. Update your invoice numbering settings.'**
  String get apiErrorBillingCodesExhausted;

  /// No description provided for @apiErrorValidation.
  ///
  /// In en, this message translates to:
  /// **'Some details are invalid. Check your entries and try again.'**
  String get apiErrorValidation;

  /// No description provided for @itemsSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Search 1 item} other{Search {count} items}}'**
  String itemsSearchCount(int count);

  /// No description provided for @itemsChipLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get itemsChipLow;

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

  /// No description provided for @itemsImport.
  ///
  /// In en, this message translates to:
  /// **'Import from Excel or CSV'**
  String get itemsImport;

  /// No description provided for @itemsImportHint.
  ///
  /// In en, this message translates to:
  /// **'Adds items and the stock you already have'**
  String get itemsImportHint;

  /// No description provided for @itemsAddWithAi.
  ///
  /// In en, this message translates to:
  /// **'Add using AI'**
  String get itemsAddWithAi;

  /// No description provided for @itemsAddWithAiHint.
  ///
  /// In en, this message translates to:
  /// **'From a photo or file of your items'**
  String get itemsAddWithAiHint;

  /// No description provided for @stockerTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get stockerTakePhoto;

  /// No description provided for @stockerChoosePhotos.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get stockerChoosePhotos;

  /// No description provided for @stockerFile.
  ///
  /// In en, this message translates to:
  /// **'Excel or CSV file'**
  String get stockerFile;

  /// No description provided for @stockerBillPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'A supplier bill, one photo for each page'**
  String get stockerBillPhotoHint;

  /// No description provided for @stockerBillFileHint.
  ///
  /// In en, this message translates to:
  /// **'A supplier’s bill saved as a file'**
  String get stockerBillFileHint;

  /// No description provided for @stockerListPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'An item list or price list, printed or handwritten'**
  String get stockerListPhotoHint;

  /// No description provided for @stockerListFileHint.
  ///
  /// In en, this message translates to:
  /// **'Any item list, such as one from Tally'**
  String get stockerListFileHint;

  /// No description provided for @stockerReadsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 read left today} other{{count} reads left today}}'**
  String stockerReadsLeft(int count);

  /// No description provided for @stockerChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking today’s reads…'**
  String get stockerChecking;

  /// No description provided for @stockerNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photo can be read now. A file can still be added.'**
  String get stockerNoPhotos;

  /// No description provided for @isgAddItems.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get isgAddItems;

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

  /// No description provided for @partiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get partiesTitle;

  /// No description provided for @partiesCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get partiesCustomers;

  /// No description provided for @partiesSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get partiesSuppliers;

  /// No description provided for @partiesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name or phone'**
  String get partiesSearchHint;

  /// No description provided for @partiesYouWillCollect.
  ///
  /// In en, this message translates to:
  /// **'You will collect'**
  String get partiesYouWillCollect;

  /// No description provided for @partiesYouWillPay.
  ///
  /// In en, this message translates to:
  /// **'You will pay'**
  String get partiesYouWillPay;

  /// No description provided for @partiesFromCustomers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody owes you} =1{from 1 customer} other{from {count} customers}}'**
  String partiesFromCustomers(int count);

  /// No description provided for @partiesToSuppliers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{You owe nobody} =1{to 1 supplier} other{to {count} suppliers}}'**
  String partiesToSuppliers(int count);

  /// No description provided for @partiesChipAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get partiesChipAll;

  /// No description provided for @partiesToCollect.
  ///
  /// In en, this message translates to:
  /// **'To collect'**
  String get partiesToCollect;

  /// No description provided for @partiesToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get partiesToPay;

  /// No description provided for @partiesSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get partiesSettled;

  /// No description provided for @partiesCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get partiesCategory;

  /// No description provided for @partiesAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get partiesAllCategories;

  /// No description provided for @partiesAddCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get partiesAddCustomer;

  /// No description provided for @partiesAddSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get partiesAddSupplier;

  /// No description provided for @partiesSettings.
  ///
  /// In en, this message translates to:
  /// **'Party settings'**
  String get partiesSettings;

  /// No description provided for @partiesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No parties yet'**
  String get partiesEmptyTitle;

  /// No description provided for @partiesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the customers you sell to and the suppliers you buy from.'**
  String get partiesEmptyMessage;

  /// No description provided for @partiesNoneHere.
  ///
  /// In en, this message translates to:
  /// **'No one here'**
  String get partiesNoneHere;

  /// No description provided for @partiesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No party matches “{query}”.'**
  String partiesNoMatch(String query);

  /// No description provided for @partiesNoneInFilter.
  ///
  /// In en, this message translates to:
  /// **'Nobody is in this filter right now.'**
  String get partiesNoneInFilter;

  /// No description provided for @moreMyBusiness.
  ///
  /// In en, this message translates to:
  /// **'My business'**
  String get moreMyBusiness;

  /// No description provided for @moreDayBook.
  ///
  /// In en, this message translates to:
  /// **'Day book'**
  String get moreDayBook;

  /// No description provided for @moreSeePremium.
  ///
  /// In en, this message translates to:
  /// **'See Premium'**
  String get moreSeePremium;

  /// No description provided for @moreItemsBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Items backed up'**
  String get moreItemsBackedUp;

  /// No description provided for @moreBillsBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Bills backed up'**
  String get moreBillsBackedUp;

  /// No description provided for @moreOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Owners can bill offline. Records above the cloud limit stay on this phone.'**
  String get moreOfflineNote;

  /// No description provided for @moreFooter.
  ///
  /// In en, this message translates to:
  /// **'Made for Indian shops'**
  String get moreFooter;

  /// No description provided for @moreEditShop.
  ///
  /// In en, this message translates to:
  /// **'Edit shop'**
  String get moreEditShop;

  /// No description provided for @morePremiumActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get morePremiumActive;

  /// No description provided for @isgLists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get isgLists;

  /// No description provided for @isgStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get isgStock;

  /// No description provided for @isgPrices.
  ///
  /// In en, this message translates to:
  /// **'Prices'**
  String get isgPrices;

  /// No description provided for @isgGst.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get isgGst;

  /// No description provided for @isgSerials.
  ///
  /// In en, this message translates to:
  /// **'Serial numbers'**
  String get isgSerials;

  /// No description provided for @isgCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get isgCategories;

  /// No description provided for @isgUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get isgUnits;

  /// No description provided for @isgUnitsSub.
  ///
  /// In en, this message translates to:
  /// **'Pieces, kg, box and more'**
  String get isgUnitsSub;

  /// No description provided for @isgLabels.
  ///
  /// In en, this message translates to:
  /// **'Item labels'**
  String get isgLabels;

  /// No description provided for @isgLabelsSub.
  ///
  /// In en, this message translates to:
  /// **'Print barcode labels'**
  String get isgLabelsSub;

  /// No description provided for @isgGodowns.
  ///
  /// In en, this message translates to:
  /// **'Godowns'**
  String get isgGodowns;

  /// No description provided for @isgGodownsSub.
  ///
  /// In en, this message translates to:
  /// **'Stock in more than one place'**
  String get isgGodownsSub;

  /// No description provided for @isgWholesale.
  ///
  /// In en, this message translates to:
  /// **'Wholesale price'**
  String get isgWholesale;

  /// No description provided for @isgWholesaleSub.
  ///
  /// In en, this message translates to:
  /// **'A separate price for bulk buyers'**
  String get isgWholesaleSub;

  /// No description provided for @isgPartyPrice.
  ///
  /// In en, this message translates to:
  /// **'Party-wise price'**
  String get isgPartyPrice;

  /// No description provided for @isgPartyPriceSub.
  ///
  /// In en, this message translates to:
  /// **'Remember a price for each customer'**
  String get isgPartyPriceSub;

  /// No description provided for @isgPricesAre.
  ///
  /// In en, this message translates to:
  /// **'Item prices are'**
  String get isgPricesAre;

  /// No description provided for @isgIncluding.
  ///
  /// In en, this message translates to:
  /// **'Including GST'**
  String get isgIncluding;

  /// No description provided for @isgPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus GST'**
  String get isgPlus;

  /// No description provided for @isgDefaultRate.
  ///
  /// In en, this message translates to:
  /// **'Default GST rate'**
  String get isgDefaultRate;

  /// No description provided for @isgDefaultRateSub.
  ///
  /// In en, this message translates to:
  /// **'For new items'**
  String get isgDefaultRateSub;

  /// No description provided for @isgNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'Your shop is not GST registered'**
  String get isgNotRegistered;

  /// No description provided for @isgByCategory.
  ///
  /// In en, this message translates to:
  /// **'GST by category'**
  String get isgByCategory;

  /// No description provided for @isgByCategorySub.
  ///
  /// In en, this message translates to:
  /// **'New items take their category\'s rate. Set rates in Categories.'**
  String get isgByCategorySub;

  /// No description provided for @isgTrackSerial.
  ///
  /// In en, this message translates to:
  /// **'Track serial numbers'**
  String get isgTrackSerial;

  /// No description provided for @isgTrackSerialSub.
  ///
  /// In en, this message translates to:
  /// **'Track each unit by its own number'**
  String get isgTrackSerialSub;

  /// No description provided for @isgSerialName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get isgSerialName;

  /// No description provided for @isgSerialNameSub.
  ///
  /// In en, this message translates to:
  /// **'Ex: IMEI, Serial no., Chassis no.'**
  String get isgSerialNameSub;

  /// No description provided for @isgShowOnBill.
  ///
  /// In en, this message translates to:
  /// **'Show on bill'**
  String get isgShowOnBill;

  /// No description provided for @isgShowOnBillSub.
  ///
  /// In en, this message translates to:
  /// **'Print the {label} on bills'**
  String isgShowOnBillSub(String label);

  /// No description provided for @isgCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load item settings: {error}'**
  String isgCouldNotLoad(String error);

  /// No description provided for @isgCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save: {error}'**
  String isgCouldNotSave(String error);

  /// No description provided for @catCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 category} other{{count} categories}}'**
  String catCount(int count);

  /// No description provided for @catItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String catItems(int count);

  /// No description provided for @catNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get catNoCategory;

  /// No description provided for @catAdd.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get catAdd;

  /// No description provided for @catEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get catEdit;

  /// No description provided for @catName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get catName;

  /// No description provided for @catNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get catNameRequired;

  /// No description provided for @catDuplicate.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" already exists'**
  String catDuplicate(String name);

  /// No description provided for @catGstNew.
  ///
  /// In en, this message translates to:
  /// **'GST for new items'**
  String get catGstNew;

  /// No description provided for @catGstNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get catGstNone;

  /// No description provided for @catGstPill.
  ///
  /// In en, this message translates to:
  /// **'GST {rate}'**
  String catGstPill(String rate);

  /// No description provided for @catInThis.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items in this category} =1{1 item in this category} other{{count} items in this category}}'**
  String catInThis(int count);

  /// No description provided for @catDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get catDelete;

  /// No description provided for @catDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String catDeleteTitle(String name);

  /// No description provided for @catDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The 1 item in it stays. It moves to No category.} other{The {count} items in it stay. They move to No category.}}'**
  String catDeleteBody(int count);

  /// No description provided for @catDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted'**
  String catDeleted(String name);

  /// No description provided for @catEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get catEmptyTitle;

  /// No description provided for @catEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Group items like Grocery or Dairy to find them faster.'**
  String get catEmptyBody;

  /// No description provided for @catUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Also update existing items?'**
  String get catUpdateTitle;

  /// No description provided for @catUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Set {tax} on 1 item in {name}. Bills already issued keep their GST.} other{Set {tax} on {count} items in {name}. Bills already issued keep their GST.}}'**
  String catUpdateBody(int count, String tax, String name);

  /// No description provided for @catNewOnly.
  ///
  /// In en, this message translates to:
  /// **'New items only'**
  String get catNewOnly;

  /// No description provided for @catUpdateN.
  ///
  /// In en, this message translates to:
  /// **'Update {count}'**
  String catUpdateN(int count);

  /// No description provided for @catUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Updated tax on 1 item in {name}} other{Updated tax on {count} items in {name}}}'**
  String catUpdated(int count, String name);

  /// No description provided for @accountCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking this phone\'s data'**
  String get accountCheckTitle;

  /// No description provided for @accountCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet once so Storely can check which account this phone\'s shop belongs to.'**
  String get accountCheckBody;

  /// No description provided for @shopOwnedElsewhereTitle.
  ///
  /// In en, this message translates to:
  /// **'This shop belongs to another account'**
  String get shopOwnedElsewhereTitle;

  /// No description provided for @shopOwnedElsewhereRow.
  ///
  /// In en, this message translates to:
  /// **'Shop belongs to another account'**
  String get shopOwnedElsewhereRow;

  /// No description provided for @legacyShopTitle.
  ///
  /// In en, this message translates to:
  /// **'Use this phone\'s shop?'**
  String get legacyShopTitle;

  /// No description provided for @legacyShopBody.
  ///
  /// In en, this message translates to:
  /// **'This phone has a shop, \"{shop}\", that isn\'t in any account yet. Use it for this account?'**
  String legacyShopBody(String shop);

  /// No description provided for @legacyShopCounts.
  ///
  /// In en, this message translates to:
  /// **'{items} items · {bills} bills'**
  String legacyShopCounts(int items, int bills);

  /// No description provided for @legacyUseForMe.
  ///
  /// In en, this message translates to:
  /// **'Use for my account'**
  String get legacyUseForMe;

  /// No description provided for @legacyStartFresh.
  ///
  /// In en, this message translates to:
  /// **'Start fresh'**
  String get legacyStartFresh;

  /// No description provided for @accSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accSection;

  /// No description provided for @accSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced {time}'**
  String accSynced(String time);

  /// No description provided for @accOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline · billing still works'**
  String get accOffline;

  /// No description provided for @accSignOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get accSignOut;

  /// No description provided for @accSignOutSub.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this phone'**
  String get accSignOutSub;

  /// No description provided for @accRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this account\'s data from this phone'**
  String get accRemove;

  /// No description provided for @accRemoveSub.
  ///
  /// In en, this message translates to:
  /// **'Use before giving this phone to someone else. Your cloud copy stays.'**
  String get accRemoveSub;

  /// No description provided for @accPendingLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change in {shop} hasn\'t reached the cloud yet.} other{{count} changes in {shop} haven\'t reached the cloud yet.}}'**
  String accPendingLine(int count, String shop);

  /// No description provided for @accHeldLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item or bill is over the free plan\'s limit, so it\'s on this phone only.} other{{count} items and bills are over the free plan\'s limit, so they\'re on this phone only.}}'**
  String accHeldLine(int count);

  /// No description provided for @accOfflineLine.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline, so nothing was synced just now.'**
  String get accOfflineLine;

  /// No description provided for @accS2Title.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get accS2Title;

  /// No description provided for @accS2Safe.
  ///
  /// In en, this message translates to:
  /// **'They stay on this phone and sync next time you log in with this account.'**
  String get accS2Safe;

  /// No description provided for @accS3Title.
  ///
  /// In en, this message translates to:
  /// **'Sync first'**
  String get accS3Title;

  /// No description provided for @accS3Pending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change hasn\'t reached the cloud.} other{{count} changes haven\'t reached the cloud.}}'**
  String accS3Pending(int count);

  /// No description provided for @accS3Offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get accS3Offline;

  /// No description provided for @accS3Failed.
  ///
  /// In en, this message translates to:
  /// **'The last sync didn\'t finish.'**
  String get accS3Failed;

  /// No description provided for @accS3Tail.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet and sync before removing this account\'s data.'**
  String get accS3Tail;

  /// No description provided for @accSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get accSyncNow;

  /// No description provided for @accAllSynced.
  ///
  /// In en, this message translates to:
  /// **'All changes synced'**
  String get accAllSynced;

  /// No description provided for @accS4Title.
  ///
  /// In en, this message translates to:
  /// **'Some records are only on this phone'**
  String get accS4Title;

  /// No description provided for @accS4Body.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item or bill is past the free plan\'s limit and isn\'t in the cloud. Removing this account\'s data deletes it for good.} other{{count} items and bills are past the free plan\'s limit and aren\'t in the cloud. Removing this account\'s data deletes them for good.}}'**
  String accS4Body(int count);

  /// No description provided for @accBackupFile.
  ///
  /// In en, this message translates to:
  /// **'Back up to a file'**
  String get accBackupFile;

  /// No description provided for @accGetPremium.
  ///
  /// In en, this message translates to:
  /// **'Get Premium'**
  String get accGetPremium;

  /// No description provided for @accBackupSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your backup'**
  String get accBackupSavedTitle;

  /// No description provided for @accBackupSavedBody.
  ///
  /// In en, this message translates to:
  /// **'Check that the file was saved before removing data. Only this account can restore it.'**
  String get accBackupSavedBody;

  /// No description provided for @accRemoveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Remove anyway'**
  String get accRemoveAnyway;

  /// No description provided for @accS5Title.
  ///
  /// In en, this message translates to:
  /// **'Remove this account\'s data?'**
  String get accS5Title;

  /// No description provided for @accS5Body.
  ///
  /// In en, this message translates to:
  /// **'All shops for {email} will be removed from this phone. Your cloud copy stays, and logging in again downloads it.'**
  String accS5Body(String email);

  /// No description provided for @accRemoveBtn.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get accRemoveBtn;

  /// No description provided for @accRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'Removed from this phone. Cloud copy kept.'**
  String get accRemovedToast;

  /// No description provided for @accSigningOut.
  ///
  /// In en, this message translates to:
  /// **'Logging out'**
  String get accSigningOut;

  /// No description provided for @accSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Logged in as {email}'**
  String accSignedInAs(String email);

  /// No description provided for @accR1Body.
  ///
  /// In en, this message translates to:
  /// **'\"{shop}\" on this phone is linked to a different Storely account, so it can\'t sync as {email}.'**
  String accR1Body(String shop, String email);

  /// No description provided for @accR1Safe.
  ///
  /// In en, this message translates to:
  /// **'Its data is safe on this phone. Nothing has been deleted.'**
  String get accR1Safe;

  /// No description provided for @accR1Paused.
  ///
  /// In en, this message translates to:
  /// **'Sync for this shop is paused until you choose below.'**
  String get accR1Paused;

  /// No description provided for @accR1New.
  ///
  /// In en, this message translates to:
  /// **'Start a new shop'**
  String get accR1New;

  /// No description provided for @accR1Owner.
  ///
  /// In en, this message translates to:
  /// **'Log out so the owner can log in'**
  String get accR1Owner;

  /// No description provided for @accR1Foot.
  ///
  /// In en, this message translates to:
  /// **'Start a new shop gives {email} its own empty shop. \"{shop}\" stays on this phone, hidden, and opens again when its owner signs in.'**
  String accR1Foot(String email, String shop);

  /// No description provided for @accR1NewDone.
  ///
  /// In en, this message translates to:
  /// **'New shop ready for {email}'**
  String accR1NewDone(String email);

  /// No description provided for @accLoginTagline.
  ///
  /// In en, this message translates to:
  /// **'Bills, stock and dues for your shop'**
  String get accLoginTagline;

  /// No description provided for @accL1.
  ///
  /// In en, this message translates to:
  /// **'Data for {email} is saved on this phone. Log in with that account to open it.'**
  String accL1(String email);

  /// No description provided for @sessionReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue on this phone?'**
  String get sessionReplaceTitle;

  /// No description provided for @sessionReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Continue here'**
  String get sessionReplaceAction;

  /// No description provided for @sessionReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'Free accounts can sign in on one phone at a time. Continuing signs out your previous session. Records saved only on that phone will stay there.'**
  String get sessionReplaceBody;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again to open your local records.'**
  String get sessionEnded;

  /// No description provided for @shopAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to this business, or its Premium plan has ended.'**
  String get shopAccessDenied;

  /// No description provided for @returnToOwnedShop.
  ///
  /// In en, this message translates to:
  /// **'Open my business'**
  String get returnToOwnedShop;

  /// No description provided for @sessionVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Business access'**
  String get sessionVerifyTitle;

  /// No description provided for @sessionVerifyBody.
  ///
  /// In en, this message translates to:
  /// **'Connect to check your access to this business. Staff and admins need an internet connection.'**
  String get sessionVerifyBody;

  /// No description provided for @loginLegalStart.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get loginLegalStart;

  /// No description provided for @loginLegalMiddle.
  ///
  /// In en, this message translates to:
  /// **' and acknowledge our '**
  String get loginLegalMiddle;

  /// No description provided for @loginLegalEnd.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get loginLegalEnd;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsTitle;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyTitle;

  /// No description provided for @termsIntro.
  ///
  /// In en, this message translates to:
  /// **'By continuing with Google, you agree to these terms for using Storely to manage your business.'**
  String get termsIntro;

  /// No description provided for @termsAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get termsAccessTitle;

  /// No description provided for @termsAccess.
  ///
  /// In en, this message translates to:
  /// **'Use your own Google account and only access businesses you are authorized to manage. Keep your phone secure and log out before handing it to someone else.'**
  String get termsAccess;

  /// No description provided for @termsPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Free and Premium'**
  String get termsPlanTitle;

  /// No description provided for @termsPlan.
  ///
  /// In en, this message translates to:
  /// **'Free allows one active mobile login per account. Each Free shop can sync 100 items and 500 bills, including deleted records. Web access is read-only. Premium adds multiple mobile logins, staff access, web editing and higher cloud limits. When Premium ends, Free limits apply again.'**
  String get termsPlan;

  /// No description provided for @termsOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline use and backups'**
  String get termsOfflineTitle;

  /// No description provided for @termsOffline.
  ///
  /// In en, this message translates to:
  /// **'Owners can bill offline after setup. Staff and admins need internet access. Changing phones does not transfer unsynced records. Back up your own records before clearing data, uninstalling or changing phones. Keep backups private.'**
  String get termsOffline;

  /// No description provided for @termsRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Business records'**
  String get termsRecordsTitle;

  /// No description provided for @termsRecords.
  ///
  /// In en, this message translates to:
  /// **'Only enter information you have permission to use and share. Check invoices, stock, tax settings and reports before relying on them or sharing them with customers.'**
  String get termsRecords;

  /// No description provided for @termsAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Storely AI'**
  String get termsAiTitle;

  /// No description provided for @termsAi.
  ///
  /// In en, this message translates to:
  /// **'Storely AI is optional and has daily limits. It can make mistakes and is not tax, legal or financial advice. Check every item, quantity, price, total and answer before you save, bill or act on it. Only send voice, photos and files you have permission to share.'**
  String get termsAi;

  /// No description provided for @termsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get termsPrivacyTitle;

  /// No description provided for @termsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The Privacy Policy explains how Storely uses your data. Sharing account switching analytics is optional. You can use Storely without agreeing to analytics.'**
  String get termsPrivacy;

  /// No description provided for @termsHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact Storely'**
  String get termsHelpTitle;

  /// No description provided for @termsHelp.
  ///
  /// In en, this message translates to:
  /// **'For questions about these terms or your account, email business@rosmox.com.'**
  String get termsHelp;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share account switching data?'**
  String get analyticsTitle;

  /// No description provided for @analyticsBody.
  ///
  /// In en, this message translates to:
  /// **'If you agree, Storely sends a random installation ID and app version to our server each time you log in. We use this to count logins and see which consenting accounts share this installation.\n\nLinks expire after 180 days without a report. You can decline and still use Storely. To change your choice, open Privacy policy under More.'**
  String get analyticsBody;

  /// No description provided for @analyticsAllow.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get analyticsAllow;

  /// No description provided for @analyticsDecline.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get analyticsDecline;

  /// No description provided for @analyticsSetting.
  ///
  /// In en, this message translates to:
  /// **'Account switching analytics'**
  String get analyticsSetting;

  /// No description provided for @analyticsSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Share data at future logins for this account on this installation.'**
  String get analyticsSettingHint;

  /// No description provided for @analyticsError.
  ///
  /// In en, this message translates to:
  /// **'Could not update your data sharing choice. Try again.'**
  String get analyticsError;

  /// No description provided for @privacyCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy privacy policy'**
  String get privacyCopy;

  /// No description provided for @privacyCopied.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy copied'**
  String get privacyCopied;

  /// No description provided for @accS6Made.
  ///
  /// In en, this message translates to:
  /// **'made on this phone'**
  String get accS6Made;

  /// No description provided for @accS6Foot.
  ///
  /// In en, this message translates to:
  /// **'Start fresh keeps \"{shop}\" on this phone, hidden, so nothing is deleted.'**
  String accS6Foot(String shop);

  /// No description provided for @accS7Title.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet once'**
  String get accS7Title;

  /// No description provided for @accS7Body.
  ///
  /// In en, this message translates to:
  /// **'Storely needs to check which account this phone\'s shop belongs to. After that, billing works offline again.'**
  String get accS7Body;

  /// No description provided for @cloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync'**
  String get cloudTitle;

  /// No description provided for @cloudUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading your existing data…'**
  String get cloudUploading;

  /// No description provided for @cloudStartingFresh.
  ///
  /// In en, this message translates to:
  /// **'Starting fresh — only new data will sync.'**
  String get cloudStartingFresh;

  /// No description provided for @cloudChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your existing data…'**
  String get cloudChecking;

  /// No description provided for @cloudSignedOutStage.
  ///
  /// In en, this message translates to:
  /// **'You are logged out. Log in with Google to sync this shop.'**
  String get cloudSignedOutStage;

  /// No description provided for @cloudSettingUp.
  ///
  /// In en, this message translates to:
  /// **'Setting up free cloud sync for this shop. It finishes on the next sync with an internet connection.'**
  String get cloudSettingUp;

  /// No description provided for @cloudUploadExisting.
  ///
  /// In en, this message translates to:
  /// **'Upload My Existing Data'**
  String get cloudUploadExisting;

  /// No description provided for @cloudStartFreshNew.
  ///
  /// In en, this message translates to:
  /// **'Start Fresh (new data only)'**
  String get cloudStartFreshNew;

  /// No description provided for @cloudUploadLocal.
  ///
  /// In en, this message translates to:
  /// **'Upload Local Data to Cloud'**
  String get cloudUploadLocal;

  /// No description provided for @cloudFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get cloudFull;

  /// No description provided for @cloudItemsInCloud.
  ///
  /// In en, this message translates to:
  /// **'Items in cloud'**
  String get cloudItemsInCloud;

  /// No description provided for @cloudBillsInCloud.
  ///
  /// In en, this message translates to:
  /// **'Bills in cloud'**
  String get cloudBillsInCloud;

  /// No description provided for @cloudOnePhone.
  ///
  /// In en, this message translates to:
  /// **'One signed-in phone at a time. Deleted items and bills count too.'**
  String get cloudOnePhone;

  /// No description provided for @cloudNotBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Not backed up: {what}, kept on this phone only. Billing keeps working; upgrade to back them up.'**
  String cloudNotBackedUp(String what);

  /// No description provided for @cloudItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String cloudItemsCount(int count);

  /// No description provided for @cloudBillsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill} other{{count} bills}}'**
  String cloudBillsCount(int count);

  /// No description provided for @cloudAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String cloudAnd(String first, String second);

  /// No description provided for @cloudUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Premium'**
  String get cloudUpgrade;

  /// No description provided for @cloudFirstSyncPrompt.
  ///
  /// In en, this message translates to:
  /// **'This device already has data. Upload it to the cloud now, or start fresh and sync only data you add from now on.'**
  String get cloudFirstSyncPrompt;

  /// No description provided for @cloudSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Logged in'**
  String get cloudSignedIn;

  /// No description provided for @promoChipItems.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} items in the cloud'**
  String promoChipItems(int used, int limit);

  /// No description provided for @promoChipBills.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} bills in the cloud'**
  String promoChipBills(int used, int limit);

  /// No description provided for @promoChipStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff & roles'**
  String get promoChipStaff;

  /// No description provided for @promoChipPhone.
  ///
  /// In en, this message translates to:
  /// **'Free plan works on one phone'**
  String get promoChipPhone;

  /// No description provided for @promoChipHeld.
  ///
  /// In en, this message translates to:
  /// **'Some records are only on this phone'**
  String get promoChipHeld;

  /// No description provided for @promoGeneral1.
  ///
  /// In en, this message translates to:
  /// **'Grow your shop'**
  String get promoGeneral1;

  /// No description provided for @promoGeneral2.
  ///
  /// In en, this message translates to:
  /// **'with Storely AI + Premium'**
  String get promoGeneral2;

  /// No description provided for @promoAi1.
  ///
  /// In en, this message translates to:
  /// **'Speak bills, snap items'**
  String get promoAi1;

  /// No description provided for @promoAi2.
  ///
  /// In en, this message translates to:
  /// **'with more Storely AI'**
  String get promoAi2;

  /// No description provided for @promoItems1.
  ///
  /// In en, this message translates to:
  /// **'Your shop is growing!'**
  String get promoItems1;

  /// No description provided for @promoItems2.
  ///
  /// In en, this message translates to:
  /// **'Back up every item'**
  String get promoItems2;

  /// No description provided for @promoBills1.
  ///
  /// In en, this message translates to:
  /// **'{count} bills done!'**
  String promoBills1(int count);

  /// No description provided for @promoBills2.
  ///
  /// In en, this message translates to:
  /// **'Keep every bill safe'**
  String get promoBills2;

  /// No description provided for @promoStaff1.
  ///
  /// In en, this message translates to:
  /// **'Let your staff'**
  String get promoStaff1;

  /// No description provided for @promoStaff2.
  ///
  /// In en, this message translates to:
  /// **'make bills too'**
  String get promoStaff2;

  /// No description provided for @promoPhone1.
  ///
  /// In en, this message translates to:
  /// **'One shop,'**
  String get promoPhone1;

  /// No description provided for @promoPhone2.
  ///
  /// In en, this message translates to:
  /// **'many phones'**
  String get promoPhone2;

  /// No description provided for @promoHeld1.
  ///
  /// In en, this message translates to:
  /// **'Don’t lose a bill'**
  String get promoHeld1;

  /// No description provided for @promoHeld2.
  ///
  /// In en, this message translates to:
  /// **'Back up everything'**
  String get promoHeld2;

  /// No description provided for @promoBenCloud.
  ///
  /// In en, this message translates to:
  /// **'Unlimited cloud'**
  String get promoBenCloud;

  /// No description provided for @promoBenStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff logins'**
  String get promoBenStaff;

  /// No description provided for @promoBenPhones.
  ///
  /// In en, this message translates to:
  /// **'Use on more phones'**
  String get promoBenPhones;

  /// No description provided for @promoAiVoice.
  ///
  /// In en, this message translates to:
  /// **'Bill by voice'**
  String get promoAiVoice;

  /// No description provided for @promoAiPhoto.
  ///
  /// In en, this message translates to:
  /// **'Items from photo'**
  String get promoAiPhoto;

  /// No description provided for @promoAiAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask your shop'**
  String get promoAiAsk;

  /// No description provided for @promoWeb.
  ///
  /// In en, this message translates to:
  /// **'Web access'**
  String get promoWeb;

  /// No description provided for @promoBusinesses.
  ///
  /// In en, this message translates to:
  /// **'More businesses'**
  String get promoBusinesses;

  /// No description provided for @promoPerMonth.
  ///
  /// In en, this message translates to:
  /// **'per month'**
  String get promoPerMonth;

  /// No description provided for @promoPerYear.
  ///
  /// In en, this message translates to:
  /// **'per year'**
  String get promoPerYear;

  /// No description provided for @promoMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get promoMonthly;

  /// No description provided for @promoYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get promoYearly;

  /// No description provided for @promoSave.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String promoSave(int percent);

  /// No description provided for @promoPeriod.
  ///
  /// In en, this message translates to:
  /// **'Billing period'**
  String get promoPeriod;

  /// No description provided for @promoGet.
  ///
  /// In en, this message translates to:
  /// **'Get Premium'**
  String get promoGet;

  /// No description provided for @bsShowStorelyMark.
  ///
  /// In en, this message translates to:
  /// **'Show “by Storely”'**
  String get bsShowStorelyMark;

  /// No description provided for @bsShowStorelyMarkHint.
  ///
  /// In en, this message translates to:
  /// **'A small Storely logo at the bottom of invoices. Premium shops can turn it off.'**
  String get bsShowStorelyMarkHint;

  /// No description provided for @billBalanceDue.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get billBalanceDue;

  /// No description provided for @billYourDefault.
  ///
  /// In en, this message translates to:
  /// **'Your default'**
  String get billYourDefault;

  /// No description provided for @billPreviousDesign.
  ///
  /// In en, this message translates to:
  /// **'Previous design'**
  String get billPreviousDesign;

  /// No description provided for @billNextDesign.
  ///
  /// In en, this message translates to:
  /// **'Next design'**
  String get billNextDesign;

  /// No description provided for @billIsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Bill cancelled'**
  String get billIsCancelled;

  /// No description provided for @billEditChoose.
  ///
  /// In en, this message translates to:
  /// **'What do you want to change?'**
  String get billEditChoose;

  /// No description provided for @billEditCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer details and notes'**
  String get billEditCustomer;

  /// No description provided for @billEditCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'The bill number stays the same.'**
  String get billEditCustomerHint;

  /// No description provided for @billEditItems.
  ///
  /// In en, this message translates to:
  /// **'Items and prices'**
  String get billEditItems;

  /// No description provided for @billEditItemsHint.
  ///
  /// In en, this message translates to:
  /// **'This bill is cancelled and its items open in a new bill with a new number.'**
  String get billEditItemsHint;

  /// No description provided for @billEditItemsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel and edit'**
  String get billEditItemsConfirm;

  /// No description provided for @billPrintReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get billPrintReceipt;

  /// No description provided for @billPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable. The bill is saved, and you can still print or share it.'**
  String get billPreviewFailed;

  /// No description provided for @assistManual.
  ///
  /// In en, this message translates to:
  /// **'Storely AI is unavailable. Continue manually.'**
  String get assistManual;

  /// No description provided for @assistSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get assistSkip;

  /// No description provided for @assistSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use Storely AI.'**
  String get assistSignIn;

  /// No description provided for @assistVoiceDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to speak a bill.'**
  String get assistVoiceDenied;

  /// No description provided for @assistWhich.
  ///
  /// In en, this message translates to:
  /// **'Which one?'**
  String get assistWhich;

  /// No description provided for @assistNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Not in your items by this name'**
  String get assistNoMatch;

  /// No description provided for @assistPickSearch.
  ///
  /// In en, this message translates to:
  /// **'Search your items'**
  String get assistPickSearch;

  /// No description provided for @assistPickEmpty.
  ///
  /// In en, this message translates to:
  /// **'No similar item. Try another name, or skip.'**
  String get assistPickEmpty;

  /// No description provided for @assistPickStep.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String assistPickStep(int n, int total);

  /// No description provided for @assistPickStock.
  ///
  /// In en, this message translates to:
  /// **'{quantity} in stock'**
  String assistPickStock(String quantity);

  /// No description provided for @assistPickUnit.
  ///
  /// In en, this message translates to:
  /// **'Sold in {unit}, not {said}'**
  String assistPickUnit(String unit, String said);

  /// No description provided for @assistListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get assistListen;

  /// No description provided for @assistListenStop.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get assistListenStop;

  /// No description provided for @assistSpeakerMissing.
  ///
  /// In en, this message translates to:
  /// **'This phone has no voice for this language. Add one in your phone’s text-to-speech settings.'**
  String get assistSpeakerMissing;

  /// No description provided for @aiNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you use Storely AI'**
  String get aiNoticeTitle;

  /// No description provided for @aiNoticeProviders.
  ///
  /// In en, this message translates to:
  /// **'Storely AI uses models from Google and OpenAI. Either company may process what you send, whichever plan you have.'**
  String get aiNoticeProviders;

  /// No description provided for @aiNoticeAnalyst.
  ///
  /// In en, this message translates to:
  /// **'Storely Analyst sends your question, recent messages of the same chat, and only the shop results needed to answer. These can include customer and supplier names, phone numbers, sales and balances.'**
  String get aiNoticeAnalyst;

  /// No description provided for @aiNoticeBiller.
  ///
  /// In en, this message translates to:
  /// **'Storely Biller sends sound from the microphone while it is on, and the names and quantities of the items you added by voice. It never sends the prices or totals on your bill.'**
  String get aiNoticeBiller;

  /// No description provided for @aiNoticeSpeech.
  ///
  /// In en, this message translates to:
  /// **'The mic in chat uses your phone’s Android speech service, which may process the sound online. You see the text before you send it.'**
  String get aiNoticeSpeech;

  /// No description provided for @aiNoticeControl.
  ///
  /// In en, this message translates to:
  /// **'Storely AI never saves a bill. Leave out passwords and payment details.'**
  String get aiNoticeControl;

  /// No description provided for @aiNoticeStocker.
  ///
  /// In en, this message translates to:
  /// **'To read a photo or a file, Storely Stocker sends the photos you choose, or the first 15 rows of the file. They can show a supplier’s name, GSTIN, items, rates and amounts.'**
  String get aiNoticeStocker;

  /// No description provided for @aiNoticeStockerKept.
  ///
  /// In en, this message translates to:
  /// **'Storely keeps no copy of the photos or rows on its server. The items, customers and prices saved in your shop are not sent.'**
  String get aiNoticeStockerKept;

  /// No description provided for @aiNoticeStockerControl.
  ///
  /// In en, this message translates to:
  /// **'Storely Stocker can read wrongly. Check every item, quantity and price. Nothing changes until you save.'**
  String get aiNoticeStockerControl;

  /// No description provided for @aiNoticeAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get aiNoticeAgree;

  /// No description provided for @aiNoticeLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get aiNoticeLater;

  /// No description provided for @aiMicSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak your question'**
  String get aiMicSpeak;

  /// No description provided for @aiMicFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish speaking'**
  String get aiMicFinish;

  /// No description provided for @aiMicListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get aiMicListening;

  /// No description provided for @aiMicDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to speak a question.'**
  String get aiMicDenied;

  /// No description provided for @aiMicNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'I couldn’t hear you. Tap the mic and speak close to the phone.'**
  String get aiMicNoSpeech;

  /// No description provided for @aiMicOffline.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition needs internet on this phone. You can still type.'**
  String get aiMicOffline;

  /// No description provided for @aiMicLanguage.
  ///
  /// In en, this message translates to:
  /// **'This phone can’t recognise this language. Add it in your phone’s speech settings, or type.'**
  String get aiMicLanguage;

  /// No description provided for @aiMicUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition stopped. Try again, or type your question.'**
  String get aiMicUnavailable;

  /// No description provided for @aiReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this answer'**
  String get aiReportTitle;

  /// No description provided for @aiReportWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong information'**
  String get aiReportWrong;

  /// No description provided for @aiReportOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or harmful'**
  String get aiReportOffensive;

  /// No description provided for @aiReportOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get aiReportOther;

  /// No description provided for @aiReportNote.
  ///
  /// In en, this message translates to:
  /// **'Tell us more (optional)'**
  String get aiReportNote;

  /// No description provided for @aiReportSent.
  ///
  /// In en, this message translates to:
  /// **'This question and answer will be sent to the Storely team.'**
  String get aiReportSent;

  /// No description provided for @aiReportSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get aiReportSend;

  /// No description provided for @aiReportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your report was sent.'**
  String get aiReportThanks;

  /// No description provided for @aiReported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get aiReported;

  /// No description provided for @aiReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send. Check your internet and try again.'**
  String get aiReportFailed;

  /// No description provided for @aiReportLimit.
  ///
  /// In en, this message translates to:
  /// **'You have sent many reports today. Please try again tomorrow.'**
  String get aiReportLimit;

  /// No description provided for @billingSettings.
  ///
  /// In en, this message translates to:
  /// **'Billing settings'**
  String get billingSettings;

  /// No description provided for @billingSettingsVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get billingSettingsVoice;

  /// No description provided for @billingSettingsPrinting.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get billingSettingsPrinting;

  /// No description provided for @billingLanguages.
  ///
  /// In en, this message translates to:
  /// **'Voice billing languages'**
  String get billingLanguages;

  /// No description provided for @billingLanguagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Which languages do you bill in?'**
  String get billingLanguagesTitle;

  /// No description provided for @billingLanguagesHint.
  ///
  /// In en, this message translates to:
  /// **'English is always on. Choose up to 2 more. You can change this in App settings.'**
  String get billingLanguagesHint;

  /// No description provided for @billerStart.
  ///
  /// In en, this message translates to:
  /// **'Start voice billing'**
  String get billerStart;

  /// No description provided for @billerStop.
  ///
  /// In en, this message translates to:
  /// **'Turn off the mic'**
  String get billerStop;

  /// No description provided for @billerOffline.
  ///
  /// In en, this message translates to:
  /// **'Voice disconnected. Your items are safe. Tap the mic to continue.'**
  String get billerOffline;

  /// No description provided for @billerEndedSilence.
  ///
  /// In en, this message translates to:
  /// **'The mic turned off because nobody was speaking.'**
  String get billerEndedSilence;

  /// No description provided for @billerEndedLimit.
  ///
  /// In en, this message translates to:
  /// **'Today’s voice time is used. It renews at midnight IST. Your items are still on the bill.'**
  String get billerEndedLimit;

  /// No description provided for @billerEndedAccess.
  ///
  /// In en, this message translates to:
  /// **'Voice billing is no longer available for your account.'**
  String get billerEndedAccess;

  /// No description provided for @billerEndedReplaced.
  ///
  /// In en, this message translates to:
  /// **'Voice billing started on another device, so the mic turned off here.'**
  String get billerEndedReplaced;

  /// No description provided for @billerCapacity.
  ///
  /// In en, this message translates to:
  /// **'Voice billing has reached today’s limit for all shops. Add items by hand.'**
  String get billerCapacity;

  /// No description provided for @billerBusy.
  ///
  /// In en, this message translates to:
  /// **'Voice billing is busy. Try again in a minute.'**
  String get billerBusy;

  /// No description provided for @billerFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice billing stopped. Check the bill, then tap the mic to continue.'**
  String get billerFailed;

  /// No description provided for @billerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice billing is unavailable. Add items by hand.'**
  String get billerUnavailable;

  /// No description provided for @billerLocked.
  ///
  /// In en, this message translates to:
  /// **'You changed this item by hand. Fix it by touch.'**
  String get billerLocked;

  /// No description provided for @billerTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That is more than you added by voice. Fix it by touch.'**
  String get billerTooMuch;

  /// No description provided for @billerUnknown.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t find the item to change. Fix it by touch.'**
  String get billerUnknown;

  /// No description provided for @billerChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose item'**
  String get billerChoose;

  /// No description provided for @billerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found. Tap to search.'**
  String get billerNotFound;

  /// No description provided for @billerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get billerRemove;

  /// No description provided for @billerCheck.
  ///
  /// In en, this message translates to:
  /// **'Check · heard “{name}”'**
  String billerCheck(String name);

  /// No description provided for @billerCheckIt.
  ///
  /// In en, this message translates to:
  /// **'Check it'**
  String get billerCheckIt;

  /// No description provided for @billerChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get billerChange;

  /// No description provided for @billerRight.
  ///
  /// In en, this message translates to:
  /// **'Yes, right item'**
  String get billerRight;

  /// No description provided for @billerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get billerSearch;

  /// No description provided for @billerNewItem.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get billerNewItem;

  /// No description provided for @billerCheckReminder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item still says Check. Is it right?} other{{count} items still say Check. Are they right?}}'**
  String billerCheckReminder(int count);

  /// No description provided for @billerContinue.
  ///
  /// In en, this message translates to:
  /// **'Yes, continue'**
  String get billerContinue;

  /// No description provided for @billerReview.
  ///
  /// In en, this message translates to:
  /// **'Review items'**
  String get billerReview;

  /// No description provided for @billerCheckBill.
  ///
  /// In en, this message translates to:
  /// **'Check the bill for typed amounts before using voice.'**
  String get billerCheckBill;

  /// No description provided for @billerWarning.
  ///
  /// In en, this message translates to:
  /// **'Voice time ends in {seconds} seconds'**
  String billerWarning(int seconds);

  /// No description provided for @billerRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String billerRemoved(String name);

  /// No description provided for @avatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get avatar;

  /// No description provided for @avatarTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose avatar'**
  String get avatarTitle;

  /// No description provided for @avatarHint.
  ///
  /// In en, this message translates to:
  /// **'It listens and fills your bill'**
  String get avatarHint;

  /// No description provided for @avatarDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get avatarDefault;

  /// No description provided for @avatarBillBot.
  ///
  /// In en, this message translates to:
  /// **'Bill bot'**
  String get avatarBillBot;

  /// No description provided for @avatarFoldedBill.
  ///
  /// In en, this message translates to:
  /// **'Folded bill'**
  String get avatarFoldedBill;

  /// No description provided for @avatarDot.
  ///
  /// In en, this message translates to:
  /// **'Dot'**
  String get avatarDot;

  /// No description provided for @avatarPaperBag.
  ///
  /// In en, this message translates to:
  /// **'Paper bag'**
  String get avatarPaperBag;

  /// No description provided for @billerStateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get billerStateOff;

  /// No description provided for @billerStateListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get billerStateListening;

  /// No description provided for @billerStateWorking.
  ///
  /// In en, this message translates to:
  /// **'AI is working'**
  String get billerStateWorking;

  /// No description provided for @billerStateOffline.
  ///
  /// In en, this message translates to:
  /// **'No network'**
  String get billerStateOffline;

  /// No description provided for @billerItemsSafe.
  ///
  /// In en, this message translates to:
  /// **'Items are safe'**
  String get billerItemsSafe;

  /// No description provided for @billerAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String billerAdded(String name);

  /// No description provided for @billerAddedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items added'**
  String billerAddedCount(int count);

  /// No description provided for @billerUpdated.
  ///
  /// In en, this message translates to:
  /// **'{name} updated'**
  String billerUpdated(String name);

  /// No description provided for @billerPartyAdded.
  ///
  /// In en, this message translates to:
  /// **'Party added'**
  String get billerPartyAdded;

  /// No description provided for @billerWhich.
  ///
  /// In en, this message translates to:
  /// **'Which {item}?'**
  String billerWhich(String item);

  /// No description provided for @billerMatches.
  ///
  /// In en, this message translates to:
  /// **'{count} items · Tap'**
  String billerMatches(String count);

  /// No description provided for @billerPerUnit.
  ///
  /// In en, this message translates to:
  /// **'per {unit}'**
  String billerPerUnit(String unit);

  /// No description provided for @billerNoStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get billerNoStock;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @manualVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get manualVoice;

  /// No description provided for @manualVoiceIntro.
  ///
  /// In en, this message translates to:
  /// **'Speak, and it fills the bill for you.'**
  String get manualVoiceIntro;

  /// No description provided for @manualStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get manualStart;

  /// No description provided for @manualStart1.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic once'**
  String get manualStart1;

  /// No description provided for @manualStart2.
  ///
  /// In en, this message translates to:
  /// **'Say the items'**
  String get manualStart2;

  /// No description provided for @manualStart3.
  ///
  /// In en, this message translates to:
  /// **'Tap again to stop'**
  String get manualStart3;

  /// No description provided for @manualSay.
  ///
  /// In en, this message translates to:
  /// **'What you can say'**
  String get manualSay;

  /// No description provided for @manualSayAdd.
  ///
  /// In en, this message translates to:
  /// **'Adds items'**
  String get manualSayAdd;

  /// No description provided for @manualSayChange.
  ///
  /// In en, this message translates to:
  /// **'Changes the quantity'**
  String get manualSayChange;

  /// No description provided for @manualSayReduce.
  ///
  /// In en, this message translates to:
  /// **'Takes some away'**
  String get manualSayReduce;

  /// No description provided for @manualSayRemove.
  ///
  /// In en, this message translates to:
  /// **'Removes the item'**
  String get manualSayRemove;

  /// No description provided for @manualSayParty.
  ///
  /// In en, this message translates to:
  /// **'Sets the party'**
  String get manualSayParty;

  /// No description provided for @manualMic.
  ///
  /// In en, this message translates to:
  /// **'What the mic shows'**
  String get manualMic;

  /// No description provided for @manualMicOff.
  ///
  /// In en, this message translates to:
  /// **'Tap to start'**
  String get manualMicOff;

  /// No description provided for @manualMicListening.
  ///
  /// In en, this message translates to:
  /// **'It moves with your voice'**
  String get manualMicListening;

  /// No description provided for @manualMicWorking.
  ///
  /// In en, this message translates to:
  /// **'You can keep talking'**
  String get manualMicWorking;

  /// No description provided for @manualMicOffline.
  ///
  /// In en, this message translates to:
  /// **'Your items are safe'**
  String get manualMicOffline;

  /// No description provided for @manualGood.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get manualGood;

  /// No description provided for @manualNoSave.
  ///
  /// In en, this message translates to:
  /// **'It never saves a bill'**
  String get manualNoSave;

  /// No description provided for @manualNoSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Check the bill, then tap Bill.'**
  String get manualNoSaveHint;

  /// No description provided for @manualUnclear.
  ///
  /// In en, this message translates to:
  /// **'Not sure which item?'**
  String get manualUnclear;

  /// No description provided for @manualUnclearHint.
  ///
  /// In en, this message translates to:
  /// **'It asks you to choose from a list.'**
  String get manualUnclearHint;

  /// No description provided for @manualWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong change?'**
  String get manualWrong;

  /// No description provided for @manualWrongHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Undo. If you changed an item by hand, fix it by touch.'**
  String get manualWrongHint;

  /// No description provided for @manualAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change the avatar'**
  String get manualAvatar;

  /// No description provided for @manualDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily voice time'**
  String get manualDaily;

  /// No description provided for @manualDailyHint.
  ///
  /// In en, this message translates to:
  /// **'The mic also turns off when nobody speaks.'**
  String get manualDailyHint;

  /// No description provided for @manualPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get manualPrivacy;

  /// No description provided for @manualPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Sound goes to Google or OpenAI only while the mic is on. Prices and totals are never sent.'**
  String get manualPrivacyHint;

  /// No description provided for @manualLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get manualLanguage;

  /// No description provided for @manualLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'English and up to 2 more'**
  String get manualLanguageHint;

  /// No description provided for @manualSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get manualSpeak;

  /// No description provided for @manualSpeakHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and say the items.'**
  String get manualSpeakHint;

  /// No description provided for @manualScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get manualScan;

  /// No description provided for @manualScanHint.
  ///
  /// In en, this message translates to:
  /// **'Reads Storely labels and barcodes.'**
  String get manualScanHint;

  /// No description provided for @manualChange.
  ///
  /// In en, this message translates to:
  /// **'Change items'**
  String get manualChange;

  /// No description provided for @manualQuantity.
  ///
  /// In en, this message translates to:
  /// **'Use − and +'**
  String get manualQuantity;

  /// No description provided for @manualQuantityHint.
  ///
  /// In en, this message translates to:
  /// **'Change the quantity on the item.'**
  String get manualQuantityHint;

  /// No description provided for @manualDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Takes the item off the bill.'**
  String get manualDeleteHint;

  /// No description provided for @manualStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get manualStock;

  /// No description provided for @manualOversell.
  ///
  /// In en, this message translates to:
  /// **'Selling more than your stock?'**
  String get manualOversell;

  /// No description provided for @manualOversellHint.
  ///
  /// In en, this message translates to:
  /// **'You see a warning. Stock then goes below zero.'**
  String get manualOversellHint;

  /// No description provided for @manualFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish the bill'**
  String get manualFinish;

  /// No description provided for @manualFinish1.
  ///
  /// In en, this message translates to:
  /// **'Tap Bill'**
  String get manualFinish1;

  /// No description provided for @manualFinish2.
  ///
  /// In en, this message translates to:
  /// **'Add party, discount, payment'**
  String get manualFinish2;

  /// No description provided for @manualFinish3.
  ///
  /// In en, this message translates to:
  /// **'Save the bill'**
  String get manualFinish3;

  /// No description provided for @manualBefore.
  ///
  /// In en, this message translates to:
  /// **'Before you save'**
  String get manualBefore;

  /// No description provided for @manualDraft.
  ///
  /// In en, this message translates to:
  /// **'You can still change everything'**
  String get manualDraft;

  /// No description provided for @manualDraftHint.
  ///
  /// In en, this message translates to:
  /// **'It is only a draft.'**
  String get manualDraftHint;

  /// No description provided for @manualHoldHint.
  ///
  /// In en, this message translates to:
  /// **'{path} keeps it for later.'**
  String manualHoldHint(String path);

  /// No description provided for @manualAfter.
  ///
  /// In en, this message translates to:
  /// **'After you save'**
  String get manualAfter;

  /// No description provided for @manualFixed.
  ///
  /// In en, this message translates to:
  /// **'Price and GST stay the same'**
  String get manualFixed;

  /// No description provided for @manualFixedHint.
  ///
  /// In en, this message translates to:
  /// **'Even if you change the item later.'**
  String get manualFixedHint;

  /// No description provided for @manualMistake.
  ///
  /// In en, this message translates to:
  /// **'Made a mistake?'**
  String get manualMistake;

  /// No description provided for @manualMistakeHint.
  ///
  /// In en, this message translates to:
  /// **'Cancel the bill, then duplicate it as a new one.'**
  String get manualMistakeHint;

  /// No description provided for @billerUnclearCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item needs a choice} other{{count} items need a choice}}'**
  String billerUnclearCount(int count);

  /// No description provided for @billerReminder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spoken item is not on the bill yet. Choose or remove it first.} other{{count} spoken items are not on the bill yet. Choose or remove them first.}}'**
  String billerReminder(int count);

  /// No description provided for @partySaid.
  ///
  /// In en, this message translates to:
  /// **'You said “{name}”. Who is it?'**
  String partySaid(String name);

  /// No description provided for @partyCreate.
  ///
  /// In en, this message translates to:
  /// **'Create new party “{name}”'**
  String partyCreate(String name);

  /// No description provided for @partyUseName.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}” on this bill'**
  String partyUseName(String name);

  /// No description provided for @partySeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all {count}'**
  String partySeeAll(int count);

  /// No description provided for @partyCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the party. Tap the party box to add it.'**
  String get partyCreateFailed;

  /// No description provided for @partiesAllSettled.
  ///
  /// In en, this message translates to:
  /// **'All settled'**
  String get partiesAllSettled;

  /// No description provided for @dayBookCameIn.
  ///
  /// In en, this message translates to:
  /// **'Came in'**
  String get dayBookCameIn;

  /// No description provided for @dayBookWentOut.
  ///
  /// In en, this message translates to:
  /// **'Went out'**
  String get dayBookWentOut;

  /// No description provided for @dayBookCash.
  ///
  /// In en, this message translates to:
  /// **'Cash for the day'**
  String get dayBookCash;

  /// No description provided for @dayBookCashHint.
  ///
  /// In en, this message translates to:
  /// **'Cash received, less cash refunds, cash expenses and cash paid to suppliers.'**
  String get dayBookCashHint;

  /// No description provided for @dayBookSales.
  ///
  /// In en, this message translates to:
  /// **'Sales (bills)'**
  String get dayBookSales;

  /// No description provided for @dayBookEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded on this day'**
  String get dayBookEmpty;

  /// No description provided for @dayBookPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get dayBookPrevious;

  /// No description provided for @dayBookNext.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get dayBookNext;

  /// No description provided for @dayBookBill.
  ///
  /// In en, this message translates to:
  /// **'Bill {number}'**
  String dayBookBill(String number);

  /// No description provided for @dayBookCreditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note {number}'**
  String dayBookCreditNote(String number);

  /// No description provided for @dayBookPartPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String dayBookPartPaid(String amount);

  /// No description provided for @dayBookExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get dayBookExpense;

  /// No description provided for @reportsSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get reportsSales;

  /// No description provided for @reportsReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get reportsReceived;

  /// No description provided for @reportsAll.
  ///
  /// In en, this message translates to:
  /// **'All reports'**
  String get reportsAll;

  /// No description provided for @reportsExplainWeek.
  ///
  /// In en, this message translates to:
  /// **'Explain my week'**
  String get reportsExplainWeek;

  /// No description provided for @reportsProfitLoss.
  ///
  /// In en, this message translates to:
  /// **'Profit & loss'**
  String get reportsProfitLoss;

  /// No description provided for @reportsDues.
  ///
  /// In en, this message translates to:
  /// **'Dues ageing'**
  String get reportsDues;

  /// No description provided for @reportsStock.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get reportsStock;

  /// No description provided for @reportsExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expiring'**
  String get reportsExpiring;

  /// No description provided for @reportsTax.
  ///
  /// In en, this message translates to:
  /// **'Tax summary'**
  String get reportsTax;

  /// No description provided for @moreGetWebsite.
  ///
  /// In en, this message translates to:
  /// **'Get a website'**
  String get moreGetWebsite;

  /// No description provided for @moreStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get moreStaff;

  /// No description provided for @moreWeb.
  ///
  /// In en, this message translates to:
  /// **'Storely on web'**
  String get moreWeb;

  /// No description provided for @moreRefer.
  ///
  /// In en, this message translates to:
  /// **'Refer a friend'**
  String get moreRefer;

  /// No description provided for @moreReferText.
  ///
  /// In en, this message translates to:
  /// **'I use Storely to make bills and manage stock in my shop. Try it: {link}'**
  String moreReferText(String link);

  /// No description provided for @cardTitle.
  ///
  /// In en, this message translates to:
  /// **'Business card'**
  String get cardTitle;

  /// No description provided for @cardBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Make your business card'**
  String get cardBannerTitle;

  /// No description provided for @cardBannerHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a design and share it'**
  String get cardBannerHint;

  /// No description provided for @cardChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a design'**
  String get cardChoose;

  /// No description provided for @cardDesign.
  ///
  /// In en, this message translates to:
  /// **'Card design {number}'**
  String cardDesign(int number);

  /// No description provided for @cardShare.
  ///
  /// In en, this message translates to:
  /// **'Share card'**
  String get cardShare;

  /// No description provided for @cardShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share the card. Try again.'**
  String get cardShareFailed;

  /// No description provided for @cardMissingDetails.
  ///
  /// In en, this message translates to:
  /// **'Add your phone and address in the shop profile to show them here.'**
  String get cardMissingDetails;

  /// No description provided for @calcTitle.
  ///
  /// In en, this message translates to:
  /// **'Business calculator'**
  String get calcTitle;

  /// No description provided for @calcSum.
  ///
  /// In en, this message translates to:
  /// **'Sum'**
  String get calcSum;

  /// No description provided for @calcGst.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get calcGst;

  /// No description provided for @calcProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get calcProfit;

  /// No description provided for @calcClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get calcClear;

  /// No description provided for @calcDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete last'**
  String get calcDelete;

  /// No description provided for @calcAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get calcAmount;

  /// No description provided for @calcGstIncluded.
  ///
  /// In en, this message translates to:
  /// **'Amount already includes GST'**
  String get calcGstIncluded;

  /// No description provided for @calcBeforeGst.
  ///
  /// In en, this message translates to:
  /// **'Before GST'**
  String get calcBeforeGst;

  /// No description provided for @calcWithGst.
  ///
  /// In en, this message translates to:
  /// **'With GST'**
  String get calcWithGst;

  /// No description provided for @calcCost.
  ///
  /// In en, this message translates to:
  /// **'Cost price'**
  String get calcCost;

  /// No description provided for @calcPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get calcPrice;

  /// No description provided for @calcMargin.
  ///
  /// In en, this message translates to:
  /// **'Margin on selling price'**
  String get calcMargin;

  /// No description provided for @calcMarkup.
  ///
  /// In en, this message translates to:
  /// **'Markup on cost'**
  String get calcMarkup;

  /// No description provided for @waTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp marketing'**
  String get waTitle;

  /// No description provided for @waMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get waMessage;

  /// No description provided for @waNameHint.
  ///
  /// In en, this message translates to:
  /// **'{name} becomes each customer’s name.'**
  String waNameHint(String name);

  /// No description provided for @waShareGroup.
  ///
  /// In en, this message translates to:
  /// **'Share to a group or status'**
  String get waShareGroup;

  /// No description provided for @waCustomers.
  ///
  /// In en, this message translates to:
  /// **'Send to customers'**
  String get waCustomers;

  /// No description provided for @waHow.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp opens with the message ready. You press send there.'**
  String get waHow;

  /// No description provided for @waAway.
  ///
  /// In en, this message translates to:
  /// **'Not seen in {days} days'**
  String waAway(int days);

  /// No description provided for @waNobody.
  ///
  /// In en, this message translates to:
  /// **'No customers here'**
  String get waNobody;

  /// No description provided for @waNobodyHint.
  ///
  /// In en, this message translates to:
  /// **'Add phone numbers to your customers to message them.'**
  String get waNobodyHint;

  /// No description provided for @waSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get waSend;

  /// No description provided for @waOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get waOpened;

  /// No description provided for @waOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get waOffer;

  /// No description provided for @waNewStock.
  ///
  /// In en, this message translates to:
  /// **'New stock'**
  String get waNewStock;

  /// No description provided for @waFestival.
  ///
  /// In en, this message translates to:
  /// **'Festival'**
  String get waFestival;

  /// No description provided for @waThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get waThanks;

  /// No description provided for @waOfferText.
  ///
  /// In en, this message translates to:
  /// **'Namaste {name},\n\nThere is a special offer at {shop} this week. Visit us soon!'**
  String waOfferText(String name, String shop);

  /// No description provided for @waNewStockText.
  ///
  /// In en, this message translates to:
  /// **'Namaste {name},\n\nNew stock has arrived at {shop}. Come and have a look!'**
  String waNewStockText(String name, String shop);

  /// No description provided for @waFestivalText.
  ///
  /// In en, this message translates to:
  /// **'Namaste {name},\n\nWarm festival wishes to you and your family from {shop}!'**
  String waFestivalText(String name, String shop);

  /// No description provided for @waThanksText.
  ///
  /// In en, this message translates to:
  /// **'Namaste {name},\n\nThank you for shopping at {shop}. See you again soon!'**
  String waThanksText(String name, String shop);

  /// No description provided for @onboardWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Storely'**
  String get onboardWelcome;

  /// No description provided for @reportsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this report'**
  String get reportsLoadFailed;

  /// No description provided for @reportsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportsThisMonth;

  /// No description provided for @reportsThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get reportsThisYear;

  /// No description provided for @reportsPickDates.
  ///
  /// In en, this message translates to:
  /// **'Pick dates'**
  String get reportsPickDates;

  /// No description provided for @reportsVsBefore.
  ///
  /// In en, this message translates to:
  /// **'vs the days before'**
  String get reportsVsBefore;

  /// No description provided for @reportsMostSales.
  ///
  /// In en, this message translates to:
  /// **'Most sales: {when}'**
  String reportsMostSales(String when);

  /// No description provided for @reportsProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get reportsProfit;

  /// No description provided for @reportsAfterExpenses.
  ///
  /// In en, this message translates to:
  /// **'After expenses'**
  String get reportsAfterExpenses;

  /// No description provided for @reportsBeforeExpenses.
  ///
  /// In en, this message translates to:
  /// **'Before expenses'**
  String get reportsBeforeExpenses;

  /// No description provided for @reportsProfitPartial.
  ///
  /// In en, this message translates to:
  /// **'Leaves out items with no cost price'**
  String get reportsProfitPartial;

  /// No description provided for @reportsCollect.
  ///
  /// In en, this message translates to:
  /// **'To collect'**
  String get reportsCollect;

  /// No description provided for @reportsOverdue.
  ///
  /// In en, this message translates to:
  /// **'{amount} older than 30 days'**
  String reportsOverdue(String amount);

  /// No description provided for @reportsCustomerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer} other{{count} customers}}'**
  String reportsCustomerCount(int count);

  /// No description provided for @reportsPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get reportsPay;

  /// No description provided for @reportsSupplierCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 supplier} other{{count} suppliers}}'**
  String reportsSupplierCount(int count);

  /// No description provided for @reportsLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock items'**
  String get reportsLowStock;

  /// No description provided for @reportsSoldOut.
  ///
  /// In en, this message translates to:
  /// **'{count} sold out'**
  String reportsSoldOut(int count);

  /// No description provided for @reportsReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get reportsReturns;

  /// No description provided for @reportsReturnCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 return} other{{count} returns}}'**
  String reportsReturnCount(int count);

  /// No description provided for @reportsAverageBill.
  ///
  /// In en, this message translates to:
  /// **'Average bill'**
  String get reportsAverageBill;

  /// No description provided for @reportsPurchasesUnrecorded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 purchase has no payment details, so you may owe more.} other{{count} purchases have no payment details, so you may owe more.}}'**
  String reportsPurchasesUnrecorded(int count);

  /// No description provided for @reportsItemSales.
  ///
  /// In en, this message translates to:
  /// **'Item sales'**
  String get reportsItemSales;

  /// No description provided for @reportsCustomerSales.
  ///
  /// In en, this message translates to:
  /// **'Customer sales'**
  String get reportsCustomerSales;

  /// No description provided for @reportsBillProfit.
  ///
  /// In en, this message translates to:
  /// **'Bill-wise profit'**
  String get reportsBillProfit;

  /// No description provided for @reportsSupplierDues.
  ///
  /// In en, this message translates to:
  /// **'Supplier dues'**
  String get reportsSupplierDues;

  /// No description provided for @reportsNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in these dates'**
  String get reportsNoSales;

  /// No description provided for @reportsNoSupplierDues.
  ///
  /// In en, this message translates to:
  /// **'You owe nothing to suppliers'**
  String get reportsNoSupplierDues;

  /// No description provided for @reportsBySales.
  ///
  /// In en, this message translates to:
  /// **'Most sales'**
  String get reportsBySales;

  /// No description provided for @reportsByQuantity.
  ///
  /// In en, this message translates to:
  /// **'Most sold'**
  String get reportsByQuantity;

  /// No description provided for @reportsByProfit.
  ///
  /// In en, this message translates to:
  /// **'Most profit'**
  String get reportsByProfit;

  /// No description provided for @reportsItemsSold.
  ///
  /// In en, this message translates to:
  /// **'Different items sold'**
  String get reportsItemsSold;

  /// No description provided for @reportsNoCost.
  ///
  /// In en, this message translates to:
  /// **'No cost price'**
  String get reportsNoCost;

  /// No description provided for @reportsProfitAmount.
  ///
  /// In en, this message translates to:
  /// **'Profit {amount}'**
  String reportsProfitAmount(String amount);

  /// No description provided for @partiesWalkInDues.
  ///
  /// In en, this message translates to:
  /// **'{amount} on bills with no saved customer'**
  String partiesWalkInDues(String amount);

  /// No description provided for @reportsStockAdded.
  ///
  /// In en, this message translates to:
  /// **'Stock added'**
  String get reportsStockAdded;

  /// No description provided for @reportsNoBill.
  ///
  /// In en, this message translates to:
  /// **'No supplier bill'**
  String get reportsNoBill;

  /// No description provided for @cardSharePremium.
  ///
  /// In en, this message translates to:
  /// **'Get Premium to share'**
  String get cardSharePremium;

  /// No description provided for @cardPremiumHint.
  ///
  /// In en, this message translates to:
  /// **'This is a Premium design. You can preview it, and share it with Premium.'**
  String get cardPremiumHint;

  /// No description provided for @cardPremium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get cardPremium;

  /// No description provided for @promoChipCards.
  ///
  /// In en, this message translates to:
  /// **'Premium card designs'**
  String get promoChipCards;

  /// No description provided for @moreWebFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Go to {link} on your computer.'**
  String moreWebFailed(String link);

  /// No description provided for @webReqTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a website'**
  String get webReqTitle;

  /// No description provided for @webReqHeading.
  ///
  /// In en, this message translates to:
  /// **'A website for your shop'**
  String get webReqHeading;

  /// No description provided for @webReqIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need. We will contact you about the design and price.'**
  String get webReqIntro;

  /// No description provided for @webReqShop.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get webReqShop;

  /// No description provided for @webReqPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get webReqPhone;

  /// No description provided for @webReqCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get webReqCity;

  /// No description provided for @webReqSells.
  ///
  /// In en, this message translates to:
  /// **'What do you sell?'**
  String get webReqSells;

  /// No description provided for @webReqNeeds.
  ///
  /// In en, this message translates to:
  /// **'What should it do?'**
  String get webReqNeeds;

  /// No description provided for @webReqNeedItems.
  ///
  /// In en, this message translates to:
  /// **'Show my items'**
  String get webReqNeedItems;

  /// No description provided for @webReqNeedOrders.
  ///
  /// In en, this message translates to:
  /// **'Take orders'**
  String get webReqNeedOrders;

  /// No description provided for @webReqNeedContact.
  ///
  /// In en, this message translates to:
  /// **'Contact and map'**
  String get webReqNeedContact;

  /// No description provided for @webReqNeedUnsure.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get webReqNeedUnsure;

  /// No description provided for @webReqNote.
  ///
  /// In en, this message translates to:
  /// **'Anything else?'**
  String get webReqNote;

  /// No description provided for @webReqRequired.
  ///
  /// In en, this message translates to:
  /// **'Please fill this in'**
  String get webReqRequired;

  /// No description provided for @webReqPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get webReqPhoneInvalid;

  /// No description provided for @webReqSend.
  ///
  /// In en, this message translates to:
  /// **'Send by email'**
  String get webReqSend;

  /// No description provided for @webReqHow.
  ///
  /// In en, this message translates to:
  /// **'Your email app opens with these details ready. You press send there.'**
  String get webReqHow;

  /// No description provided for @webReqNoMail.
  ///
  /// In en, this message translates to:
  /// **'No email app found. Details copied. Send them to {email}.'**
  String webReqNoMail(String email);

  /// No description provided for @moreHi.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name} 👋'**
  String moreHi(String name);

  /// No description provided for @moreProfileDone.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete'**
  String moreProfileDone(int percent);

  /// No description provided for @moreAddGstin.
  ///
  /// In en, this message translates to:
  /// **'Add GSTIN'**
  String get moreAddGstin;

  /// No description provided for @moreAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Add phone'**
  String get moreAddPhone;

  /// No description provided for @moreAddAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get moreAddAddress;

  /// No description provided for @moreAddType.
  ///
  /// In en, this message translates to:
  /// **'Add business type'**
  String get moreAddType;

  /// No description provided for @moreAddLogo.
  ///
  /// In en, this message translates to:
  /// **'Add logo'**
  String get moreAddLogo;

  /// No description provided for @appSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Theme, language, app lock'**
  String get appSettingsHint;

  /// No description provided for @languageSamePhone.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get languageSamePhone;

  /// No description provided for @accDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get accDetails;

  /// No description provided for @accYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get accYourName;

  /// No description provided for @accNameHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Not shown on bills'**
  String get accNameHint;

  /// No description provided for @accDeleteSub.
  ///
  /// In en, this message translates to:
  /// **'Deletes your account and its cloud copy for good'**
  String get accDeleteSub;

  /// No description provided for @expAdd.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get expAdd;

  /// No description provided for @expEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expEdit;

  /// No description provided for @expSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent this month'**
  String get expSpent;

  /// No description provided for @expSpentIn.
  ///
  /// In en, this message translates to:
  /// **'Spent in {month}'**
  String expSpentIn(String month);

  /// No description provided for @expPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get expPrevMonth;

  /// No description provided for @expNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get expNextMonth;

  /// No description provided for @expAll.
  ///
  /// In en, this message translates to:
  /// **'All expenses'**
  String get expAll;

  /// No description provided for @expShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get expShowAll;

  /// No description provided for @expEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month'**
  String get expEmpty;

  /// No description provided for @expEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add rent, salary, tea or transport to see your real profit.'**
  String get expEmptyHint;

  /// No description provided for @expDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete expense?'**
  String get expDeleteTitle;

  /// No description provided for @expDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Remove this {category} expense of {amount}?'**
  String expDeleteBody(String category, String amount);

  /// No description provided for @expDeleted.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted'**
  String get expDeleted;

  /// No description provided for @expLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Expenses could not be loaded'**
  String get expLoadFailed;

  /// No description provided for @expDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete: {error}'**
  String expDeleteFailed(String error);

  /// No description provided for @expAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get expAmount;

  /// No description provided for @expAmountNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get expAmountNeeded;

  /// No description provided for @expWhatFor.
  ///
  /// In en, this message translates to:
  /// **'What was it for?'**
  String get expWhatFor;

  /// No description provided for @expPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get expPaidBy;

  /// No description provided for @expBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get expBank;

  /// No description provided for @expYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get expYesterday;

  /// No description provided for @expAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get expAddNote;

  /// No description provided for @expNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get expNote;

  /// No description provided for @expSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get expSaving;

  /// No description provided for @expSave.
  ///
  /// In en, this message translates to:
  /// **'Save expense'**
  String get expSave;

  /// No description provided for @expCatRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get expCatRent;

  /// No description provided for @expCatSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get expCatSalary;

  /// No description provided for @expCatElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get expCatElectricity;

  /// No description provided for @expCatTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get expCatTransport;

  /// No description provided for @expCatTea.
  ///
  /// In en, this message translates to:
  /// **'Tea & snacks'**
  String get expCatTea;

  /// No description provided for @expCatRepairs.
  ///
  /// In en, this message translates to:
  /// **'Repairs'**
  String get expCatRepairs;

  /// No description provided for @expCatPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone & internet'**
  String get expCatPhone;

  /// No description provided for @expCatOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expCatOther;

  /// No description provided for @purNew.
  ///
  /// In en, this message translates to:
  /// **'New purchase'**
  String get purNew;

  /// No description provided for @purOwnersOnly.
  ///
  /// In en, this message translates to:
  /// **'Purchase history is available to owners and admins.'**
  String get purOwnersOnly;

  /// No description provided for @purLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchases could not be loaded'**
  String get purLoadFailed;

  /// No description provided for @purEmpty.
  ///
  /// In en, this message translates to:
  /// **'No purchases yet'**
  String get purEmpty;

  /// No description provided for @purEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a supplier bill to add its stock and keep track of what you owe.'**
  String get purEmptyHint;

  /// No description provided for @purSearch.
  ///
  /// In en, this message translates to:
  /// **'Supplier, bill number or item'**
  String get purSearch;

  /// No description provided for @purClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get purClearSearch;

  /// No description provided for @purNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get purNothing;

  /// No description provided for @purNothingHint.
  ///
  /// In en, this message translates to:
  /// **'Try another search or filter.'**
  String get purNothingHint;

  /// No description provided for @purNoSupplier.
  ///
  /// In en, this message translates to:
  /// **'No supplier'**
  String get purNoSupplier;

  /// No description provided for @purFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get purFilterAll;

  /// No description provided for @purFilterToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get purFilterToPay;

  /// No description provided for @purFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get purFilterOverdue;

  /// No description provided for @purReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get purReturned;

  /// No description provided for @purSuppliersToPay.
  ///
  /// In en, this message translates to:
  /// **'Suppliers to pay'**
  String get purSuppliersToPay;

  /// No description provided for @purPay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get purPay;

  /// No description provided for @purView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get purView;

  /// No description provided for @purPayTo.
  ///
  /// In en, this message translates to:
  /// **'Pay {name}'**
  String purPayTo(String name);

  /// No description provided for @purViewWho.
  ///
  /// In en, this message translates to:
  /// **'View {name}'**
  String purViewWho(String name);

  /// No description provided for @purDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day late} other{{count} days late}}'**
  String purDaysLate(int count);

  /// No description provided for @purDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String purDueOn(String date);

  /// No description provided for @purNoDueDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get purNoDueDate;

  /// No description provided for @purBoughtMonth.
  ///
  /// In en, this message translates to:
  /// **'Bought this month'**
  String get purBoughtMonth;

  /// No description provided for @purAll.
  ///
  /// In en, this message translates to:
  /// **'All purchases'**
  String get purAll;

  /// No description provided for @purBillNo.
  ///
  /// In en, this message translates to:
  /// **'Bill {number}'**
  String purBillNo(String number);

  /// No description provided for @purLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String purLeft(String amount);

  /// No description provided for @purSyncReview.
  ///
  /// In en, this message translates to:
  /// **'Sync needs review'**
  String get purSyncReview;

  /// No description provided for @purSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get purSyncWaiting;

  /// No description provided for @purOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get purOnline;

  /// No description provided for @purReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get purReversed;

  /// No description provided for @purOverdueDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Overdue 1 day} other{Overdue {count} days}}'**
  String purOverdueDays(int count);

  /// No description provided for @purPartPaid.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get purPartPaid;

  /// No description provided for @purNotNoted.
  ///
  /// In en, this message translates to:
  /// **'Payment not noted'**
  String get purNotNoted;

  /// No description provided for @purErrPayments.
  ///
  /// In en, this message translates to:
  /// **'Cannot reverse this purchase while supplier payments are recorded against it. Reverse those payments first.'**
  String get purErrPayments;

  /// No description provided for @purErrStockUsed.
  ///
  /// In en, this message translates to:
  /// **'Cannot complete this action because some of the received stock has already been sold or adjusted.'**
  String get purErrStockUsed;

  /// No description provided for @purErrReturns.
  ///
  /// In en, this message translates to:
  /// **'Cannot reverse this purchase because purchase returns (debit notes) have already been recorded against it.'**
  String get purErrReturns;

  /// No description provided for @purErrReversed.
  ///
  /// In en, this message translates to:
  /// **'This purchase has already been reversed.'**
  String get purErrReversed;

  /// No description provided for @purErrRefund.
  ///
  /// In en, this message translates to:
  /// **'Select a refund method because the return exceeds the remaining balance due.'**
  String get purErrRefund;

  /// No description provided for @purTerms.
  ///
  /// In en, this message translates to:
  /// **'Record payment terms'**
  String get purTerms;

  /// No description provided for @purTaxField.
  ///
  /// In en, this message translates to:
  /// **'GST / Tax (₹)'**
  String get purTaxField;

  /// No description provided for @purOtherCharges.
  ///
  /// In en, this message translates to:
  /// **'Other charges (₹)'**
  String get purOtherCharges;

  /// No description provided for @purDiscountField.
  ///
  /// In en, this message translates to:
  /// **'Discount (₹)'**
  String get purDiscountField;

  /// No description provided for @purRoundOffField.
  ///
  /// In en, this message translates to:
  /// **'Round-off (₹)'**
  String get purRoundOffField;

  /// No description provided for @purRoundOffHelp.
  ///
  /// In en, this message translates to:
  /// **'Use a minus sign when the bill was rounded down.'**
  String get purRoundOffHelp;

  /// No description provided for @purPayStatus.
  ///
  /// In en, this message translates to:
  /// **'Payment status'**
  String get purPayStatus;

  /// No description provided for @purPaidNowAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount paid now (₹)'**
  String get purPaidNowAmount;

  /// No description provided for @purPayMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get purPayMethod;

  /// No description provided for @purSetDue.
  ///
  /// In en, this message translates to:
  /// **'Set due date (optional)'**
  String get purSetDue;

  /// No description provided for @purDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date: {date}'**
  String purDueDate(String date);

  /// No description provided for @purBadAmounts.
  ///
  /// In en, this message translates to:
  /// **'Enter valid amounts with up to two decimals.'**
  String get purBadAmounts;

  /// No description provided for @purBadPartial.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid partial payment amount.'**
  String get purBadPartial;

  /// No description provided for @purSaveTerms.
  ///
  /// In en, this message translates to:
  /// **'Save terms'**
  String get purSaveTerms;

  /// No description provided for @purTermsSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment terms recorded.'**
  String get purTermsSaved;

  /// No description provided for @purReturnTitle.
  ///
  /// In en, this message translates to:
  /// **'Return items (Debit note)'**
  String get purReturnTitle;

  /// No description provided for @purReturnable.
  ///
  /// In en, this message translates to:
  /// **'Returnable: {quantity} · {cost}'**
  String purReturnable(String quantity, String cost);

  /// No description provided for @purReturnQty.
  ///
  /// In en, this message translates to:
  /// **'Return qty'**
  String get purReturnQty;

  /// No description provided for @purReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (min 3 characters)'**
  String get purReason;

  /// No description provided for @purTaxCredit.
  ///
  /// In en, this message translates to:
  /// **'Tax / GST credit (₹, optional)'**
  String get purTaxCredit;

  /// No description provided for @purReturnTotal.
  ///
  /// In en, this message translates to:
  /// **'Return total'**
  String get purReturnTotal;

  /// No description provided for @purRefundDue.
  ///
  /// In en, this message translates to:
  /// **'Refund due from supplier'**
  String get purRefundDue;

  /// No description provided for @purRefundMethod.
  ///
  /// In en, this message translates to:
  /// **'Refund method'**
  String get purRefundMethod;

  /// No description provided for @purReasonShort.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason of at least 3 characters.'**
  String get purReasonShort;

  /// No description provided for @purBadQty.
  ///
  /// In en, this message translates to:
  /// **'Invalid quantity for {name}.'**
  String purBadQty(String name);

  /// No description provided for @purQtyOver.
  ///
  /// In en, this message translates to:
  /// **'Return qty for {name} exceeds {limit}.'**
  String purQtyOver(String name, String limit);

  /// No description provided for @purReturnNone.
  ///
  /// In en, this message translates to:
  /// **'Enter a return quantity for at least one item.'**
  String get purReturnNone;

  /// No description provided for @purBadTax.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid tax amount.'**
  String get purBadTax;

  /// No description provided for @purRecordReturn.
  ///
  /// In en, this message translates to:
  /// **'Record return'**
  String get purRecordReturn;

  /// No description provided for @purReturnSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase return recorded.'**
  String get purReturnSaved;

  /// No description provided for @purReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse purchase'**
  String get purReverse;

  /// No description provided for @purReverseBody.
  ///
  /// In en, this message translates to:
  /// **'Reversing removes the received stock and excludes this purchase from supplier dues.'**
  String get purReverseBody;

  /// No description provided for @purReverseReason.
  ///
  /// In en, this message translates to:
  /// **'Reversal reason (min 3 characters)'**
  String get purReverseReason;

  /// No description provided for @purReverseDone.
  ///
  /// In en, this message translates to:
  /// **'Purchase reversed.'**
  String get purReverseDone;

  /// No description provided for @purOne.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purOne;

  /// No description provided for @purReversedTitle.
  ///
  /// In en, this message translates to:
  /// **'Reversed purchase'**
  String get purReversedTitle;

  /// No description provided for @purReasonIs.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String purReasonIs(String reason);

  /// No description provided for @purReversedOn.
  ///
  /// In en, this message translates to:
  /// **'Reversed on {date}'**
  String purReversedOn(String date);

  /// No description provided for @purPaySupplier.
  ///
  /// In en, this message translates to:
  /// **'Pay supplier'**
  String get purPaySupplier;

  /// No description provided for @purReturnItems.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get purReturnItems;

  /// No description provided for @purNotNotedHint.
  ///
  /// In en, this message translates to:
  /// **'Payment is not noted, so this bill is left out of what you owe.'**
  String get purNotNotedHint;

  /// No description provided for @purSignInHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync this shop to record payment terms, return items or reverse a purchase.'**
  String get purSignInHint;

  /// No description provided for @purFreight.
  ///
  /// In en, this message translates to:
  /// **'Freight'**
  String get purFreight;

  /// No description provided for @purRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Round-off'**
  String get purRoundOff;

  /// No description provided for @purItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String purItems(int count);

  /// No description provided for @purPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get purPayments;

  /// No description provided for @purDebitNote.
  ///
  /// In en, this message translates to:
  /// **'Debit note'**
  String get purDebitNote;

  /// No description provided for @purReturnNo.
  ///
  /// In en, this message translates to:
  /// **'Return {number}'**
  String purReturnNo(String number);

  /// No description provided for @purTakenOff.
  ///
  /// In en, this message translates to:
  /// **'Taken off what you owe'**
  String get purTakenOff;

  /// No description provided for @purRefundBy.
  ///
  /// In en, this message translates to:
  /// **'Refund · {method}'**
  String purRefundBy(String method);

  /// No description provided for @purPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String purPaidAmount(String amount);

  /// No description provided for @purYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String purYouOwe(String amount);

  /// No description provided for @purAllPaid.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to pay'**
  String get purAllPaid;

  /// No description provided for @purPayBy.
  ///
  /// In en, this message translates to:
  /// **'Pay by {date}'**
  String purPayBy(String date);

  /// No description provided for @purBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch {number}'**
  String purBatch(String number);

  /// No description provided for @purExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String purExpires(String date);

  /// No description provided for @purCountReturned.
  ///
  /// In en, this message translates to:
  /// **'{quantity} returned'**
  String purCountReturned(String quantity);

  /// No description provided for @spayNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Supplier payments require admin access.'**
  String get spayNoAccess;

  /// No description provided for @spayLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load supplier payments'**
  String get spayLoadFailed;

  /// No description provided for @spaySaved.
  ///
  /// In en, this message translates to:
  /// **'Payment saved on this device. Sync to confirm it with the shop.'**
  String get spaySaved;

  /// No description provided for @spayReverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse supplier payment'**
  String get spayReverseTitle;

  /// No description provided for @spayReverseBody.
  ///
  /// In en, this message translates to:
  /// **'Reversing restores the balance due on the allocated purchase receipts.'**
  String get spayReverseBody;

  /// No description provided for @spayReverseAction.
  ///
  /// In en, this message translates to:
  /// **'Reverse payment'**
  String get spayReverseAction;

  /// No description provided for @spayReversed.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment reversed.'**
  String get spayReversed;

  /// No description provided for @spayNotSynced.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get spayNotSynced;

  /// No description provided for @spayLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced: {time}'**
  String spayLastSynced(String time);

  /// No description provided for @spayFailed.
  ///
  /// In en, this message translates to:
  /// **'Needs attention / Failed'**
  String get spayFailed;

  /// No description provided for @spayConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get spayConfirmed;

  /// No description provided for @spayLocal.
  ///
  /// In en, this message translates to:
  /// **'Local only'**
  String get spayLocal;

  /// No description provided for @spayPending.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get spayPending;

  /// No description provided for @spayBalance.
  ///
  /// In en, this message translates to:
  /// **'Confirmed balance: {amount}'**
  String spayBalance(String amount);

  /// No description provided for @spayPendingHere.
  ///
  /// In en, this message translates to:
  /// **'Pending on this device: {amount}'**
  String spayPendingHere(String amount);

  /// No description provided for @spayProjected.
  ///
  /// In en, this message translates to:
  /// **'Projected balance after sync: {amount}'**
  String spayProjected(String amount);

  /// No description provided for @spayUnrecorded.
  ///
  /// In en, this message translates to:
  /// **'{count} purchase(s) have unrecorded payment terms and are excluded from dues.'**
  String spayUnrecorded(int count);

  /// No description provided for @spayFailedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} queued payment(s) need attention.'**
  String spayFailedCount(int count);

  /// No description provided for @spayReceipts.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get spayReceipts;

  /// No description provided for @spayNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get spayNotRecorded;

  /// No description provided for @spayAllocation.
  ///
  /// In en, this message translates to:
  /// **'For which bill?'**
  String get spayAllocation;

  /// No description provided for @spayFifo.
  ///
  /// In en, this message translates to:
  /// **'Oldest unpaid bill first'**
  String get spayFifo;

  /// No description provided for @spayAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹)'**
  String get spayAmount;

  /// No description provided for @spayReference.
  ///
  /// In en, this message translates to:
  /// **'Reference (optional)'**
  String get spayReference;

  /// No description provided for @spayDate.
  ///
  /// In en, this message translates to:
  /// **'Payment date: {date}'**
  String spayDate(String date);

  /// No description provided for @spaySave.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get spaySave;

  /// No description provided for @spaySync.
  ///
  /// In en, this message translates to:
  /// **'Sync payments'**
  String get spaySync;

  /// No description provided for @spayConfirmedList.
  ///
  /// In en, this message translates to:
  /// **'Confirmed server payments'**
  String get spayConfirmedList;

  /// No description provided for @spayRef.
  ///
  /// In en, this message translates to:
  /// **'Ref: {reference}'**
  String spayRef(String reference);

  /// No description provided for @spayReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get spayReverse;

  /// No description provided for @spayQueue.
  ///
  /// In en, this message translates to:
  /// **'Payments waiting to sync'**
  String get spayQueue;

  /// No description provided for @spayOneInvoice.
  ///
  /// In en, this message translates to:
  /// **'Specific invoice'**
  String get spayOneInvoice;

  /// No description provided for @npDecimals.
  ///
  /// In en, this message translates to:
  /// **'Enter a number with up to {places} decimal places'**
  String npDecimals(int places);

  /// No description provided for @npPercentOf.
  ///
  /// In en, this message translates to:
  /// **'Of {amount}, the items with GST'**
  String npPercentOf(String amount);

  /// No description provided for @npPercentOff.
  ///
  /// In en, this message translates to:
  /// **'{amount} off {total}'**
  String npPercentOff(String amount, String total);

  /// No description provided for @npDiscountPercent.
  ///
  /// In en, this message translates to:
  /// **'Discount (%)'**
  String get npDiscountPercent;

  /// No description provided for @npMax100.
  ///
  /// In en, this message translates to:
  /// **'Enter 100 or less'**
  String get npMax100;

  /// No description provided for @npPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent (%)'**
  String get npPercent;

  /// No description provided for @npRupees.
  ///
  /// In en, this message translates to:
  /// **'Rupees (₹)'**
  String get npRupees;

  /// No description provided for @npUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Unfinished purchases'**
  String get npUnfinished;

  /// No description provided for @npStartNew.
  ///
  /// In en, this message translates to:
  /// **'Start a new purchase'**
  String get npStartNew;

  /// No description provided for @npAddNewSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add a new supplier'**
  String get npAddNewSupplier;

  /// No description provided for @npAddNamed.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}”'**
  String npAddNamed(String name);

  /// No description provided for @npWhoFrom.
  ///
  /// In en, this message translates to:
  /// **'Who is this bill from?'**
  String get npWhoFrom;

  /// No description provided for @npSearchSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Search suppliers'**
  String get npSearchSuppliers;

  /// No description provided for @npCashPurchase.
  ///
  /// In en, this message translates to:
  /// **'Cash purchase, nothing to pay later'**
  String get npCashPurchase;

  /// No description provided for @npMaxLines.
  ///
  /// In en, this message translates to:
  /// **'A purchase can have up to {count} lines.'**
  String npMaxLines(int count);

  /// No description provided for @npOwnersOnly.
  ///
  /// In en, this message translates to:
  /// **'Purchases are available to owners and admins'**
  String get npOwnersOnly;

  /// No description provided for @npDraftKept.
  ///
  /// In en, this message translates to:
  /// **'Your draft is preserved.'**
  String get npDraftKept;

  /// No description provided for @npItemSearch.
  ///
  /// In en, this message translates to:
  /// **'Name, code or barcode'**
  String get npItemSearch;

  /// No description provided for @npFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String npFrom(String name);

  /// No description provided for @npRunningLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get npRunningLow;

  /// No description provided for @npNewItem.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get npNewItem;

  /// No description provided for @npNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No items match'**
  String get npNoMatch;

  /// No description provided for @npNoMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Only items that keep stock show here. Add it as a new item if it is not in your shop yet.'**
  String get npNoMatchHint;

  /// No description provided for @npAddNewItem.
  ///
  /// In en, this message translates to:
  /// **'Add new item'**
  String get npAddNewItem;

  /// No description provided for @npOnBill.
  ///
  /// In en, this message translates to:
  /// **'{items} on this bill'**
  String npOnBill(String items);

  /// No description provided for @npPacksFree.
  ///
  /// In en, this message translates to:
  /// **'{quantity} free'**
  String npPacksFree(String quantity);

  /// No description provided for @npPackEach.
  ///
  /// In en, this message translates to:
  /// **'{quantity} each'**
  String npPackEach(String quantity);

  /// No description provided for @npPercentOffLine.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String npPercentOffLine(String percent);

  /// No description provided for @npAmountOffLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String npAmountOffLine(String amount);

  /// No description provided for @npInclGst.
  ///
  /// In en, this message translates to:
  /// **'incl. {rate}% GST'**
  String npInclGst(String rate);

  /// No description provided for @npPlusGst.
  ///
  /// In en, this message translates to:
  /// **'+ {rate}% GST'**
  String npPlusGst(String rate);

  /// No description provided for @npNoCost.
  ///
  /// In en, this message translates to:
  /// **'No cost yet'**
  String get npNoCost;

  /// No description provided for @npLastCost.
  ///
  /// In en, this message translates to:
  /// **'Last cost {amount}'**
  String npLastCost(String amount);

  /// No description provided for @npStock.
  ///
  /// In en, this message translates to:
  /// **'stock {quantity}'**
  String npStock(String quantity);

  /// No description provided for @npCameIn.
  ///
  /// In en, this message translates to:
  /// **'Came in {name} of {size}. Tap to use'**
  String npCameIn(String name, String size);

  /// No description provided for @npPacks.
  ///
  /// In en, this message translates to:
  /// **'packs'**
  String get npPacks;

  /// No description provided for @npPack.
  ///
  /// In en, this message translates to:
  /// **'pack'**
  String get npPack;

  /// No description provided for @npAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get npAdd;

  /// No description provided for @npLines.
  ///
  /// In en, this message translates to:
  /// **'{count} lines'**
  String npLines(int count);

  /// No description provided for @npOneLess.
  ///
  /// In en, this message translates to:
  /// **'One less {name}'**
  String npOneLess(String name);

  /// No description provided for @npOneMore.
  ///
  /// In en, this message translates to:
  /// **'One more {name}'**
  String npOneMore(String name);

  /// No description provided for @npQtyPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity greater than zero'**
  String get npQtyPositive;

  /// No description provided for @npBadCost.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid cost'**
  String get npBadCost;

  /// No description provided for @npAdds.
  ///
  /// In en, this message translates to:
  /// **'Adds {quantity} at {cost} each{mode}. Line total {total}.'**
  String npAdds(String quantity, String cost, String mode, String total);

  /// No description provided for @npModeWith.
  ///
  /// In en, this message translates to:
  /// **'(with GST)'**
  String get npModeWith;

  /// No description provided for @npModeBefore.
  ///
  /// In en, this message translates to:
  /// **'(before GST)'**
  String get npModeBefore;

  /// No description provided for @npCostUp.
  ///
  /// In en, this message translates to:
  /// **'Cost up {percent}% from {amount}.'**
  String npCostUp(String percent, String amount);

  /// No description provided for @npCostDown.
  ///
  /// In en, this message translates to:
  /// **'Cost down {percent}% from {amount}.'**
  String npCostDown(String percent, String amount);

  /// No description provided for @npCostsOwners.
  ///
  /// In en, this message translates to:
  /// **'Purchase costs are available to owners and admins only.'**
  String get npCostsOwners;

  /// No description provided for @npInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock {quantity}'**
  String npInStock(String quantity);

  /// No description provided for @npLastCostSmall.
  ///
  /// In en, this message translates to:
  /// **'last cost {amount}'**
  String npLastCostSmall(String amount);

  /// No description provided for @npCheckBill.
  ///
  /// In en, this message translates to:
  /// **'Check against the bill: {fields}'**
  String npCheckBill(String fields);

  /// No description provided for @npQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity ({unit})'**
  String npQuantity(String unit);

  /// No description provided for @npCostPer.
  ///
  /// In en, this message translates to:
  /// **'Cost per {unit}'**
  String npCostPer(String unit);

  /// No description provided for @npGstField.
  ///
  /// In en, this message translates to:
  /// **'GST % on this item (optional)'**
  String get npGstField;

  /// No description provided for @npGstRate.
  ///
  /// In en, this message translates to:
  /// **'Use a GST rate such as 5, 12, 18 or 28'**
  String get npGstRate;

  /// No description provided for @npCostIs.
  ///
  /// In en, this message translates to:
  /// **'The cost above is'**
  String get npCostIs;

  /// No description provided for @npWithGst.
  ///
  /// In en, this message translates to:
  /// **'With GST'**
  String get npWithGst;

  /// No description provided for @npBeforeGst.
  ///
  /// In en, this message translates to:
  /// **'Before GST'**
  String get npBeforeGst;

  /// No description provided for @npBoxTitle.
  ///
  /// In en, this message translates to:
  /// **'Box, free items and discount'**
  String get npBoxTitle;

  /// No description provided for @npLastPack.
  ///
  /// In en, this message translates to:
  /// **'Bought last time in {name} of {size}. Use this'**
  String npLastPack(String name, String size);

  /// No description provided for @npPerPack.
  ///
  /// In en, this message translates to:
  /// **'{unit} in one box or pack'**
  String npPerPack(String unit);

  /// No description provided for @npPerPackHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill this when the bill counts boxes. Stock still counts {unit}.'**
  String npPerPackHelp(String unit);

  /// No description provided for @npPackName.
  ///
  /// In en, this message translates to:
  /// **'Pack name, such as Box'**
  String get npPackName;

  /// No description provided for @npFree.
  ///
  /// In en, this message translates to:
  /// **'Free quantity'**
  String get npFree;

  /// No description provided for @npFreeHelp.
  ///
  /// In en, this message translates to:
  /// **'For 10 + 1 free, enter 10 above and 1 here.'**
  String get npFreeHelp;

  /// No description provided for @npLineDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount on this line ({unit})'**
  String npLineDiscount(String unit);

  /// No description provided for @npNewPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'New selling price or MRP'**
  String get npNewPriceTitle;

  /// No description provided for @npNewPrice.
  ///
  /// In en, this message translates to:
  /// **'New selling price (₹)'**
  String get npNewPrice;

  /// No description provided for @npNowKeeps.
  ///
  /// In en, this message translates to:
  /// **'Now {amount}. Blank keeps it.'**
  String npNowKeeps(String amount);

  /// No description provided for @npNewMrp.
  ///
  /// In en, this message translates to:
  /// **'New MRP (₹)'**
  String get npNewMrp;

  /// No description provided for @npNoMrp.
  ///
  /// In en, this message translates to:
  /// **'No MRP saved yet.'**
  String get npNoMrp;

  /// No description provided for @npBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch and expiry (optional)'**
  String get npBatchTitle;

  /// No description provided for @npBatchNo.
  ///
  /// In en, this message translates to:
  /// **'Batch number'**
  String get npBatchNo;

  /// No description provided for @npChooseExpiry.
  ///
  /// In en, this message translates to:
  /// **'Choose expiry date'**
  String get npChooseExpiry;

  /// No description provided for @npClearExpiry.
  ///
  /// In en, this message translates to:
  /// **'Clear expiry'**
  String get npClearExpiry;

  /// No description provided for @npAddToPurchase.
  ///
  /// In en, this message translates to:
  /// **'Add to purchase'**
  String get npAddToPurchase;

  /// No description provided for @npUpdateLine.
  ///
  /// In en, this message translates to:
  /// **'Update line'**
  String get npUpdateLine;

  /// No description provided for @npAddAgain.
  ///
  /// In en, this message translates to:
  /// **'Add again at another cost or batch'**
  String get npAddAgain;

  /// No description provided for @npLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving recent edits?'**
  String get npLeaveTitle;

  /// No description provided for @npLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Your previously saved draft is preserved. Recent edits could not be saved.'**
  String get npLeaveBody;

  /// No description provided for @npLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get npLeave;

  /// No description provided for @npBillDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount on the whole bill'**
  String get npBillDiscount;

  /// No description provided for @npMakeIt.
  ///
  /// In en, this message translates to:
  /// **'Make it {amount}'**
  String npMakeIt(String amount);

  /// No description provided for @npHowMuchPaid.
  ///
  /// In en, this message translates to:
  /// **'How much did you pay?'**
  String get npHowMuchPaid;

  /// No description provided for @npPaidNow.
  ///
  /// In en, this message translates to:
  /// **'Paid now (₹)'**
  String get npPaidNow;

  /// No description provided for @npPaidNowNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount paid now'**
  String get npPaidNowNeeded;

  /// No description provided for @npRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String npRemoved(String name);

  /// No description provided for @npTooManySplit.
  ///
  /// In en, this message translates to:
  /// **'Use up to 200 purchase rows. Split this file first.'**
  String get npTooManySplit;

  /// No description provided for @npTooMany.
  ///
  /// In en, this message translates to:
  /// **'Use up to 200 purchase rows.'**
  String get npTooMany;

  /// No description provided for @npMaybeSaved.
  ///
  /// In en, this message translates to:
  /// **'This bill may already be saved'**
  String get npMaybeSaved;

  /// No description provided for @npPhotosBefore.
  ///
  /// In en, this message translates to:
  /// **'These photos were added to a purchase before.'**
  String get npPhotosBefore;

  /// No description provided for @npBeforeFrom.
  ///
  /// In en, this message translates to:
  /// **'You have a purchase from {supplier} dated {date} for {amount}.'**
  String npBeforeFrom(String supplier, String date, String amount);

  /// No description provided for @npThisSupplier.
  ///
  /// In en, this message translates to:
  /// **'this supplier'**
  String get npThisSupplier;

  /// No description provided for @npAddAnyway.
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get npAddAnyway;

  /// No description provided for @npDoNotAdd.
  ///
  /// In en, this message translates to:
  /// **'Do not add'**
  String get npDoNotAdd;

  /// No description provided for @npDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard purchase draft?'**
  String get npDiscardTitle;

  /// No description provided for @npDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Remove the saved draft and all staged lines? Stock has not changed.'**
  String get npDiscardBody;

  /// No description provided for @npKeepDraft.
  ///
  /// In en, this message translates to:
  /// **'Keep draft'**
  String get npKeepDraft;

  /// No description provided for @npSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase saved · {items}'**
  String npSaved(String items);

  /// No description provided for @npDiscardDraft.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get npDiscardDraft;

  /// No description provided for @npSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving purchase…'**
  String get npSaving;

  /// No description provided for @npStockHint.
  ///
  /// In en, this message translates to:
  /// **'Stock changes only when you save the purchase.'**
  String get npStockHint;

  /// No description provided for @npSaveNew.
  ///
  /// In en, this message translates to:
  /// **'Save & new'**
  String get npSaveNew;

  /// No description provided for @npWillOwe.
  ///
  /// In en, this message translates to:
  /// **'You will owe {amount}'**
  String npWillOwe(String amount);

  /// No description provided for @npPaidFull.
  ///
  /// In en, this message translates to:
  /// **'Paid in full'**
  String get npPaidFull;

  /// No description provided for @npSavingDraft.
  ///
  /// In en, this message translates to:
  /// **'Saving draft…'**
  String get npSavingDraft;

  /// No description provided for @npDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved on this phone'**
  String get npDraftSaved;

  /// No description provided for @npDraftFailed.
  ///
  /// In en, this message translates to:
  /// **'Draft not saved: {error}'**
  String npDraftFailed(String error);

  /// No description provided for @npTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try saving again'**
  String get npTryAgain;

  /// No description provided for @npChooseSupplier.
  ///
  /// In en, this message translates to:
  /// **'Choose supplier'**
  String get npChooseSupplier;

  /// No description provided for @npOweAlready.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount} already'**
  String npOweAlready(String amount);

  /// No description provided for @npBillNumber.
  ///
  /// In en, this message translates to:
  /// **'Bill number'**
  String get npBillNumber;

  /// No description provided for @npAddNumber.
  ///
  /// In en, this message translates to:
  /// **'Add number'**
  String get npAddNumber;

  /// No description provided for @npSupplierBillNo.
  ///
  /// In en, this message translates to:
  /// **'Supplier bill number'**
  String get npSupplierBillNo;

  /// No description provided for @npBillNoHelp.
  ///
  /// In en, this message translates to:
  /// **'Storely stops the same bill from being saved twice.'**
  String get npBillNoHelp;

  /// No description provided for @npScanItem.
  ///
  /// In en, this message translates to:
  /// **'Scan an item'**
  String get npScanItem;

  /// No description provided for @npImportFile.
  ///
  /// In en, this message translates to:
  /// **'Import file'**
  String get npImportFile;

  /// No description provided for @npGstTyped.
  ///
  /// In en, this message translates to:
  /// **'GST (typed)'**
  String get npGstTyped;

  /// No description provided for @npGstOnBill.
  ///
  /// In en, this message translates to:
  /// **'GST on this bill'**
  String get npGstOnBill;

  /// No description provided for @npGstAmount.
  ///
  /// In en, this message translates to:
  /// **'GST (₹)'**
  String get npGstAmount;

  /// No description provided for @npGstBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank uses the GST of the items: {amount}'**
  String npGstBlank(String amount);

  /// No description provided for @npGstLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out GST already inside the item costs.'**
  String get npGstLeaveOut;

  /// No description provided for @npFreightTitle.
  ///
  /// In en, this message translates to:
  /// **'Freight and other charges'**
  String get npFreightTitle;

  /// No description provided for @npCharges.
  ///
  /// In en, this message translates to:
  /// **'Charges (₹)'**
  String get npCharges;

  /// No description provided for @npDiscountPct.
  ///
  /// In en, this message translates to:
  /// **'Discount ({percent}%)'**
  String npDiscountPct(String percent);

  /// No description provided for @npItemsBeforeGst.
  ///
  /// In en, this message translates to:
  /// **'{items} before GST'**
  String npItemsBeforeGst(String items);

  /// No description provided for @npPrintedTitle.
  ///
  /// In en, this message translates to:
  /// **'Total printed on the bill'**
  String get npPrintedTitle;

  /// No description provided for @npPrintedField.
  ///
  /// In en, this message translates to:
  /// **'Printed total (₹)'**
  String get npPrintedField;

  /// No description provided for @npPrintedHelp.
  ///
  /// In en, this message translates to:
  /// **'Storely checks that the purchase comes to this.'**
  String get npPrintedHelp;

  /// No description provided for @npNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get npNotYet;

  /// No description provided for @npPartOfIt.
  ///
  /// In en, this message translates to:
  /// **'Part of it'**
  String get npPartOfIt;

  /// No description provided for @npInFull.
  ///
  /// In en, this message translates to:
  /// **'In full'**
  String get npInFull;

  /// No description provided for @npHavePaid.
  ///
  /// In en, this message translates to:
  /// **'Have you paid?'**
  String get npHavePaid;

  /// No description provided for @npUntilChoose.
  ///
  /// In en, this message translates to:
  /// **'Until you choose, this bill is left out of what you owe.'**
  String get npUntilChoose;

  /// No description provided for @npRestBy.
  ///
  /// In en, this message translates to:
  /// **'Pay the rest by'**
  String get npRestBy;

  /// No description provided for @npNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get npNote;

  /// No description provided for @npNoteField.
  ///
  /// In en, this message translates to:
  /// **'Note for this purchase'**
  String get npNoteField;

  /// No description provided for @npDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String npDays(int count);

  /// No description provided for @npPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get npPickDate;

  /// No description provided for @npClearDue.
  ///
  /// In en, this message translates to:
  /// **'Clear due date'**
  String get npClearDue;

  /// No description provided for @npNewToShop.
  ///
  /// In en, this message translates to:
  /// **'New to your shop'**
  String get npNewToShop;

  /// No description provided for @npFileRow.
  ///
  /// In en, this message translates to:
  /// **'File row {number}'**
  String npFileRow(String number);

  /// No description provided for @npCheck.
  ///
  /// In en, this message translates to:
  /// **'Check: {fields}'**
  String npCheck(String fields);

  /// No description provided for @npLineDetails.
  ///
  /// In en, this message translates to:
  /// **'GST, box and discount of {name}'**
  String npLineDetails(String name);

  /// No description provided for @npRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String npRemove(String name);

  /// No description provided for @npCheckPrinted.
  ///
  /// In en, this message translates to:
  /// **'Check against the printed total'**
  String get npCheckPrinted;

  /// No description provided for @npMoreThan.
  ///
  /// In en, this message translates to:
  /// **'{difference} more than the printed {total}'**
  String npMoreThan(String difference, String total);

  /// No description provided for @npLessThan.
  ///
  /// In en, this message translates to:
  /// **'{difference} less than the printed {total}'**
  String npLessThan(String difference, String total);

  /// No description provided for @npMatches.
  ///
  /// In en, this message translates to:
  /// **'Matches the printed total'**
  String get npMatches;

  /// No description provided for @npPutRoundOff.
  ///
  /// In en, this message translates to:
  /// **'Put {amount} in round-off'**
  String npPutRoundOff(String amount);

  /// No description provided for @pbCheckDetails.
  ///
  /// In en, this message translates to:
  /// **'Check these bill details: {fields}.'**
  String pbCheckDetails(String fields);

  /// No description provided for @pbCheckLine.
  ///
  /// In en, this message translates to:
  /// **'Check {name}: {fields}.'**
  String pbCheckLine(String name, String fields);

  /// No description provided for @pbDiscountOver.
  ///
  /// In en, this message translates to:
  /// **'The discount is more than the bill amount.'**
  String get pbDiscountOver;

  /// No description provided for @pbRoundOffBig.
  ///
  /// In en, this message translates to:
  /// **'The round-off is too large. Check the item rates.'**
  String get pbRoundOffBig;

  /// No description provided for @pbMismatch.
  ///
  /// In en, this message translates to:
  /// **'The bill says {printed} but this comes to {total}. Check the items, GST, charges, discount and round-off.'**
  String pbMismatch(String printed, String total);

  /// No description provided for @pbNeedSupplier.
  ///
  /// In en, this message translates to:
  /// **'Choose a supplier to record payment.'**
  String get pbNeedSupplier;

  /// No description provided for @pbNeedPaid.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount paid now.'**
  String get pbNeedPaid;

  /// No description provided for @pbPaidCovers.
  ///
  /// In en, this message translates to:
  /// **'The amount paid covers the bill. Choose Paid in full.'**
  String get pbPaidCovers;

  /// No description provided for @pbDueEarly.
  ///
  /// In en, this message translates to:
  /// **'The due date is before the purchase date.'**
  String get pbDueEarly;

  /// No description provided for @pfBillNumber.
  ///
  /// In en, this message translates to:
  /// **'bill number'**
  String get pfBillNumber;

  /// No description provided for @pfBillDate.
  ///
  /// In en, this message translates to:
  /// **'bill date'**
  String get pfBillDate;

  /// No description provided for @pfFreight.
  ///
  /// In en, this message translates to:
  /// **'freight'**
  String get pfFreight;

  /// No description provided for @pfRoundOff.
  ///
  /// In en, this message translates to:
  /// **'round-off'**
  String get pfRoundOff;

  /// No description provided for @pfPrinted.
  ///
  /// In en, this message translates to:
  /// **'printed total'**
  String get pfPrinted;

  /// No description provided for @pfFree.
  ///
  /// In en, this message translates to:
  /// **'free quantity'**
  String get pfFree;

  /// No description provided for @pfPackSize.
  ///
  /// In en, this message translates to:
  /// **'how many in one box or pack'**
  String get pfPackSize;

  /// No description provided for @pfBatch.
  ///
  /// In en, this message translates to:
  /// **'batch'**
  String get pfBatch;

  /// No description provided for @pfExpiry.
  ///
  /// In en, this message translates to:
  /// **'expiry'**
  String get pfExpiry;

  /// No description provided for @pfQuantity.
  ///
  /// In en, this message translates to:
  /// **'quantity'**
  String get pfQuantity;

  /// No description provided for @pfRate.
  ///
  /// In en, this message translates to:
  /// **'rate'**
  String get pfRate;

  /// No description provided for @pfDiscount.
  ///
  /// In en, this message translates to:
  /// **'discount'**
  String get pfDiscount;

  /// No description provided for @brWhich.
  ///
  /// In en, this message translates to:
  /// **'Which item is this?'**
  String get brWhich;

  /// No description provided for @brNeedName.
  ///
  /// In en, this message translates to:
  /// **'Enter the item name'**
  String get brNeedName;

  /// No description provided for @brNameTaken.
  ///
  /// In en, this message translates to:
  /// **'You already have an item with this name. Tap Change to choose it.'**
  String get brNameTaken;

  /// No description provided for @brNeedPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter the selling price'**
  String get brNeedPrice;

  /// No description provided for @brNeedUnit.
  ///
  /// In en, this message translates to:
  /// **'Enter the unit'**
  String get brNeedUnit;

  /// No description provided for @brNeedPack.
  ///
  /// In en, this message translates to:
  /// **'Say how many are in one'**
  String get brNeedPack;

  /// No description provided for @brLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this bill?'**
  String get brLeaveTitle;

  /// No description provided for @brLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was added. To use this bill later, its photo has to be read again.'**
  String get brLeaveBody;

  /// No description provided for @brStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get brStay;

  /// No description provided for @brTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the items'**
  String get brTitle;

  /// No description provided for @brWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} still to answer'**
  String brWaiting(int count);

  /// No description provided for @brAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 item to the purchase} other{Add {count} items to the purchase}}'**
  String brAdd(int count);

  /// No description provided for @brIntro.
  ///
  /// In en, this message translates to:
  /// **'Storely Stocker can read a bill wrongly. Say which item each line is. Storely then checks the amounts and marks what you should look at.'**
  String get brIntro;

  /// No description provided for @brFrom.
  ///
  /// In en, this message translates to:
  /// **'Bill from “{name}”'**
  String brFrom(String name);

  /// No description provided for @brOnPurchase.
  ///
  /// In en, this message translates to:
  /// **'Supplier on this purchase: {name}'**
  String brOnPurchase(String name);

  /// No description provided for @brAddSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” as a new supplier'**
  String brAddSupplier(String name);

  /// No description provided for @brShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} lines'**
  String brShowAll(int count);

  /// No description provided for @brOnBill.
  ///
  /// In en, this message translates to:
  /// **'On the bill'**
  String get brOnBill;

  /// No description provided for @brNoName.
  ///
  /// In en, this message translates to:
  /// **'Name not readable'**
  String get brNoName;

  /// No description provided for @brLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Left out of this purchase'**
  String get brLeftOut;

  /// No description provided for @brYourItem.
  ///
  /// In en, this message translates to:
  /// **'Your item: {name}'**
  String brYourItem(String name);

  /// No description provided for @brNewForShop.
  ///
  /// In en, this message translates to:
  /// **'New item for your shop'**
  String get brNewForShop;

  /// No description provided for @brItemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get brItemName;

  /// No description provided for @brSameNew.
  ///
  /// In en, this message translates to:
  /// **'Same new item as above'**
  String get brSameNew;

  /// No description provided for @brPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price (₹)'**
  String get brPrice;

  /// No description provided for @brUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit, such as pcs or kg'**
  String get brUnit;

  /// No description provided for @brInOne.
  ///
  /// In en, this message translates to:
  /// **'{unit} in one {pack}'**
  String brInOne(String unit, String pack);

  /// No description provided for @brInOneHelp.
  ///
  /// In en, this message translates to:
  /// **'Stock counts {unit}. Enter 1 if the bill counts {unit} too.'**
  String brInOneHelp(String unit);

  /// No description provided for @brChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get brChange;

  /// No description provided for @brAnother.
  ///
  /// In en, this message translates to:
  /// **'Another item'**
  String get brAnother;

  /// No description provided for @brPutBack.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get brPutBack;

  /// No description provided for @brLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get brLeaveOut;

  /// No description provided for @brSearch.
  ///
  /// In en, this message translates to:
  /// **'Search your items'**
  String get brSearch;

  /// No description provided for @brNewNamed.
  ///
  /// In en, this message translates to:
  /// **'New item “{name}”'**
  String brNewNamed(String name);

  /// No description provided for @irRowLimit.
  ///
  /// In en, this message translates to:
  /// **'Row number exceeds 2020. Split the file or exclude this row.'**
  String get irRowLimit;

  /// No description provided for @irExclude.
  ///
  /// In en, this message translates to:
  /// **'{problem} Exclude this row or fix the file.'**
  String irExclude(String problem);

  /// No description provided for @irConflict.
  ///
  /// In en, this message translates to:
  /// **'Code and barcode point to different products. Fix the file or exclude this row.'**
  String get irConflict;

  /// No description provided for @irChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose an existing product or create a new product.'**
  String get irChoose;

  /// No description provided for @irTracked.
  ///
  /// In en, this message translates to:
  /// **'Choose a tracked product.'**
  String get irTracked;

  /// No description provided for @irDiffers.
  ///
  /// In en, this message translates to:
  /// **'Code or barcode differs from this product. Correct the file or create a different product.'**
  String get irDiffers;

  /// No description provided for @irConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert quantity to {unit} in the file before importing.'**
  String irConvert(String unit);

  /// No description provided for @irBelongs.
  ///
  /// In en, this message translates to:
  /// **'This code or barcode already belongs to a product. Select it or fix the file.'**
  String get irBelongs;

  /// No description provided for @irNumbers.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive quantity and a non-negative unit cost.'**
  String get irNumbers;

  /// No description provided for @irDecimals.
  ///
  /// In en, this message translates to:
  /// **'Use non-negative numbers with up to four decimal places.'**
  String get irDecimals;

  /// No description provided for @irCreate.
  ///
  /// In en, this message translates to:
  /// **'Create new product'**
  String get irCreate;

  /// No description provided for @irExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing: {name} · {code}'**
  String irExisting(String name, String code);

  /// No description provided for @irNoCode.
  ///
  /// In en, this message translates to:
  /// **'no code'**
  String get irNoCode;

  /// No description provided for @irSameAs.
  ///
  /// In en, this message translates to:
  /// **'Same new product as row {number}: {name}'**
  String irSameAs(int number, String name);

  /// No description provided for @irLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked product: {name}'**
  String irLinked(String name);

  /// No description provided for @irSelectOne.
  ///
  /// In en, this message translates to:
  /// **'Select at least one valid row.'**
  String get irSelectOne;

  /// No description provided for @irReviewRow.
  ///
  /// In en, this message translates to:
  /// **'Review row {number} before adding.'**
  String irReviewRow(int number);

  /// No description provided for @irConfirmRepeat.
  ///
  /// In en, this message translates to:
  /// **'Confirm that this is an intentional repeat.'**
  String get irConfirmRepeat;

  /// No description provided for @irIdentical.
  ///
  /// In en, this message translates to:
  /// **'Rows linked to one new product must have identical product details. Fix the file or choose separate products.'**
  String get irIdentical;

  /// No description provided for @irTitle.
  ///
  /// In en, this message translates to:
  /// **'Review purchase file'**
  String get irTitle;

  /// No description provided for @irOwners.
  ///
  /// In en, this message translates to:
  /// **'Purchase review is available to owners and admins.'**
  String get irOwners;

  /// No description provided for @irIntro.
  ///
  /// In en, this message translates to:
  /// **'Review every row. Name matches need your choice. Existing products keep their pricing rules.'**
  String get irIntro;

  /// No description provided for @irRemember.
  ///
  /// In en, this message translates to:
  /// **'Your choices are saved after you add the reviewed rows. Storely remembers which item each supplier name means.'**
  String get irRemember;

  /// No description provided for @irMaybe.
  ///
  /// In en, this message translates to:
  /// **'This file may already be recorded'**
  String get irMaybe;

  /// No description provided for @irMaybeHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm only if this is another real purchase.'**
  String get irMaybeHint;

  /// No description provided for @irRow.
  ///
  /// In en, this message translates to:
  /// **'Row {number}: {name}'**
  String irRow(int number, String name);

  /// No description provided for @irInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid row'**
  String get irInvalid;

  /// No description provided for @irIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get irIncluded;

  /// No description provided for @irExcluded.
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get irExcluded;

  /// No description provided for @irMatch.
  ///
  /// In en, this message translates to:
  /// **'Product match'**
  String get irMatch;

  /// No description provided for @irChooseHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a product'**
  String get irChooseHint;

  /// No description provided for @irUnitCost.
  ///
  /// In en, this message translates to:
  /// **'Unit cost'**
  String get irUnitCost;

  /// No description provided for @irLineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total: {amount}'**
  String irLineTotal(String amount);

  /// No description provided for @irBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch: {number}'**
  String irBatch(String number);

  /// No description provided for @irExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry: {date}'**
  String irExpiry(String date);

  /// No description provided for @irAdd.
  ///
  /// In en, this message translates to:
  /// **'Add reviewed rows'**
  String get irAdd;

  /// No description provided for @errGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errGeneric;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet and try again.'**
  String get errNetwork;

  /// No description provided for @askHeldTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete held bill?'**
  String get askHeldTitle;

  /// No description provided for @askHeldBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and its items will be lost.'**
  String askHeldBody(String name);

  /// No description provided for @askHandoffTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this cart?'**
  String get askHandoffTitle;

  /// No description provided for @askInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this invite?'**
  String get askInviteTitle;

  /// No description provided for @askInviteBody.
  ///
  /// In en, this message translates to:
  /// **'{email} will not be able to join your shop with it.'**
  String askInviteBody(String email);

  /// No description provided for @askInviteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep invite'**
  String get askInviteKeep;

  /// No description provided for @askInviteAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel invite'**
  String get askInviteAction;

  /// No description provided for @askFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String askFieldTitle(String name);

  /// No description provided for @askFieldBody.
  ///
  /// In en, this message translates to:
  /// **'What you filled in this field will no longer show for any party.'**
  String get askFieldBody;

  /// No description provided for @askPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this price?'**
  String get askPriceTitle;

  /// No description provided for @askPriceBody.
  ///
  /// In en, this message translates to:
  /// **'{party} will be billed the normal price for {item}.'**
  String askPriceBody(String party, String item);

  /// No description provided for @askPriceAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get askPriceAction;

  /// No description provided for @askUnitBody.
  ///
  /// In en, this message translates to:
  /// **'You can add this unit again later.'**
  String get askUnitBody;

  /// No description provided for @askLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get askLeaveTitle;

  /// No description provided for @askPartyLeave.
  ///
  /// In en, this message translates to:
  /// **'What you entered for this party is not saved yet.'**
  String get askPartyLeave;

  /// No description provided for @inviteBadEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a full email address, such as name@gmail.com'**
  String get inviteBadEmail;

  /// No description provided for @spayYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get spayYouOwe;

  /// No description provided for @spayWaiting.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid, waiting to sync'**
  String spayWaiting(String amount);

  /// No description provided for @profitTitle.
  ///
  /// In en, this message translates to:
  /// **'{bill} Profit'**
  String profitTitle(String bill);

  /// No description provided for @profitSales.
  ///
  /// In en, this message translates to:
  /// **'Sales (after discount)'**
  String get profitSales;

  /// No description provided for @profitCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get profitCost;

  /// No description provided for @profitGross.
  ///
  /// In en, this message translates to:
  /// **'Gross Profit'**
  String get profitGross;

  /// No description provided for @profitLoss.
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get profitLoss;

  /// No description provided for @profitNet.
  ///
  /// In en, this message translates to:
  /// **'Net Profit'**
  String get profitNet;

  /// No description provided for @profitNetLoss.
  ///
  /// In en, this message translates to:
  /// **'Net Loss'**
  String get profitNetLoss;

  /// No description provided for @profitCommissionPercent.
  ///
  /// In en, this message translates to:
  /// **'Partner Commission %'**
  String get profitCommissionPercent;

  /// No description provided for @profitCommission.
  ///
  /// In en, this message translates to:
  /// **'Commission Payable'**
  String get profitCommission;

  /// No description provided for @profitSave.
  ///
  /// In en, this message translates to:
  /// **'Save Commission'**
  String get profitSave;

  /// No description provided for @profitSaved.
  ///
  /// In en, this message translates to:
  /// **'Commission saved for this bill'**
  String get profitSaved;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Bills, stock and dues for your shop'**
  String get aboutTagline;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutGoodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get aboutGoodToKnow;

  /// No description provided for @aboutOffline.
  ///
  /// In en, this message translates to:
  /// **'Owners can make bills without internet.'**
  String get aboutOffline;

  /// No description provided for @aboutBackup.
  ///
  /// In en, this message translates to:
  /// **'Free backs up 100 items and 500 bills online. Premium backs up more.'**
  String get aboutBackup;

  /// No description provided for @aboutData.
  ///
  /// In en, this message translates to:
  /// **'Your shop data stays yours.'**
  String get aboutData;

  /// No description provided for @partyBalanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Bal {amount}'**
  String partyBalanceAfter(String amount);

  /// No description provided for @labelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Labels per item'**
  String get labelsTitle;

  /// No description provided for @labelsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 label} other{{count} labels}}'**
  String labelsCount(int count);

  /// No description provided for @labelsItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String labelsItems(int count);

  /// No description provided for @labelsPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}} · tap to choose items and copies'**
  String labelsPages(int count);

  /// No description provided for @labelsCopiesOf.
  ///
  /// In en, this message translates to:
  /// **'Labels for {item}'**
  String labelsCopiesOf(String item);

  /// No description provided for @labelsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get labelsSearch;

  /// No description provided for @labelsOneEach.
  ///
  /// In en, this message translates to:
  /// **'1 each'**
  String get labelsOneEach;

  /// No description provided for @labelsMatchStock.
  ///
  /// In en, this message translates to:
  /// **'Match stock'**
  String get labelsMatchStock;

  /// No description provided for @labelsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get labelsNone;

  /// No description provided for @labelsFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get labelsFewer;

  /// No description provided for @labelsMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get labelsMore;

  /// No description provided for @labelsInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock: {quantity}'**
  String labelsInStock(String quantity);

  /// No description provided for @labelsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get labelsDone;

  /// No description provided for @staffPeople.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String staffPeople(int count);

  /// No description provided for @staffWaitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more waiting to join} other{{count} more waiting to join}}'**
  String staffWaitingCount(int count);

  /// No description provided for @staffHeroHint.
  ///
  /// In en, this message translates to:
  /// **'They bill from their own phones'**
  String get staffHeroHint;

  /// No description provided for @staffManagers.
  ///
  /// In en, this message translates to:
  /// **'Owner and admins'**
  String get staffManagers;

  /// No description provided for @staffNone.
  ///
  /// In en, this message translates to:
  /// **'No staff yet. Add the people who make bills in your shop.'**
  String get staffNone;

  /// No description provided for @staffWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to join'**
  String get staffWaiting;

  /// No description provided for @staffYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String staffYou(String name);

  /// No description provided for @staffSent.
  ///
  /// In en, this message translates to:
  /// **'sent {date}'**
  String staffSent(String date);

  /// No description provided for @staffJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String staffJoined(String date);

  /// No description provided for @staffWhatCanDo.
  ///
  /// In en, this message translates to:
  /// **'What can they do?'**
  String get staffWhatCanDo;

  /// No description provided for @staffEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'They sign in to Storely with this Google account on their own phone and join your shop.'**
  String get staffEmailHelp;

  /// No description provided for @staffSend.
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get staffSend;

  /// No description provided for @staffInvited.
  ///
  /// In en, this message translates to:
  /// **'Invitation saved for {email}'**
  String staffInvited(String email);

  /// No description provided for @staffInviteCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invitation cancelled'**
  String get staffInviteCancelled;

  /// No description provided for @staffRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from shop'**
  String get staffRemoveAction;

  /// No description provided for @staffRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String staffRemoveTitle(String name);

  /// No description provided for @staffRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They can no longer open your shop. Bills they made stay.'**
  String get staffRemoveBody;

  /// No description provided for @staffRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String staffRemoved(String name);

  /// No description provided for @staffRoleSaved.
  ///
  /// In en, this message translates to:
  /// **'{name} is now {role}'**
  String staffRoleSaved(String name, String role);

  /// No description provided for @jobAskOwner.
  ///
  /// In en, this message translates to:
  /// **'Ask the shop owner'**
  String get jobAskOwner;

  /// No description provided for @jobAskOwnerHint.
  ///
  /// In en, this message translates to:
  /// **'This is not part of your work in this shop. The owner can allow it from Staff.'**
  String get jobAskOwnerHint;

  /// No description provided for @jobBilling.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get jobBilling;

  /// No description provided for @jobBillingHint.
  ///
  /// In en, this message translates to:
  /// **'Make bills, take payments'**
  String get jobBillingHint;

  /// No description provided for @jobItems.
  ///
  /// In en, this message translates to:
  /// **'Items and stock'**
  String get jobItems;

  /// No description provided for @jobItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Add and change items'**
  String get jobItemsHint;

  /// No description provided for @jobPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get jobPurchases;

  /// No description provided for @jobPurchasesHint.
  ///
  /// In en, this message translates to:
  /// **'Add supplier bills, see cost'**
  String get jobPurchasesHint;

  /// No description provided for @jobReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get jobReturns;

  /// No description provided for @jobReturnsHint.
  ///
  /// In en, this message translates to:
  /// **'Cancel bills, take returns'**
  String get jobReturnsHint;

  /// No description provided for @jobExpensesHint.
  ///
  /// In en, this message translates to:
  /// **'Add shop expenses'**
  String get jobExpensesHint;

  /// No description provided for @jobReportsHint.
  ///
  /// In en, this message translates to:
  /// **'See sales and profit'**
  String get jobReportsHint;

  /// No description provided for @staffPersonCan.
  ///
  /// In en, this message translates to:
  /// **'What can {name} do?'**
  String staffPersonCan(String name);

  /// No description provided for @staffAllowAll.
  ///
  /// In en, this message translates to:
  /// **'Allow all'**
  String get staffAllowAll;

  /// No description provided for @staffLookUp.
  ///
  /// In en, this message translates to:
  /// **'All staff can look up items and customers.'**
  String get staffLookUp;

  /// No description provided for @staffOwnerAllows.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can allow more.'**
  String get staffOwnerAllows;

  /// No description provided for @staffTabPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get staffTabPeople;

  /// No description provided for @staffTabJobs.
  ///
  /// In en, this message translates to:
  /// **'Who can do what'**
  String get staffTabJobs;

  /// No description provided for @staffOwnerAll.
  ///
  /// In en, this message translates to:
  /// **'The owner can do everything.'**
  String get staffOwnerAll;

  /// No description provided for @staffTapPerson.
  ///
  /// In en, this message translates to:
  /// **'Tap a person to change what they can do.'**
  String get staffTapPerson;

  /// No description provided for @staffLeave.
  ///
  /// In en, this message translates to:
  /// **'What you changed on this page is not saved.'**
  String get staffLeave;

  /// No description provided for @staffJobsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved what {name} can do'**
  String staffJobsSaved(String name);

  /// No description provided for @adminCanAll.
  ///
  /// In en, this message translates to:
  /// **'Admins can do everything staff can, change shop settings and add staff.'**
  String get adminCanAll;

  /// No description provided for @staffMakeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get staffMakeAdmin;

  /// No description provided for @staffMakeAdminTitle.
  ///
  /// In en, this message translates to:
  /// **'Make {name} an admin?'**
  String staffMakeAdminTitle(String name);

  /// No description provided for @staffMakeStaff.
  ///
  /// In en, this message translates to:
  /// **'Make staff'**
  String get staffMakeStaff;

  /// No description provided for @staffMakeStaffTitle.
  ///
  /// In en, this message translates to:
  /// **'Make {name} staff?'**
  String staffMakeStaffTitle(String name);

  /// No description provided for @staffMakeStaffBody.
  ///
  /// In en, this message translates to:
  /// **'They can then only make bills. You can allow more on their page.'**
  String get staffMakeStaffBody;

  /// No description provided for @caFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Files for your CA'**
  String get caFilesTitle;

  /// No description provided for @caFilesHint.
  ///
  /// In en, this message translates to:
  /// **'GST, sales, purchases and accounts for one month'**
  String get caFilesHint;

  /// No description provided for @caFixTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix before you send'**
  String get caFixTitle;

  /// No description provided for @caFix.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get caFix;

  /// No description provided for @caNoHsn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item sold without an HSN code} other{{count} items sold without an HSN code}}'**
  String caNoHsn(int count);

  /// No description provided for @caNoGstin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 supplier bill has no GSTIN} other{{count} supplier bills have no GSTIN}}'**
  String caNoGstin(int count);

  /// No description provided for @caFixItems.
  ///
  /// In en, this message translates to:
  /// **'Items without an HSN code'**
  String get caFixItems;

  /// No description provided for @caFixSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers without a GSTIN'**
  String get caFixSuppliers;

  /// No description provided for @caOneOff.
  ///
  /// In en, this message translates to:
  /// **'Typed on a bill, so there is no item to edit'**
  String get caOneOff;

  /// No description provided for @caAllFixed.
  ///
  /// In en, this message translates to:
  /// **'All fixed'**
  String get caAllFixed;

  /// No description provided for @caAllFixedHint.
  ///
  /// In en, this message translates to:
  /// **'The files will use the new details.'**
  String get caAllFixedHint;

  /// No description provided for @caMonthOpen.
  ///
  /// In en, this message translates to:
  /// **'This month is not over. The files show it up to today.'**
  String get caMonthOpen;

  /// No description provided for @caGst.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get caGst;

  /// No description provided for @caGstOff.
  ///
  /// In en, this message translates to:
  /// **'GST files are for shops on the regular GST scheme. Set yours in More, then Store Profile.'**
  String get caGstOff;

  /// No description provided for @caAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get caAccounts;

  /// No description provided for @caOptional.
  ///
  /// In en, this message translates to:
  /// **'If your CA asks'**
  String get caOptional;

  /// No description provided for @caGstSummary.
  ///
  /// In en, this message translates to:
  /// **'GST summary for GSTR-3B'**
  String get caGstSummary;

  /// No description provided for @caGstSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Excel · tax on sales and purchases'**
  String get caGstSummaryHint;

  /// No description provided for @caGstSummarySales.
  ///
  /// In en, this message translates to:
  /// **'Excel · tax on sales'**
  String get caGstSummarySales;

  /// No description provided for @caSales.
  ///
  /// In en, this message translates to:
  /// **'Sales and returns'**
  String get caSales;

  /// No description provided for @caBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill} other{{count} bills}}'**
  String caBills(int count);

  /// No description provided for @caReturns.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 return} other{{count} returns}}'**
  String caReturns(int count);

  /// No description provided for @caPurchases.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 supplier bill} other{{count} supplier bills}}'**
  String caPurchases(int count);

  /// No description provided for @caExpenses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 expense} other{{count} expenses}}'**
  String caExpenses(int count);

  /// No description provided for @caMoney.
  ///
  /// In en, this message translates to:
  /// **'Money in and out'**
  String get caMoney;

  /// No description provided for @caMoneyHint.
  ///
  /// In en, this message translates to:
  /// **'Excel · cash, UPI, card, bank'**
  String get caMoneyHint;

  /// No description provided for @caBalances.
  ///
  /// In en, this message translates to:
  /// **'To collect and to pay'**
  String get caBalances;

  /// No description provided for @caBalancesHint.
  ///
  /// In en, this message translates to:
  /// **'Excel · balance of each party'**
  String get caBalancesHint;

  /// No description provided for @caStock.
  ///
  /// In en, this message translates to:
  /// **'Closing stock'**
  String get caStock;

  /// No description provided for @caStockHint.
  ///
  /// In en, this message translates to:
  /// **'Excel · value at today\'s cost price'**
  String get caStockHint;

  /// No description provided for @caAllBills.
  ///
  /// In en, this message translates to:
  /// **'All bills as PDF'**
  String get caAllBills;

  /// No description provided for @caAllBillsHint.
  ///
  /// In en, this message translates to:
  /// **'Larger file · {bills}'**
  String caAllBillsHint(String bills);

  /// No description provided for @caShare.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Share 1 file with your CA} other{Share {count} files with your CA}}'**
  String caShare(int count);

  /// No description provided for @caPick.
  ///
  /// In en, this message translates to:
  /// **'Choose files to share'**
  String get caPick;

  /// No description provided for @caMaking.
  ///
  /// In en, this message translates to:
  /// **'Making the files…'**
  String get caMaking;

  /// No description provided for @caFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not make the files: {error}'**
  String caFailed(String error);

  /// No description provided for @caNoPurchases.
  ///
  /// In en, this message translates to:
  /// **'Supplier bills and payments are left out, because your work here does not include purchases.'**
  String get caNoPurchases;

  /// No description provided for @purReturnGstAuto.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to use the GST from the bill.'**
  String get purReturnGstAuto;

  /// No description provided for @purReturnWorking.
  ///
  /// In en, this message translates to:
  /// **'Working out the total…'**
  String get purReturnWorking;

  /// No description provided for @purReturnItemsValue.
  ///
  /// In en, this message translates to:
  /// **'Items value'**
  String get purReturnItemsValue;

  /// No description provided for @purReturnDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount and round-off'**
  String get purReturnDiscount;

  /// No description provided for @dayBookSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get dayBookSuppliers;

  /// No description provided for @dayBookSupplierPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid to supplier'**
  String get dayBookSupplierPaid;

  /// No description provided for @dayBookSupplierRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund from supplier'**
  String get dayBookSupplierRefund;

  /// No description provided for @dayBookNoSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Money paid to suppliers is not counted here, because your work does not include purchases.'**
  String get dayBookNoSuppliers;

  /// No description provided for @syncWaitingJob.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to sync. Ask the owner to turn on {job} for you.'**
  String syncWaitingJob(int count, String job);

  /// No description provided for @syncAskOwner.
  ///
  /// In en, this message translates to:
  /// **'{records}: ask the owner to turn on {job} for you. They stay on this phone and upload after that.'**
  String syncAskOwner(String records, String job);

  /// No description provided for @caCess.
  ///
  /// In en, this message translates to:
  /// **'Some bills this month have cess. The GSTR-1 file leaves cess out, so ask your CA to add it. The GST summary shows it.'**
  String get caCess;

  /// No description provided for @updateAskTitle.
  ///
  /// In en, this message translates to:
  /// **'A new Storely is ready'**
  String get updateAskTitle;

  /// No description provided for @updateMustTitle.
  ///
  /// In en, this message translates to:
  /// **'Please update Storely'**
  String get updateMustTitle;

  /// No description provided for @updateMustDetail.
  ///
  /// In en, this message translates to:
  /// **'You can keep making bills. They stay on this phone and sync after you update.'**
  String get updateMustDetail;

  /// No description provided for @updateAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateAction;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateKeepBilling.
  ///
  /// In en, this message translates to:
  /// **'Keep billing for now'**
  String get updateKeepBilling;

  /// No description provided for @updateSyncPaused.
  ///
  /// In en, this message translates to:
  /// **'Update Storely to sync again'**
  String get updateSyncPaused;

  /// No description provided for @updateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Play Store. Open it and search for Storely.'**
  String get updateOpenFailed;

  /// No description provided for @appMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Storely is under maintenance. You can keep billing.'**
  String get appMaintenance;

  /// No description provided for @appNoticeClose.
  ///
  /// In en, this message translates to:
  /// **'Close notice'**
  String get appNoticeClose;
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
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'hi':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppLocalizationsHiLatn();
        }
        break;
      }
  }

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

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navProducts => 'Items';

  @override
  String get navBills => 'Bills';

  @override
  String get billsTitle => 'Invoices & Bills';

  @override
  String get navParties => 'Parties';

  @override
  String get navStore => 'Store';

  @override
  String get navScan => 'Scan';

  @override
  String get navStartABill => 'Start a bill';

  @override
  String get navSpeakABill => 'Speak a bill';

  @override
  String get navComingSoon => 'Coming soon';

  @override
  String get navNewBillHint => 'New Bill, long press for more options';

  @override
  String get navDraftWaiting => 'A draft bill is waiting';

  @override
  String get addProduct => 'Add Item';

  @override
  String get labels => 'Labels';

  @override
  String get reports => 'Reports';

  @override
  String get workspace => 'Workspace';

  @override
  String get customers => 'Customers';

  @override
  String get suppliers => 'Suppliers';

  @override
  String get pricing => 'Pricing';

  @override
  String get expenses => 'Expenses';

  @override
  String get unpaidBills => 'Unpaid Bills';

  @override
  String get needsAttention => 'Needs Attention';

  @override
  String get viewAll => 'View All →';

  @override
  String get products => 'Items';

  @override
  String get searchItems => 'Search items...';

  @override
  String get notifications => 'Notifications';

  @override
  String get addItems => 'Add items';

  @override
  String get holdBill => 'Hold bill';

  @override
  String get discard => 'Discard';

  @override
  String get undo => 'Undo';

  @override
  String get customerName => 'Customer name';

  @override
  String get discountPercent => 'Discount percentage';

  @override
  String get amountReceived => 'Amount received';

  @override
  String get generateBill => 'Generate Bill';

  @override
  String get grandTotal => 'Grand Total';

  @override
  String get items => 'Items';

  @override
  String get received => 'Received';

  @override
  String get balance => 'Balance';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get txnIdOptional => 'Transaction ID (optional)';

  @override
  String get billCreated => 'Bill Created!';

  @override
  String get printReceipt => 'Print receipt';

  @override
  String get sharePdf => 'Share PDF (WhatsApp, print…)';

  @override
  String get newBill => 'New Bill';

  @override
  String get createBill => 'Create Bill';

  @override
  String get noBillsYet => 'No bills yet';

  @override
  String get createFirstBill => 'Create your first bill to get started';

  @override
  String get searchBills => 'Search bills...';

  @override
  String get active => 'Active';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get duplicateAsNew => 'Duplicate as New';

  @override
  String get history => 'History';

  @override
  String get cancel => 'Cancel';

  @override
  String get edit => 'Edit';

  @override
  String get returnItems => 'Return';

  @override
  String get markPaid => 'Mark Paid';

  @override
  String get markUnpaid => 'Mark Unpaid';

  @override
  String get recordPayment => 'Record Payment';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get print => 'Print';

  @override
  String get share => 'Share';

  @override
  String get viewProfit => 'View Profit';

  @override
  String get paid => 'Paid';

  @override
  String get partial => 'Partial';

  @override
  String get unpaid => 'Unpaid';

  @override
  String get cash => 'Cash';

  @override
  String get online => 'Online';

  @override
  String get creditNote => 'Credit note';

  @override
  String get waitingToSync => 'Saved on this phone · waiting to sync';

  @override
  String get unit => 'Unit';

  @override
  String get optional => 'Optional';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get trackStock => 'Track stock';

  @override
  String get save => 'Save';

  @override
  String get lowStock => 'Low';

  @override
  String get outOfStock => 'Out';

  @override
  String get more => 'More';

  @override
  String get adjustStock => 'Adjust stock';

  @override
  String get delete => 'Delete';

  @override
  String get language => 'Language';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get allBillsPaid => 'All bills are paid!';

  @override
  String get walkIn => 'Walk-in';

  @override
  String get search => 'Search';

  @override
  String get createBillInvoice => 'Create Bill / Invoice';

  @override
  String get billEntryCreated =>
      'Use Create Bill / Invoice to search or scan item labels.';

  @override
  String get billItemSearchHelp =>
      'Search by item name, code, barcode, HSN, or category.';

  @override
  String get duplicateBill => 'Duplicate Bill';

  @override
  String get clear => 'Clear';

  @override
  String get total => 'Total';

  @override
  String get bill => 'Bill';

  @override
  String get keepBilling => 'Keep Billing';

  @override
  String get noItemsYet => 'No items added yet';

  @override
  String get itemAdded => 'Item added!';

  @override
  String get addProductsFirst => 'Add items first';

  @override
  String get noMatchingProducts => 'No matching items';

  @override
  String get heldBills => 'Held bills';

  @override
  String get noHeldBills => 'No held bills';

  @override
  String get done => 'Done';

  @override
  String get searchItemsBtn => 'Search items';

  @override
  String heldCount(int count) {
    return 'Held ($count)';
  }

  @override
  String get customerGstin => 'Customer GSTIN';

  @override
  String get legalName => 'Legal business name';

  @override
  String get tradeNameOpt => 'Trade name (optional)';

  @override
  String get businessAddress => 'Business address';

  @override
  String get placeOfSupplyCode => 'Place of supply state code';

  @override
  String get startFresh => 'Start Fresh';

  @override
  String get shopName => 'Store Name';

  @override
  String get required => 'Required';

  @override
  String get continueLabel => 'Continue';

  @override
  String get addSampleProducts => 'Add a few sample items';

  @override
  String get sampleProductsHint =>
      'Try billing straight away. Delete them any time.';

  @override
  String get bsTitle => 'Invoice design & number';

  @override
  String get bsSave => 'Save invoice settings';

  @override
  String get bsSaving => 'Saving...';

  @override
  String get bsPreview => 'Preview';

  @override
  String get bsFullScreen => 'Full screen';

  @override
  String get bsPreviewUnavailable => 'Preview unavailable';

  @override
  String bsPageOf(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get bsDiscardTitle => 'Discard changes?';

  @override
  String get bsDiscardBody =>
      'Your invoice settings changes are not saved yet.';

  @override
  String get bsKeepEditing => 'Keep editing';

  @override
  String get bsImageTooLarge => 'Image must be below 400 KB';

  @override
  String get bsDesign => 'Design';

  @override
  String get bsDesignHint => 'Paper and invoice template';

  @override
  String get bsDesignThermalHint => 'Receipt printer roll and receipt style';

  @override
  String get bsPaperA4 => 'A4';

  @override
  String get bsPaperA5 => 'A5';

  @override
  String get bsPaperThermal => 'Thermal';

  @override
  String get bsRollWidth => 'Roll width';

  @override
  String get bsThemeColor => 'Theme colour';

  @override
  String get bsColorDefault => 'Default';

  @override
  String get bsColorCustom => 'Custom';

  @override
  String get bsColorCustomTitle => 'Custom colour';

  @override
  String get bsColorHex => 'Hex colour';

  @override
  String get bsColorHexProblem => 'Enter 6 hex digits, like 1F3A5F';

  @override
  String get bsColorHue => 'Hue';

  @override
  String get bsColorUse => 'Use colour';

  @override
  String get bsInvoiceNumbering => 'Invoice number';

  @override
  String get bsNextInvoice => 'Next invoice';

  @override
  String get bsPrefix => 'Prefix';

  @override
  String get bsPrefixChars => 'Use only letters, numbers and \"-\"';

  @override
  String get bsNextNumber => 'Next number';

  @override
  String get bsNextNumberProblem => 'Next invoice number must be 1 or more';

  @override
  String get bsResetYearly => 'Reset every financial year';

  @override
  String get bsResetYearlyHint => 'Numbers start again at 1 on 1 April';

  @override
  String bsCustomPattern(String pattern) {
    return 'Custom pattern in use: $pattern. Change it under Advanced.';
  }

  @override
  String get bsUseSimpleFormat => 'Use simple format';

  @override
  String get bsAdvanced => 'Advanced';

  @override
  String get bsAdvancedHint => 'Pattern, digits, reset and series name';

  @override
  String get bsSeriesName => 'Series name';

  @override
  String get bsPattern => 'Bill number pattern';

  @override
  String bsPatternTokens(String tokens) {
    return 'Tokens: $tokens';
  }

  @override
  String get bsSequenceDigits => 'Sequence digits';

  @override
  String get bsReset => 'Reset';

  @override
  String get bsResetDaily => 'Daily';

  @override
  String get bsResetMonthly => 'Monthly';

  @override
  String get bsResetFinancialYear => 'Financial year';

  @override
  String get bsResetNever => 'Never';

  @override
  String get bsDeviceNote =>
      'On a second phone a letter is added before the number (INV/2627/B0001), so two phones never issue the same number. GST allows 16 characters.';

  @override
  String get bsBusinessDetails => 'Business details';

  @override
  String get bsShopLogo => 'Store logo';

  @override
  String get bsShopName => 'Store name';

  @override
  String get bsShopAddress => 'Store address';

  @override
  String get bsShopPhone => 'Store phone';

  @override
  String get bsShopEmail => 'Store email';

  @override
  String get bsShopGstin => 'Store GSTIN';

  @override
  String get bsSignature => 'Signature';

  @override
  String get bsImageAdded => 'Image added';

  @override
  String get bsImageNone => 'No image yet';

  @override
  String get bsImageChoose => 'Choose image';

  @override
  String get bsImageChange => 'Change image';

  @override
  String get bsImageRemove => 'Remove';

  @override
  String get bsPartyDetails => 'Party details';

  @override
  String get bsCustomerName => 'Customer name';

  @override
  String get bsCustomerPhone => 'Customer phone';

  @override
  String get bsCustomerAddress => 'Customer address';

  @override
  String get bsCustomerGstin => 'Customer GSTIN';

  @override
  String get bsLegalName => 'Legal business name';

  @override
  String get bsTradeName => 'Trade name';

  @override
  String get bsCustomerPlaceOfSupply => 'Customer place of supply';

  @override
  String get bsInvoiceInfo => 'Invoice details';

  @override
  String get bsInvoiceNumber => 'Invoice number';

  @override
  String get bsInvoiceDate => 'Invoice date';

  @override
  String get bsInvoicePlaceOfSupply => 'Place of supply';

  @override
  String get bsSupplyType => 'Supply type';

  @override
  String get bsItemColumns => 'Item columns';

  @override
  String get bsColSerial => 'Serial number';

  @override
  String get bsColItemName => 'Item name';

  @override
  String get bsColHsn => 'HSN';

  @override
  String get bsColQuantity => 'Quantity';

  @override
  String get bsColRate => 'Rate';

  @override
  String get bsColGstPercent => 'GST %';

  @override
  String get bsColGstAmount => 'GST amount';

  @override
  String get bsColAmount => 'Amount';

  @override
  String get bsTotalsTax => 'Totals & tax';

  @override
  String get bsSubtotal => 'Subtotal';

  @override
  String get bsDiscount => 'Discount';

  @override
  String get bsTaxableAmount => 'Taxable amount';

  @override
  String get bsCgstSgstIgst => 'CGST / SGST / IGST';

  @override
  String get bsGstTotal => 'GST total';

  @override
  String get bsGrandTotal => 'Grand total';

  @override
  String get bsGstBreakdown => 'GST breakdown';

  @override
  String get bsHsnSummary => 'HSN tax summary (GST bills)';

  @override
  String get bsAmountInWords => 'Amount in words';

  @override
  String get bsTaxInclusive => 'GST inclusive';

  @override
  String get bsTaxExclusive => 'GST exclusive';

  @override
  String get bsPayment => 'Payment';

  @override
  String get bsPaymentDetails => 'Payment details';

  @override
  String get bsPaymentDetailsHint => 'Paid, balance and payment mode';

  @override
  String get bsUpiQr => 'UPI QR on unpaid bills';

  @override
  String get bsUpiQrHint => 'A QR for the balance due';

  @override
  String get bsUpiId => 'UPI ID';

  @override
  String get bsUpiProblem => 'Enter a UPI ID like shopname@okicici';

  @override
  String get bsBankDetails => 'Bank details (optional)';

  @override
  String get bsBankDetailsHint => 'A/c name, A/c no, IFSC, Bank';

  @override
  String get bsFooter => 'Footer';

  @override
  String get bsShowTitle => 'Show invoice title';

  @override
  String get bsInvoiceTitle => 'Invoice title';

  @override
  String get bsInvoiceTitleHint =>
      'Keep TAX INVOICE to switch automatically to BILL OF SUPPLY or BILL when a bill has no GST';

  @override
  String get bsShowFooter => 'Show footer text';

  @override
  String get bsFooterText => 'Footer text';

  @override
  String get bsTerms => 'Terms & conditions';

  @override
  String get bsTermsHint => 'e.g. Goods once sold are exchanged within 7 days';

  @override
  String get bsPrint => 'Print';

  @override
  String get bsCopies => 'Copies';

  @override
  String get bsCopyLabels => 'Label copies';

  @override
  String get bsCopyLabelsHint =>
      'Original for Recipient, Duplicate for Transporter, Triplicate for Supplier. Shown when you print 2 or 3 copies.';

  @override
  String get ioButton => 'Invoice options';

  @override
  String get ioTitle => 'Invoice options';

  @override
  String get ioHint =>
      'For this bill only. Your saved invoice settings don\'t change.';

  @override
  String get ioPaper => 'Paper';

  @override
  String get ioDesign => 'Design';

  @override
  String get ioCopies => 'Copies';

  @override
  String get ioApply => 'Apply';

  @override
  String get ioUseSaved => 'Use saved settings';

  @override
  String ioSummary(String paper, String design, int copies) {
    String _temp0 = intl.Intl.pluralLogic(
      copies,
      locale: localeName,
      other: '$copies copies',
      one: '1 copy',
    );
    return '$paper · $design · $_temp0';
  }

  @override
  String get printDialogAction => 'Print (A4/A5 printer or Save as PDF)';

  @override
  String get printDialogHint => 'Opens the Android print dialog';

  @override
  String get printDialogFailed => 'Could not open the print dialog. Try again.';

  @override
  String get prTitle => 'Receipt printer';

  @override
  String get prConnection => 'Connection';

  @override
  String get prConnectionHint =>
      'This phone\'s printer. It is not synced to other devices.';

  @override
  String get prBluetooth => 'Bluetooth';

  @override
  String get prUsb => 'USB';

  @override
  String get prBluetoothHint =>
      'Pair the printer in Android Bluetooth settings first, then find it here.';

  @override
  String get prUsbHint =>
      'Connect the printer with a USB OTG cable and turn it on, then find it here.';

  @override
  String prPrintingTo(String name) {
    return 'Printing to $name';
  }

  @override
  String get prNotChosen => 'No printer chosen';

  @override
  String get prFind => 'Find printers';

  @override
  String get prNoBluetooth =>
      'No paired printers. Pair the printer in Android Bluetooth settings, then try again.';

  @override
  String get prNoUsb =>
      'No USB printer found. Check the OTG cable and that the printer is on.';

  @override
  String get prPaper => 'Paper';

  @override
  String get prPaper58 => '58 mm (2\")';

  @override
  String get prPaper80 => '80 mm (3\")';

  @override
  String get prStyle => 'Receipt style';

  @override
  String get prStyleHint =>
      'Saved in Invoice design & number, so every device prints the same style.';

  @override
  String get prStyleSaved => 'Receipt style saved.';

  @override
  String get prStyleFailed => 'Could not save the receipt style.';

  @override
  String get prTest => 'Test print';

  @override
  String get prTestSent => 'Test receipt sent.';

  @override
  String get prForget => 'Forget printer';

  @override
  String get prUnreachable => 'Printer not reachable. Try again.';

  @override
  String get homeLoadFailed => 'Could not load Home';

  @override
  String get billsLoadFailed => 'Could not load bills';

  @override
  String get billDetailLoadFailed => 'Could not load bill details';

  @override
  String get genericLoadFailed => 'Could not load this';

  @override
  String get tryAgainMessage => 'Your data is safe. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get details => 'Details';

  @override
  String get close => 'Close';

  @override
  String get actionFailed => 'Something went wrong. Please try again.';

  @override
  String get loadMore => 'Load more';

  @override
  String get noMatchingBills => 'No bills match your search';

  @override
  String get noCancelledBills => 'No cancelled bills';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get unpaidBillsSummary => 'Unpaid bills summary';

  @override
  String pendingBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pending bills',
      one: '1 pending bill',
    );
    return '$_temp0';
  }

  @override
  String get dueByCustomer => 'Due by customer';

  @override
  String get payments => 'Payments';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get cardPayment => 'Card';

  @override
  String get creditPayment => 'Credit';

  @override
  String get mixedPayment => 'Mixed payment';

  @override
  String get bankPayment => 'Bank transfer';

  @override
  String get howWasBillPaid => 'How was this bill paid?';

  @override
  String get markUnpaidQuestion => 'Mark as unpaid?';

  @override
  String markUnpaidWarning(String amount) {
    return 'This removes all recorded payments on this bill ($amount). Use this to correct a mistake.';
  }

  @override
  String get keepPaid => 'Keep paid';

  @override
  String get transactionId => 'Transaction ID';

  @override
  String get billPrintFailed => 'Printing failed. Try again.';

  @override
  String billCancelledOn(String date) {
    return 'Cancelled $date';
  }

  @override
  String billCancelReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get cancelBill => 'Cancel bill';

  @override
  String cancelBillQuestion(String billNumber) {
    return 'Cancel $billNumber? Stock and customer ledger will be reversed.';
  }

  @override
  String get keepBill => 'Keep bill';

  @override
  String get cancelReasonLabel => 'Reason';

  @override
  String get correctionRequired => 'Correction required';

  @override
  String againstInvoice(String billNumber) {
    return 'Against $billNumber';
  }

  @override
  String creditNoteIssued(String billNumber) {
    return 'Credit note $billNumber issued';
  }

  @override
  String get buyerDetailsUpdated => 'Buyer details updated';

  @override
  String get whatsappOpenFailed => 'Unable to open WhatsApp';

  @override
  String get cessAmount => 'Cess';

  @override
  String get skip => 'Skip';

  @override
  String get editBuyerDetails => 'Edit buyer details';

  @override
  String get editBuyerDetailsHint =>
      'Only buyer details can be changed. Items, amounts, and GST stay locked.';

  @override
  String get billNotesOptional => 'Notes (optional)';

  @override
  String get storeShopProfile => 'Store Profile';

  @override
  String get storeNoShopName => 'No store name';

  @override
  String get storeRoleOwner => 'Owner';

  @override
  String get storeRoleAdmin => 'Admin';

  @override
  String get storeRoleStaff => 'Staff';

  @override
  String get storeGstRegular => 'Regular';

  @override
  String get storeGstComposition => 'Composition';

  @override
  String get storeGstUnregistered => 'Not registered';

  @override
  String get storeGstRegularHint =>
      'Bills are TAX INVOICES with CGST/SGST or IGST';

  @override
  String get storeGstCompositionHint =>
      'Bills are BILLS OF SUPPLY with no tax. Purchase GST is included in cost';

  @override
  String get storeGstUnregisteredHint =>
      'Bills show no GST. Purchase GST is included in cost';

  @override
  String get storeGstinRequired =>
      'Add a GSTIN to mark the store as GST registered';

  @override
  String get storeGstinFirst => 'Add a GSTIN above first';

  @override
  String get storeInvalidEmail => 'Invalid email';

  @override
  String get storeSaveShop => 'Save';

  @override
  String get storeTaxPricing => 'Tax & pricing';

  @override
  String get storeCategories => 'Categories';

  @override
  String get storePurchases => 'Purchases';

  @override
  String get storeLowStock => 'Low-stock alert';

  @override
  String get storeMinimumStock => 'Minimum Stock';

  @override
  String get storeStockUnits => 'units';

  @override
  String get storeInvalidThreshold =>
      'Enter a value from 0 to 999999999 with up to 4 decimal places';

  @override
  String get storeAudit => 'Activity & audit';

  @override
  String get storeBackup => 'Backup & restore';

  @override
  String get storeAppSettings => 'App Settings';

  @override
  String get storeAppearanceLanguage => 'Appearance & language';

  @override
  String get storeSecurity => 'Security';

  @override
  String get storeTheme => 'Theme';

  @override
  String get storeThemeSystem => 'System';

  @override
  String get storeThemeLight => 'Light';

  @override
  String get storeThemeDark => 'Dark';

  @override
  String get storeLock => 'App Lock';

  @override
  String get storeLockActiveHint => 'Fingerprint or device lock is required.';

  @override
  String get storeLockInactiveHint =>
      'Use fingerprint, PIN, pattern, or passcode.';

  @override
  String get storeLockSetup =>
      'Set a device PIN, pattern, password, or biometric first.';

  @override
  String get storeLockEnable =>
      'Confirm your device lock to enable Storely App Lock';

  @override
  String get storeLockDisable =>
      'Confirm your device lock to turn off Storely App Lock';

  @override
  String get storeLockVerifyFailed =>
      'Unable to verify the device lock. Try again.';

  @override
  String get storeAccount => 'Account';

  @override
  String get storeSignIn => 'Log In';

  @override
  String get storeSignInHint => 'Log in to back up and sync your data';

  @override
  String get storeCloudSync => 'Cloud Backup & Sync';

  @override
  String get storeSyncing => 'Syncing…';

  @override
  String storeSyncLast(String time) {
    return 'Last synced $time';
  }

  @override
  String storeSyncPending(int count) {
    return '$count waiting';
  }

  @override
  String storeSyncConflicts(int count) {
    return '$count not synced';
  }

  @override
  String get storeSyncNow => 'Tap to sync now';

  @override
  String get storeFreePlanFull => 'Free plan full';

  @override
  String get storeOtherPhone => 'Another phone';

  @override
  String storeSyncHeldBack(int count) {
    return '$count on this phone only';
  }

  @override
  String get storeMembers => 'Staff';

  @override
  String get storeReportProblem => 'Report a problem';

  @override
  String get storeReportProblemHint =>
      'Send app details and recent errors to support';

  @override
  String get storeReportNote => 'What happened? (optional)';

  @override
  String get storeReportPrivacy =>
      'The report has the app version, Android version, record counts, sync status, conflicts and recent error logs. Storely does not intentionally include customer lists or bills, but please review it before sharing because error text may occasionally contain details from a failed record.';

  @override
  String get storeShareReport => 'Share report';

  @override
  String get storePrivacy => 'Privacy policy';

  @override
  String get storeAbout => 'About';

  @override
  String get storeSearch => 'Search settings';

  @override
  String get storeClearSearch => 'Clear settings search';

  @override
  String get storeNoMatches => 'No matching settings';

  @override
  String get storeScopeChanged => 'Shop changed. Search settings again.';

  @override
  String get storeHelp => 'Store Help';

  @override
  String get storeHelpIntro =>
      'More is where you set the business rules used by products, bills, and sync.';

  @override
  String get storeHelpSetup => 'Before daily use';

  @override
  String get storeHelpProfile =>
      'Fill Store Profile first so bills show the right business details.';

  @override
  String get storeHelpSuppliers =>
      'Add suppliers in Parties before purchases for supplier-wise stock history.';

  @override
  String get storeHelpPricing =>
      'Open Tax & pricing to set category GST and units.';

  @override
  String get storeHelpSettings => 'Settings';

  @override
  String get storeHelpInvoice =>
      'Invoice design & number controls invoice numbering, logo, signature, footer, and visible bill fields.';

  @override
  String get storeHelpStock =>
      'Low-stock alert controls the stock warning threshold.';

  @override
  String get storeHelpSync =>
      'Cloud Sync is optional and should be configured only by the shop owner or admin.';

  @override
  String get storePrinterFallback => 'Printer';

  @override
  String get storeDesignClassic => 'Classic';

  @override
  String get storeDesignAdvancedGst => 'Advanced GST';

  @override
  String get storeDesignTally => 'Tally style';

  @override
  String get storeDesignModern => 'Modern';

  @override
  String get storeDesignSimple => 'Simple';

  @override
  String get storeDesignCompact => 'Compact';

  @override
  String get storeDesignAdvanced => 'Advanced';

  @override
  String get helpTooltip => 'Help';

  @override
  String get helpGotIt => 'Got it';

  @override
  String get billsHelp => 'Bills Help';

  @override
  String get billsHelpIntro =>
      'Bills keep the sale record, payment status, and printable invoice together.';

  @override
  String get billsHelpCreate => 'Create bills';

  @override
  String get billsHelpEntry =>
      'Use Create Bill / Invoice to search or scan item labels.';

  @override
  String get billsHelpDraft =>
      'Until Generate Bill, the billing screen is an editable draft.';

  @override
  String get billsHelpPrices =>
      'Products added to a bill use price snapshots so old bills do not change when product prices change later.';

  @override
  String get billsHelpSettings =>
      'Invoice design & number in More controls invoice title, numbering, logo, signature, and visible fields.';

  @override
  String get billsHelpAfter => 'After saving';

  @override
  String get billsHelpLocked =>
      'Final bills keep their saved amounts, GST, items, and customer details.';

  @override
  String get billsHelpCorrection =>
      'For mistakes, cancel the old bill with a reason and duplicate it as a new bill.';

  @override
  String get billsHelpPayment =>
      'Unpaid and partial bills can be updated with Record Payment.';

  @override
  String get billsHelpPdf =>
      'Share PDF creates a printable invoice from the saved bill data.';

  @override
  String get billsHelpWhatsApp =>
      'WhatsApp sends the bill as a PDF. Choose the chat in WhatsApp.';

  @override
  String get booked => 'Booked';

  @override
  String get collected => 'Collected';

  @override
  String get homeSevenDays => '7 days';

  @override
  String get homeWeek => 'Week';

  @override
  String get homeMonth => 'Month';

  @override
  String get homeGrossProfit => 'Gross profit';

  @override
  String get paymentUpi => 'UPI';

  @override
  String get homeOtherPayments => 'Other';

  @override
  String get homeSales => 'Sales';

  @override
  String homeBillCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String get homeVsYesterday => 'vs yesterday';

  @override
  String get homeVsPrevious7Days => 'vs previous 7 days';

  @override
  String get homeVsLastMonth => 'vs same days last month';

  @override
  String homeChangeUp(int percent) {
    return 'Up $percent percent';
  }

  @override
  String homeChangeDown(int percent) {
    return 'Down $percent percent';
  }

  @override
  String get homeMoneyReceived => 'Money received';

  @override
  String get homeNotYetPaid => 'Not yet paid';

  @override
  String get homeSwitchShopHint => 'Switch shop or see all your businesses';

  @override
  String get homeMoreOptions => 'More options';

  @override
  String get homeBackupSync => 'Backup & sync';

  @override
  String get homeShopSettings => 'Shop settings';

  @override
  String get homeQaRecordPayment => 'Invoices';

  @override
  String get homeQaAddItem => 'Add item';

  @override
  String get homeQaAddItemHint => 'Name, price and stock';

  @override
  String get homeQaDayBook => 'Day book';

  @override
  String get homeQaBarcodeLabels => 'Labels';

  @override
  String get homeLatestBills => 'Latest bills';

  @override
  String get homeNoBillsYet => 'No bills yet. Your newest bills show here.';

  @override
  String get homeWalkInCustomer => 'Walk-in customer';

  @override
  String get homeAssistTitle => 'Speak, I’ll bill';

  @override
  String get homeAssistExample1 => '“Ramesh ke liye 2 aloo”';

  @override
  String get homeAssistExample2 => '“Add 1 kg rice”';

  @override
  String get homeAssistExample3 => '“दो पैकेट दूध”';

  @override
  String get homeAssistLabel => 'Start a bill by voice';

  @override
  String get homeStorelyAi => 'Storely AI';

  @override
  String get homePreview => 'Preview';

  @override
  String get homeAssistPreviewLabel =>
      'Storely AI: Speak or type a bill. Preview';

  @override
  String get homeHideBanner => 'Hide';

  @override
  String get bannerHidden => 'Banner hidden.';

  @override
  String get bannerPhotoTitle => 'Add a supplier bill from a photo';

  @override
  String get bannerPhotoAction => 'Scan a bill';

  @override
  String get bannerAskTitle => 'Ask about your shop';

  @override
  String get bannerAskAction => '“Who owes me money?”';

  @override
  String get bannerPremiumTitle => 'Keep every bill safe';

  @override
  String get bannerStaffLabel => 'Your staff';

  @override
  String get bannerStaffTitle => 'Let your staff make bills too';

  @override
  String get bannerStaffAction => 'Add staff';

  @override
  String get homeYourBusinesses => 'Your businesses';

  @override
  String get homeAddBusiness => 'Add a business';

  @override
  String get homeAddBusinessHint => 'Run another shop from the same phone';

  @override
  String get homeMenuTitle => 'Home';

  @override
  String get homeShopSettingsHint => 'Name, address, GST';

  @override
  String get homeSyncOff => 'Log in to back up';

  @override
  String get homeSyncing => 'Syncing…';

  @override
  String get homeSyncProblem => 'Sync problem. Tap to see';

  @override
  String homeSyncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to sync',
      one: '1 change waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String get homeSyncAllSynced => 'All synced';

  @override
  String get homeShareBill => 'Share bill';

  @override
  String shareNamedBill(String number) {
    return 'Share $number';
  }

  @override
  String get shareInvoice => 'Share invoice';

  @override
  String get shareAsPdf => 'Share as PDF';

  @override
  String get shareAsImage => 'Share as image (WhatsApp-ready)';

  @override
  String sharePaperFormat(String paper) {
    return 'Paper: $paper';
  }

  @override
  String get billFilters => 'Filters';

  @override
  String get billDateRange => 'Bill date';

  @override
  String get billThisMonth => 'This month';

  @override
  String get billCustomDates => 'Custom';

  @override
  String get billAllDates => 'All dates';

  @override
  String get billPaymentStatus => 'Payment status';

  @override
  String get billAllStatuses => 'All';

  @override
  String get billAllMethods => 'Any method';

  @override
  String get noBillsMatchFilters => 'No bills match these filters';

  @override
  String billDayTotals(String date, int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$date · $_temp0 · $total';
  }

  @override
  String billFiltersCount(int count) {
    return 'Filters · $count active';
  }

  @override
  String get billEnterAmount => 'Total amount';

  @override
  String get billAmountNeeded => 'Enter the total amount, or add an item';

  @override
  String get billAmountTooLarge => 'This amount is too large';

  @override
  String get billAddItemOptional => 'Add item (optional)';

  @override
  String get searchBillItemHint => 'Search items by name, code or barcode';

  @override
  String get searchOrAddParty => 'Search or add party';

  @override
  String get walkInCash => 'Walk-in / Cash';

  @override
  String get saveAndNewBill => 'Save & New';

  @override
  String get addBillItem => 'ADD';

  @override
  String get enterBillAmount => 'Enter amount instead';

  @override
  String get billSaleDescription => 'Sale';

  @override
  String get billAmount => 'Amount (₹)';

  @override
  String get saleDescriptionOptional => 'Description (optional)';

  @override
  String get saveToMyItems => 'Save to my items';

  @override
  String get billItemName => 'Item name';

  @override
  String get billUnitPrice => 'Unit price';

  @override
  String get billOpeningStock => 'Opening stock';

  @override
  String get billItemCost => 'Cost';

  @override
  String get billItemBarcode => 'Barcode';

  @override
  String get billItemMore => 'More';

  @override
  String get billNotes => 'Notes';

  @override
  String get billDateLabel => 'Bill date';

  @override
  String get billToday => 'Today';

  @override
  String get billEditDetails => 'Edit for this bill';

  @override
  String get billItemInvalid => 'Enter a name and valid positive amount.';

  @override
  String get billItemOptionalInvalid => 'Check the cost and opening stock.';

  @override
  String get billCustomAdminOnly =>
      'Only the owner or an admin can bill items outside the item list.';

  @override
  String get billSaveAnotherSuccess => 'Bill saved';

  @override
  String get billItemCreationError => 'Could not add this item.';

  @override
  String get billSearchFailed => 'Could not search. Please try again.';

  @override
  String get billEdit => 'Edit';

  @override
  String get billNoItemAccess =>
      'Only the owner or an admin can add new items.';

  @override
  String get billAddNewParty => 'Add new customer';

  @override
  String get billUseForThisBill => 'Use for this bill';

  @override
  String get billNameRequired => 'Enter a name';

  @override
  String get billPartyBalance => 'Balance';

  @override
  String get billNoPartyMatches => 'No matching parties';

  @override
  String get billBack => 'Back';

  @override
  String get billPaymentDetails => 'Payment details';

  @override
  String get billFeeDiscount => 'Discount';

  @override
  String get billPartyPhone => 'Phone (optional)';

  @override
  String billAddItemQuery(String query) {
    return 'Add “$query” as new item';
  }

  @override
  String billCheckoutItems(int count) {
    return 'Items ($count)';
  }

  @override
  String billFooterItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get billQuantity => 'Quantity';

  @override
  String get billUnit => 'Unit';

  @override
  String get billGstRate => 'GST rate';

  @override
  String get billHsn => 'HSN';

  @override
  String get billPaidInFull => 'Paid in full';

  @override
  String get billCheckoutInvalidItem =>
      'Enter a valid price, quantity and discount.';

  @override
  String get billPaymentCash => 'Cash';

  @override
  String get billPaymentUpi => 'UPI';

  @override
  String get billPaymentCard => 'Card';

  @override
  String get billPaymentBank => 'Bank transfer';

  @override
  String get billPaymentOnline => 'Online';

  @override
  String get billCashReceived => 'Cash received';

  @override
  String get billGstTaxPreview => 'GST';

  @override
  String get billPriceMode => 'Tax mode';

  @override
  String get billReviewPayment => 'Review & Payment';

  @override
  String get billPaymentSection => 'Payment';

  @override
  String get billPartCredit => 'Part credit';

  @override
  String get billOnCredit => 'On credit';

  @override
  String billCreditNotice(String amount, String customer) {
    return 'Full $amount will be added to $customer’s due.';
  }

  @override
  String get billLineTaxDefault => 'Bill default';

  @override
  String get billLineInclusive => 'Incl.';

  @override
  String get billLineExclusive => 'Excl.';

  @override
  String billLineCustomerPrice(String customer) {
    return 'Price for $customer';
  }

  @override
  String billLineRegularPrice(String price) {
    return 'Normal price $price. Leave empty to use it.';
  }

  @override
  String get billApply => 'Apply';

  @override
  String billPickerStock(String qty) {
    return 'Stock: $qty';
  }

  @override
  String get spLogo => 'Logo';

  @override
  String get spUploadLogo => 'Upload logo';

  @override
  String get spChangeLogo => 'Change logo';

  @override
  String get spRemoveLogo => 'Remove logo';

  @override
  String get spContact => 'Contact';

  @override
  String get spTax => 'GST & tax';

  @override
  String get spAddress => 'Business address';

  @override
  String get spBusiness => 'Business';

  @override
  String get spMoreDetails => 'More details';

  @override
  String get spMoreDetailsHint =>
      'Add details like MSME number or website. They are saved with your profile.';

  @override
  String get spPan => 'PAN';

  @override
  String get spInvalidPan => 'PAN looks wrong (e.g. ABCDE1234F)';

  @override
  String get spInvalidGstin => 'GSTIN looks wrong (e.g. 22AAAAA0000A1Z5)';

  @override
  String get spPanFromGstin => 'PAN filled from GSTIN';

  @override
  String get spStreet => 'Street, building, area';

  @override
  String get spCity => 'City';

  @override
  String get spPincode => 'Pincode';

  @override
  String get spInvalidPincode => 'Pincode must be 6 digits';

  @override
  String get spState => 'State';

  @override
  String get spBusinessType => 'Business type';

  @override
  String get spIndustry => 'Industry type';

  @override
  String get spIndustryNone => 'Not set';

  @override
  String get spTdsTcs => 'TDS / TCS';

  @override
  String get spTds => 'TDS (tax deducted at source)';

  @override
  String get spTcs => 'TCS (tax collected at source)';

  @override
  String get spTdsTcsHint =>
      'Saved on your profile. Adding TDS/TCS to bills and payments is coming soon.';

  @override
  String get spDetailName => 'Name';

  @override
  String get spDetailValue => 'Value';

  @override
  String get spAddDetail => 'Add detail';

  @override
  String get spRemoveDetail => 'Remove';

  @override
  String get spDiscardTitle => 'Discard changes?';

  @override
  String get spDiscardBody => 'Your store profile changes are not saved.';

  @override
  String get spDiscard => 'Discard';

  @override
  String get spKeepEditing => 'Keep editing';

  @override
  String get spSaved => 'Store profile saved';

  @override
  String get btRetailer => 'Retailer';

  @override
  String get btWholesaler => 'Wholesaler';

  @override
  String get btDistributor => 'Distributor';

  @override
  String get btManufacturer => 'Manufacturer';

  @override
  String get btServices => 'Services';

  @override
  String get indGrocery => 'Grocery / Kirana';

  @override
  String get indElectronics => 'Electronics';

  @override
  String get indMobile => 'Mobile & accessories';

  @override
  String get indHardware => 'Hardware & tools';

  @override
  String get indClothing => 'Clothing & apparel';

  @override
  String get indFootwear => 'Footwear';

  @override
  String get indPharmacy => 'Pharmacy / Medical';

  @override
  String get indCosmetics => 'Cosmetics & beauty';

  @override
  String get indStationery => 'Books & stationery';

  @override
  String get indFurniture => 'Furniture & home';

  @override
  String get indFood => 'Restaurant & food';

  @override
  String get indJewellery => 'Jewellery';

  @override
  String get indAuto => 'Automobile & parts';

  @override
  String get indOther => 'Other';

  @override
  String get storeGroupSettings => 'Settings';

  @override
  String get storePremium => 'Storely Premium';

  @override
  String get storeHelpSupport => 'Help & support';

  @override
  String get storeHelpGuide => 'Store guide';

  @override
  String get storeSyncFailedShort => 'Sync failed';

  @override
  String get storeSyncStatus => 'Sync status';

  @override
  String get reminders => 'Reminders';

  @override
  String remOnCount(int count) {
    return '$count on';
  }

  @override
  String get remIntro =>
      'Storely reminds you on this phone at the time you choose. The numbers update each time you open the app.';

  @override
  String get remDailySales => 'Daily sales summary';

  @override
  String get remDailySalesHint =>
      'A nudge to check today\'s sales and payments';

  @override
  String get remDues => 'Payments to collect';

  @override
  String get remDuesHint => 'Customers who still owe you money';

  @override
  String get remLowStock => 'Low stock';

  @override
  String get remLowStockHint => 'Items at or below your low-stock alert';

  @override
  String get remTime => 'Time';

  @override
  String get remPermissionDenied =>
      'Allow notifications for Storely in your phone settings to get reminders.';

  @override
  String get remSaveFailed => 'Could not set the reminder. Try again.';

  @override
  String get remSalesTitle => 'Today\'s sales';

  @override
  String get remSalesBody =>
      'Tap to see today\'s sales and payments collected.';

  @override
  String remDuesBody(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount to collect from $count customers.',
      one: '$amount to collect from 1 customer.',
    );
    return '$_temp0';
  }

  @override
  String remDuesBodyPrivate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers still owe you money.',
      one: '1 customer still owes you money.',
    );
    return '$_temp0';
  }

  @override
  String remLowStockBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items are low on stock.',
      one: '1 item is low on stock.',
    );
    return '$_temp0';
  }

  @override
  String get remChannel => 'Store reminders';

  @override
  String get remChannelHint => 'Daily sales, payments to collect and low stock';

  @override
  String get remExactTitle => 'Remind at the exact time';

  @override
  String get remExactHint =>
      'Without this, Android may send reminders up to an hour late.';

  @override
  String get remExactAllow => 'Allow';

  @override
  String get hsnSearchTitle => 'Find HSN / SAC';

  @override
  String get hsnSearchTooltip => 'Find HSN/SAC code';

  @override
  String get hsnSearchHint => 'Code or item name, e.g. chawal, shoes or 1006';

  @override
  String get hsnSearchEmpty =>
      'Type a code or the item\'s name, in English or Hindi.';

  @override
  String get hsnNoResults => 'No code matches. Try fewer or simpler words.';

  @override
  String get hsnUnavailable =>
      'The HSN list isn\'t in this version of Storely yet. Type the code yourself.';

  @override
  String get hsnLoadFailed =>
      'Could not open the HSN list. Type the code yourself.';

  @override
  String get hsnRatesTitle => 'Suggested GST rates';

  @override
  String get hsnNoRates =>
      'No rate suggestion for this code. Set GST yourself.';

  @override
  String get hsnUseCodeOnly => 'Use code only';

  @override
  String hsnUseRate(String rate) {
    return 'Use $rate% GST';
  }

  @override
  String get hsnRateNotAllowed => 'Storely can\'t bill at this rate yet';

  @override
  String get hsnBackToResults => 'Back to results';

  @override
  String hsnAsOf(String date) {
    return 'Rates as of $date. Suggestions only: check with your CA.';
  }

  @override
  String hsnUnder(String code, String description) {
    return 'Under $code: $description';
  }

  @override
  String hsnCodesAsOf(String date) {
    return 'HSN/SAC list as of $date. No GST rate suggestions yet: check rates with your CA.';
  }

  @override
  String get hsnExempt => 'Tax exempt (nil GST)';

  @override
  String get hsnExemptShort => 'Exempt';

  @override
  String get hsnUseExempt => 'Mark as tax exempt';

  @override
  String hsnTaxHint(String code, String date) {
    return 'Suggested for $code (rates as of $date). Check before billing.';
  }

  @override
  String get hsnOffline =>
      'No internet. Connect once to download the HSN list (about 0.5 MB); after that it works offline. You can also type the code yourself.';

  @override
  String get decreaseQuantity => 'Decrease quantity';

  @override
  String get increaseQuantity => 'Increase quantity';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get homeBusinessNamePlaceholder => 'Business name';

  @override
  String get homeNameShopTitle => 'Name your shop';

  @override
  String get homeNameShopDetail =>
      'It prints at the top of every bill. You can change it any time.';

  @override
  String get homeNameShopAction => 'Add shop name';

  @override
  String get homeFirstBillTitle => 'Create your first bill';

  @override
  String get homeFirstBillDetail =>
      'Pick your items, take the payment, then share or print the bill.';

  @override
  String get onboardLanguageTitle => 'Choose your language';

  @override
  String get onboardLanguageHint =>
      'अपनी भाषा चुनें. You can change it later in More → App settings.';

  @override
  String get loginSubtitle =>
      'Log in to start billing. Bills stay on your phone and work offline.';

  @override
  String get loginWithGoogle => 'Continue with Google';

  @override
  String get loginJoinBusiness => 'Join a business';

  @override
  String get loginNotAvailable =>
      'Login is not set up in this build of the app.';

  @override
  String get loginGoogleUnavailable =>
      'Google login did not work on this phone. Check Google Play services and try again.';

  @override
  String get loginFailed =>
      'Could not log in. Check your internet and try again.';

  @override
  String get joinBusinessTitle => 'Join a business as staff';

  @override
  String get joinBusinessStep1 =>
      'Ask the owner to invite your Gmail address from More → Staff.';

  @override
  String get joinBusinessStep2 =>
      'Then continue with that Google account here. You join their business automatically.';

  @override
  String get joinNoInviteTitle => 'No invitation yet';

  @override
  String joinNoInviteBody(String email) {
    return 'There is no invitation for $email. Ask the owner to invite this Gmail address from More → Staff, then try again.';
  }

  @override
  String get joinTryAgain => 'Try again';

  @override
  String get joinStillNoInvite => 'Still no invitation for this address.';

  @override
  String get joinUseAnotherAccount => 'Use another Google account';

  @override
  String get joinStartOwnBusiness => 'Start my own business instead';

  @override
  String get inviteEmailLabel => 'Gmail address';

  @override
  String get inviteEmailHint =>
      'They join by continuing with Google using this address.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your Storely account, and the cloud copy of any business where you are the only member. Bills and items on this phone stay. This cannot be undone.';

  @override
  String get deleteAccountConfirm => 'Delete';

  @override
  String get deleteAccountPassword => 'Enter your password';

  @override
  String get deleteAccountCode => 'Enter the code from your authenticator app';

  @override
  String get deleteAccountDone => 'Your account was deleted';

  @override
  String get bizTitle => 'Businesses';

  @override
  String get bizYours => 'Your businesses';

  @override
  String get bizOpenNow => 'Open';

  @override
  String get bizNotOnPhone => 'Downloads when you open it (needs internet)';

  @override
  String get bizOffline =>
      'Offline: showing the businesses on this phone. Connect to the internet to see all your businesses and invitations.';

  @override
  String get bizAdd => 'Add a business';

  @override
  String bizUsed(int used, int limit) {
    return '$used of $limit businesses used';
  }

  @override
  String get bizNameLabel => 'Business name';

  @override
  String get bizNeedsPremiumTitle => 'Another business needs Premium';

  @override
  String bizNeedsPremiumBody(int limit) {
    return 'Premium is for your account and covers all your businesses. With Premium you can own up to $limit businesses.';
  }

  @override
  String get bizLimitTitle => 'Business limit reached';

  @override
  String bizLimitBody(int limit) {
    return 'Your account already owns $limit businesses, the most Premium allows.';
  }

  @override
  String get bizNeedsInternet =>
      'Connect to the internet to add or download a business.';

  @override
  String get bizJoin => 'Join a business';

  @override
  String get bizJoinButton => 'Join';

  @override
  String get bizNoInvites =>
      'No invitations. Ask the owner to invite your Google email, then pull down to refresh.';

  @override
  String bizInvitedAs(String role) {
    return 'Invited as $role';
  }

  @override
  String get bizUnnamed => 'A business';

  @override
  String get bizPlanPremium => 'Premium';

  @override
  String get bizPlanFree => 'Free plan';

  @override
  String get bizPickTitle => 'Which business?';

  @override
  String get bizPickBody =>
      'Your account has more than one business. Choose the one to open on this phone. You can switch later in More → Store Profile.';

  @override
  String get bizInvitations => 'Invitations';

  @override
  String get bizOpening => 'Opening the business…';

  @override
  String get bizDone => 'Done';

  @override
  String get bizMine => 'My business';

  @override
  String get bizMineHint => 'Tap to switch or see all your businesses';

  @override
  String premiumBenefitBusinesses(int limit) {
    return 'Multiple businesses, up to $limit';
  }

  @override
  String get premiumBenefitSync =>
      'Unlimited cloud sync, no 100 item or 500 bill limit';

  @override
  String get premiumBenefitStaff => 'Add staff who log in on their own phones';

  @override
  String get premiumBenefitPhones => 'Use your business on more phones';

  @override
  String get premiumBenefitWeb => 'Add and edit from the web app';

  @override
  String get premiumBenefitMore => 'And more Premium features as they arrive';

  @override
  String get premiumUpgradeAction => 'Upgrade to Premium';

  @override
  String get premiumReqTitle => 'Request Premium';

  @override
  String get premiumReqAbout =>
      'Free includes one signed-in phone and 100 items and 500 bills in the cloud per business. Premium removes cloud limits and adds more phones, staff, web editing and up to 5 businesses.';

  @override
  String get premiumReqOffline =>
      'Requests need an internet connection and a configured Storely service. You can keep using the app offline.';

  @override
  String get premiumReqSignIn => 'Log in to request Premium.';

  @override
  String get premiumReqBusinessName => 'Business name';

  @override
  String get premiumReqBusinessNameError => 'Enter the business name';

  @override
  String get premiumReqContactName => 'Contact name';

  @override
  String get premiumReqContactNameError => 'Enter a contact name';

  @override
  String get premiumReqPhone => 'Phone with country code';

  @override
  String get premiumReqPhoneError =>
      'Use a country code, for example +919876543210';

  @override
  String get premiumReqConsent =>
      'I agree to be contacted about Storely Premium.';

  @override
  String get premiumReqSend => 'Send Premium request';

  @override
  String get premiumReqStatusTitle => 'Your request';

  @override
  String get premiumReqStatusPending => 'Pending';

  @override
  String get premiumReqStatusContacted => 'Contacted';

  @override
  String get premiumReqStatusApproved => 'Approved';

  @override
  String get premiumReqStatusRejected => 'Declined';

  @override
  String get premiumReqStatusActivated => 'Active';

  @override
  String get premiumReqOpenBody =>
      'Our team will contact you on the number you gave.';

  @override
  String get premiumReqRejectedBody =>
      'The request was declined. Contact our team or send a new request.';

  @override
  String get premiumReqOnBody =>
      'Premium is on for your account and all your businesses.';

  @override
  String get premiumReqRefresh => 'Refresh status';

  @override
  String get premiumReqOwnerOnly =>
      'Only the business owner can request Premium.';

  @override
  String get premiumReqAlreadyPremium =>
      'Premium is already on for your account.';

  @override
  String get premiumReqSent => 'Request sent. Our team will contact you soon.';

  @override
  String get premiumReqSendError =>
      'Could not send the request. Check your internet and try again.';

  @override
  String get premiumReqLoadError =>
      'Could not load your request. Check your internet and try again.';

  @override
  String get googleLinkTitle => 'Confirm it is your email';

  @override
  String googleLinkBody(String email) {
    return 'A Storely account already uses $email. To add Google login to it, enter the 6-digit code we emailed to that address.';
  }

  @override
  String get googleLinkCodeLabel => 'Code from the email';

  @override
  String get googleLinkCodeHint => 'Enter the 6-digit code from the email.';

  @override
  String get googleLinkContinue => 'Confirm and continue with Google';

  @override
  String get googleLinkResend => 'Send a new code';

  @override
  String get googleLinkCodeSent =>
      'Code sent. It can take a minute to arrive; check spam too.';

  @override
  String get googleLinkCancel => 'Cancel';

  @override
  String get apiErrorBusy => 'The server is busy. Try again in a moment.';

  @override
  String get apiErrorCodeLocked => 'Too many wrong codes. Try again later.';

  @override
  String get apiErrorTooLarge =>
      'This is too large to send. Make it smaller and try again.';

  @override
  String get apiErrorRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get apiErrorInvalidCode => 'That code is wrong or has expired.';

  @override
  String get apiErrorMfaLocked =>
      'Too many wrong verification codes. Wait a while and try again.';

  @override
  String get apiErrorJsonTooDeep =>
      'This data is nested too deeply to accept. Simplify it and try again.';

  @override
  String get apiErrorBillingCodesExhausted =>
      'Billing number series is exhausted. Update your invoice numbering settings.';

  @override
  String get apiErrorValidation =>
      'Some details are invalid. Check your entries and try again.';

  @override
  String itemsSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Search $count items',
      one: 'Search 1 item',
    );
    return '$_temp0';
  }

  @override
  String get itemsChipLow => 'Low stock';

  @override
  String get itemsChipCategory => 'Category';

  @override
  String itemsChipCategories(int count) {
    return '$count categories';
  }

  @override
  String get itemsChipFilter => 'Filter';

  @override
  String get itemsAddItem => 'Add item';

  @override
  String get itemsEmptyTitle => 'Add your first items';

  @override
  String get itemsEmptyMessage =>
      'Items make billing fast: tap to add, or scan the barcode.';

  @override
  String get itemsAddFirst => 'Add your first item';

  @override
  String get itemsMenuTitle => 'Items';

  @override
  String get itemsExportExcel => 'Export to Excel';

  @override
  String get itemsExportCsv => 'Export to CSV';

  @override
  String get itemsExportHint => 'Your full item list';

  @override
  String get itemsImport => 'Import from Excel or CSV';

  @override
  String get itemsImportHint => 'Adds items and the stock you already have';

  @override
  String get itemsAddWithAi => 'Add using AI';

  @override
  String get itemsAddWithAiHint => 'From a photo or file of your items';

  @override
  String get stockerTakePhoto => 'Take a photo';

  @override
  String get stockerChoosePhotos => 'Choose photos';

  @override
  String get stockerFile => 'Excel or CSV file';

  @override
  String get stockerBillPhotoHint => 'A supplier bill, one photo for each page';

  @override
  String get stockerBillFileHint => 'A supplier’s bill saved as a file';

  @override
  String get stockerListPhotoHint =>
      'An item list or price list, printed or handwritten';

  @override
  String get stockerListFileHint => 'Any item list, such as one from Tally';

  @override
  String stockerReadsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reads left today',
      one: '1 read left today',
    );
    return '$_temp0';
  }

  @override
  String get stockerChecking => 'Checking today’s reads…';

  @override
  String get stockerNoPhotos =>
      'No photo can be read now. A file can still be added.';

  @override
  String get isgAddItems => 'Add items';

  @override
  String get itemsSelect => 'Select items';

  @override
  String get itemsSelectHint =>
      'Print labels or delete. Tip: long-press an item.';

  @override
  String get itemsPrintLabels => 'Print barcode labels';

  @override
  String get itemsSettings => 'Item settings';

  @override
  String get itemsHelp => 'Help';

  @override
  String itemsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get itemsSelectAll => 'Select all';

  @override
  String get itemsClearSelection => 'Clear selection';

  @override
  String get itemsScanBarcode => 'Scan barcode';

  @override
  String get itemsReset => 'Reset';

  @override
  String itemsShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count items',
      one: 'Show 1 item',
      zero: 'Show no items',
    );
    return '$_temp0';
  }

  @override
  String get itemsCategoryTitle => 'Category';

  @override
  String get itemsSearchCategories => 'Search categories';

  @override
  String get itemsNoCategories =>
      'No categories yet. Add one from an item\'s Other tab.';

  @override
  String get itemsClearCategory => 'Clear category';

  @override
  String get itemsFilterTitle => 'Filter & sort';

  @override
  String get itemsSectionType => 'Type';

  @override
  String get itemsSectionSupplier => 'Supplier';

  @override
  String get itemsSectionPurchaseDate => 'Purchase date';

  @override
  String get itemsSectionSort => 'Sort by';

  @override
  String get itemsTypeAll => 'All';

  @override
  String get itemsTypeProducts => 'Products';

  @override
  String get itemsTypeServices => 'Services';

  @override
  String get itemsSupplierAny => 'Any supplier';

  @override
  String itemsSupplierCount(int count) {
    return '$count suppliers';
  }

  @override
  String get itemsNoSuppliers => 'No suppliers yet';

  @override
  String get itemsDateAny => 'Any date';

  @override
  String get itemsSortLastAdded => 'Last added';

  @override
  String get itemsSortFirstAdded => 'First added';

  @override
  String get itemsSortAZ => 'A to Z';

  @override
  String get itemsSortZA => 'Z to A';

  @override
  String get partiesTitle => 'Parties';

  @override
  String get partiesCustomers => 'Customers';

  @override
  String get partiesSuppliers => 'Suppliers';

  @override
  String get partiesSearchHint => 'Search name or phone';

  @override
  String get partiesYouWillCollect => 'You will collect';

  @override
  String get partiesYouWillPay => 'You will pay';

  @override
  String partiesFromCustomers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'from $count customers',
      one: 'from 1 customer',
      zero: 'Nobody owes you',
    );
    return '$_temp0';
  }

  @override
  String partiesToSuppliers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'to $count suppliers',
      one: 'to 1 supplier',
      zero: 'You owe nobody',
    );
    return '$_temp0';
  }

  @override
  String get partiesChipAll => 'All';

  @override
  String get partiesToCollect => 'To collect';

  @override
  String get partiesToPay => 'To pay';

  @override
  String get partiesSettled => 'Settled';

  @override
  String get partiesCategory => 'Category';

  @override
  String get partiesAllCategories => 'All categories';

  @override
  String get partiesAddCustomer => 'Add customer';

  @override
  String get partiesAddSupplier => 'Add supplier';

  @override
  String get partiesSettings => 'Party settings';

  @override
  String get partiesEmptyTitle => 'No parties yet';

  @override
  String get partiesEmptyMessage =>
      'Add the customers you sell to and the suppliers you buy from.';

  @override
  String get partiesNoneHere => 'No one here';

  @override
  String partiesNoMatch(String query) {
    return 'No party matches “$query”.';
  }

  @override
  String get partiesNoneInFilter => 'Nobody is in this filter right now.';

  @override
  String get moreMyBusiness => 'My business';

  @override
  String get moreDayBook => 'Day book';

  @override
  String get moreSeePremium => 'See Premium';

  @override
  String get moreItemsBackedUp => 'Items backed up';

  @override
  String get moreBillsBackedUp => 'Bills backed up';

  @override
  String get moreOfflineNote =>
      'Owners can bill offline. Records above the cloud limit stay on this phone.';

  @override
  String get moreFooter => 'Made for Indian shops';

  @override
  String get moreEditShop => 'Edit shop';

  @override
  String get morePremiumActive => 'Active';

  @override
  String get isgLists => 'Lists';

  @override
  String get isgStock => 'Stock';

  @override
  String get isgPrices => 'Prices';

  @override
  String get isgGst => 'GST';

  @override
  String get isgSerials => 'Serial numbers';

  @override
  String get isgCategories => 'Categories';

  @override
  String get isgUnits => 'Units';

  @override
  String get isgUnitsSub => 'Pieces, kg, box and more';

  @override
  String get isgLabels => 'Item labels';

  @override
  String get isgLabelsSub => 'Print barcode labels';

  @override
  String get isgGodowns => 'Godowns';

  @override
  String get isgGodownsSub => 'Stock in more than one place';

  @override
  String get isgWholesale => 'Wholesale price';

  @override
  String get isgWholesaleSub => 'A separate price for bulk buyers';

  @override
  String get isgPartyPrice => 'Party-wise price';

  @override
  String get isgPartyPriceSub => 'Remember a price for each customer';

  @override
  String get isgPricesAre => 'Item prices are';

  @override
  String get isgIncluding => 'Including GST';

  @override
  String get isgPlus => 'Plus GST';

  @override
  String get isgDefaultRate => 'Default GST rate';

  @override
  String get isgDefaultRateSub => 'For new items';

  @override
  String get isgNotRegistered => 'Your shop is not GST registered';

  @override
  String get isgByCategory => 'GST by category';

  @override
  String get isgByCategorySub =>
      'New items take their category\'s rate. Set rates in Categories.';

  @override
  String get isgTrackSerial => 'Track serial numbers';

  @override
  String get isgTrackSerialSub => 'Track each unit by its own number';

  @override
  String get isgSerialName => 'Name';

  @override
  String get isgSerialNameSub => 'Ex: IMEI, Serial no., Chassis no.';

  @override
  String get isgShowOnBill => 'Show on bill';

  @override
  String isgShowOnBillSub(String label) {
    return 'Print the $label on bills';
  }

  @override
  String isgCouldNotLoad(String error) {
    return 'Could not load item settings: $error';
  }

  @override
  String isgCouldNotSave(String error) {
    return 'Could not save: $error';
  }

  @override
  String catCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '1 category',
    );
    return '$_temp0';
  }

  @override
  String catItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get catNoCategory => 'No category';

  @override
  String get catAdd => 'Add category';

  @override
  String get catEdit => 'Edit category';

  @override
  String get catName => 'Name';

  @override
  String get catNameRequired => 'Enter a name';

  @override
  String catDuplicate(String name) {
    return '\"$name\" already exists';
  }

  @override
  String get catGstNew => 'GST for new items';

  @override
  String get catGstNone => 'None';

  @override
  String catGstPill(String rate) {
    return 'GST $rate';
  }

  @override
  String catInThis(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items in this category',
      one: '1 item in this category',
      zero: 'No items in this category',
    );
    return '$_temp0';
  }

  @override
  String get catDelete => 'Delete category';

  @override
  String catDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String catDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count items in it stay. They move to No category.',
      one: 'The 1 item in it stays. It moves to No category.',
    );
    return '$_temp0';
  }

  @override
  String catDeleted(String name) {
    return '$name deleted';
  }

  @override
  String get catEmptyTitle => 'No categories yet';

  @override
  String get catEmptyBody =>
      'Group items like Grocery or Dairy to find them faster.';

  @override
  String get catUpdateTitle => 'Also update existing items?';

  @override
  String catUpdateBody(int count, String tax, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Set $tax on $count items in $name. Bills already issued keep their GST.',
      one: 'Set $tax on 1 item in $name. Bills already issued keep their GST.',
    );
    return '$_temp0';
  }

  @override
  String get catNewOnly => 'New items only';

  @override
  String catUpdateN(int count) {
    return 'Update $count';
  }

  @override
  String catUpdated(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Updated tax on $count items in $name',
      one: 'Updated tax on 1 item in $name',
    );
    return '$_temp0';
  }

  @override
  String get accountCheckTitle => 'Checking this phone\'s data';

  @override
  String get accountCheckBody =>
      'Connect to the internet once so Storely can check which account this phone\'s shop belongs to.';

  @override
  String get shopOwnedElsewhereTitle => 'This shop belongs to another account';

  @override
  String get shopOwnedElsewhereRow => 'Shop belongs to another account';

  @override
  String get legacyShopTitle => 'Use this phone\'s shop?';

  @override
  String legacyShopBody(String shop) {
    return 'This phone has a shop, \"$shop\", that isn\'t in any account yet. Use it for this account?';
  }

  @override
  String legacyShopCounts(int items, int bills) {
    return '$items items · $bills bills';
  }

  @override
  String get legacyUseForMe => 'Use for my account';

  @override
  String get legacyStartFresh => 'Start fresh';

  @override
  String get accSection => 'Account';

  @override
  String accSynced(String time) {
    return 'Synced $time';
  }

  @override
  String get accOffline => 'Offline · billing still works';

  @override
  String get accSignOut => 'Log out';

  @override
  String get accSignOutSub => 'Your data stays on this phone';

  @override
  String get accRemove => 'Remove this account\'s data from this phone';

  @override
  String get accRemoveSub =>
      'Use before giving this phone to someone else. Your cloud copy stays.';

  @override
  String accPendingLine(int count, String shop) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes in $shop haven\'t reached the cloud yet.',
      one: '1 change in $shop hasn\'t reached the cloud yet.',
    );
    return '$_temp0';
  }

  @override
  String accHeldLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items and bills are over the free plan\'s limit, so they\'re on this phone only.',
      one:
          '1 item or bill is over the free plan\'s limit, so it\'s on this phone only.',
    );
    return '$_temp0';
  }

  @override
  String get accOfflineLine =>
      'You\'re offline, so nothing was synced just now.';

  @override
  String get accS2Title => 'Log out?';

  @override
  String get accS2Safe =>
      'They stay on this phone and sync next time you log in with this account.';

  @override
  String get accS3Title => 'Sync first';

  @override
  String accS3Pending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes haven\'t reached the cloud.',
      one: '1 change hasn\'t reached the cloud.',
    );
    return '$_temp0';
  }

  @override
  String get accS3Offline => 'You\'re offline.';

  @override
  String get accS3Failed => 'The last sync didn\'t finish.';

  @override
  String get accS3Tail =>
      'Connect to the internet and sync before removing this account\'s data.';

  @override
  String get accSyncNow => 'Sync now';

  @override
  String get accAllSynced => 'All changes synced';

  @override
  String get accS4Title => 'Some records are only on this phone';

  @override
  String accS4Body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items and bills are past the free plan\'s limit and aren\'t in the cloud. Removing this account\'s data deletes them for good.',
      one:
          '1 item or bill is past the free plan\'s limit and isn\'t in the cloud. Removing this account\'s data deletes it for good.',
    );
    return '$_temp0';
  }

  @override
  String get accBackupFile => 'Back up to a file';

  @override
  String get accGetPremium => 'Get Premium';

  @override
  String get accBackupSavedTitle => 'Check your backup';

  @override
  String get accBackupSavedBody =>
      'Check that the file was saved before removing data. Only this account can restore it.';

  @override
  String get accRemoveAnyway => 'Remove anyway';

  @override
  String get accS5Title => 'Remove this account\'s data?';

  @override
  String accS5Body(String email) {
    return 'All shops for $email will be removed from this phone. Your cloud copy stays, and logging in again downloads it.';
  }

  @override
  String get accRemoveBtn => 'Remove';

  @override
  String get accRemovedToast => 'Removed from this phone. Cloud copy kept.';

  @override
  String get accSigningOut => 'Logging out';

  @override
  String accSignedInAs(String email) {
    return 'Logged in as $email';
  }

  @override
  String accR1Body(String shop, String email) {
    return '\"$shop\" on this phone is linked to a different Storely account, so it can\'t sync as $email.';
  }

  @override
  String get accR1Safe =>
      'Its data is safe on this phone. Nothing has been deleted.';

  @override
  String get accR1Paused =>
      'Sync for this shop is paused until you choose below.';

  @override
  String get accR1New => 'Start a new shop';

  @override
  String get accR1Owner => 'Log out so the owner can log in';

  @override
  String accR1Foot(String email, String shop) {
    return 'Start a new shop gives $email its own empty shop. \"$shop\" stays on this phone, hidden, and opens again when its owner signs in.';
  }

  @override
  String accR1NewDone(String email) {
    return 'New shop ready for $email';
  }

  @override
  String get accLoginTagline => 'Bills, stock and dues for your shop';

  @override
  String accL1(String email) {
    return 'Data for $email is saved on this phone. Log in with that account to open it.';
  }

  @override
  String get sessionReplaceTitle => 'Continue on this phone?';

  @override
  String get sessionReplaceAction => 'Continue here';

  @override
  String get sessionReplaceBody =>
      'Free accounts can sign in on one phone at a time. Continuing signs out your previous session. Records saved only on that phone will stay there.';

  @override
  String get sessionEnded =>
      'Your session ended. Sign in again to open your local records.';

  @override
  String get shopAccessDenied =>
      'You no longer have access to this business, or its Premium plan has ended.';

  @override
  String get returnToOwnedShop => 'Open my business';

  @override
  String get sessionVerifyTitle => 'Business access';

  @override
  String get sessionVerifyBody =>
      'Connect to check your access to this business. Staff and admins need an internet connection.';

  @override
  String get loginLegalStart => 'By continuing, you agree to our ';

  @override
  String get loginLegalMiddle => ' and acknowledge our ';

  @override
  String get loginLegalEnd => '.';

  @override
  String get termsTitle => 'Terms of Service';

  @override
  String get privacyTitle => 'Privacy Policy';

  @override
  String get termsIntro =>
      'By continuing with Google, you agree to these terms for using Storely to manage your business.';

  @override
  String get termsAccessTitle => 'Your account';

  @override
  String get termsAccess =>
      'Use your own Google account and only access businesses you are authorized to manage. Keep your phone secure and log out before handing it to someone else.';

  @override
  String get termsPlanTitle => 'Free and Premium';

  @override
  String get termsPlan =>
      'Free allows one active mobile login per account. Each Free shop can sync 100 items and 500 bills, including deleted records. Web access is read-only. Premium adds multiple mobile logins, staff access, web editing and higher cloud limits. When Premium ends, Free limits apply again.';

  @override
  String get termsOfflineTitle => 'Offline use and backups';

  @override
  String get termsOffline =>
      'Owners can bill offline after setup. Staff and admins need internet access. Changing phones does not transfer unsynced records. Back up your own records before clearing data, uninstalling or changing phones. Keep backups private.';

  @override
  String get termsRecordsTitle => 'Business records';

  @override
  String get termsRecords =>
      'Only enter information you have permission to use and share. Check invoices, stock, tax settings and reports before relying on them or sharing them with customers.';

  @override
  String get termsAiTitle => 'Storely AI';

  @override
  String get termsAi =>
      'Storely AI is optional and has daily limits. It can make mistakes and is not tax, legal or financial advice. Check every item, quantity, price, total and answer before you save, bill or act on it. Only send voice, photos and files you have permission to share.';

  @override
  String get termsPrivacyTitle => 'Your privacy';

  @override
  String get termsPrivacy =>
      'The Privacy Policy explains how Storely uses your data. Sharing account switching analytics is optional. You can use Storely without agreeing to analytics.';

  @override
  String get termsHelpTitle => 'Contact Storely';

  @override
  String get termsHelp =>
      'For questions about these terms or your account, email business@rosmox.com.';

  @override
  String get analyticsTitle => 'Share account switching data?';

  @override
  String get analyticsBody =>
      'If you agree, Storely sends a random installation ID and app version to our server each time you log in. We use this to count logins and see which consenting accounts share this installation.\n\nLinks expire after 180 days without a report. You can decline and still use Storely. To change your choice, open Privacy policy under More.';

  @override
  String get analyticsAllow => 'I agree';

  @override
  String get analyticsDecline => 'No thanks';

  @override
  String get analyticsSetting => 'Account switching analytics';

  @override
  String get analyticsSettingHint =>
      'Share data at future logins for this account on this installation.';

  @override
  String get analyticsError =>
      'Could not update your data sharing choice. Try again.';

  @override
  String get privacyCopy => 'Copy privacy policy';

  @override
  String get privacyCopied => 'Privacy policy copied';

  @override
  String get accS6Made => 'made on this phone';

  @override
  String accS6Foot(String shop) {
    return 'Start fresh keeps \"$shop\" on this phone, hidden, so nothing is deleted.';
  }

  @override
  String get accS7Title => 'Connect to the internet once';

  @override
  String get accS7Body =>
      'Storely needs to check which account this phone\'s shop belongs to. After that, billing works offline again.';

  @override
  String get cloudTitle => 'Cloud Sync';

  @override
  String get cloudUploading => 'Uploading your existing data…';

  @override
  String get cloudStartingFresh => 'Starting fresh — only new data will sync.';

  @override
  String get cloudChecking => 'Checking your existing data…';

  @override
  String get cloudSignedOutStage =>
      'You are logged out. Log in with Google to sync this shop.';

  @override
  String get cloudSettingUp =>
      'Setting up free cloud sync for this shop. It finishes on the next sync with an internet connection.';

  @override
  String get cloudUploadExisting => 'Upload My Existing Data';

  @override
  String get cloudStartFreshNew => 'Start Fresh (new data only)';

  @override
  String get cloudUploadLocal => 'Upload Local Data to Cloud';

  @override
  String get cloudFull => 'Full';

  @override
  String get cloudItemsInCloud => 'Items in cloud';

  @override
  String get cloudBillsInCloud => 'Bills in cloud';

  @override
  String get cloudOnePhone =>
      'One signed-in phone at a time. Deleted items and bills count too.';

  @override
  String cloudNotBackedUp(String what) {
    return 'Not backed up: $what, kept on this phone only. Billing keeps working; upgrade to back them up.';
  }

  @override
  String cloudItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String cloudBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String cloudAnd(String first, String second) {
    return '$first and $second';
  }

  @override
  String get cloudUpgrade => 'Upgrade to Premium';

  @override
  String get cloudFirstSyncPrompt =>
      'This device already has data. Upload it to the cloud now, or start fresh and sync only data you add from now on.';

  @override
  String get cloudSignedIn => 'Logged in';

  @override
  String promoChipItems(int used, int limit) {
    return '$used of $limit items in the cloud';
  }

  @override
  String promoChipBills(int used, int limit) {
    return '$used of $limit bills in the cloud';
  }

  @override
  String get promoChipStaff => 'Staff & roles';

  @override
  String get promoChipPhone => 'Free plan works on one phone';

  @override
  String get promoChipHeld => 'Some records are only on this phone';

  @override
  String get promoGeneral1 => 'Grow your shop';

  @override
  String get promoGeneral2 => 'with Storely AI + Premium';

  @override
  String get promoAi1 => 'Speak bills, snap items';

  @override
  String get promoAi2 => 'with more Storely AI';

  @override
  String get promoItems1 => 'Your shop is growing!';

  @override
  String get promoItems2 => 'Back up every item';

  @override
  String promoBills1(int count) {
    return '$count bills done!';
  }

  @override
  String get promoBills2 => 'Keep every bill safe';

  @override
  String get promoStaff1 => 'Let your staff';

  @override
  String get promoStaff2 => 'make bills too';

  @override
  String get promoPhone1 => 'One shop,';

  @override
  String get promoPhone2 => 'many phones';

  @override
  String get promoHeld1 => 'Don’t lose a bill';

  @override
  String get promoHeld2 => 'Back up everything';

  @override
  String get promoBenCloud => 'Unlimited cloud';

  @override
  String get promoBenStaff => 'Staff logins';

  @override
  String get promoBenPhones => 'Use on more phones';

  @override
  String get promoAiVoice => 'Bill by voice';

  @override
  String get promoAiPhoto => 'Items from photo';

  @override
  String get promoAiAsk => 'Ask your shop';

  @override
  String get promoWeb => 'Web access';

  @override
  String get promoBusinesses => 'More businesses';

  @override
  String get promoPerMonth => 'per month';

  @override
  String get promoPerYear => 'per year';

  @override
  String get promoMonthly => 'Monthly';

  @override
  String get promoYearly => 'Yearly';

  @override
  String promoSave(int percent) {
    return 'Save $percent%';
  }

  @override
  String get promoPeriod => 'Billing period';

  @override
  String get promoGet => 'Get Premium';

  @override
  String get bsShowStorelyMark => 'Show “by Storely”';

  @override
  String get bsShowStorelyMarkHint =>
      'A small Storely logo at the bottom of invoices. Premium shops can turn it off.';

  @override
  String get billBalanceDue => 'Balance due';

  @override
  String get billYourDefault => 'Your default';

  @override
  String get billPreviousDesign => 'Previous design';

  @override
  String get billNextDesign => 'Next design';

  @override
  String get billIsCancelled => 'Bill cancelled';

  @override
  String get billEditChoose => 'What do you want to change?';

  @override
  String get billEditCustomer => 'Customer details and notes';

  @override
  String get billEditCustomerHint => 'The bill number stays the same.';

  @override
  String get billEditItems => 'Items and prices';

  @override
  String get billEditItemsHint =>
      'This bill is cancelled and its items open in a new bill with a new number.';

  @override
  String get billEditItemsConfirm => 'Cancel and edit';

  @override
  String get billPrintReceipt => 'Receipt printer';

  @override
  String get billPreviewFailed =>
      'Preview unavailable. The bill is saved, and you can still print or share it.';

  @override
  String get assistManual => 'Storely AI is unavailable. Continue manually.';

  @override
  String get assistSkip => 'Skip';

  @override
  String get assistSignIn => 'Sign in to use Storely AI.';

  @override
  String get assistVoiceDenied => 'Allow microphone access to speak a bill.';

  @override
  String get assistWhich => 'Which one?';

  @override
  String get assistNoMatch => 'Not in your items by this name';

  @override
  String get assistPickSearch => 'Search your items';

  @override
  String get assistPickEmpty => 'No similar item. Try another name, or skip.';

  @override
  String assistPickStep(int n, int total) {
    return '$n of $total';
  }

  @override
  String assistPickStock(String quantity) {
    return '$quantity in stock';
  }

  @override
  String assistPickUnit(String unit, String said) {
    return 'Sold in $unit, not $said';
  }

  @override
  String get assistListen => 'Listen';

  @override
  String get assistListenStop => 'Stop reading';

  @override
  String get assistSpeakerMissing =>
      'This phone has no voice for this language. Add one in your phone’s text-to-speech settings.';

  @override
  String get aiNoticeTitle => 'Before you use Storely AI';

  @override
  String get aiNoticeProviders =>
      'Storely AI uses models from Google and OpenAI. Either company may process what you send, whichever plan you have.';

  @override
  String get aiNoticeAnalyst =>
      'Storely Analyst sends your question, recent messages of the same chat, and only the shop results needed to answer. These can include customer and supplier names, phone numbers, sales and balances.';

  @override
  String get aiNoticeBiller =>
      'Storely Biller sends sound from the microphone while it is on, and the names and quantities of the items you added by voice. It never sends the prices or totals on your bill.';

  @override
  String get aiNoticeSpeech =>
      'The mic in chat uses your phone’s Android speech service, which may process the sound online. You see the text before you send it.';

  @override
  String get aiNoticeControl =>
      'Storely AI never saves a bill. Leave out passwords and payment details.';

  @override
  String get aiNoticeStocker =>
      'To read a photo or a file, Storely Stocker sends the photos you choose, or the first 15 rows of the file. They can show a supplier’s name, GSTIN, items, rates and amounts.';

  @override
  String get aiNoticeStockerKept =>
      'Storely keeps no copy of the photos or rows on its server. The items, customers and prices saved in your shop are not sent.';

  @override
  String get aiNoticeStockerControl =>
      'Storely Stocker can read wrongly. Check every item, quantity and price. Nothing changes until you save.';

  @override
  String get aiNoticeAgree => 'Agree and continue';

  @override
  String get aiNoticeLater => 'Not now';

  @override
  String get aiMicSpeak => 'Speak your question';

  @override
  String get aiMicFinish => 'Finish speaking';

  @override
  String get aiMicListening => 'Listening…';

  @override
  String get aiMicDenied => 'Allow microphone access to speak a question.';

  @override
  String get aiMicNoSpeech =>
      'I couldn’t hear you. Tap the mic and speak close to the phone.';

  @override
  String get aiMicOffline =>
      'Speech recognition needs internet on this phone. You can still type.';

  @override
  String get aiMicLanguage =>
      'This phone can’t recognise this language. Add it in your phone’s speech settings, or type.';

  @override
  String get aiMicUnavailable =>
      'Speech recognition stopped. Try again, or type your question.';

  @override
  String get aiReportTitle => 'Report this answer';

  @override
  String get aiReportWrong => 'Wrong information';

  @override
  String get aiReportOffensive => 'Offensive or harmful';

  @override
  String get aiReportOther => 'Something else';

  @override
  String get aiReportNote => 'Tell us more (optional)';

  @override
  String get aiReportSent =>
      'This question and answer will be sent to the Storely team.';

  @override
  String get aiReportSend => 'Send report';

  @override
  String get aiReportThanks => 'Thank you. Your report was sent.';

  @override
  String get aiReported => 'Reported';

  @override
  String get aiReportFailed =>
      'Could not send. Check your internet and try again.';

  @override
  String get aiReportLimit =>
      'You have sent many reports today. Please try again tomorrow.';

  @override
  String get billingSettings => 'Billing settings';

  @override
  String get billingSettingsVoice => 'Voice';

  @override
  String get billingSettingsPrinting => 'Printing';

  @override
  String get billingLanguages => 'Voice billing languages';

  @override
  String get billingLanguagesTitle => 'Which languages do you bill in?';

  @override
  String get billingLanguagesHint =>
      'English is always on. Choose up to 2 more. You can change this in App settings.';

  @override
  String get billerStart => 'Start voice billing';

  @override
  String get billerStop => 'Turn off the mic';

  @override
  String get billerOffline =>
      'Voice disconnected. Your items are safe. Tap the mic to continue.';

  @override
  String get billerEndedSilence =>
      'The mic turned off because nobody was speaking.';

  @override
  String get billerEndedLimit =>
      'Today’s voice time is used. It renews at midnight IST. Your items are still on the bill.';

  @override
  String get billerEndedAccess =>
      'Voice billing is no longer available for your account.';

  @override
  String get billerEndedReplaced =>
      'Voice billing started on another device, so the mic turned off here.';

  @override
  String get billerCapacity =>
      'Voice billing has reached today’s limit for all shops. Add items by hand.';

  @override
  String get billerBusy => 'Voice billing is busy. Try again in a minute.';

  @override
  String get billerFailed =>
      'Voice billing stopped. Check the bill, then tap the mic to continue.';

  @override
  String get billerUnavailable =>
      'Voice billing is unavailable. Add items by hand.';

  @override
  String get billerLocked => 'You changed this item by hand. Fix it by touch.';

  @override
  String get billerTooMuch =>
      'That is more than you added by voice. Fix it by touch.';

  @override
  String get billerUnknown =>
      'Couldn’t find the item to change. Fix it by touch.';

  @override
  String get billerChoose => 'Choose item';

  @override
  String get billerNotFound => 'Not found. Tap to search.';

  @override
  String get billerRemove => 'Remove';

  @override
  String billerCheck(String name) {
    return 'Check · heard “$name”';
  }

  @override
  String get billerCheckIt => 'Check it';

  @override
  String get billerChange => 'Change';

  @override
  String get billerRight => 'Yes, right item';

  @override
  String get billerSearch => 'Search items';

  @override
  String get billerNewItem => 'New item';

  @override
  String billerCheckReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items still say Check. Are they right?',
      one: '1 item still says Check. Is it right?',
    );
    return '$_temp0';
  }

  @override
  String get billerContinue => 'Yes, continue';

  @override
  String get billerReview => 'Review items';

  @override
  String get billerCheckBill =>
      'Check the bill for typed amounts before using voice.';

  @override
  String billerWarning(int seconds) {
    return 'Voice time ends in $seconds seconds';
  }

  @override
  String billerRemoved(String name) {
    return '$name removed';
  }

  @override
  String get avatar => 'Avatar';

  @override
  String get avatarTitle => 'Choose avatar';

  @override
  String get avatarHint => 'It listens and fills your bill';

  @override
  String get avatarDefault => 'Default';

  @override
  String get avatarBillBot => 'Bill bot';

  @override
  String get avatarFoldedBill => 'Folded bill';

  @override
  String get avatarDot => 'Dot';

  @override
  String get avatarPaperBag => 'Paper bag';

  @override
  String get billerStateOff => 'Off';

  @override
  String get billerStateListening => 'Listening';

  @override
  String get billerStateWorking => 'AI is working';

  @override
  String get billerStateOffline => 'No network';

  @override
  String get billerItemsSafe => 'Items are safe';

  @override
  String billerAdded(String name) {
    return '$name added';
  }

  @override
  String billerAddedCount(int count) {
    return '$count items added';
  }

  @override
  String billerUpdated(String name) {
    return '$name updated';
  }

  @override
  String get billerPartyAdded => 'Party added';

  @override
  String billerWhich(String item) {
    return 'Which $item?';
  }

  @override
  String billerMatches(String count) {
    return '$count items · Tap';
  }

  @override
  String billerPerUnit(String unit) {
    return 'per $unit';
  }

  @override
  String get billerNoStock => 'Out of stock';

  @override
  String get manual => 'Manual';

  @override
  String get manualVoice => 'Voice';

  @override
  String get manualVoiceIntro => 'Speak, and it fills the bill for you.';

  @override
  String get manualStart => 'Start';

  @override
  String get manualStart1 => 'Tap the mic once';

  @override
  String get manualStart2 => 'Say the items';

  @override
  String get manualStart3 => 'Tap again to stop';

  @override
  String get manualSay => 'What you can say';

  @override
  String get manualSayAdd => 'Adds items';

  @override
  String get manualSayChange => 'Changes the quantity';

  @override
  String get manualSayReduce => 'Takes some away';

  @override
  String get manualSayRemove => 'Removes the item';

  @override
  String get manualSayParty => 'Sets the party';

  @override
  String get manualMic => 'What the mic shows';

  @override
  String get manualMicOff => 'Tap to start';

  @override
  String get manualMicListening => 'It moves with your voice';

  @override
  String get manualMicWorking => 'You can keep talking';

  @override
  String get manualMicOffline => 'Your items are safe';

  @override
  String get manualGood => 'Good to know';

  @override
  String get manualNoSave => 'It never saves a bill';

  @override
  String get manualNoSaveHint => 'Check the bill, then tap Bill.';

  @override
  String get manualUnclear => 'Not sure which item?';

  @override
  String get manualUnclearHint => 'It asks you to choose from a list.';

  @override
  String get manualWrong => 'Wrong change?';

  @override
  String get manualWrongHint =>
      'Tap Undo. If you changed an item by hand, fix it by touch.';

  @override
  String get manualAvatar => 'Change the avatar';

  @override
  String get manualDaily => 'Daily voice time';

  @override
  String get manualDailyHint => 'The mic also turns off when nobody speaks.';

  @override
  String get manualPrivacy => 'Your privacy';

  @override
  String get manualPrivacyHint =>
      'Sound goes to Google or OpenAI only while the mic is on. Prices and totals are never sent.';

  @override
  String get manualLanguage => 'Language';

  @override
  String get manualLanguageHint => 'English and up to 2 more';

  @override
  String get manualSpeak => 'Speak';

  @override
  String get manualSpeakHint => 'Tap the mic and say the items.';

  @override
  String get manualScan => 'Scan';

  @override
  String get manualScanHint => 'Reads Storely labels and barcodes.';

  @override
  String get manualChange => 'Change items';

  @override
  String get manualQuantity => 'Use − and +';

  @override
  String get manualQuantityHint => 'Change the quantity on the item.';

  @override
  String get manualDeleteHint => 'Takes the item off the bill.';

  @override
  String get manualStock => 'Stock';

  @override
  String get manualOversell => 'Selling more than your stock?';

  @override
  String get manualOversellHint =>
      'You see a warning. Stock then goes below zero.';

  @override
  String get manualFinish => 'Finish the bill';

  @override
  String get manualFinish1 => 'Tap Bill';

  @override
  String get manualFinish2 => 'Add party, discount, payment';

  @override
  String get manualFinish3 => 'Save the bill';

  @override
  String get manualBefore => 'Before you save';

  @override
  String get manualDraft => 'You can still change everything';

  @override
  String get manualDraftHint => 'It is only a draft.';

  @override
  String manualHoldHint(String path) {
    return '$path keeps it for later.';
  }

  @override
  String get manualAfter => 'After you save';

  @override
  String get manualFixed => 'Price and GST stay the same';

  @override
  String get manualFixedHint => 'Even if you change the item later.';

  @override
  String get manualMistake => 'Made a mistake?';

  @override
  String get manualMistakeHint =>
      'Cancel the bill, then duplicate it as a new one.';

  @override
  String billerUnclearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items need a choice',
      one: '1 item needs a choice',
    );
    return '$_temp0';
  }

  @override
  String billerReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count spoken items are not on the bill yet. Choose or remove them first.',
      one: '1 spoken item is not on the bill yet. Choose or remove it first.',
    );
    return '$_temp0';
  }

  @override
  String partySaid(String name) {
    return 'You said “$name”. Who is it?';
  }

  @override
  String partyCreate(String name) {
    return 'Create new party “$name”';
  }

  @override
  String partyUseName(String name) {
    return 'Use “$name” on this bill';
  }

  @override
  String partySeeAll(int count) {
    return 'See all $count';
  }

  @override
  String get partyCreateFailed =>
      'Could not create the party. Tap the party box to add it.';

  @override
  String get partiesAllSettled => 'All settled';

  @override
  String get dayBookCameIn => 'Came in';

  @override
  String get dayBookWentOut => 'Went out';

  @override
  String get dayBookCash => 'Cash for the day';

  @override
  String get dayBookCashHint =>
      'Cash received, less cash refunds, cash expenses and cash paid to suppliers.';

  @override
  String get dayBookSales => 'Sales (bills)';

  @override
  String get dayBookEmpty => 'Nothing recorded on this day';

  @override
  String get dayBookPrevious => 'Previous day';

  @override
  String get dayBookNext => 'Next day';

  @override
  String dayBookBill(String number) {
    return 'Bill $number';
  }

  @override
  String dayBookCreditNote(String number) {
    return 'Credit note $number';
  }

  @override
  String dayBookPartPaid(String amount) {
    return '$amount due';
  }

  @override
  String get dayBookExpense => 'Expense';

  @override
  String get reportsSales => 'Sales';

  @override
  String get reportsReceived => 'Received';

  @override
  String get reportsAll => 'All reports';

  @override
  String get reportsExplainWeek => 'Explain my week';

  @override
  String get reportsProfitLoss => 'Profit & loss';

  @override
  String get reportsDues => 'Dues ageing';

  @override
  String get reportsStock => 'Stock value';

  @override
  String get reportsExpiring => 'Expiring';

  @override
  String get reportsTax => 'Tax summary';

  @override
  String get moreGetWebsite => 'Get a website';

  @override
  String get moreStaff => 'Staff';

  @override
  String get moreWeb => 'Storely on web';

  @override
  String get moreRefer => 'Refer a friend';

  @override
  String moreReferText(String link) {
    return 'I use Storely to make bills and manage stock in my shop. Try it: $link';
  }

  @override
  String get cardTitle => 'Business card';

  @override
  String get cardBannerTitle => 'Make your business card';

  @override
  String get cardBannerHint => 'Pick a design and share it';

  @override
  String get cardChoose => 'Choose a design';

  @override
  String cardDesign(int number) {
    return 'Card design $number';
  }

  @override
  String get cardShare => 'Share card';

  @override
  String get cardShareFailed => 'Could not share the card. Try again.';

  @override
  String get cardMissingDetails =>
      'Add your phone and address in the shop profile to show them here.';

  @override
  String get calcTitle => 'Business calculator';

  @override
  String get calcSum => 'Sum';

  @override
  String get calcGst => 'GST';

  @override
  String get calcProfit => 'Profit';

  @override
  String get calcClear => 'Clear';

  @override
  String get calcDelete => 'Delete last';

  @override
  String get calcAmount => 'Amount';

  @override
  String get calcGstIncluded => 'Amount already includes GST';

  @override
  String get calcBeforeGst => 'Before GST';

  @override
  String get calcWithGst => 'With GST';

  @override
  String get calcCost => 'Cost price';

  @override
  String get calcPrice => 'Selling price';

  @override
  String get calcMargin => 'Margin on selling price';

  @override
  String get calcMarkup => 'Markup on cost';

  @override
  String get waTitle => 'WhatsApp marketing';

  @override
  String get waMessage => 'Message';

  @override
  String waNameHint(String name) {
    return '$name becomes each customer’s name.';
  }

  @override
  String get waShareGroup => 'Share to a group or status';

  @override
  String get waCustomers => 'Send to customers';

  @override
  String get waHow =>
      'WhatsApp opens with the message ready. You press send there.';

  @override
  String waAway(int days) {
    return 'Not seen in $days days';
  }

  @override
  String get waNobody => 'No customers here';

  @override
  String get waNobodyHint =>
      'Add phone numbers to your customers to message them.';

  @override
  String get waSend => 'Send';

  @override
  String get waOpened => 'Opened';

  @override
  String get waOffer => 'Offer';

  @override
  String get waNewStock => 'New stock';

  @override
  String get waFestival => 'Festival';

  @override
  String get waThanks => 'Thank you';

  @override
  String waOfferText(String name, String shop) {
    return 'Namaste $name,\n\nThere is a special offer at $shop this week. Visit us soon!';
  }

  @override
  String waNewStockText(String name, String shop) {
    return 'Namaste $name,\n\nNew stock has arrived at $shop. Come and have a look!';
  }

  @override
  String waFestivalText(String name, String shop) {
    return 'Namaste $name,\n\nWarm festival wishes to you and your family from $shop!';
  }

  @override
  String waThanksText(String name, String shop) {
    return 'Namaste $name,\n\nThank you for shopping at $shop. See you again soon!';
  }

  @override
  String get onboardWelcome => 'Welcome to Storely';

  @override
  String get reportsLoadFailed => 'Could not load this report';

  @override
  String get reportsThisMonth => 'This month';

  @override
  String get reportsThisYear => 'This year';

  @override
  String get reportsPickDates => 'Pick dates';

  @override
  String get reportsVsBefore => 'vs the days before';

  @override
  String reportsMostSales(String when) {
    return 'Most sales: $when';
  }

  @override
  String get reportsProfit => 'Profit';

  @override
  String get reportsAfterExpenses => 'After expenses';

  @override
  String get reportsBeforeExpenses => 'Before expenses';

  @override
  String get reportsProfitPartial => 'Leaves out items with no cost price';

  @override
  String get reportsCollect => 'To collect';

  @override
  String reportsOverdue(String amount) {
    return '$amount older than 30 days';
  }

  @override
  String reportsCustomerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String get reportsPay => 'To pay';

  @override
  String reportsSupplierCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suppliers',
      one: '1 supplier',
    );
    return '$_temp0';
  }

  @override
  String get reportsLowStock => 'Low stock items';

  @override
  String reportsSoldOut(int count) {
    return '$count sold out';
  }

  @override
  String get reportsReturns => 'Returns';

  @override
  String reportsReturnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count returns',
      one: '1 return',
    );
    return '$_temp0';
  }

  @override
  String get reportsAverageBill => 'Average bill';

  @override
  String reportsPurchasesUnrecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count purchases have no payment details, so you may owe more.',
      one: '1 purchase has no payment details, so you may owe more.',
    );
    return '$_temp0';
  }

  @override
  String get reportsItemSales => 'Item sales';

  @override
  String get reportsCustomerSales => 'Customer sales';

  @override
  String get reportsBillProfit => 'Bill-wise profit';

  @override
  String get reportsSupplierDues => 'Supplier dues';

  @override
  String get reportsNoSales => 'No sales in these dates';

  @override
  String get reportsNoSupplierDues => 'You owe nothing to suppliers';

  @override
  String get reportsBySales => 'Most sales';

  @override
  String get reportsByQuantity => 'Most sold';

  @override
  String get reportsByProfit => 'Most profit';

  @override
  String get reportsItemsSold => 'Different items sold';

  @override
  String get reportsNoCost => 'No cost price';

  @override
  String reportsProfitAmount(String amount) {
    return 'Profit $amount';
  }

  @override
  String partiesWalkInDues(String amount) {
    return '$amount on bills with no saved customer';
  }

  @override
  String get reportsStockAdded => 'Stock added';

  @override
  String get reportsNoBill => 'No supplier bill';

  @override
  String get cardSharePremium => 'Get Premium to share';

  @override
  String get cardPremiumHint =>
      'This is a Premium design. You can preview it, and share it with Premium.';

  @override
  String get cardPremium => 'Premium';

  @override
  String get promoChipCards => 'Premium card designs';

  @override
  String moreWebFailed(String link) {
    return 'Could not open the browser. Go to $link on your computer.';
  }

  @override
  String get webReqTitle => 'Get a website';

  @override
  String get webReqHeading => 'A website for your shop';

  @override
  String get webReqIntro =>
      'Tell us what you need. We will contact you about the design and price.';

  @override
  String get webReqShop => 'Shop name';

  @override
  String get webReqPhone => 'Phone number';

  @override
  String get webReqCity => 'City';

  @override
  String get webReqSells => 'What do you sell?';

  @override
  String get webReqNeeds => 'What should it do?';

  @override
  String get webReqNeedItems => 'Show my items';

  @override
  String get webReqNeedOrders => 'Take orders';

  @override
  String get webReqNeedContact => 'Contact and map';

  @override
  String get webReqNeedUnsure => 'Not sure yet';

  @override
  String get webReqNote => 'Anything else?';

  @override
  String get webReqRequired => 'Please fill this in';

  @override
  String get webReqPhoneInvalid => 'Enter a valid phone number';

  @override
  String get webReqSend => 'Send by email';

  @override
  String get webReqHow =>
      'Your email app opens with these details ready. You press send there.';

  @override
  String webReqNoMail(String email) {
    return 'No email app found. Details copied. Send them to $email.';
  }

  @override
  String moreHi(String name) {
    return 'Hi, $name 👋';
  }

  @override
  String moreProfileDone(int percent) {
    return '$percent% complete';
  }

  @override
  String get moreAddGstin => 'Add GSTIN';

  @override
  String get moreAddPhone => 'Add phone';

  @override
  String get moreAddAddress => 'Add address';

  @override
  String get moreAddType => 'Add business type';

  @override
  String get moreAddLogo => 'Add logo';

  @override
  String get appSettingsHint => 'Theme, language, app lock';

  @override
  String get languageSamePhone => 'Same as phone';

  @override
  String get accDetails => 'Your details';

  @override
  String get accYourName => 'Your name';

  @override
  String get accNameHint => 'Optional. Not shown on bills';

  @override
  String get accDeleteSub => 'Deletes your account and its cloud copy for good';

  @override
  String get expAdd => 'Add expense';

  @override
  String get expEdit => 'Edit expense';

  @override
  String get expSpent => 'Spent this month';

  @override
  String expSpentIn(String month) {
    return 'Spent in $month';
  }

  @override
  String get expPrevMonth => 'Previous month';

  @override
  String get expNextMonth => 'Next month';

  @override
  String get expAll => 'All expenses';

  @override
  String get expShowAll => 'Show all';

  @override
  String get expEmpty => 'No expenses this month';

  @override
  String get expEmptyHint =>
      'Add rent, salary, tea or transport to see your real profit.';

  @override
  String get expDeleteTitle => 'Delete expense?';

  @override
  String expDeleteBody(String category, String amount) {
    return 'Remove this $category expense of $amount?';
  }

  @override
  String get expDeleted => 'Expense deleted';

  @override
  String get expLoadFailed => 'Expenses could not be loaded';

  @override
  String expDeleteFailed(String error) {
    return 'Could not delete: $error';
  }

  @override
  String get expAmount => 'Amount';

  @override
  String get expAmountNeeded => 'Enter an amount';

  @override
  String get expWhatFor => 'What was it for?';

  @override
  String get expPaidBy => 'Paid by';

  @override
  String get expBank => 'Bank';

  @override
  String get expYesterday => 'Yesterday';

  @override
  String get expAddNote => 'Add a note';

  @override
  String get expNote => 'Note (optional)';

  @override
  String get expSaving => 'Saving…';

  @override
  String get expSave => 'Save expense';

  @override
  String get expCatRent => 'Rent';

  @override
  String get expCatSalary => 'Salary';

  @override
  String get expCatElectricity => 'Electricity';

  @override
  String get expCatTransport => 'Transport';

  @override
  String get expCatTea => 'Tea & snacks';

  @override
  String get expCatRepairs => 'Repairs';

  @override
  String get expCatPhone => 'Phone & internet';

  @override
  String get expCatOther => 'Other';

  @override
  String get purNew => 'New purchase';

  @override
  String get purOwnersOnly =>
      'Purchase history is available to owners and admins.';

  @override
  String get purLoadFailed => 'Purchases could not be loaded';

  @override
  String get purEmpty => 'No purchases yet';

  @override
  String get purEmptyHint =>
      'Enter a supplier bill to add its stock and keep track of what you owe.';

  @override
  String get purSearch => 'Supplier, bill number or item';

  @override
  String get purClearSearch => 'Clear search';

  @override
  String get purNothing => 'Nothing here';

  @override
  String get purNothingHint => 'Try another search or filter.';

  @override
  String get purNoSupplier => 'No supplier';

  @override
  String get purFilterAll => 'All';

  @override
  String get purFilterToPay => 'To pay';

  @override
  String get purFilterOverdue => 'Overdue';

  @override
  String get purReturned => 'Returned';

  @override
  String get purSuppliersToPay => 'Suppliers to pay';

  @override
  String get purPay => 'Pay';

  @override
  String get purView => 'View';

  @override
  String purPayTo(String name) {
    return 'Pay $name';
  }

  @override
  String purViewWho(String name) {
    return 'View $name';
  }

  @override
  String purDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days late',
      one: '1 day late',
    );
    return '$_temp0';
  }

  @override
  String purDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get purNoDueDate => 'No due date';

  @override
  String get purBoughtMonth => 'Bought this month';

  @override
  String get purAll => 'All purchases';

  @override
  String purBillNo(String number) {
    return 'Bill $number';
  }

  @override
  String purLeft(String amount) {
    return '$amount left';
  }

  @override
  String get purSyncReview => 'Sync needs review';

  @override
  String get purSyncWaiting => 'Waiting to sync';

  @override
  String get purOnline => 'Online';

  @override
  String get purReversed => 'Reversed';

  @override
  String purOverdueDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Overdue $count days',
      one: 'Overdue 1 day',
    );
    return '$_temp0';
  }

  @override
  String get purPartPaid => 'Part paid';

  @override
  String get purNotNoted => 'Payment not noted';

  @override
  String get purErrPayments =>
      'Cannot reverse this purchase while supplier payments are recorded against it. Reverse those payments first.';

  @override
  String get purErrStockUsed =>
      'Cannot complete this action because some of the received stock has already been sold or adjusted.';

  @override
  String get purErrReturns =>
      'Cannot reverse this purchase because purchase returns (debit notes) have already been recorded against it.';

  @override
  String get purErrReversed => 'This purchase has already been reversed.';

  @override
  String get purErrRefund =>
      'Select a refund method because the return exceeds the remaining balance due.';

  @override
  String get purTerms => 'Record payment terms';

  @override
  String get purTaxField => 'GST / Tax (₹)';

  @override
  String get purOtherCharges => 'Other charges (₹)';

  @override
  String get purDiscountField => 'Discount (₹)';

  @override
  String get purRoundOffField => 'Round-off (₹)';

  @override
  String get purRoundOffHelp =>
      'Use a minus sign when the bill was rounded down.';

  @override
  String get purPayStatus => 'Payment status';

  @override
  String get purPaidNowAmount => 'Amount paid now (₹)';

  @override
  String get purPayMethod => 'Payment method';

  @override
  String get purSetDue => 'Set due date (optional)';

  @override
  String purDueDate(String date) {
    return 'Due date: $date';
  }

  @override
  String get purBadAmounts => 'Enter valid amounts with up to two decimals.';

  @override
  String get purBadPartial => 'Enter a valid partial payment amount.';

  @override
  String get purSaveTerms => 'Save terms';

  @override
  String get purTermsSaved => 'Payment terms recorded.';

  @override
  String get purReturnTitle => 'Return items (Debit note)';

  @override
  String purReturnable(String quantity, String cost) {
    return 'Returnable: $quantity · $cost';
  }

  @override
  String get purReturnQty => 'Return qty';

  @override
  String get purReason => 'Reason (min 3 characters)';

  @override
  String get purTaxCredit => 'Tax / GST credit (₹, optional)';

  @override
  String get purReturnTotal => 'Return total';

  @override
  String get purRefundDue => 'Refund due from supplier';

  @override
  String get purRefundMethod => 'Refund method';

  @override
  String get purReasonShort => 'Enter a reason of at least 3 characters.';

  @override
  String purBadQty(String name) {
    return 'Invalid quantity for $name.';
  }

  @override
  String purQtyOver(String name, String limit) {
    return 'Return qty for $name exceeds $limit.';
  }

  @override
  String get purReturnNone => 'Enter a return quantity for at least one item.';

  @override
  String get purBadTax => 'Enter a valid tax amount.';

  @override
  String get purRecordReturn => 'Record return';

  @override
  String get purReturnSaved => 'Purchase return recorded.';

  @override
  String get purReverse => 'Reverse purchase';

  @override
  String get purReverseBody =>
      'Reversing removes the received stock and excludes this purchase from supplier dues.';

  @override
  String get purReverseReason => 'Reversal reason (min 3 characters)';

  @override
  String get purReverseDone => 'Purchase reversed.';

  @override
  String get purOne => 'Purchase';

  @override
  String get purReversedTitle => 'Reversed purchase';

  @override
  String purReasonIs(String reason) {
    return 'Reason: $reason';
  }

  @override
  String purReversedOn(String date) {
    return 'Reversed on $date';
  }

  @override
  String get purPaySupplier => 'Pay supplier';

  @override
  String get purReturnItems => 'Return items';

  @override
  String get purNotNotedHint =>
      'Payment is not noted, so this bill is left out of what you owe.';

  @override
  String get purSignInHint =>
      'Sign in to sync this shop to record payment terms, return items or reverse a purchase.';

  @override
  String get purFreight => 'Freight';

  @override
  String get purRoundOff => 'Round-off';

  @override
  String purItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get purPayments => 'Payments';

  @override
  String get purDebitNote => 'Debit note';

  @override
  String purReturnNo(String number) {
    return 'Return $number';
  }

  @override
  String get purTakenOff => 'Taken off what you owe';

  @override
  String purRefundBy(String method) {
    return 'Refund · $method';
  }

  @override
  String purPaidAmount(String amount) {
    return 'Paid $amount';
  }

  @override
  String purYouOwe(String amount) {
    return 'You owe $amount';
  }

  @override
  String get purAllPaid => 'Nothing left to pay';

  @override
  String purPayBy(String date) {
    return 'Pay by $date';
  }

  @override
  String purBatch(String number) {
    return 'Batch $number';
  }

  @override
  String purExpires(String date) {
    return 'Expires $date';
  }

  @override
  String purCountReturned(String quantity) {
    return '$quantity returned';
  }

  @override
  String get spayNoAccess => 'Supplier payments require admin access.';

  @override
  String get spayLoadFailed => 'Could not load supplier payments';

  @override
  String get spaySaved =>
      'Payment saved on this device. Sync to confirm it with the shop.';

  @override
  String get spayReverseTitle => 'Reverse supplier payment';

  @override
  String get spayReverseBody =>
      'Reversing restores the balance due on the allocated purchase receipts.';

  @override
  String get spayReverseAction => 'Reverse payment';

  @override
  String get spayReversed => 'Supplier payment reversed.';

  @override
  String get spayNotSynced => 'Not synced yet';

  @override
  String spayLastSynced(String time) {
    return 'Last synced: $time';
  }

  @override
  String get spayFailed => 'Needs attention / Failed';

  @override
  String get spayConfirmed => 'Confirmed';

  @override
  String get spayLocal => 'Local only';

  @override
  String get spayPending => 'Pending sync';

  @override
  String spayBalance(String amount) {
    return 'Confirmed balance: $amount';
  }

  @override
  String spayPendingHere(String amount) {
    return 'Pending on this device: $amount';
  }

  @override
  String spayProjected(String amount) {
    return 'Projected balance after sync: $amount';
  }

  @override
  String spayUnrecorded(int count) {
    return '$count purchase(s) have unrecorded payment terms and are excluded from dues.';
  }

  @override
  String spayFailedCount(int count) {
    return '$count queued payment(s) need attention.';
  }

  @override
  String get spayReceipts => 'Bills';

  @override
  String get spayNotRecorded => 'Not recorded';

  @override
  String get spayAllocation => 'For which bill?';

  @override
  String get spayFifo => 'Oldest unpaid bill first';

  @override
  String get spayAmount => 'Amount (₹)';

  @override
  String get spayReference => 'Reference (optional)';

  @override
  String spayDate(String date) {
    return 'Payment date: $date';
  }

  @override
  String get spaySave => 'Save payment';

  @override
  String get spaySync => 'Sync payments';

  @override
  String get spayConfirmedList => 'Confirmed server payments';

  @override
  String spayRef(String reference) {
    return 'Ref: $reference';
  }

  @override
  String get spayReverse => 'Reverse';

  @override
  String get spayQueue => 'Payments waiting to sync';

  @override
  String get spayOneInvoice => 'Specific invoice';

  @override
  String npDecimals(int places) {
    return 'Enter a number with up to $places decimal places';
  }

  @override
  String npPercentOf(String amount) {
    return 'Of $amount, the items with GST';
  }

  @override
  String npPercentOff(String amount, String total) {
    return '$amount off $total';
  }

  @override
  String get npDiscountPercent => 'Discount (%)';

  @override
  String get npMax100 => 'Enter 100 or less';

  @override
  String get npPercent => 'Percent (%)';

  @override
  String get npRupees => 'Rupees (₹)';

  @override
  String get npUnfinished => 'Unfinished purchases';

  @override
  String get npStartNew => 'Start a new purchase';

  @override
  String get npAddNewSupplier => 'Add a new supplier';

  @override
  String npAddNamed(String name) {
    return 'Add “$name”';
  }

  @override
  String get npWhoFrom => 'Who is this bill from?';

  @override
  String get npSearchSuppliers => 'Search suppliers';

  @override
  String get npCashPurchase => 'Cash purchase, nothing to pay later';

  @override
  String npMaxLines(int count) {
    return 'A purchase can have up to $count lines.';
  }

  @override
  String get npOwnersOnly => 'Purchases are available to owners and admins';

  @override
  String get npDraftKept => 'Your draft is preserved.';

  @override
  String get npItemSearch => 'Name, code or barcode';

  @override
  String npFrom(String name) {
    return 'From $name';
  }

  @override
  String get npRunningLow => 'Running low';

  @override
  String get npNewItem => 'New item';

  @override
  String get npNoMatch => 'No items match';

  @override
  String get npNoMatchHint =>
      'Only items that keep stock show here. Add it as a new item if it is not in your shop yet.';

  @override
  String get npAddNewItem => 'Add new item';

  @override
  String npOnBill(String items) {
    return '$items on this bill';
  }

  @override
  String npPacksFree(String quantity) {
    return '$quantity free';
  }

  @override
  String npPackEach(String quantity) {
    return '$quantity each';
  }

  @override
  String npPercentOffLine(String percent) {
    return '$percent% off';
  }

  @override
  String npAmountOffLine(String amount) {
    return '$amount off';
  }

  @override
  String npInclGst(String rate) {
    return 'incl. $rate% GST';
  }

  @override
  String npPlusGst(String rate) {
    return '+ $rate% GST';
  }

  @override
  String get npNoCost => 'No cost yet';

  @override
  String npLastCost(String amount) {
    return 'Last cost $amount';
  }

  @override
  String npStock(String quantity) {
    return 'stock $quantity';
  }

  @override
  String npCameIn(String name, String size) {
    return 'Came in $name of $size. Tap to use';
  }

  @override
  String get npPacks => 'packs';

  @override
  String get npPack => 'pack';

  @override
  String get npAdd => 'Add';

  @override
  String npLines(int count) {
    return '$count lines';
  }

  @override
  String npOneLess(String name) {
    return 'One less $name';
  }

  @override
  String npOneMore(String name) {
    return 'One more $name';
  }

  @override
  String get npQtyPositive => 'Enter a quantity greater than zero';

  @override
  String get npBadCost => 'Enter a valid cost';

  @override
  String npAdds(String quantity, String cost, String mode, String total) {
    return 'Adds $quantity at $cost each$mode. Line total $total.';
  }

  @override
  String get npModeWith => '(with GST)';

  @override
  String get npModeBefore => '(before GST)';

  @override
  String npCostUp(String percent, String amount) {
    return 'Cost up $percent% from $amount.';
  }

  @override
  String npCostDown(String percent, String amount) {
    return 'Cost down $percent% from $amount.';
  }

  @override
  String get npCostsOwners =>
      'Purchase costs are available to owners and admins only.';

  @override
  String npInStock(String quantity) {
    return 'In stock $quantity';
  }

  @override
  String npLastCostSmall(String amount) {
    return 'last cost $amount';
  }

  @override
  String npCheckBill(String fields) {
    return 'Check against the bill: $fields';
  }

  @override
  String npQuantity(String unit) {
    return 'Quantity ($unit)';
  }

  @override
  String npCostPer(String unit) {
    return 'Cost per $unit';
  }

  @override
  String get npGstField => 'GST % on this item (optional)';

  @override
  String get npGstRate => 'Use a GST rate such as 5, 12, 18 or 28';

  @override
  String get npCostIs => 'The cost above is';

  @override
  String get npWithGst => 'With GST';

  @override
  String get npBeforeGst => 'Before GST';

  @override
  String get npBoxTitle => 'Box, free items and discount';

  @override
  String npLastPack(String name, String size) {
    return 'Bought last time in $name of $size. Use this';
  }

  @override
  String npPerPack(String unit) {
    return '$unit in one box or pack';
  }

  @override
  String npPerPackHelp(String unit) {
    return 'Fill this when the bill counts boxes. Stock still counts $unit.';
  }

  @override
  String get npPackName => 'Pack name, such as Box';

  @override
  String get npFree => 'Free quantity';

  @override
  String get npFreeHelp => 'For 10 + 1 free, enter 10 above and 1 here.';

  @override
  String npLineDiscount(String unit) {
    return 'Discount on this line ($unit)';
  }

  @override
  String get npNewPriceTitle => 'New selling price or MRP';

  @override
  String get npNewPrice => 'New selling price (₹)';

  @override
  String npNowKeeps(String amount) {
    return 'Now $amount. Blank keeps it.';
  }

  @override
  String get npNewMrp => 'New MRP (₹)';

  @override
  String get npNoMrp => 'No MRP saved yet.';

  @override
  String get npBatchTitle => 'Batch and expiry (optional)';

  @override
  String get npBatchNo => 'Batch number';

  @override
  String get npChooseExpiry => 'Choose expiry date';

  @override
  String get npClearExpiry => 'Clear expiry';

  @override
  String get npAddToPurchase => 'Add to purchase';

  @override
  String get npUpdateLine => 'Update line';

  @override
  String get npAddAgain => 'Add again at another cost or batch';

  @override
  String get npLeaveTitle => 'Leave without saving recent edits?';

  @override
  String get npLeaveBody =>
      'Your previously saved draft is preserved. Recent edits could not be saved.';

  @override
  String get npLeave => 'Leave';

  @override
  String get npBillDiscount => 'Discount on the whole bill';

  @override
  String npMakeIt(String amount) {
    return 'Make it $amount';
  }

  @override
  String get npHowMuchPaid => 'How much did you pay?';

  @override
  String get npPaidNow => 'Paid now (₹)';

  @override
  String get npPaidNowNeeded => 'Enter the amount paid now';

  @override
  String npRemoved(String name) {
    return '$name removed';
  }

  @override
  String get npTooManySplit =>
      'Use up to 200 purchase rows. Split this file first.';

  @override
  String get npTooMany => 'Use up to 200 purchase rows.';

  @override
  String get npMaybeSaved => 'This bill may already be saved';

  @override
  String get npPhotosBefore => 'These photos were added to a purchase before.';

  @override
  String npBeforeFrom(String supplier, String date, String amount) {
    return 'You have a purchase from $supplier dated $date for $amount.';
  }

  @override
  String get npThisSupplier => 'this supplier';

  @override
  String get npAddAnyway => 'Add anyway';

  @override
  String get npDoNotAdd => 'Do not add';

  @override
  String get npDiscardTitle => 'Discard purchase draft?';

  @override
  String get npDiscardBody =>
      'Remove the saved draft and all staged lines? Stock has not changed.';

  @override
  String get npKeepDraft => 'Keep draft';

  @override
  String npSaved(String items) {
    return 'Purchase saved · $items';
  }

  @override
  String get npDiscardDraft => 'Discard draft';

  @override
  String get npSaving => 'Saving purchase…';

  @override
  String get npStockHint => 'Stock changes only when you save the purchase.';

  @override
  String get npSaveNew => 'Save & new';

  @override
  String npWillOwe(String amount) {
    return 'You will owe $amount';
  }

  @override
  String get npPaidFull => 'Paid in full';

  @override
  String get npSavingDraft => 'Saving draft…';

  @override
  String get npDraftSaved => 'Draft saved on this phone';

  @override
  String npDraftFailed(String error) {
    return 'Draft not saved: $error';
  }

  @override
  String get npTryAgain => 'Try saving again';

  @override
  String get npChooseSupplier => 'Choose supplier';

  @override
  String npOweAlready(String amount) {
    return 'You owe $amount already';
  }

  @override
  String get npBillNumber => 'Bill number';

  @override
  String get npAddNumber => 'Add number';

  @override
  String get npSupplierBillNo => 'Supplier bill number';

  @override
  String get npBillNoHelp =>
      'Storely stops the same bill from being saved twice.';

  @override
  String get npScanItem => 'Scan an item';

  @override
  String get npImportFile => 'Import file';

  @override
  String get npGstTyped => 'GST (typed)';

  @override
  String get npGstOnBill => 'GST on this bill';

  @override
  String get npGstAmount => 'GST (₹)';

  @override
  String npGstBlank(String amount) {
    return 'Blank uses the GST of the items: $amount';
  }

  @override
  String get npGstLeaveOut => 'Leave out GST already inside the item costs.';

  @override
  String get npFreightTitle => 'Freight and other charges';

  @override
  String get npCharges => 'Charges (₹)';

  @override
  String npDiscountPct(String percent) {
    return 'Discount ($percent%)';
  }

  @override
  String npItemsBeforeGst(String items) {
    return '$items before GST';
  }

  @override
  String get npPrintedTitle => 'Total printed on the bill';

  @override
  String get npPrintedField => 'Printed total (₹)';

  @override
  String get npPrintedHelp => 'Storely checks that the purchase comes to this.';

  @override
  String get npNotYet => 'Not yet';

  @override
  String get npPartOfIt => 'Part of it';

  @override
  String get npInFull => 'In full';

  @override
  String get npHavePaid => 'Have you paid?';

  @override
  String get npUntilChoose =>
      'Until you choose, this bill is left out of what you owe.';

  @override
  String get npRestBy => 'Pay the rest by';

  @override
  String get npNote => 'Note';

  @override
  String get npNoteField => 'Note for this purchase';

  @override
  String npDays(int count) {
    return '$count days';
  }

  @override
  String get npPickDate => 'Pick a date';

  @override
  String get npClearDue => 'Clear due date';

  @override
  String get npNewToShop => 'New to your shop';

  @override
  String npFileRow(String number) {
    return 'File row $number';
  }

  @override
  String npCheck(String fields) {
    return 'Check: $fields';
  }

  @override
  String npLineDetails(String name) {
    return 'GST, box and discount of $name';
  }

  @override
  String npRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get npCheckPrinted => 'Check against the printed total';

  @override
  String npMoreThan(String difference, String total) {
    return '$difference more than the printed $total';
  }

  @override
  String npLessThan(String difference, String total) {
    return '$difference less than the printed $total';
  }

  @override
  String get npMatches => 'Matches the printed total';

  @override
  String npPutRoundOff(String amount) {
    return 'Put $amount in round-off';
  }

  @override
  String pbCheckDetails(String fields) {
    return 'Check these bill details: $fields.';
  }

  @override
  String pbCheckLine(String name, String fields) {
    return 'Check $name: $fields.';
  }

  @override
  String get pbDiscountOver => 'The discount is more than the bill amount.';

  @override
  String get pbRoundOffBig =>
      'The round-off is too large. Check the item rates.';

  @override
  String pbMismatch(String printed, String total) {
    return 'The bill says $printed but this comes to $total. Check the items, GST, charges, discount and round-off.';
  }

  @override
  String get pbNeedSupplier => 'Choose a supplier to record payment.';

  @override
  String get pbNeedPaid => 'Enter the amount paid now.';

  @override
  String get pbPaidCovers =>
      'The amount paid covers the bill. Choose Paid in full.';

  @override
  String get pbDueEarly => 'The due date is before the purchase date.';

  @override
  String get pfBillNumber => 'bill number';

  @override
  String get pfBillDate => 'bill date';

  @override
  String get pfFreight => 'freight';

  @override
  String get pfRoundOff => 'round-off';

  @override
  String get pfPrinted => 'printed total';

  @override
  String get pfFree => 'free quantity';

  @override
  String get pfPackSize => 'how many in one box or pack';

  @override
  String get pfBatch => 'batch';

  @override
  String get pfExpiry => 'expiry';

  @override
  String get pfQuantity => 'quantity';

  @override
  String get pfRate => 'rate';

  @override
  String get pfDiscount => 'discount';

  @override
  String get brWhich => 'Which item is this?';

  @override
  String get brNeedName => 'Enter the item name';

  @override
  String get brNameTaken =>
      'You already have an item with this name. Tap Change to choose it.';

  @override
  String get brNeedPrice => 'Enter the selling price';

  @override
  String get brNeedUnit => 'Enter the unit';

  @override
  String get brNeedPack => 'Say how many are in one';

  @override
  String get brLeaveTitle => 'Leave this bill?';

  @override
  String get brLeaveBody =>
      'Nothing was added. To use this bill later, its photo has to be read again.';

  @override
  String get brStay => 'Stay';

  @override
  String get brTitle => 'Check the items';

  @override
  String brWaiting(int count) {
    return '$count still to answer';
  }

  @override
  String brAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count items to the purchase',
      one: 'Add 1 item to the purchase',
    );
    return '$_temp0';
  }

  @override
  String get brIntro =>
      'Storely Stocker can read a bill wrongly. Say which item each line is. Storely then checks the amounts and marks what you should look at.';

  @override
  String brFrom(String name) {
    return 'Bill from “$name”';
  }

  @override
  String brOnPurchase(String name) {
    return 'Supplier on this purchase: $name';
  }

  @override
  String brAddSupplier(String name) {
    return 'Add “$name” as a new supplier';
  }

  @override
  String brShowAll(int count) {
    return 'Show all $count lines';
  }

  @override
  String get brOnBill => 'On the bill';

  @override
  String get brNoName => 'Name not readable';

  @override
  String get brLeftOut => 'Left out of this purchase';

  @override
  String brYourItem(String name) {
    return 'Your item: $name';
  }

  @override
  String get brNewForShop => 'New item for your shop';

  @override
  String get brItemName => 'Item name';

  @override
  String get brSameNew => 'Same new item as above';

  @override
  String get brPrice => 'Selling price (₹)';

  @override
  String get brUnit => 'Unit, such as pcs or kg';

  @override
  String brInOne(String unit, String pack) {
    return '$unit in one $pack';
  }

  @override
  String brInOneHelp(String unit) {
    return 'Stock counts $unit. Enter 1 if the bill counts $unit too.';
  }

  @override
  String get brChange => 'Change';

  @override
  String get brAnother => 'Another item';

  @override
  String get brPutBack => 'Put back';

  @override
  String get brLeaveOut => 'Leave out';

  @override
  String get brSearch => 'Search your items';

  @override
  String brNewNamed(String name) {
    return 'New item “$name”';
  }

  @override
  String get irRowLimit =>
      'Row number exceeds 2020. Split the file or exclude this row.';

  @override
  String irExclude(String problem) {
    return '$problem Exclude this row or fix the file.';
  }

  @override
  String get irConflict =>
      'Code and barcode point to different products. Fix the file or exclude this row.';

  @override
  String get irChoose => 'Choose an existing product or create a new product.';

  @override
  String get irTracked => 'Choose a tracked product.';

  @override
  String get irDiffers =>
      'Code or barcode differs from this product. Correct the file or create a different product.';

  @override
  String irConvert(String unit) {
    return 'Convert quantity to $unit in the file before importing.';
  }

  @override
  String get irBelongs =>
      'This code or barcode already belongs to a product. Select it or fix the file.';

  @override
  String get irNumbers =>
      'Enter a positive quantity and a non-negative unit cost.';

  @override
  String get irDecimals =>
      'Use non-negative numbers with up to four decimal places.';

  @override
  String get irCreate => 'Create new product';

  @override
  String irExisting(String name, String code) {
    return 'Existing: $name · $code';
  }

  @override
  String get irNoCode => 'no code';

  @override
  String irSameAs(int number, String name) {
    return 'Same new product as row $number: $name';
  }

  @override
  String irLinked(String name) {
    return 'Linked product: $name';
  }

  @override
  String get irSelectOne => 'Select at least one valid row.';

  @override
  String irReviewRow(int number) {
    return 'Review row $number before adding.';
  }

  @override
  String get irConfirmRepeat => 'Confirm that this is an intentional repeat.';

  @override
  String get irIdentical =>
      'Rows linked to one new product must have identical product details. Fix the file or choose separate products.';

  @override
  String get irTitle => 'Review purchase file';

  @override
  String get irOwners => 'Purchase review is available to owners and admins.';

  @override
  String get irIntro =>
      'Review every row. Name matches need your choice. Existing products keep their pricing rules.';

  @override
  String get irRemember =>
      'Your choices are saved after you add the reviewed rows. Storely remembers which item each supplier name means.';

  @override
  String get irMaybe => 'This file may already be recorded';

  @override
  String get irMaybeHint => 'Confirm only if this is another real purchase.';

  @override
  String irRow(int number, String name) {
    return 'Row $number: $name';
  }

  @override
  String get irInvalid => 'Invalid row';

  @override
  String get irIncluded => 'Included';

  @override
  String get irExcluded => 'Excluded';

  @override
  String get irMatch => 'Product match';

  @override
  String get irChooseHint => 'Choose a product';

  @override
  String get irUnitCost => 'Unit cost';

  @override
  String irLineTotal(String amount) {
    return 'Line total: $amount';
  }

  @override
  String irBatch(String number) {
    return 'Batch: $number';
  }

  @override
  String irExpiry(String date) {
    return 'Expiry: $date';
  }

  @override
  String get irAdd => 'Add reviewed rows';

  @override
  String get errGeneric => 'Something went wrong. Please try again.';

  @override
  String get errNetwork =>
      'Could not connect. Check your internet and try again.';

  @override
  String get askHeldTitle => 'Delete held bill?';

  @override
  String askHeldBody(String name) {
    return '“$name” and its items will be lost.';
  }

  @override
  String get askHandoffTitle => 'Discard this cart?';

  @override
  String get askInviteTitle => 'Cancel this invite?';

  @override
  String askInviteBody(String email) {
    return '$email will not be able to join your shop with it.';
  }

  @override
  String get askInviteKeep => 'Keep invite';

  @override
  String get askInviteAction => 'Cancel invite';

  @override
  String askFieldTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get askFieldBody =>
      'What you filled in this field will no longer show for any party.';

  @override
  String get askPriceTitle => 'Remove this price?';

  @override
  String askPriceBody(String party, String item) {
    return '$party will be billed the normal price for $item.';
  }

  @override
  String get askPriceAction => 'Remove';

  @override
  String get askUnitBody => 'You can add this unit again later.';

  @override
  String get askLeaveTitle => 'Discard changes?';

  @override
  String get askPartyLeave =>
      'What you entered for this party is not saved yet.';

  @override
  String get inviteBadEmail =>
      'Enter a full email address, such as name@gmail.com';

  @override
  String get spayYouOwe => 'You owe';

  @override
  String spayWaiting(String amount) {
    return '$amount paid, waiting to sync';
  }

  @override
  String profitTitle(String bill) {
    return '$bill Profit';
  }

  @override
  String get profitSales => 'Sales (after discount)';

  @override
  String get profitCost => 'Cost';

  @override
  String get profitGross => 'Gross Profit';

  @override
  String get profitLoss => 'Loss';

  @override
  String get profitNet => 'Net Profit';

  @override
  String get profitNetLoss => 'Net Loss';

  @override
  String get profitCommissionPercent => 'Partner Commission %';

  @override
  String get profitCommission => 'Commission Payable';

  @override
  String get profitSave => 'Save Commission';

  @override
  String get profitSaved => 'Commission saved for this bill';

  @override
  String get aboutTagline => 'Bills, stock and dues for your shop';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutGoodToKnow => 'Good to know';

  @override
  String get aboutOffline => 'Owners can make bills without internet.';

  @override
  String get aboutBackup =>
      'Free backs up 100 items and 500 bills online. Premium backs up more.';

  @override
  String get aboutData => 'Your shop data stays yours.';

  @override
  String partyBalanceAfter(String amount) {
    return 'Bal $amount';
  }

  @override
  String get labelsTitle => 'Labels per item';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '1 label',
    );
    return '$_temp0';
  }

  @override
  String labelsItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String labelsPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0 · tap to choose items and copies';
  }

  @override
  String labelsCopiesOf(String item) {
    return 'Labels for $item';
  }

  @override
  String get labelsSearch => 'Search items';

  @override
  String get labelsOneEach => '1 each';

  @override
  String get labelsMatchStock => 'Match stock';

  @override
  String get labelsNone => 'None';

  @override
  String get labelsFewer => 'Fewer';

  @override
  String get labelsMore => 'More';

  @override
  String labelsInStock(String quantity) {
    return 'In stock: $quantity';
  }

  @override
  String get labelsDone => 'Done';

  @override
  String staffPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String staffWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more waiting to join',
      one: '1 more waiting to join',
    );
    return '$_temp0';
  }

  @override
  String get staffHeroHint => 'They bill from their own phones';

  @override
  String get staffManagers => 'Owner and admins';

  @override
  String get staffNone =>
      'No staff yet. Add the people who make bills in your shop.';

  @override
  String get staffWaiting => 'Waiting to join';

  @override
  String staffYou(String name) {
    return '$name (you)';
  }

  @override
  String staffSent(String date) {
    return 'sent $date';
  }

  @override
  String staffJoined(String date) {
    return 'Joined $date';
  }

  @override
  String get staffWhatCanDo => 'What can they do?';

  @override
  String get staffEmailHelp =>
      'They sign in to Storely with this Google account on their own phone and join your shop.';

  @override
  String get staffSend => 'Send invitation';

  @override
  String staffInvited(String email) {
    return 'Invitation saved for $email';
  }

  @override
  String get staffInviteCancelled => 'Invitation cancelled';

  @override
  String get staffRemoveAction => 'Remove from shop';

  @override
  String staffRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get staffRemoveBody =>
      'They can no longer open your shop. Bills they made stay.';

  @override
  String staffRemoved(String name) {
    return '$name removed';
  }

  @override
  String staffRoleSaved(String name, String role) {
    return '$name is now $role';
  }

  @override
  String get jobAskOwner => 'Ask the shop owner';

  @override
  String get jobAskOwnerHint =>
      'This is not part of your work in this shop. The owner can allow it from Staff.';

  @override
  String get jobBilling => 'Billing';

  @override
  String get jobBillingHint => 'Make bills, take payments';

  @override
  String get jobItems => 'Items and stock';

  @override
  String get jobItemsHint => 'Add and change items';

  @override
  String get jobPurchases => 'Purchases';

  @override
  String get jobPurchasesHint => 'Add supplier bills, see cost';

  @override
  String get jobReturns => 'Returns';

  @override
  String get jobReturnsHint => 'Cancel bills, take returns';

  @override
  String get jobExpensesHint => 'Add shop expenses';

  @override
  String get jobReportsHint => 'See sales and profit';

  @override
  String staffPersonCan(String name) {
    return 'What can $name do?';
  }

  @override
  String get staffAllowAll => 'Allow all';

  @override
  String get staffLookUp => 'All staff can look up items and customers.';

  @override
  String get staffOwnerAllows => 'Only the owner can allow more.';

  @override
  String get staffTabPeople => 'People';

  @override
  String get staffTabJobs => 'Who can do what';

  @override
  String get staffOwnerAll => 'The owner can do everything.';

  @override
  String get staffTapPerson => 'Tap a person to change what they can do.';

  @override
  String get staffLeave => 'What you changed on this page is not saved.';

  @override
  String staffJobsSaved(String name) {
    return 'Saved what $name can do';
  }

  @override
  String get adminCanAll =>
      'Admins can do everything staff can, change shop settings and add staff.';

  @override
  String get staffMakeAdmin => 'Make admin';

  @override
  String staffMakeAdminTitle(String name) {
    return 'Make $name an admin?';
  }

  @override
  String get staffMakeStaff => 'Make staff';

  @override
  String staffMakeStaffTitle(String name) {
    return 'Make $name staff?';
  }

  @override
  String get staffMakeStaffBody =>
      'They can then only make bills. You can allow more on their page.';

  @override
  String get caFilesTitle => 'Files for your CA';

  @override
  String get caFilesHint => 'GST, sales, purchases and accounts for one month';

  @override
  String get caFixTitle => 'Fix before you send';

  @override
  String get caFix => 'Fix';

  @override
  String caNoHsn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items sold without an HSN code',
      one: '1 item sold without an HSN code',
    );
    return '$_temp0';
  }

  @override
  String caNoGstin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplier bills have no GSTIN',
      one: '1 supplier bill has no GSTIN',
    );
    return '$_temp0';
  }

  @override
  String get caFixItems => 'Items without an HSN code';

  @override
  String get caFixSuppliers => 'Suppliers without a GSTIN';

  @override
  String get caOneOff => 'Typed on a bill, so there is no item to edit';

  @override
  String get caAllFixed => 'All fixed';

  @override
  String get caAllFixedHint => 'The files will use the new details.';

  @override
  String get caMonthOpen =>
      'This month is not over. The files show it up to today.';

  @override
  String get caGst => 'GST';

  @override
  String get caGstOff =>
      'GST files are for shops on the regular GST scheme. Set yours in More, then Store Profile.';

  @override
  String get caAccounts => 'Accounts';

  @override
  String get caOptional => 'If your CA asks';

  @override
  String get caGstSummary => 'GST summary for GSTR-3B';

  @override
  String get caGstSummaryHint => 'Excel · tax on sales and purchases';

  @override
  String get caGstSummarySales => 'Excel · tax on sales';

  @override
  String get caSales => 'Sales and returns';

  @override
  String caBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String caReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count returns',
      one: '1 return',
    );
    return '$_temp0';
  }

  @override
  String caPurchases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplier bills',
      one: '1 supplier bill',
    );
    return '$_temp0';
  }

  @override
  String caExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      one: '1 expense',
    );
    return '$_temp0';
  }

  @override
  String get caMoney => 'Money in and out';

  @override
  String get caMoneyHint => 'Excel · cash, UPI, card, bank';

  @override
  String get caBalances => 'To collect and to pay';

  @override
  String get caBalancesHint => 'Excel · balance of each party';

  @override
  String get caStock => 'Closing stock';

  @override
  String get caStockHint => 'Excel · value at today\'s cost price';

  @override
  String get caAllBills => 'All bills as PDF';

  @override
  String caAllBillsHint(String bills) {
    return 'Larger file · $bills';
  }

  @override
  String caShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Share $count files with your CA',
      one: 'Share 1 file with your CA',
    );
    return '$_temp0';
  }

  @override
  String get caPick => 'Choose files to share';

  @override
  String get caMaking => 'Making the files…';

  @override
  String caFailed(String error) {
    return 'Could not make the files: $error';
  }

  @override
  String get caNoPurchases =>
      'Supplier bills and payments are left out, because your work here does not include purchases.';

  @override
  String get purReturnGstAuto => 'Leave empty to use the GST from the bill.';

  @override
  String get purReturnWorking => 'Working out the total…';

  @override
  String get purReturnItemsValue => 'Items value';

  @override
  String get purReturnDiscount => 'Discount and round-off';

  @override
  String get dayBookSuppliers => 'Suppliers';

  @override
  String get dayBookSupplierPaid => 'Paid to supplier';

  @override
  String get dayBookSupplierRefund => 'Refund from supplier';

  @override
  String get dayBookNoSuppliers =>
      'Money paid to suppliers is not counted here, because your work does not include purchases.';

  @override
  String syncWaitingJob(int count, String job) {
    return '$count waiting to sync. Ask the owner to turn on $job for you.';
  }

  @override
  String syncAskOwner(String records, String job) {
    return '$records: ask the owner to turn on $job for you. They stay on this phone and upload after that.';
  }

  @override
  String get caCess =>
      'Some bills this month have cess. The GSTR-1 file leaves cess out, so ask your CA to add it. The GST summary shows it.';

  @override
  String get updateAskTitle => 'A new Storely is ready';

  @override
  String get updateMustTitle => 'Please update Storely';

  @override
  String get updateMustDetail =>
      'You can keep making bills. They stay on this phone and sync after you update.';

  @override
  String get updateAction => 'Update';

  @override
  String get updateLater => 'Later';

  @override
  String get updateKeepBilling => 'Keep billing for now';

  @override
  String get updateSyncPaused => 'Update Storely to sync again';

  @override
  String get updateOpenFailed =>
      'Could not open the Play Store. Open it and search for Storely.';

  @override
  String get appMaintenance =>
      'Storely is under maintenance. You can keep billing.';

  @override
  String get appNoticeClose => 'Close notice';
}

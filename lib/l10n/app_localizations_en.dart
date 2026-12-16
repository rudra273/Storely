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
  String get quickActions => 'Quick Actions';

  @override
  String get scanAndBill => 'Scan & Bill';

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
  String get gstAndRates => 'GST & rates';

  @override
  String get expenses => 'Expenses';

  @override
  String get rentSalary => 'Rent, salary';

  @override
  String get unpaidBills => 'Unpaid Bills';

  @override
  String get needsAttention => 'Needs Attention';

  @override
  String get viewAll => 'View All →';

  @override
  String get billsToday => 'Bills Today';

  @override
  String get products => 'Items';

  @override
  String get searchItems => 'Search items...';

  @override
  String get searchEverything => 'Search items, bills, customers...';

  @override
  String get notifications => 'Notifications';

  @override
  String savedCount(int count) {
    return '$count saved';
  }

  @override
  String get searchProducts => 'Search items';

  @override
  String get addItems => 'Add items';

  @override
  String get completeBill => 'Complete bill';

  @override
  String get holdBill => 'Hold bill';

  @override
  String get discard => 'Discard';

  @override
  String get discardBillQ => 'Discard this bill?';

  @override
  String get undo => 'Undo';

  @override
  String get customerName => 'Customer name';

  @override
  String get phoneOptional => 'Phone number (optional)';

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
  String get roundOff => 'Round off';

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
  String get quickAddProduct => 'Add item';

  @override
  String get productNameReq => 'Item name *';

  @override
  String get sellingPriceReq => 'Selling price *';

  @override
  String get unit => 'Unit';

  @override
  String get openingStock => 'Opening stock';

  @override
  String get notTracked => 'Not tracked';

  @override
  String get costPrice => 'Cost price';

  @override
  String get optional => 'Optional';

  @override
  String get barcodeOptional => 'Barcode (optional)';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get trackStock => 'Track stock';

  @override
  String get trackStockHint => 'Turn off for services and loose items';

  @override
  String get save => 'Save';

  @override
  String get saveAndAddAnother => 'Save & add another';

  @override
  String get fullPurchaseEntry => 'Full purchase entry (supplier, import)';

  @override
  String get lowStock => 'Low';

  @override
  String get outOfStock => 'Out';

  @override
  String get more => 'More';

  @override
  String get adjustStock => 'Adjust stock';

  @override
  String get stockHistory => 'Stock history';

  @override
  String get delete => 'Delete';

  @override
  String get stockNotTracked => 'Stock not tracked';

  @override
  String get noProductsYet => 'No items yet';

  @override
  String get addProductsHint =>
      'Add items one by one, or enter a purchase to import a list';

  @override
  String get newPurchaseImport => 'New purchase / import';

  @override
  String get addProductLower => 'Add item';

  @override
  String get language => 'Language';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get todaysBookedSales => 'TODAY\'S BOOKED SALES';

  @override
  String get noBillsToday => 'No bills yet today';

  @override
  String collectedBills(String amount, int count) {
    return '$amount collected, $count bills created';
  }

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
  String get allStockedUp => 'All stocked up!';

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
  String get pointCamera => 'Point camera at item QR code';

  @override
  String get heldBills => 'Held bills';

  @override
  String get noHeldBills => 'No held bills';

  @override
  String get done => 'Done';

  @override
  String get paidFull => 'Paid full';

  @override
  String get searchItemsBtn => 'Search items';

  @override
  String heldCount(int count) {
    return 'Held ($count)';
  }

  @override
  String itemsInBill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items in bill',
      one: '1 item in bill',
    );
    return '$_temp0';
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
  String get welcomeTitle => 'Welcome to Storely';

  @override
  String get welcomeChoice => 'Start a new shop or join an existing cloud shop';

  @override
  String get welcomeCreate => 'Add your shop name to get started';

  @override
  String get welcomeJoin => 'Sign in to join a shop you were added to';

  @override
  String get startFresh => 'Start Fresh';

  @override
  String get joinExistingShop => 'Join Existing Shop';

  @override
  String get shopName => 'Store Name';

  @override
  String get required => 'Required';

  @override
  String get continueLabel => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get addSampleProducts => 'Add a few sample items';

  @override
  String get sampleProductsHint =>
      'Try billing straight away. Delete them any time.';

  @override
  String get bsTitle => 'Bill Settings';

  @override
  String get bsSave => 'Save Bill Settings';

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
  String get bsDiscardBody => 'Your bill settings changes are not saved yet.';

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
  String get bsDefaultTaxMode => 'Default tax mode for new bills';

  @override
  String get bsTaxInclusive => 'GST inclusive';

  @override
  String get bsTaxExclusive => 'GST exclusive';

  @override
  String get bsRoundOff => 'Round off';

  @override
  String get bsRoundNone => 'None';

  @override
  String get bsRoundNearest => 'Nearest';

  @override
  String get bsRoundUp => 'Round up';

  @override
  String get bsRoundDown => 'Round down';

  @override
  String get bsRoundOffTo => 'Round to';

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
      'For this bill only. Your saved bill settings don\'t change.';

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
      'Saved in Bill Settings, so every device prints the same style.';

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
  String get homeSearchLoadFailed => 'Could not load search';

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
  String get storeShop => 'Store';

  @override
  String get storeNoShopName => 'No store name';

  @override
  String get storeEditShop => 'Edit store profile';

  @override
  String get storeEditShopRestricted => 'Only admin or owner can edit';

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
  String get storeGstRegularStatus => 'GST registered';

  @override
  String get storeGstCompositionStatus => 'Composition scheme';

  @override
  String get storeGstUnregisteredStatus => 'Not GST registered';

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
  String get storeBilling => 'Billing';

  @override
  String get storeTaxPricing => 'Tax & pricing';

  @override
  String get storeTaxPricingHint => 'GST, tax mode and pricing defaults';

  @override
  String get storeCatalog => 'Catalog';

  @override
  String get storeCategories => 'Categories';

  @override
  String get storeCategoryName => 'Category Name';

  @override
  String get storeAddCategory => 'Add Category';

  @override
  String get storeUpdateCategory => 'Update Category';

  @override
  String get storeNoCategories => 'No categories yet';

  @override
  String get storeDeleteCategory => 'Delete Category';

  @override
  String storeDeleteCategoryQuestion(String name) {
    return 'Remove “$name”? Items in this category will be unassigned.';
  }

  @override
  String get storePurchases => 'Purchases';

  @override
  String get storePurchasesHint => 'Purchase bills, returns & stock-in';

  @override
  String get storeLowStock => 'Low-stock alert';

  @override
  String storeLowStockHint(String threshold) {
    return 'Show stock at $threshold or below';
  }

  @override
  String get storeMinimumStock => 'Minimum Stock';

  @override
  String get storeStockUnits => 'units';

  @override
  String get storeInvalidThreshold =>
      'Enter a value from 0 to 999999999 with up to 4 decimal places';

  @override
  String get storeDataSecurity => 'Data & security';

  @override
  String get storeAudit => 'Activity & audit';

  @override
  String get storeAuditHint => 'Bills, product edits, and stock changes';

  @override
  String get storeBackup => 'Backup & restore';

  @override
  String get storeBackupHint => 'Save all data to one file';

  @override
  String get storeAppSettings => 'App Settings';

  @override
  String get storeAppearanceLanguage => 'Appearance & language';

  @override
  String get storeSecurity => 'Security';

  @override
  String storeAppSettingsHint(String theme, String lock, String language) {
    return 'Theme: $theme • Lock: $lock • $language';
  }

  @override
  String get storeTheme => 'Theme';

  @override
  String get storeThemeHint => 'Use system, light, or dark mode.';

  @override
  String get storeThemeSystem => 'System';

  @override
  String get storeThemeLight => 'Light';

  @override
  String get storeThemeDark => 'Dark';

  @override
  String get storeLanguageAuto => 'Auto';

  @override
  String get storePhoneLanguage => 'Phone language';

  @override
  String get storeLock => 'App Lock';

  @override
  String get storeLockOn => 'On';

  @override
  String get storeLockOff => 'Off';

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
  String get storeSignIn => 'Sign In';

  @override
  String get storeSignInHint => 'Sign in to back up and sync your data';

  @override
  String get storeCloudSync => 'Cloud Backup & Sync';

  @override
  String get storeSyncing => 'Syncing…';

  @override
  String get storeSyncSignIn => 'Sign in to enable backup & sync';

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
  String get storeSyncOtherPhone => 'Syncing on another phone';

  @override
  String get storeSyncFailed => 'Sync failed. Tap for details.';

  @override
  String get storeMembers => 'Team Members';

  @override
  String get storeMembersHint => 'Invite and manage staff access';

  @override
  String get storeHelpAbout => 'Help & about';

  @override
  String get storeReportProblem => 'Report a problem';

  @override
  String get storeReportProblemHint =>
      'Send app details and recent errors to support';

  @override
  String get storeReportNote => 'What happened? (optional)';

  @override
  String get storeReportPrivacy =>
      'The report has the app version, Android version, record counts, sync status and recent errors. No customer names, numbers or amounts.';

  @override
  String get storeShareReport => 'Share report';

  @override
  String get storePrivacy => 'Privacy policy';

  @override
  String get storePrivacyHint => 'Privacy policy and data usage details';

  @override
  String get storeAbout => 'About';

  @override
  String get storeAboutHint => 'App information and version';

  @override
  String storeAboutVersion(String version) {
    return 'App information and version $version';
  }

  @override
  String get storeSearch => 'Search settings';

  @override
  String get storeSearchHint => 'Invoice, tax, stock, theme…';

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
      'Store is where you set the business rules used by products, bills, and sync.';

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
      'Bill Settings controls invoice numbering, logo, signature, footer, and visible bill fields.';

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
      'Bill settings in Store control invoice title, numbering, logo, signature, and visible fields.';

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
      'WhatsApp sharing uses the customer phone saved on the bill.';

  @override
  String get booked => 'Booked';

  @override
  String get collected => 'Collected';

  @override
  String get homeSevenDays => '7 days';

  @override
  String get homeMonth => 'Month';

  @override
  String get homeAllBills => 'All bills';

  @override
  String get homeGrossProfit => 'Gross profit';

  @override
  String get paymentUpi => 'UPI';

  @override
  String get homeOtherPayments => 'Other';

  @override
  String homeChangeFromYesterday(String amount) {
    return '$amount vs yesterday';
  }

  @override
  String homeChangeFromPreviousWeek(String amount) {
    return '$amount vs previous 7 days';
  }

  @override
  String homeChangeFromPreviousMonth(String amount) {
    return '$amount vs same days last month';
  }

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
  String get homeQaRecordPayment => 'Record payment';

  @override
  String get homeQaAddItem => 'Add item';

  @override
  String get homeQaAddExpense => 'Add expense';

  @override
  String get homeQaDayBook => 'Day book';

  @override
  String get homeQaBarcodeLabels => 'Barcode labels';

  @override
  String get homeLatestBills => 'Latest bills';

  @override
  String get homeNoBillsYet => 'No bills yet. Your newest bills show here.';

  @override
  String get homeWalkInCustomer => 'Walk-in customer';

  @override
  String get homeAssistSayABill => 'Say a bill';

  @override
  String get homeAssistAsk => 'Ask';

  @override
  String get homeAssistExample1 => '“Do kilo chini, ek Amul butter”';

  @override
  String get homeAssistExample2 => '“3 Maggi and 2 Parle-G for Ramesh”';

  @override
  String get homeAssistExample3 => '“How much did I sell this week?”';

  @override
  String get homeAssistLabel => 'Storely Assist. Speak or type a bill. Preview';

  @override
  String get homeAssistComingSoon => 'Billing by voice is coming soon.';

  @override
  String get homeStorelyAi => 'Storely AI';

  @override
  String get homeBillByVoice => 'Bill by voice';

  @override
  String get homePreview => 'Preview';

  @override
  String get homeAiBannerLabel => 'Storely AI: Bill by voice. Preview';

  @override
  String get homeHideBanner => 'Hide';

  @override
  String get homeAiBannerHidden => 'Banner hidden.';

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
  String get homeSyncOff => 'Sign in to back up';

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
  String get homeCustomersOwe => 'Customers owe you';

  @override
  String get homeRunningLow => 'Running low';

  @override
  String get homeLowStockFilter => 'Low Stock';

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
  String get shareWhatsAppSummary => 'Send WhatsApp text summary';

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
  String get billUseExactCode => 'Use exact code';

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
  String get billDetails => 'Bill details';

  @override
  String get billSearchFailed => 'Could not search. Please try again.';

  @override
  String get billDefaultGst => 'Default GST rate';

  @override
  String get billEdit => 'Edit';

  @override
  String get billNoItemAccess =>
      'Only the owner or an admin can add new items.';

  @override
  String get billPrice => 'Price';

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
  String billShiftedDefaultRoundOff(String rule) {
    return 'Round off: $rule';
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
  String get billNoStock =>
      'Item saved. Add stock before adding it to this bill.';

  @override
  String get billItemSaved => 'Item saved';

  @override
  String get billCheckoutInvalidItem =>
      'Enter a valid price, quantity and discount.';

  @override
  String get billUpcomingNumber => 'Next invoice number';

  @override
  String get billOutOfStock => 'Out of stock';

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
  String get billPaymentReference => 'Transaction reference';

  @override
  String get billGstTaxPreview => 'GST';

  @override
  String get billPriceMode => 'Tax mode';

  @override
  String get billInvoiceNumberUnavailable => 'Invoice number unavailable';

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
  String get storeGroupInventory => 'Inventory';

  @override
  String get storeGroupAccountData => 'Account & data';

  @override
  String get storeGroupAppHelp => 'App & help';

  @override
  String get storePremium => 'Storely Premium';

  @override
  String get storePremiumHint => 'Cloud backup, web app and team access';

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
      'अपनी भाषा चुनें. You can change it later in Store settings.';

  @override
  String get loginSubtitle =>
      'Sign in to start billing. Bills stay on your phone and work offline.';

  @override
  String get loginWithGoogle => 'Continue with Google';

  @override
  String get loginJoinBusiness => 'Join a business';

  @override
  String get loginNotAvailable =>
      'Sign-in is not set up in this build of the app.';

  @override
  String get loginGoogleUnavailable =>
      'Google sign-in did not work on this phone. Check Google Play services and try again.';

  @override
  String get loginFailed =>
      'Could not sign in. Check your internet and try again.';

  @override
  String get joinBusinessTitle => 'Join a business as staff';

  @override
  String get joinBusinessStep1 =>
      'Ask the owner to invite your Gmail address from Store → Team Members.';

  @override
  String get joinBusinessStep2 =>
      'Then continue with that Google account here. You join their business automatically.';

  @override
  String get joinNoInviteTitle => 'No invitation yet';

  @override
  String joinNoInviteBody(String email) {
    return 'There is no invitation for $email. Ask the owner to invite this Gmail address from Store → Team Members, then try again.';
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
  String get teamPremiumTitle => 'Team members need Premium';

  @override
  String get teamPremiumBody =>
      'Staff work in your business from their own phones, so it has to be on Storely Cloud. Premium turns on cloud sync and lets you invite staff.';

  @override
  String get teamPremiumAction => 'Request Premium';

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
  String get bizRowHint => 'Switch, add or join a business';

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
  String get bizRequestPremium => 'Request Premium';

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
      'Your account has more than one business. Choose the one to open on this phone. You can switch later in Store, Businesses.';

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
  String get premiumUpgradeTitle => 'Upgrade to Premium';

  @override
  String get premiumUpgradeBody =>
      'One plan for your account and all your businesses.';

  @override
  String premiumBenefitBusinesses(int limit) {
    return 'Multiple businesses, up to $limit';
  }

  @override
  String get premiumBenefitSync =>
      'Unlimited cloud sync, no 100 item or 500 bill limit';

  @override
  String get premiumBenefitStaff => 'Add staff who sign in on their own phones';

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
      'Premium is for your account: it covers all your businesses. The free plan syncs up to 100 items and 500 bills per business on one phone. Premium removes the limits, adds more phones, staff and web editing, and lets you own up to 5 businesses.';

  @override
  String get premiumReqOffline =>
      'Requests need an internet connection and a configured Storely service. You can keep using the app offline.';

  @override
  String get premiumReqSignIn => 'Sign in to request Premium.';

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
    return 'A Storely account already uses $email. To add Google sign-in to it, enter the 6-digit code we emailed to that address.';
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
  String get itemsChipAll => 'All';

  @override
  String get itemsChipLow => 'Low stock';

  @override
  String get itemsChipOut => 'Out of stock';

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
  String get itemsSelect => 'Select items';

  @override
  String get itemsSelectHint =>
      'Print labels or delete. Tip: long-press an item.';

  @override
  String get itemsPrintLabels => 'Print barcode labels';

  @override
  String get itemsSettings => 'Item settings';

  @override
  String get itemsSettingsHint => 'Units, categories, GST, godowns';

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
  String itemsCost(String price) {
    return 'Cost $price';
  }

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
}

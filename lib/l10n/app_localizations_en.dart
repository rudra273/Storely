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
  String get frequentlySold => 'Frequently sold first';

  @override
  String get manualBill => 'Manual Bill';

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
  String get addProductsFirst => 'Add items before manual billing';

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
  String get shopName => 'Shop Name';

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
  String get bsShopLogo => 'Shop logo';

  @override
  String get bsShopName => 'Shop name';

  @override
  String get bsShopAddress => 'Shop address';

  @override
  String get bsShopPhone => 'Shop phone';

  @override
  String get bsShopEmail => 'Shop email';

  @override
  String get bsShopGstin => 'Shop GSTIN';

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
}

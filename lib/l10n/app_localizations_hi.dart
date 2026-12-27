// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get navHome => 'होम';

  @override
  String get navProducts => 'सामान';

  @override
  String get navBills => 'बिल';

  @override
  String get billsTitle => 'इनवॉइस और बिल';

  @override
  String get navParties => 'पार्टी';

  @override
  String get navStore => 'दुकान';

  @override
  String get navScan => 'स्कैन';

  @override
  String get navStartABill => 'बिल शुरू करें';

  @override
  String get navSpeakABill => 'बोलकर बिल बनाएं';

  @override
  String get navComingSoon => 'जल्द आ रहा है';

  @override
  String get navNewBillHint => 'नया बिल, और विकल्पों के लिए दबाकर रखें';

  @override
  String get navDraftWaiting => 'एक ड्राफ़्ट बिल बाकी है';

  @override
  String get addProduct => 'सामान जोड़ें';

  @override
  String get labels => 'लेबल';

  @override
  String get reports => 'रिपोर्ट';

  @override
  String get workspace => 'कामकाज';

  @override
  String get customers => 'ग्राहक';

  @override
  String get suppliers => 'सप्लायर';

  @override
  String get pricing => 'कीमत';

  @override
  String get expenses => 'खर्चे';

  @override
  String get unpaidBills => 'बकाया बिल';

  @override
  String get needsAttention => 'ध्यान दें';

  @override
  String get viewAll => 'सब देखें →';

  @override
  String get products => 'सामान';

  @override
  String get searchItems => 'सामान खोजें...';

  @override
  String get notifications => 'सूचनाएं';

  @override
  String get addItems => 'सामान जोड़ें';

  @override
  String get holdBill => 'बिल रोकें';

  @override
  String get discard => 'हटाएं';

  @override
  String get undo => 'वापस करें';

  @override
  String get customerName => 'ग्राहक का नाम';

  @override
  String get discountPercent => 'छूट प्रतिशत';

  @override
  String get amountReceived => 'मिली रकम';

  @override
  String get generateBill => 'बिल बनाएं';

  @override
  String get grandTotal => 'कुल रकम';

  @override
  String get items => 'सामान';

  @override
  String get received => 'मिला';

  @override
  String get balance => 'बाकी';

  @override
  String get subtotal => 'उप-योग';

  @override
  String get txnIdOptional => 'लेन-देन ID (वैकल्पिक)';

  @override
  String get billCreated => 'बिल बन गया!';

  @override
  String get printReceipt => 'रसीद प्रिंट करें';

  @override
  String get sharePdf => 'PDF भेजें (WhatsApp, प्रिंट…)';

  @override
  String get newBill => 'नया बिल';

  @override
  String get createBill => 'बिल बनाएं';

  @override
  String get noBillsYet => 'अभी कोई बिल नहीं';

  @override
  String get createFirstBill => 'शुरू करने के लिए पहला बिल बनाएं';

  @override
  String get searchBills => 'बिल खोजें...';

  @override
  String get active => 'चालू';

  @override
  String get cancelled => 'रद्द';

  @override
  String get duplicateAsNew => 'नए बिल में कॉपी करें';

  @override
  String get history => 'इतिहास';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get edit => 'बदलें';

  @override
  String get returnItems => 'वापसी';

  @override
  String get markPaid => 'भुगतान हुआ';

  @override
  String get markUnpaid => 'भुगतान बाकी करें';

  @override
  String get recordPayment => 'भुगतान दर्ज करें';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get print => 'प्रिंट';

  @override
  String get share => 'भेजें';

  @override
  String get viewProfit => 'मुनाफ़ा देखें';

  @override
  String get paid => 'चुकाया';

  @override
  String get partial => 'आंशिक';

  @override
  String get unpaid => 'बकाया';

  @override
  String get cash => 'नकद';

  @override
  String get online => 'ऑनलाइन';

  @override
  String get creditNote => 'क्रेडिट नोट';

  @override
  String get waitingToSync => 'इस फ़ोन पर सेव · सिंक बाकी';

  @override
  String get unit => 'इकाई';

  @override
  String get optional => 'वैकल्पिक';

  @override
  String get scanBarcode => 'बारकोड स्कैन करें';

  @override
  String get trackStock => 'स्टॉक गिनें';

  @override
  String get save => 'सेव करें';

  @override
  String get lowStock => 'कम';

  @override
  String get outOfStock => 'ख़त्म';

  @override
  String get more => 'और';

  @override
  String get adjustStock => 'स्टॉक बदलें';

  @override
  String get delete => 'हटाएं';

  @override
  String get language => 'भाषा';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सामान',
      one: '1 सामान',
    );
    return '$_temp0';
  }

  @override
  String get allBillsPaid => 'सभी बिल चुकाए जा चुके हैं!';

  @override
  String get walkIn => 'सामान्य ग्राहक';

  @override
  String get search => 'खोजें';

  @override
  String get createBillInvoice => 'बिल / इनवॉइस बनाएं';

  @override
  String get billEntryCreated =>
      'सामान खोजने या स्कैन करने के लिए बिल / इनवॉइस बनाएं चुनें।';

  @override
  String get billItemSearchHelp =>
      'नाम, कोड, बारकोड, एचएसएन या श्रेणी से सामान खोजें।';

  @override
  String get duplicateBill => 'बिल की कॉपी';

  @override
  String get clear => 'साफ़ करें';

  @override
  String get total => 'कुल';

  @override
  String get bill => 'बिल';

  @override
  String get keepBilling => 'बिल जारी रखें';

  @override
  String get noItemsYet => 'अभी कोई सामान नहीं जोड़ा';

  @override
  String get itemAdded => 'सामान जुड़ गया!';

  @override
  String get addProductsFirst => 'पहले सामान जोड़ें';

  @override
  String get noMatchingProducts => 'कोई मिलता सामान नहीं';

  @override
  String get heldBills => 'रोके गए बिल';

  @override
  String get noHeldBills => 'कोई रोका गया बिल नहीं';

  @override
  String get done => 'हो गया';

  @override
  String get searchItemsBtn => 'सामान खोजें';

  @override
  String heldCount(int count) {
    return 'रोके ($count)';
  }

  @override
  String get customerGstin => 'ग्राहक GSTIN';

  @override
  String get legalName => 'कानूनी व्यापार नाम';

  @override
  String get tradeNameOpt => 'व्यापार नाम (वैकल्पिक)';

  @override
  String get businessAddress => 'व्यापार पता';

  @override
  String get placeOfSupplyCode => 'आपूर्ति राज्य कोड';

  @override
  String get startFresh => 'नई शुरुआत';

  @override
  String get shopName => 'स्टोर का नाम';

  @override
  String get required => 'ज़रूरी';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get addSampleProducts => 'कुछ नमूना सामान जोड़ें';

  @override
  String get sampleProductsHint =>
      'तुरंत बिल बनाकर देखें। इन्हें कभी भी हटा सकते हैं।';

  @override
  String get bsTitle => 'इनवॉइस डिज़ाइन और नंबर';

  @override
  String get bsSave => 'इनवॉइस सेटिंग्स सेव करें';

  @override
  String get bsSaving => 'सेव हो रहा है...';

  @override
  String get bsPreview => 'प्रीव्यू';

  @override
  String get bsFullScreen => 'पूरी स्क्रीन';

  @override
  String get bsPreviewUnavailable => 'प्रीव्यू उपलब्ध नहीं';

  @override
  String bsPageOf(int page, int count) {
    return 'पेज $page / $count';
  }

  @override
  String get bsDiscardTitle => 'बदलाव छोड़ दें?';

  @override
  String get bsDiscardBody => 'इनवॉइस सेटिंग्स के बदलाव अभी सेव नहीं हुए हैं।';

  @override
  String get bsKeepEditing => 'बदलाव जारी रखें';

  @override
  String get bsImageTooLarge => 'इमेज 400 KB से छोटी होनी चाहिए';

  @override
  String get bsDesign => 'डिज़ाइन';

  @override
  String get bsDesignHint => 'पेपर और इनवॉइस टेम्पलेट';

  @override
  String get bsDesignThermalHint => 'रसीद प्रिंटर रोल और रसीद स्टाइल';

  @override
  String get bsPaperA4 => 'A4';

  @override
  String get bsPaperA5 => 'A5';

  @override
  String get bsPaperThermal => 'थर्मल';

  @override
  String get bsRollWidth => 'रोल चौड़ाई';

  @override
  String get bsThemeColor => 'थीम रंग';

  @override
  String get bsColorDefault => 'डिफ़ॉल्ट';

  @override
  String get bsColorCustom => 'कस्टम';

  @override
  String get bsColorCustomTitle => 'कस्टम रंग';

  @override
  String get bsColorHex => 'हेक्स रंग';

  @override
  String get bsColorHexProblem => '6 हेक्स अंक लिखें, जैसे 1F3A5F';

  @override
  String get bsColorHue => 'रंगत';

  @override
  String get bsColorUse => 'यह रंग लगाएं';

  @override
  String get bsInvoiceNumbering => 'इनवॉइस नंबर';

  @override
  String get bsNextInvoice => 'अगला इनवॉइस';

  @override
  String get bsPrefix => 'प्रीफ़िक्स';

  @override
  String get bsPrefixChars => 'सिर्फ़ अक्षर, अंक और \"-\" इस्तेमाल करें';

  @override
  String get bsNextNumber => 'अगला नंबर';

  @override
  String get bsNextNumberProblem =>
      'अगला इनवॉइस नंबर 1 या उससे ज़्यादा होना चाहिए';

  @override
  String get bsResetYearly => 'हर वित्त वर्ष नए सिरे से शुरू करें';

  @override
  String get bsResetYearlyHint => '1 अप्रैल को नंबर फिर 1 से शुरू होंगे';

  @override
  String bsCustomPattern(String pattern) {
    return 'कस्टम पैटर्न लागू है: $pattern. इसे एडवांस्ड में बदलें।';
  }

  @override
  String get bsUseSimpleFormat => 'आसान फ़ॉर्मेट इस्तेमाल करें';

  @override
  String get bsAdvanced => 'एडवांस्ड';

  @override
  String get bsAdvancedHint => 'पैटर्न, अंक, रीसेट और सीरीज़ का नाम';

  @override
  String get bsSeriesName => 'सीरीज़ का नाम';

  @override
  String get bsPattern => 'बिल नंबर पैटर्न';

  @override
  String bsPatternTokens(String tokens) {
    return 'टोकन: $tokens';
  }

  @override
  String get bsSequenceDigits => 'क्रम के अंक';

  @override
  String get bsReset => 'रीसेट';

  @override
  String get bsResetDaily => 'रोज़';

  @override
  String get bsResetMonthly => 'हर महीने';

  @override
  String get bsResetFinancialYear => 'वित्त वर्ष';

  @override
  String get bsResetNever => 'कभी नहीं';

  @override
  String get bsDeviceNote =>
      'दूसरे फ़ोन पर नंबर से पहले एक अक्षर जुड़ता है (INV/2627/B0001), ताकि दो फ़ोन कभी एक ही नंबर न दें। GST में 16 अक्षर तक की अनुमति है।';

  @override
  String get bsBusinessDetails => 'बिज़नेस विवरण';

  @override
  String get bsShopLogo => 'स्टोर का लोगो';

  @override
  String get bsShopName => 'स्टोर का नाम';

  @override
  String get bsShopAddress => 'स्टोर का पता';

  @override
  String get bsShopPhone => 'स्टोर का फ़ोन';

  @override
  String get bsShopEmail => 'स्टोर का ईमेल';

  @override
  String get bsShopGstin => 'स्टोर का GSTIN';

  @override
  String get bsSignature => 'हस्ताक्षर';

  @override
  String get bsImageAdded => 'इमेज जोड़ी गई';

  @override
  String get bsImageNone => 'अभी कोई इमेज नहीं';

  @override
  String get bsImageChoose => 'इमेज चुनें';

  @override
  String get bsImageChange => 'इमेज बदलें';

  @override
  String get bsImageRemove => 'हटाएं';

  @override
  String get bsPartyDetails => 'पार्टी विवरण';

  @override
  String get bsCustomerName => 'ग्राहक का नाम';

  @override
  String get bsCustomerPhone => 'ग्राहक का फ़ोन';

  @override
  String get bsCustomerAddress => 'ग्राहक का पता';

  @override
  String get bsCustomerGstin => 'ग्राहक का GSTIN';

  @override
  String get bsLegalName => 'कानूनी बिज़नेस नाम';

  @override
  String get bsTradeName => 'ट्रेड नाम';

  @override
  String get bsCustomerPlaceOfSupply => 'ग्राहक का आपूर्ति स्थान';

  @override
  String get bsInvoiceInfo => 'इनवॉइस विवरण';

  @override
  String get bsInvoiceNumber => 'इनवॉइस नंबर';

  @override
  String get bsInvoiceDate => 'इनवॉइस तारीख';

  @override
  String get bsInvoicePlaceOfSupply => 'आपूर्ति स्थान';

  @override
  String get bsSupplyType => 'आपूर्ति प्रकार';

  @override
  String get bsItemColumns => 'आइटम कॉलम';

  @override
  String get bsColSerial => 'क्रम संख्या';

  @override
  String get bsColItemName => 'आइटम का नाम';

  @override
  String get bsColHsn => 'HSN';

  @override
  String get bsColQuantity => 'मात्रा';

  @override
  String get bsColRate => 'दर';

  @override
  String get bsColGstPercent => 'GST %';

  @override
  String get bsColGstAmount => 'GST राशि';

  @override
  String get bsColAmount => 'राशि';

  @override
  String get bsTotalsTax => 'कुल और टैक्स';

  @override
  String get bsSubtotal => 'उप-योग';

  @override
  String get bsDiscount => 'छूट';

  @override
  String get bsTaxableAmount => 'टैक्स योग्य राशि';

  @override
  String get bsCgstSgstIgst => 'CGST / SGST / IGST';

  @override
  String get bsGstTotal => 'कुल GST';

  @override
  String get bsGrandTotal => 'कुल योग';

  @override
  String get bsGstBreakdown => 'GST विवरण';

  @override
  String get bsHsnSummary => 'HSN टैक्स सारांश (GST बिल)';

  @override
  String get bsAmountInWords => 'राशि शब्दों में';

  @override
  String get bsTaxInclusive => 'GST सहित';

  @override
  String get bsTaxExclusive => 'GST अलग';

  @override
  String get bsPayment => 'भुगतान';

  @override
  String get bsPaymentDetails => 'भुगतान विवरण';

  @override
  String get bsPaymentDetailsHint => 'भुगतान, बकाया और भुगतान का तरीका';

  @override
  String get bsUpiQr => 'बकाया बिलों पर UPI QR';

  @override
  String get bsUpiQrHint => 'बकाया राशि के लिए QR';

  @override
  String get bsUpiId => 'UPI ID';

  @override
  String get bsUpiProblem => 'UPI ID लिखें, जैसे shopname@okicici';

  @override
  String get bsBankDetails => 'बैंक विवरण (वैकल्पिक)';

  @override
  String get bsBankDetailsHint => 'खाते का नाम, खाता नं., IFSC, बैंक';

  @override
  String get bsFooter => 'फ़ुटर';

  @override
  String get bsShowTitle => 'इनवॉइस शीर्षक दिखाएं';

  @override
  String get bsInvoiceTitle => 'इनवॉइस शीर्षक';

  @override
  String get bsInvoiceTitleHint =>
      'TAX INVOICE रखें, तो बिना GST वाले बिल पर अपने-आप BILL OF SUPPLY या BILL छपेगा';

  @override
  String get bsShowFooter => 'फ़ुटर टेक्स्ट दिखाएं';

  @override
  String get bsFooterText => 'फ़ुटर टेक्स्ट';

  @override
  String get bsTerms => 'नियम और शर्तें';

  @override
  String get bsTermsHint => 'जैसे: बिका हुआ सामान 7 दिन में बदला जाएगा';

  @override
  String get bsPrint => 'प्रिंट';

  @override
  String get bsCopies => 'कॉपी';

  @override
  String get bsCopyLabels => 'कॉपी पर लेबल';

  @override
  String get bsCopyLabelsHint =>
      'प्राप्तकर्ता के लिए मूल, ट्रांसपोर्टर के लिए डुप्लीकेट, सप्लायर के लिए ट्रिप्लिकेट। 2 या 3 कॉपी प्रिंट करने पर दिखता है।';

  @override
  String get ioButton => 'इनवॉइस विकल्प';

  @override
  String get ioTitle => 'इनवॉइस विकल्प';

  @override
  String get ioHint =>
      'सिर्फ़ इस बिल के लिए। सेव की गई इनवॉइस सेटिंग्स नहीं बदलेंगी।';

  @override
  String get ioPaper => 'पेपर';

  @override
  String get ioDesign => 'डिज़ाइन';

  @override
  String get ioCopies => 'कॉपी';

  @override
  String get ioApply => 'लागू करें';

  @override
  String get ioUseSaved => 'सेव की गई सेटिंग्स';

  @override
  String ioSummary(String paper, String design, int copies) {
    return '$paper · $design · $copies कॉपी';
  }

  @override
  String get printDialogAction => 'प्रिंट करें (A4/A5 प्रिंटर या PDF सेव करें)';

  @override
  String get printDialogHint => 'Android का प्रिंट विंडो खुलेगा';

  @override
  String get printDialogFailed => 'प्रिंट विंडो नहीं खुल सकी। फिर कोशिश करें।';

  @override
  String get prTitle => 'रसीद प्रिंटर';

  @override
  String get prConnection => 'कनेक्शन';

  @override
  String get prConnectionHint =>
      'इस फ़ोन का प्रिंटर। यह दूसरे डिवाइस पर सिंक नहीं होता।';

  @override
  String get prBluetooth => 'ब्लूटूथ';

  @override
  String get prUsb => 'USB';

  @override
  String get prBluetoothHint =>
      'पहले Android ब्लूटूथ सेटिंग्स में प्रिंटर पेयर करें, फिर यहाँ खोजें।';

  @override
  String get prUsbHint =>
      'प्रिंटर को USB OTG केबल से जोड़कर चालू करें, फिर यहाँ खोजें।';

  @override
  String prPrintingTo(String name) {
    return '$name पर प्रिंट हो रहा है';
  }

  @override
  String get prNotChosen => 'कोई प्रिंटर नहीं चुना';

  @override
  String get prFind => 'प्रिंटर खोजें';

  @override
  String get prNoBluetooth =>
      'कोई पेयर किया प्रिंटर नहीं मिला। Android ब्लूटूथ सेटिंग्स में प्रिंटर पेयर करें, फिर कोशिश करें।';

  @override
  String get prNoUsb =>
      'कोई USB प्रिंटर नहीं मिला। OTG केबल जाँचें और प्रिंटर चालू करें।';

  @override
  String get prPaper => 'पेपर';

  @override
  String get prPaper58 => '58 mm (2\")';

  @override
  String get prPaper80 => '80 mm (3\")';

  @override
  String get prStyle => 'रसीद स्टाइल';

  @override
  String get prStyleHint =>
      'इनवॉइस डिज़ाइन और नंबर में सेव होता है, ताकि हर डिवाइस एक जैसी रसीद छापे।';

  @override
  String get prStyleSaved => 'रसीद स्टाइल सेव हो गई।';

  @override
  String get prStyleFailed => 'रसीद स्टाइल सेव नहीं हो सकी।';

  @override
  String get prTest => 'टेस्ट प्रिंट';

  @override
  String get prTestSent => 'टेस्ट रसीद भेजी गई।';

  @override
  String get prForget => 'प्रिंटर हटाएँ';

  @override
  String get prUnreachable => 'प्रिंटर तक नहीं पहुँच पाए। फिर कोशिश करें।';

  @override
  String get homeLoadFailed => 'होम स्क्रीन लोड नहीं हो सकी';

  @override
  String get billsLoadFailed => 'बिल लोड नहीं हो सके';

  @override
  String get billDetailLoadFailed => 'बिल की जानकारी लोड नहीं हो सकी';

  @override
  String get genericLoadFailed => 'जानकारी लोड नहीं हो सकी';

  @override
  String get tryAgainMessage => 'आपका डेटा सुरक्षित है। फिर से कोशिश करें।';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get details => 'विवरण';

  @override
  String get close => 'बंद करें';

  @override
  String get actionFailed => 'कुछ गड़बड़ी हुई। फिर से कोशिश करें।';

  @override
  String get loadMore => 'और देखें';

  @override
  String get noMatchingBills => 'आपकी खोज से कोई बिल नहीं मिला';

  @override
  String get noCancelledBills => 'कोई रद्द बिल नहीं है';

  @override
  String get today => 'आज';

  @override
  String get yesterday => 'कल';

  @override
  String get unpaidBillsSummary => 'बकाया बिलों का सारांश';

  @override
  String pendingBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बकाया बिल',
      one: '1 बकाया बिल',
    );
    return '$_temp0';
  }

  @override
  String get dueByCustomer => 'ग्राहक के अनुसार बकाया';

  @override
  String get payments => 'भुगतान';

  @override
  String get paymentMethod => 'भुगतान का तरीका';

  @override
  String get cardPayment => 'कार्ड';

  @override
  String get creditPayment => 'उधार';

  @override
  String get mixedPayment => 'मिश्रित भुगतान';

  @override
  String get bankPayment => 'बैंक ट्रांसफ़र';

  @override
  String get howWasBillPaid => 'इस बिल का भुगतान कैसे हुआ?';

  @override
  String get markUnpaidQuestion => 'बिल को बकाया मानें?';

  @override
  String markUnpaidWarning(String amount) {
    return 'इस बिल के सभी दर्ज भुगतान ($amount) हट जाएँगे। इसका इस्तेमाल गलती सुधारने के लिए करें।';
  }

  @override
  String get keepPaid => 'भुगतान की स्थिति बनाए रखें';

  @override
  String get transactionId => 'लेन-देन आईडी';

  @override
  String get billPrintFailed => 'प्रिंट नहीं हो सका। फिर से कोशिश करें।';

  @override
  String billCancelledOn(String date) {
    return '$date को रद्द किया गया';
  }

  @override
  String billCancelReason(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get cancelBill => 'बिल रद्द करें';

  @override
  String cancelBillQuestion(String billNumber) {
    return '$billNumber रद्द करें? स्टॉक और ग्राहक के खाते में इस बिल की प्रविष्टियाँ वापस हो जाएँगी।';
  }

  @override
  String get keepBill => 'बिल बनाए रखें';

  @override
  String get cancelReasonLabel => 'कारण';

  @override
  String get correctionRequired => 'सुधार ज़रूरी है';

  @override
  String againstInvoice(String billNumber) {
    return '$billNumber के लिए';
  }

  @override
  String creditNoteIssued(String billNumber) {
    return 'क्रेडिट नोट $billNumber जारी किया गया';
  }

  @override
  String get buyerDetailsUpdated => 'खरीदार की जानकारी अपडेट हो गई';

  @override
  String get whatsappOpenFailed => 'WhatsApp नहीं खुल सका';

  @override
  String get cessAmount => 'उपकर';

  @override
  String get skip => 'छोड़ें';

  @override
  String get editBuyerDetails => 'खरीदार की जानकारी बदलें';

  @override
  String get editBuyerDetailsHint =>
      'आप खरीदार की जानकारी बदल सकते हैं। आइटम, रकम और GST में बदलाव नहीं होगा।';

  @override
  String get billNotesOptional => 'नोट (वैकल्पिक)';

  @override
  String get storeShopProfile => 'स्टोर प्रोफ़ाइल';

  @override
  String get storeNoShopName => 'स्टोर का नाम दर्ज नहीं है';

  @override
  String get storeRoleOwner => 'मालिक';

  @override
  String get storeRoleAdmin => 'एडमिन';

  @override
  String get storeRoleStaff => 'स्टाफ़';

  @override
  String get storeGstRegular => 'नियमित';

  @override
  String get storeGstComposition => 'कंपोज़िशन';

  @override
  String get storeGstUnregistered => 'अपंजीकृत';

  @override
  String get storeGstRegularHint =>
      'बिल टैक्स इनवॉइस के रूप में जारी होंगे और उन पर CGST/SGST या IGST लगेगा';

  @override
  String get storeGstCompositionHint =>
      'बिल सप्लाई बिल के रूप में जारी होंगे। खरीद पर लगा GST लागत में शामिल होगा';

  @override
  String get storeGstUnregisteredHint =>
      'बिल पर GST नहीं दिखेगा। खरीद पर लगा GST लागत में शामिल होगा';

  @override
  String get storeGstinRequired =>
      'स्टोर का GST पंजीकरण दर्ज करने के लिए GSTIN जोड़ें';

  @override
  String get storeGstinFirst => 'पहले ऊपर GSTIN जोड़ें';

  @override
  String get storeInvalidEmail => 'ईमेल पता सही नहीं है';

  @override
  String get storeSaveShop => 'सहेजें';

  @override
  String get storeTaxPricing => 'कर और कीमतें';

  @override
  String get storeCategories => 'श्रेणियाँ';

  @override
  String get storePurchases => 'खरीदारी';

  @override
  String get storeLowStock => 'कम स्टॉक की चेतावनी';

  @override
  String get storeMinimumStock => 'न्यूनतम स्टॉक';

  @override
  String get storeStockUnits => 'इकाइयाँ';

  @override
  String get storeInvalidThreshold =>
      '0 से 999999999 तक की संख्या डालें। दशमलव के बाद अधिकतम 4 अंक डाल सकते हैं।';

  @override
  String get storeAudit => 'गतिविधि और बदलावों का रिकॉर्ड';

  @override
  String get storeBackup => 'बैकअप और डेटा वापस लाएँ';

  @override
  String get storeAppSettings => 'ऐप सेटिंग्स';

  @override
  String get storeAppearanceLanguage => 'दिखावट और भाषा';

  @override
  String get storeSecurity => 'सुरक्षा';

  @override
  String get storeTheme => 'थीम';

  @override
  String get storeThemeSystem => 'फ़ोन की थीम';

  @override
  String get storeThemeLight => 'हल्की';

  @override
  String get storeThemeDark => 'गहरी';

  @override
  String get storeLock => 'ऐप लॉक';

  @override
  String get storeLockActiveHint =>
      'ऐप खोलने के लिए फ़िंगरप्रिंट या फ़ोन लॉक चाहिए।';

  @override
  String get storeLockInactiveHint =>
      'फ़िंगरप्रिंट, PIN, पैटर्न या पासकोड इस्तेमाल करें।';

  @override
  String get storeLockSetup =>
      'पहले फ़ोन पर PIN, पैटर्न, पासवर्ड या बायोमेट्रिक लॉक सेट करें।';

  @override
  String get storeLockEnable =>
      'Storely का ऐप लॉक चालू करने के लिए फ़ोन लॉक से पुष्टि करें';

  @override
  String get storeLockDisable =>
      'Storely का ऐप लॉक बंद करने के लिए फ़ोन लॉक से पुष्टि करें';

  @override
  String get storeLockVerifyFailed =>
      'फ़ोन लॉक की पुष्टि नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get storeAccount => 'खाता';

  @override
  String get storeSignIn => 'लॉग इन करें';

  @override
  String get storeSignInHint => 'डेटा का बैकअप और सिंक करने के लिए लॉग इन करें';

  @override
  String get storeCloudSync => 'क्लाउड बैकअप और सिंक';

  @override
  String get storeSyncing => 'सिंक हो रहा है…';

  @override
  String storeSyncLast(String time) {
    return 'आखिरी सिंक $time बजे';
  }

  @override
  String storeSyncPending(int count) {
    return '$count बाकी';
  }

  @override
  String storeSyncConflicts(int count) {
    return '$count सिंक नहीं हो पाए';
  }

  @override
  String get storeSyncNow => 'अभी सिंक करने के लिए टैप करें';

  @override
  String get storeFreePlanFull => 'फ़्री प्लान भरा';

  @override
  String get storeOtherPhone => 'दूसरा फ़ोन';

  @override
  String storeSyncHeldBack(int count) {
    return '$count सिर्फ़ इस फ़ोन पर';
  }

  @override
  String get storeMembers => 'स्टाफ़';

  @override
  String get storeReportProblem => 'समस्या की रिपोर्ट करें';

  @override
  String get storeReportProblemHint =>
      'सहायता टीम को ऐप की जानकारी और हाल की गड़बड़ियाँ भेजें';

  @override
  String get storeReportNote => 'क्या हुआ? (वैकल्पिक)';

  @override
  String get storeReportPrivacy =>
      'रिपोर्ट में ऐप और Android का संस्करण, रिकॉर्ड की संख्या, सिंक की स्थिति, कॉन्फ़्लिक्ट और हाल के एरर लॉग होते हैं। Storely जानबूझकर ग्राहक सूची या बिल नहीं जोड़ता, लेकिन शेयर करने से पहले रिपोर्ट देख लें क्योंकि किसी एरर के टेक्स्ट में कभी-कभी फ़ेल हुए रिकॉर्ड की जानकारी आ सकती है।';

  @override
  String get storeShareReport => 'रिपोर्ट साझा करें';

  @override
  String get storePrivacy => 'गोपनीयता नीति';

  @override
  String get storeAbout => 'ऐप की जानकारी';

  @override
  String get storeSearch => 'सेटिंग्स खोजें';

  @override
  String get storeClearSearch => 'सेटिंग्स की खोज मिटाएँ';

  @override
  String get storeNoMatches => 'खोज से मिलती कोई सेटिंग नहीं मिली';

  @override
  String get storeScopeChanged => 'दुकान बदल गई है। सेटिंग्स फिर से खोजें।';

  @override
  String get storeHelp => 'दुकान की सेटिंग्स में मदद';

  @override
  String get storeHelpIntro =>
      '“और” टैब में सामान, बिल और सिंक की सेटिंग्स तय करें।';

  @override
  String get storeHelpSetup => 'इस्तेमाल शुरू करने से पहले';

  @override
  String get storeHelpProfile =>
      'पहले स्टोर प्रोफ़ाइल भरें ताकि बिल पर सही विवरण दिखे।';

  @override
  String get storeHelpSuppliers =>
      'हर सप्लायर के हिसाब से स्टॉक का रिकॉर्ड रखने के लिए खरीद से पहले पार्टी टैब में सप्लायर जोड़ें।';

  @override
  String get storeHelpPricing =>
      'श्रेणी के हिसाब से GST और इकाइयाँ तय करने के लिए कर और कीमतें खोलें।';

  @override
  String get storeHelpSettings => 'सेटिंग्स';

  @override
  String get storeHelpInvoice =>
      'इनवॉइस डिज़ाइन और नंबर में नंबर, लोगो, हस्ताक्षर, फ़ुटर और बिल पर दिखने वाली जानकारी तय करें।';

  @override
  String get storeHelpStock =>
      'कम स्टॉक की चेतावनी में तय करें कि कितने स्टॉक पर सूचना दिखे।';

  @override
  String get storeHelpSync =>
      'क्लाउड सिंक वैकल्पिक है। इसे दुकान के मालिक या एडमिन ही सेट करें।';

  @override
  String get storePrinterFallback => 'प्रिंटर';

  @override
  String get storeDesignClassic => 'क्लासिक';

  @override
  String get storeDesignAdvancedGst => 'विस्तृत GST';

  @override
  String get storeDesignTally => 'टैली शैली';

  @override
  String get storeDesignModern => 'आधुनिक';

  @override
  String get storeDesignSimple => 'सरल';

  @override
  String get storeDesignCompact => 'संक्षिप्त';

  @override
  String get storeDesignAdvanced => 'विस्तृत';

  @override
  String get helpTooltip => 'मदद';

  @override
  String get helpGotIt => 'समझ गए';

  @override
  String get billsHelp => 'बिल बनाने में मदद';

  @override
  String get billsHelpIntro =>
      'हर बिल में बिक्री का रिकॉर्ड, भुगतान की स्थिति और प्रिंट करने योग्य इनवॉइस मिलता है।';

  @override
  String get billsHelpCreate => 'बिल बनाएँ';

  @override
  String get billsHelpEntry =>
      'सामान खोजने या स्कैन करने के लिए बिल / इनवॉइस बनाएं चुनें।';

  @override
  String get billsHelpDraft =>
      'बिल बनाएँ दबाने तक आप ड्राफ़्ट में बदलाव कर सकते हैं।';

  @override
  String get billsHelpPrices =>
      'बिल में उस समय की कीमत दर्ज होती है। बाद में कीमत बदलने पर पुराने बिल वैसे ही रहते हैं।';

  @override
  String get billsHelpSettings =>
      '“और” टैब के इनवॉइस डिज़ाइन और नंबर में शीर्षक, नंबर, लोगो, हस्ताक्षर और दिखने वाली जानकारी तय करें।';

  @override
  String get billsHelpAfter => 'बिल सहेजने के बाद';

  @override
  String get billsHelpLocked =>
      'अंतिम बिल में सहेजी गई रकम, GST, सामान और ग्राहक की जानकारी दर्ज रहती है।';

  @override
  String get billsHelpCorrection =>
      'गलती होने पर कारण देकर पुराना बिल रद्द करें और उसकी कॉपी से नया बिल बनाएँ।';

  @override
  String get billsHelpPayment =>
      'बकाया या आंशिक भुगतान वाले बिल में भुगतान दर्ज करें।';

  @override
  String get billsHelpPdf =>
      'PDF साझा करने पर सहेजे गए बिल से प्रिंट करने योग्य इनवॉइस बनता है।';

  @override
  String get billsHelpWhatsApp =>
      'WhatsApp पर बिल PDF के रूप में जाता है। चैट WhatsApp में चुनें।';

  @override
  String get booked => 'बिल की बिक्री';

  @override
  String get collected => 'मिला भुगतान';

  @override
  String get homeSevenDays => '7 दिन';

  @override
  String get homeWeek => 'हफ़्ता';

  @override
  String get homeMonth => 'महीना';

  @override
  String get homeGrossProfit => 'सकल मुनाफ़ा';

  @override
  String get paymentUpi => 'UPI';

  @override
  String get homeOtherPayments => 'अन्य';

  @override
  String get homeSales => 'बिक्री';

  @override
  String homeBillCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
      one: '1 बिल',
    );
    return '$_temp0';
  }

  @override
  String get homeVsYesterday => 'कल से';

  @override
  String get homeVsPrevious7Days => 'पिछले 7 दिनों से';

  @override
  String get homeVsLastMonth => 'पिछले महीने के इन्हीं दिनों से';

  @override
  String homeChangeUp(int percent) {
    return '$percent प्रतिशत ज़्यादा';
  }

  @override
  String homeChangeDown(int percent) {
    return '$percent प्रतिशत कम';
  }

  @override
  String get homeMoneyReceived => 'मिला भुगतान';

  @override
  String get homeNotYetPaid => 'अभी बाकी';

  @override
  String get homeSwitchShopHint => 'दुकान बदलें या अपने सभी व्यवसाय देखें';

  @override
  String get homeMoreOptions => 'और विकल्प';

  @override
  String get homeBackupSync => 'बैकअप और सिंक';

  @override
  String get homeShopSettings => 'दुकान की सेटिंग';

  @override
  String get homeQaRecordPayment => 'इनवॉइस';

  @override
  String get homeQaAddItem => 'सामान जोड़ें';

  @override
  String get homeQaAddItemHint => 'नाम, दाम और स्टॉक';

  @override
  String get homeQaDayBook => 'दिन का हिसाब';

  @override
  String get homeQaBarcodeLabels => 'लेबल';

  @override
  String get homeLatestBills => 'हाल के बिल';

  @override
  String get homeNoBillsYet => 'अभी कोई बिल नहीं। आपके नए बिल यहाँ दिखेंगे।';

  @override
  String get homeWalkInCustomer => 'सामान्य ग्राहक';

  @override
  String get homeAssistTitle => 'आप बोलिए, बिल तैयार';

  @override
  String get homeAssistExample1 => '“रमेश के लिए दो आलू”';

  @override
  String get homeAssistExample2 => '“एक किलो चावल”';

  @override
  String get homeAssistExample3 => '“दो पैकेट दूध”';

  @override
  String get homeAssistLabel => 'बोलकर बिल बनाएं';

  @override
  String get homeStorelyAi => 'Storely AI';

  @override
  String get homePreview => 'प्रीव्यू';

  @override
  String get homeAssistPreviewLabel =>
      'Storely AI: बोलकर या लिखकर बिल बनाएं। प्रीव्यू';

  @override
  String get homeHideBanner => 'छिपाएं';

  @override
  String get bannerHidden => 'बैनर छिपा दिया।';

  @override
  String get bannerPhotoTitle => 'फ़ोटो से सप्लायर का बिल जोड़ें';

  @override
  String get bannerPhotoAction => 'बिल स्कैन करें';

  @override
  String get bannerAskTitle => 'अपनी दुकान के बारे में पूछें';

  @override
  String get bannerAskAction => '“किससे पैसे लेने हैं?”';

  @override
  String get bannerPremiumTitle => 'हर बिल सुरक्षित रखें';

  @override
  String get bannerStaffLabel => 'आपका स्टाफ़';

  @override
  String get bannerStaffTitle => 'अपने स्टाफ़ को भी बिल बनाने दें';

  @override
  String get bannerStaffAction => 'स्टाफ़ जोड़ें';

  @override
  String get homeYourBusinesses => 'आपके व्यवसाय';

  @override
  String get homeAddBusiness => 'व्यवसाय जोड़ें';

  @override
  String get homeAddBusinessHint => 'इसी फ़ोन से दूसरी दुकान चलाएं';

  @override
  String get homeMenuTitle => 'होम';

  @override
  String get homeShopSettingsHint => 'नाम, पता, GST';

  @override
  String get homeSyncOff => 'बैकअप के लिए लॉग इन करें';

  @override
  String get homeSyncing => 'सिंक हो रहा है…';

  @override
  String get homeSyncProblem => 'सिंक में दिक्कत। देखने के लिए टैप करें';

  @override
  String homeSyncWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव सिंक होने बाकी',
      one: '1 बदलाव सिंक होना बाकी',
    );
    return '$_temp0';
  }

  @override
  String get homeSyncAllSynced => 'सब सिंक हो गया';

  @override
  String get homeShareBill => 'बिल साझा करें';

  @override
  String shareNamedBill(String number) {
    return '$number साझा करें';
  }

  @override
  String get shareInvoice => 'इनवॉइस साझा करें';

  @override
  String get shareAsPdf => 'PDF साझा करें';

  @override
  String get shareAsImage => 'इमेज साझा करें (WhatsApp के लिए)';

  @override
  String sharePaperFormat(String paper) {
    return 'पेपर का आकार: $paper';
  }

  @override
  String get billFilters => 'फ़िल्टर';

  @override
  String get billDateRange => 'बिल की तारीख';

  @override
  String get billThisMonth => 'इस महीने';

  @override
  String get billCustomDates => 'तारीखें चुनें';

  @override
  String get billAllDates => 'सभी तारीखें';

  @override
  String get billPaymentStatus => 'भुगतान की स्थिति';

  @override
  String get billAllStatuses => 'सभी';

  @override
  String get billAllMethods => 'कोई भी तरीका';

  @override
  String get noBillsMatchFilters => 'इन फ़िल्टर से कोई बिल नहीं मिला';

  @override
  String billDayTotals(String date, int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
      one: '1 बिल',
    );
    return '$date · $_temp0 · $total';
  }

  @override
  String billFiltersCount(int count) {
    return 'फ़िल्टर · $count चालू';
  }

  @override
  String get billEnterAmount => 'कुल राशि';

  @override
  String get billAmountNeeded => 'कुल राशि डालें या सामान जोड़ें';

  @override
  String get billAmountTooLarge => 'यह राशि बहुत बड़ी है';

  @override
  String get billAddItemOptional => 'सामान जोड़ें (वैकल्पिक)';

  @override
  String get searchBillItemHint => 'नाम, कोड या बारकोड से सामान खोजें';

  @override
  String get searchOrAddParty => 'पार्टी खोजें या जोड़ें';

  @override
  String get walkInCash => 'बिना पार्टी / नकद';

  @override
  String get saveAndNewBill => 'सहेजें और नया बनाएं';

  @override
  String get addBillItem => 'जोड़ें';

  @override
  String get enterBillAmount => 'सिर्फ राशि डालें';

  @override
  String get billSaleDescription => 'बिक्री';

  @override
  String get billAmount => 'राशि (₹)';

  @override
  String get saleDescriptionOptional => 'विवरण (वैकल्पिक)';

  @override
  String get saveToMyItems => 'मेरे सामान में सहेजें';

  @override
  String get billItemName => 'सामान का नाम';

  @override
  String get billUnitPrice => 'प्रति इकाई कीमत';

  @override
  String get billOpeningStock => 'शुरुआती स्टॉक';

  @override
  String get billItemCost => 'लागत';

  @override
  String get billItemBarcode => 'बारकोड';

  @override
  String get billItemMore => 'और विकल्प';

  @override
  String get billNotes => 'नोट';

  @override
  String get billDateLabel => 'बिल की तारीख';

  @override
  String get billToday => 'आज';

  @override
  String get billEditDetails => 'इस बिल के लिए बदलें';

  @override
  String get billItemInvalid => 'नाम और सही धनात्मक राशि डालें।';

  @override
  String get billItemOptionalInvalid => 'लागत और शुरुआती स्टॉक जांचें।';

  @override
  String get billCustomAdminOnly =>
      'सिर्फ मालिक या एडमिन सूची से बाहर का सामान बिल में जोड़ सकते हैं।';

  @override
  String get billSaveAnotherSuccess => 'बिल सहेजा गया';

  @override
  String get billItemCreationError => 'यह सामान नहीं जोड़ा जा सका।';

  @override
  String get billSearchFailed => 'खोज नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get billEdit => 'बदलें';

  @override
  String get billNoItemAccess =>
      'सिर्फ मालिक या एडमिन नया सामान जोड़ सकते हैं।';

  @override
  String get billAddNewParty => 'नया ग्राहक जोड़ें';

  @override
  String get billUseForThisBill => 'इस बिल के लिए चुनें';

  @override
  String get billNameRequired => 'नाम दर्ज करें';

  @override
  String get billPartyBalance => 'बकाया';

  @override
  String get billNoPartyMatches => 'कोई पार्टी नहीं मिली';

  @override
  String get billBack => 'वापस';

  @override
  String get billPaymentDetails => 'भुगतान का विवरण';

  @override
  String get billFeeDiscount => 'छूट';

  @override
  String get billPartyPhone => 'फ़ोन (वैकल्पिक)';

  @override
  String billAddItemQuery(String query) {
    return '“$query” को नया सामान बनाएं';
  }

  @override
  String billCheckoutItems(int count) {
    return 'सामान ($count)';
  }

  @override
  String billFooterItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सामान',
      one: '1 सामान',
    );
    return '$_temp0';
  }

  @override
  String get billQuantity => 'मात्रा';

  @override
  String get billUnit => 'इकाई';

  @override
  String get billGstRate => 'जीएसटी दर';

  @override
  String get billHsn => 'एचएसएन';

  @override
  String get billPaidInFull => 'पूरा भुगतान';

  @override
  String get billCheckoutInvalidItem => 'सही कीमत, मात्रा और छूट दर्ज करें।';

  @override
  String get billPaymentCash => 'नकद';

  @override
  String get billPaymentUpi => 'यूपीआई';

  @override
  String get billPaymentCard => 'कार्ड';

  @override
  String get billPaymentBank => 'बैंक ट्रांसफ़र';

  @override
  String get billPaymentOnline => 'ऑनलाइन';

  @override
  String get billCashReceived => 'मिली हुई नकद राशि';

  @override
  String get billGstTaxPreview => 'जीएसटी';

  @override
  String get billPriceMode => 'टैक्स का तरीका';

  @override
  String get billReviewPayment => 'जाँच और भुगतान';

  @override
  String get billPaymentSection => 'भुगतान';

  @override
  String get billPartCredit => 'आंशिक बकाया';

  @override
  String get billOnCredit => 'उधार';

  @override
  String billCreditNotice(String amount, String customer) {
    return '$amount की पूरी राशि $customer के बकाया में जुड़ेगी।';
  }

  @override
  String get billLineTaxDefault => 'बिल की दर';

  @override
  String get billLineInclusive => 'शामिल';

  @override
  String get billLineExclusive => 'अलग';

  @override
  String billLineCustomerPrice(String customer) {
    return '$customer की कीमत';
  }

  @override
  String billLineRegularPrice(String price) {
    return 'सामान्य कीमत $price। इसे इस्तेमाल करने के लिए खाली छोड़ें।';
  }

  @override
  String get billApply => 'लागू करें';

  @override
  String billPickerStock(String qty) {
    return 'स्टॉक: $qty';
  }

  @override
  String get spLogo => 'लोगो';

  @override
  String get spUploadLogo => 'लोगो जोड़ें';

  @override
  String get spChangeLogo => 'लोगो बदलें';

  @override
  String get spRemoveLogo => 'लोगो हटाएँ';

  @override
  String get spContact => 'संपर्क';

  @override
  String get spTax => 'GST और टैक्स';

  @override
  String get spAddress => 'व्यवसाय का पता';

  @override
  String get spBusiness => 'व्यवसाय';

  @override
  String get spMoreDetails => 'अन्य विवरण';

  @override
  String get spMoreDetailsHint =>
      'MSME नंबर या वेबसाइट जैसे विवरण जोड़ें। ये आपकी प्रोफ़ाइल में सहेजे जाते हैं।';

  @override
  String get spPan => 'PAN';

  @override
  String get spInvalidPan => 'PAN सही नहीं लगता (जैसे ABCDE1234F)';

  @override
  String get spInvalidGstin => 'GSTIN सही नहीं लगता (जैसे 22AAAAA0000A1Z5)';

  @override
  String get spPanFromGstin => 'PAN, GSTIN से भरा गया';

  @override
  String get spStreet => 'गली, बिल्डिंग, इलाका';

  @override
  String get spCity => 'शहर';

  @override
  String get spPincode => 'पिनकोड';

  @override
  String get spInvalidPincode => 'पिनकोड 6 अंकों का होना चाहिए';

  @override
  String get spState => 'राज्य';

  @override
  String get spBusinessType => 'व्यवसाय का प्रकार';

  @override
  String get spIndustry => 'उद्योग का प्रकार';

  @override
  String get spIndustryNone => 'चुना नहीं';

  @override
  String get spTdsTcs => 'TDS / TCS';

  @override
  String get spTds => 'TDS (स्रोत पर काटा गया टैक्स)';

  @override
  String get spTcs => 'TCS (स्रोत पर लिया गया टैक्स)';

  @override
  String get spTdsTcsHint =>
      'आपकी प्रोफ़ाइल में सहेजा गया। बिल और भुगतान में TDS/TCS जल्द आ रहा है।';

  @override
  String get spDetailName => 'नाम';

  @override
  String get spDetailValue => 'मान';

  @override
  String get spAddDetail => 'विवरण जोड़ें';

  @override
  String get spRemoveDetail => 'हटाएँ';

  @override
  String get spDiscardTitle => 'बदलाव छोड़ दें?';

  @override
  String get spDiscardBody => 'स्टोर प्रोफ़ाइल के बदलाव सहेजे नहीं गए हैं।';

  @override
  String get spDiscard => 'छोड़ें';

  @override
  String get spKeepEditing => 'बदलते रहें';

  @override
  String get spSaved => 'स्टोर प्रोफ़ाइल सहेजी गई';

  @override
  String get btRetailer => 'रिटेलर';

  @override
  String get btWholesaler => 'होलसेलर';

  @override
  String get btDistributor => 'डिस्ट्रीब्यूटर';

  @override
  String get btManufacturer => 'निर्माता';

  @override
  String get btServices => 'सेवाएँ';

  @override
  String get indGrocery => 'किराना';

  @override
  String get indElectronics => 'इलेक्ट्रॉनिक्स';

  @override
  String get indMobile => 'मोबाइल और एक्सेसरीज़';

  @override
  String get indHardware => 'हार्डवेयर और औज़ार';

  @override
  String get indClothing => 'कपड़े';

  @override
  String get indFootwear => 'जूते-चप्पल';

  @override
  String get indPharmacy => 'दवा / मेडिकल';

  @override
  String get indCosmetics => 'कॉस्मेटिक्स और ब्यूटी';

  @override
  String get indStationery => 'किताबें और स्टेशनरी';

  @override
  String get indFurniture => 'फ़र्नीचर और घर';

  @override
  String get indFood => 'रेस्टोरेंट और खाना';

  @override
  String get indJewellery => 'ज्वेलरी';

  @override
  String get indAuto => 'ऑटोमोबाइल और पार्ट्स';

  @override
  String get indOther => 'अन्य';

  @override
  String get storeGroupSettings => 'सेटिंग्स';

  @override
  String get storePremium => 'Storely प्रीमियम';

  @override
  String get storeHelpSupport => 'मदद और सहायता';

  @override
  String get storeHelpGuide => 'स्टोर गाइड';

  @override
  String get storeSyncFailedShort => 'सिंक नहीं हुआ';

  @override
  String get storeSyncStatus => 'सिंक की स्थिति';

  @override
  String get reminders => 'रिमाइंडर';

  @override
  String remOnCount(int count) {
    return '$count चालू';
  }

  @override
  String get remIntro =>
      'Storely आपके चुने समय पर इसी फ़ोन पर याद दिलाता है। ऐप खोलने पर गिनती अपडेट हो जाती है।';

  @override
  String get remDailySales => 'रोज़ की बिक्री का सार';

  @override
  String get remDailySalesHint => 'आज की बिक्री और मिले पैसे देखने की याद';

  @override
  String get remDues => 'वसूली बाकी';

  @override
  String get remDuesHint => 'ग्राहक जिनसे पैसे लेने बाकी हैं';

  @override
  String get remLowStock => 'कम स्टॉक';

  @override
  String get remLowStockHint => 'कम स्टॉक की सीमा पर या उससे कम सामान';

  @override
  String get remTime => 'समय';

  @override
  String get remPermissionDenied =>
      'रिमाइंडर पाने के लिए फ़ोन की सेटिंग्स में Storely की सूचनाएँ चालू करें।';

  @override
  String get remSaveFailed => 'रिमाइंडर सेट नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get remSalesTitle => 'आज की बिक्री';

  @override
  String get remSalesBody => 'आज की बिक्री और मिले पैसे देखने के लिए टैप करें।';

  @override
  String remDuesBody(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ग्राहकों से $amount लेने बाकी हैं।',
      one: '1 ग्राहक से $amount लेने बाकी हैं।',
    );
    return '$_temp0';
  }

  @override
  String remDuesBodyPrivate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ग्राहकों से पैसे लेने बाकी हैं।',
      one: '1 ग्राहक से पैसे लेने बाकी हैं।',
    );
    return '$_temp0';
  }

  @override
  String remLowStockBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सामान का स्टॉक कम है।',
      one: '1 सामान का स्टॉक कम है।',
    );
    return '$_temp0';
  }

  @override
  String get remChannel => 'स्टोर रिमाइंडर';

  @override
  String get remChannelHint => 'रोज़ की बिक्री, बाकी वसूली और कम स्टॉक';

  @override
  String get remExactTitle => 'ठीक समय पर याद दिलाएँ';

  @override
  String get remExactHint =>
      'इसके बिना Android रिमाइंडर एक घंटे तक देर से भेज सकता है।';

  @override
  String get remExactAllow => 'अनुमति दें';

  @override
  String get hsnSearchTitle => 'HSN / SAC खोजें';

  @override
  String get hsnSearchTooltip => 'HSN/SAC कोड खोजें';

  @override
  String get hsnSearchHint => 'कोड या सामान का नाम, जैसे चावल, chappal या 1006';

  @override
  String get hsnSearchEmpty =>
      'कोड या सामान का नाम लिखें, हिंदी या अंग्रेज़ी में।';

  @override
  String get hsnNoResults => 'कोई कोड नहीं मिला। कम या आसान शब्द लिखें।';

  @override
  String get hsnUnavailable =>
      'Storely के इस संस्करण में HSN सूची अभी नहीं है। कोड खुद लिखें।';

  @override
  String get hsnLoadFailed => 'HSN सूची नहीं खुल सकी। कोड खुद लिखें।';

  @override
  String get hsnRatesTitle => 'सुझाई गई GST दरें';

  @override
  String get hsnNoRates => 'इस कोड के लिए कोई दर सुझाव नहीं है। GST खुद चुनें।';

  @override
  String get hsnUseCodeOnly => 'सिर्फ़ कोड लगाएँ';

  @override
  String hsnUseRate(String rate) {
    return '$rate% GST लगाएँ';
  }

  @override
  String get hsnRateNotAllowed => 'Storely में अभी इस दर पर बिल नहीं बनता';

  @override
  String get hsnBackToResults => 'नतीजों पर वापस';

  @override
  String hsnAsOf(String date) {
    return '$date तक की दरें। ये सिर्फ़ सुझाव हैं: अपने CA से जाँच लें।';
  }

  @override
  String hsnUnder(String code, String description) {
    return '$code के अंतर्गत: $description';
  }

  @override
  String hsnCodesAsOf(String date) {
    return '$date तक की HSN/SAC सूची। GST दरों के सुझाव अभी नहीं हैं: दरें अपने CA से जाँच लें।';
  }

  @override
  String get hsnExempt => 'कर मुक्त (शून्य GST)';

  @override
  String get hsnExemptShort => 'कर मुक्त';

  @override
  String get hsnUseExempt => 'कर मुक्त चुनें';

  @override
  String hsnTaxHint(String code, String date) {
    return '$code के लिए सुझाई गई ($date तक की दरें)। बिल बनाने से पहले जाँच लें।';
  }

  @override
  String get hsnOffline =>
      'इंटरनेट नहीं है। HSN सूची (लगभग 0.5 MB) एक बार डाउनलोड करने के लिए इंटरनेट चालू करें; उसके बाद यह बिना इंटरनेट चलेगी। आप कोड खुद भी लिख सकते हैं।';

  @override
  String get decreaseQuantity => 'मात्रा घटाएँ';

  @override
  String get increaseQuantity => 'मात्रा बढ़ाएँ';

  @override
  String get clearSearch => 'खोज साफ़ करें';

  @override
  String get homeBusinessNamePlaceholder => 'व्यवसाय का नाम';

  @override
  String get homeNameShopTitle => 'अपनी दुकान का नाम लिखें';

  @override
  String get homeNameShopDetail =>
      'यह हर बिल के ऊपर छपता है। आप इसे कभी भी बदल सकते हैं।';

  @override
  String get homeNameShopAction => 'दुकान का नाम जोड़ें';

  @override
  String get homeFirstBillTitle => 'अपना पहला बिल बनाएं';

  @override
  String get homeFirstBillDetail =>
      'सामान चुनें, पैसे लें, फिर बिल शेयर या प्रिंट करें।';

  @override
  String get onboardLanguageTitle => 'अपनी भाषा चुनें';

  @override
  String get onboardLanguageHint =>
      'Choose your language. इसे बाद में और → ऐप सेटिंग्स में बदल सकते हैं।';

  @override
  String get loginSubtitle =>
      'बिलिंग शुरू करने के लिए लॉग इन करें। बिल आपके फ़ोन में रहते हैं और बिना इंटरनेट भी चलते हैं।';

  @override
  String get loginWithGoogle => 'Google से जारी रखें';

  @override
  String get loginJoinBusiness => 'किसी व्यवसाय से जुड़ें';

  @override
  String get loginNotAvailable => 'ऐप के इस संस्करण में लॉगिन सेट नहीं है।';

  @override
  String get loginGoogleUnavailable =>
      'इस फ़ोन पर Google लॉगिन नहीं हुआ। Google Play services जाँचें और फिर कोशिश करें।';

  @override
  String get loginFailed =>
      'लॉग इन नहीं हो सका। इंटरनेट जाँचें और फिर कोशिश करें।';

  @override
  String get joinBusinessTitle => 'स्टाफ़ के रूप में व्यवसाय से जुड़ें';

  @override
  String get joinBusinessStep1 =>
      'मालिक से कहें कि और → स्टाफ़ से आपका Gmail पता आमंत्रित करें।';

  @override
  String get joinBusinessStep2 =>
      'फिर उसी Google खाते से यहाँ जारी रखें। आप अपने-आप उनके व्यवसाय से जुड़ जाएँगे।';

  @override
  String get joinNoInviteTitle => 'अभी कोई आमंत्रण नहीं';

  @override
  String joinNoInviteBody(String email) {
    return '$email के लिए कोई आमंत्रण नहीं है। मालिक से कहें कि और → स्टाफ़ से यह Gmail पता आमंत्रित करें, फिर दोबारा कोशिश करें।';
  }

  @override
  String get joinTryAgain => 'फिर कोशिश करें';

  @override
  String get joinStillNoInvite => 'इस पते के लिए अभी भी कोई आमंत्रण नहीं है।';

  @override
  String get joinUseAnotherAccount => 'दूसरा Google खाता इस्तेमाल करें';

  @override
  String get joinStartOwnBusiness => 'इसके बजाय अपना व्यवसाय शुरू करें';

  @override
  String get inviteEmailLabel => 'Gmail पता';

  @override
  String get inviteEmailHint =>
      'वे इसी पते वाले Google खाते से जारी रखकर जुड़ते हैं।';

  @override
  String get deleteAccount => 'खाता हटाएँ';

  @override
  String get deleteAccountTitle => 'अपना खाता हटाएँ?';

  @override
  String get deleteAccountBody =>
      'इससे आपका Storely खाता हमेशा के लिए हट जाएगा, और उन व्यवसायों की क्लाउड कॉपी भी जिनमें केवल आप सदस्य हैं। इस फ़ोन पर बिल और आइटम बने रहेंगे। इसे वापस नहीं किया जा सकता।';

  @override
  String get deleteAccountConfirm => 'हटाएँ';

  @override
  String get deleteAccountPassword => 'अपना पासवर्ड डालें';

  @override
  String get deleteAccountCode => 'अपने ऑथेंटिकेटर ऐप का कोड डालें';

  @override
  String get deleteAccountDone => 'आपका खाता हटा दिया गया';

  @override
  String get bizTitle => 'व्यवसाय';

  @override
  String get bizYours => 'आपके व्यवसाय';

  @override
  String get bizOpenNow => 'खुला';

  @override
  String get bizNotOnPhone => 'खोलने पर डाउनलोड होगा (इंटरनेट चाहिए)';

  @override
  String get bizOffline =>
      'ऑफ़लाइन: इस फ़ोन के व्यवसाय दिख रहे हैं। सभी व्यवसाय और निमंत्रण देखने के लिए इंटरनेट से जुड़ें।';

  @override
  String get bizAdd => 'व्यवसाय जोड़ें';

  @override
  String bizUsed(int used, int limit) {
    return '$limit में से $used व्यवसाय';
  }

  @override
  String get bizNameLabel => 'व्यवसाय का नाम';

  @override
  String get bizNeedsPremiumTitle => 'दूसरे व्यवसाय के लिए प्रीमियम चाहिए';

  @override
  String bizNeedsPremiumBody(int limit) {
    return 'प्रीमियम आपके खाते के लिए है और आपके सभी व्यवसायों पर लागू होता है। प्रीमियम के साथ आप $limit व्यवसाय तक रख सकते हैं।';
  }

  @override
  String get bizLimitTitle => 'व्यवसाय की सीमा पूरी';

  @override
  String bizLimitBody(int limit) {
    return 'आपके खाते में पहले से $limit व्यवसाय हैं, जो प्रीमियम की सीमा है।';
  }

  @override
  String get bizNeedsInternet =>
      'व्यवसाय जोड़ने या डाउनलोड करने के लिए इंटरनेट से जुड़ें।';

  @override
  String get bizJoin => 'व्यवसाय से जुड़ें';

  @override
  String get bizJoinButton => 'जुड़ें';

  @override
  String get bizNoInvites =>
      'कोई निमंत्रण नहीं। मालिक से अपने Google ईमेल पर निमंत्रण भेजने को कहें, फिर नीचे खींचकर ताज़ा करें।';

  @override
  String bizInvitedAs(String role) {
    return '$role के रूप में निमंत्रण';
  }

  @override
  String get bizUnnamed => 'एक व्यवसाय';

  @override
  String get bizPlanPremium => 'प्रीमियम';

  @override
  String get bizPlanFree => 'फ़्री प्लान';

  @override
  String get bizPickTitle => 'कौन सा व्यवसाय?';

  @override
  String get bizPickBody =>
      'आपके खाते में एक से ज़्यादा व्यवसाय हैं। इस फ़ोन पर खोलने के लिए एक चुनें। बाद में और → स्टोर प्रोफ़ाइल में बदल सकते हैं।';

  @override
  String get bizInvitations => 'निमंत्रण';

  @override
  String get bizOpening => 'व्यवसाय खुल रहा है…';

  @override
  String get bizDone => 'हो गया';

  @override
  String get bizMine => 'मेरा व्यवसाय';

  @override
  String get bizMineHint => 'बदलने या अपने सभी व्यवसाय देखने के लिए टैप करें';

  @override
  String premiumBenefitBusinesses(int limit) {
    return 'कई व्यवसाय, $limit तक';
  }

  @override
  String get premiumBenefitSync =>
      'असीमित क्लाउड सिंक, 100 आइटम या 500 बिल की कोई सीमा नहीं';

  @override
  String get premiumBenefitStaff =>
      'स्टाफ़ जोड़ें, जो अपने फ़ोन पर लॉग इन करें';

  @override
  String get premiumBenefitPhones => 'अपना व्यवसाय और फ़ोन पर चलाएँ';

  @override
  String get premiumBenefitWeb => 'वेब ऐप से जोड़ें और बदलें';

  @override
  String get premiumBenefitMore => 'और नई प्रीमियम सुविधाएँ आते ही';

  @override
  String get premiumUpgradeAction => 'प्रीमियम पर अपग्रेड करें';

  @override
  String get premiumReqTitle => 'प्रीमियम का अनुरोध करें';

  @override
  String get premiumReqAbout =>
      'फ़्री में एक समय में एक फ़ोन पर लॉग इन और हर व्यवसाय के 100 आइटम और 500 बिल क्लाउड में रख सकते हैं। प्रीमियम में क्लाउड की सीमा हटती है और ज़्यादा फ़ोन, स्टाफ़, वेब एडिटिंग और 5 व्यवसाय मिलते हैं।';

  @override
  String get premiumReqOffline =>
      'अनुरोध के लिए इंटरनेट और Storely सेवा चाहिए। आप ऐप को ऑफ़लाइन चलाते रह सकते हैं।';

  @override
  String get premiumReqSignIn => 'प्रीमियम का अनुरोध करने के लिए लॉग इन करें।';

  @override
  String get premiumReqBusinessName => 'व्यवसाय का नाम';

  @override
  String get premiumReqBusinessNameError => 'व्यवसाय का नाम डालें';

  @override
  String get premiumReqContactName => 'संपर्क का नाम';

  @override
  String get premiumReqContactNameError => 'संपर्क का नाम डालें';

  @override
  String get premiumReqPhone => 'देश कोड के साथ फ़ोन';

  @override
  String get premiumReqPhoneError => 'देश कोड लगाएँ, जैसे +919876543210';

  @override
  String get premiumReqConsent =>
      'Storely प्रीमियम के बारे में मुझसे संपर्क करने की सहमति देता/देती हूँ।';

  @override
  String get premiumReqSend => 'प्रीमियम अनुरोध भेजें';

  @override
  String get premiumReqStatusTitle => 'आपका अनुरोध';

  @override
  String get premiumReqStatusPending => 'बाकी';

  @override
  String get premiumReqStatusContacted => 'संपर्क हुआ';

  @override
  String get premiumReqStatusApproved => 'मंज़ूर';

  @override
  String get premiumReqStatusRejected => 'अस्वीकार';

  @override
  String get premiumReqStatusActivated => 'चालू';

  @override
  String get premiumReqOpenBody => 'हमारी टीम आपके दिए नंबर पर संपर्क करेगी।';

  @override
  String get premiumReqRejectedBody =>
      'अनुरोध अस्वीकार हुआ। हमारी टीम से संपर्क करें या नया अनुरोध भेजें।';

  @override
  String get premiumReqOnBody =>
      'आपके खाते और सभी व्यवसायों के लिए प्रीमियम चालू है।';

  @override
  String get premiumReqRefresh => 'स्थिति ताज़ा करें';

  @override
  String get premiumReqOwnerOnly =>
      'केवल व्यवसाय का मालिक प्रीमियम का अनुरोध कर सकता है।';

  @override
  String get premiumReqAlreadyPremium =>
      'आपके खाते पर प्रीमियम पहले से चालू है।';

  @override
  String get premiumReqSent => 'अनुरोध भेज दिया। हमारी टीम जल्द संपर्क करेगी।';

  @override
  String get premiumReqSendError =>
      'अनुरोध नहीं भेजा जा सका। इंटरनेट जाँचें और फिर से कोशिश करें।';

  @override
  String get premiumReqLoadError =>
      'आपका अनुरोध लोड नहीं हुआ। इंटरनेट जाँचें और फिर से कोशिश करें।';

  @override
  String get googleLinkTitle => 'पुष्टि करें कि यह आपका ईमेल है';

  @override
  String googleLinkBody(String email) {
    return '$email पर पहले से एक Storely खाता है। उसमें Google लॉगिन जोड़ने के लिए उस पते पर भेजा गया 6 अंकों का कोड डालें।';
  }

  @override
  String get googleLinkCodeLabel => 'ईमेल वाला कोड';

  @override
  String get googleLinkCodeHint => 'ईमेल में आया 6 अंकों का कोड डालें।';

  @override
  String get googleLinkContinue => 'पुष्टि करें और Google से जारी रखें';

  @override
  String get googleLinkResend => 'नया कोड भेजें';

  @override
  String get googleLinkCodeSent =>
      'कोड भेज दिया गया। आने में एक मिनट लग सकता है; स्पैम भी देखें।';

  @override
  String get googleLinkCancel => 'रद्द करें';

  @override
  String get apiErrorBusy => 'सर्वर व्यस्त है। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get apiErrorCodeLocked =>
      'बहुत बार गलत कोड डाला गया। बाद में फिर कोशिश करें।';

  @override
  String get apiErrorTooLarge =>
      'यह भेजने के लिए बहुत बड़ा है। इसे छोटा करके फिर कोशिश करें।';

  @override
  String get apiErrorRateLimited =>
      'बहुत ज़्यादा कोशिशें हुईं। कुछ मिनट रुककर फिर कोशिश करें।';

  @override
  String get apiErrorInvalidCode =>
      'यह कोड गलत है या उसकी समय-सीमा खत्म हो गई है।';

  @override
  String get apiErrorMfaLocked =>
      'बहुत बार गलत वेरिफ़िकेशन कोड डाला गया। थोड़ी देर बाद फिर कोशिश करें।';

  @override
  String get apiErrorJsonTooDeep =>
      'यह डेटा बहुत ज़्यादा गहरा है। इसे सरल बनाकर फिर कोशिश करें।';

  @override
  String get apiErrorBillingCodesExhausted =>
      'बिल नंबर सीरीज़ समाप्त हो गई है। इनवॉइस नंबरिंग सेटिंग्स अपडेट करें।';

  @override
  String get apiErrorValidation =>
      'कुछ विवरण अमान्य हैं। अपनी प्रविष्टियाँ जाँचकर फिर कोशिश करें।';

  @override
  String itemsSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम खोजें',
      one: '1 आइटम खोजें',
    );
    return '$_temp0';
  }

  @override
  String get itemsChipLow => 'कम स्टॉक';

  @override
  String get itemsChipCategory => 'कैटेगरी';

  @override
  String itemsChipCategories(int count) {
    return '$count कैटेगरी';
  }

  @override
  String get itemsChipFilter => 'फ़िल्टर';

  @override
  String get itemsAddItem => 'आइटम जोड़ें';

  @override
  String get itemsEmptyTitle => 'अपने पहले आइटम जोड़ें';

  @override
  String get itemsEmptyMessage =>
      'आइटम से बिलिंग तेज़ होती है: टैप करके जोड़ें या बारकोड स्कैन करें।';

  @override
  String get itemsAddFirst => 'पहला आइटम जोड़ें';

  @override
  String get itemsMenuTitle => 'आइटम';

  @override
  String get itemsExportExcel => 'Excel में एक्सपोर्ट करें';

  @override
  String get itemsExportCsv => 'CSV में एक्सपोर्ट करें';

  @override
  String get itemsExportHint => 'आपकी पूरी आइटम सूची';

  @override
  String get itemsImport => 'Excel या CSV से इम्पोर्ट करें';

  @override
  String get itemsImportHint => 'आइटम और आपके पास मौजूद स्टॉक जोड़ता है';

  @override
  String get itemsAddWithAi => 'AI से जोड़ें';

  @override
  String get itemsAddWithAiHint => 'अपने आइटम की फ़ोटो या फ़ाइल से';

  @override
  String get stockerTakePhoto => 'फ़ोटो लें';

  @override
  String get stockerChoosePhotos => 'फ़ोटो चुनें';

  @override
  String get stockerFile => 'Excel या CSV फ़ाइल';

  @override
  String get stockerBillPhotoHint => 'सप्लायर का बिल, हर पेज की एक फ़ोटो';

  @override
  String get stockerBillFileHint => 'फ़ाइल के रूप में सप्लायर का बिल';

  @override
  String get stockerListPhotoHint =>
      'आइटम या रेट लिस्ट, छपी हुई या हाथ से लिखी';

  @override
  String get stockerListFileHint => 'कोई भी आइटम लिस्ट, जैसे Tally की';

  @override
  String stockerReadsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज $count बार और पढ़ सकते हैं',
    );
    return '$_temp0';
  }

  @override
  String get stockerChecking => 'आज कितनी बार पढ़ सकते हैं, देख रहे हैं…';

  @override
  String get stockerNoPhotos =>
      'अभी फ़ोटो नहीं पढ़ी जा सकती। फ़ाइल फिर भी जोड़ सकते हैं।';

  @override
  String get isgAddItems => 'आइटम जोड़ें';

  @override
  String get itemsSelect => 'आइटम चुनें';

  @override
  String get itemsSelectHint =>
      'लेबल प्रिंट करें या हटाएं। टिप: आइटम को दबाकर रखें।';

  @override
  String get itemsPrintLabels => 'बारकोड लेबल प्रिंट करें';

  @override
  String get itemsSettings => 'आइटम सेटिंग्स';

  @override
  String get itemsHelp => 'मदद';

  @override
  String itemsSelectedCount(int count) {
    return '$count चुने गए';
  }

  @override
  String get itemsSelectAll => 'सभी चुनें';

  @override
  String get itemsClearSelection => 'चुनाव हटाएं';

  @override
  String get itemsScanBarcode => 'बारकोड स्कैन करें';

  @override
  String get itemsReset => 'रीसेट';

  @override
  String itemsShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम दिखाएं',
      one: '1 आइटम दिखाएं',
      zero: 'कोई आइटम नहीं',
    );
    return '$_temp0';
  }

  @override
  String get itemsCategoryTitle => 'कैटेगरी';

  @override
  String get itemsSearchCategories => 'कैटेगरी खोजें';

  @override
  String get itemsNoCategories =>
      'अभी कोई कैटेगरी नहीं। किसी आइटम के Other टैब से जोड़ें।';

  @override
  String get itemsClearCategory => 'कैटेगरी हटाएं';

  @override
  String get itemsFilterTitle => 'फ़िल्टर और क्रम';

  @override
  String get itemsSectionType => 'प्रकार';

  @override
  String get itemsSectionSupplier => 'सप्लायर';

  @override
  String get itemsSectionPurchaseDate => 'खरीद की तारीख';

  @override
  String get itemsSectionSort => 'क्रम';

  @override
  String get itemsTypeAll => 'सभी';

  @override
  String get itemsTypeProducts => 'सामान';

  @override
  String get itemsTypeServices => 'सेवाएं';

  @override
  String get itemsSupplierAny => 'कोई भी सप्लायर';

  @override
  String itemsSupplierCount(int count) {
    return '$count सप्लायर';
  }

  @override
  String get itemsNoSuppliers => 'अभी कोई सप्लायर नहीं';

  @override
  String get itemsDateAny => 'कोई भी तारीख';

  @override
  String get itemsSortLastAdded => 'नए पहले';

  @override
  String get itemsSortFirstAdded => 'पुराने पहले';

  @override
  String get itemsSortAZ => 'A से Z';

  @override
  String get itemsSortZA => 'Z से A';

  @override
  String get partiesTitle => 'पार्टियां';

  @override
  String get partiesCustomers => 'ग्राहक';

  @override
  String get partiesSuppliers => 'सप्लायर';

  @override
  String get partiesSearchHint => 'नाम या फ़ोन खोजें';

  @override
  String get partiesYouWillCollect => 'आपको मिलेंगे';

  @override
  String get partiesYouWillPay => 'आपको देने हैं';

  @override
  String partiesFromCustomers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ग्राहकों से',
      one: '1 ग्राहक से',
      zero: 'किसी पर बकाया नहीं',
    );
    return '$_temp0';
  }

  @override
  String partiesToSuppliers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सप्लायरों को',
      one: '1 सप्लायर को',
      zero: 'किसी को देना नहीं',
    );
    return '$_temp0';
  }

  @override
  String get partiesChipAll => 'सभी';

  @override
  String get partiesToCollect => 'लेने हैं';

  @override
  String get partiesToPay => 'देने हैं';

  @override
  String get partiesSettled => 'हिसाब बराबर';

  @override
  String get partiesCategory => 'कैटेगरी';

  @override
  String get partiesAllCategories => 'सभी कैटेगरी';

  @override
  String get partiesAddCustomer => 'ग्राहक जोड़ें';

  @override
  String get partiesAddSupplier => 'सप्लायर जोड़ें';

  @override
  String get partiesSettings => 'पार्टी सेटिंग्स';

  @override
  String get partiesEmptyTitle => 'अभी कोई पार्टी नहीं';

  @override
  String get partiesEmptyMessage =>
      'जिन ग्राहकों को आप बेचते हैं और जिन सप्लायरों से खरीदते हैं, उन्हें जोड़ें।';

  @override
  String get partiesNoneHere => 'यहां कोई नहीं';

  @override
  String partiesNoMatch(String query) {
    return '“$query” से कोई पार्टी नहीं मिली।';
  }

  @override
  String get partiesNoneInFilter => 'इस फ़िल्टर में अभी कोई नहीं है।';

  @override
  String get moreMyBusiness => 'मेरा व्यवसाय';

  @override
  String get moreDayBook => 'डे बुक';

  @override
  String get moreSeePremium => 'प्रीमियम देखें';

  @override
  String get moreItemsBackedUp => 'बैकअप हुए आइटम';

  @override
  String get moreBillsBackedUp => 'बैकअप हुए बिल';

  @override
  String get moreOfflineNote =>
      'मालिक ऑफ़लाइन बिल बना सकते हैं। क्लाउड सीमा से ज़्यादा रिकॉर्ड इसी फ़ोन पर रहते हैं।';

  @override
  String get moreFooter => 'भारतीय दुकानों के लिए बना';

  @override
  String get moreEditShop => 'दुकान बदलें';

  @override
  String get morePremiumActive => 'चालू';

  @override
  String get isgLists => 'सूचियाँ';

  @override
  String get isgStock => 'स्टॉक';

  @override
  String get isgPrices => 'कीमतें';

  @override
  String get isgGst => 'GST';

  @override
  String get isgSerials => 'सीरियल नंबर';

  @override
  String get isgCategories => 'कैटेगरी';

  @override
  String get isgUnits => 'यूनिट';

  @override
  String get isgUnitsSub => 'पीस, किलो, बॉक्स और अन्य';

  @override
  String get isgLabels => 'आइटम लेबल';

  @override
  String get isgLabelsSub => 'बारकोड लेबल छापें';

  @override
  String get isgGodowns => 'गोदाम';

  @override
  String get isgGodownsSub => 'एक से ज़्यादा जगह पर स्टॉक';

  @override
  String get isgWholesale => 'होलसेल कीमत';

  @override
  String get isgWholesaleSub => 'थोक ग्राहकों के लिए अलग कीमत';

  @override
  String get isgPartyPrice => 'पार्टी के हिसाब से कीमत';

  @override
  String get isgPartyPriceSub => 'हर ग्राहक की कीमत याद रखें';

  @override
  String get isgPricesAre => 'आइटम की कीमतें';

  @override
  String get isgIncluding => 'GST सहित';

  @override
  String get isgPlus => 'GST अलग';

  @override
  String get isgDefaultRate => 'डिफ़ॉल्ट GST दर';

  @override
  String get isgDefaultRateSub => 'नए आइटम के लिए';

  @override
  String get isgNotRegistered => 'आपकी दुकान GST में रजिस्टर्ड नहीं है';

  @override
  String get isgByCategory => 'कैटेगरी के हिसाब से GST';

  @override
  String get isgByCategorySub =>
      'नए आइटम अपनी कैटेगरी की दर लेते हैं। दरें कैटेगरी में सेट करें।';

  @override
  String get isgTrackSerial => 'सीरियल नंबर ट्रैक करें';

  @override
  String get isgTrackSerialSub => 'हर यूनिट को उसके नंबर से ट्रैक करें';

  @override
  String get isgSerialName => 'नाम';

  @override
  String get isgSerialNameSub => 'जैसे: IMEI, सीरियल नंबर, चेसिस नंबर';

  @override
  String get isgShowOnBill => 'बिल पर दिखाएँ';

  @override
  String isgShowOnBillSub(String label) {
    return 'बिल पर $label छापें';
  }

  @override
  String isgCouldNotLoad(String error) {
    return 'आइटम सेटिंग्स लोड नहीं हुईं: $error';
  }

  @override
  String isgCouldNotSave(String error) {
    return 'सेव नहीं हुआ: $error';
  }

  @override
  String catCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कैटेगरी',
      one: '1 कैटेगरी',
    );
    return '$_temp0';
  }

  @override
  String catItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String get catNoCategory => 'कोई कैटेगरी नहीं';

  @override
  String get catAdd => 'कैटेगरी जोड़ें';

  @override
  String get catEdit => 'कैटेगरी बदलें';

  @override
  String get catName => 'नाम';

  @override
  String get catNameRequired => 'नाम लिखें';

  @override
  String catDuplicate(String name) {
    return '\"$name\" पहले से है';
  }

  @override
  String get catGstNew => 'नए आइटम का GST';

  @override
  String get catGstNone => 'कोई नहीं';

  @override
  String catGstPill(String rate) {
    return 'GST $rate';
  }

  @override
  String catInThis(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस कैटेगरी में $count आइटम',
      one: 'इस कैटेगरी में 1 आइटम',
      zero: 'इस कैटेगरी में कोई आइटम नहीं',
    );
    return '$_temp0';
  }

  @override
  String get catDelete => 'कैटेगरी हटाएँ';

  @override
  String catDeleteTitle(String name) {
    return '$name हटाएँ?';
  }

  @override
  String catDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इसके $count आइटम रहेंगे। वे \'कोई कैटेगरी नहीं\' में चले जाएँगे।',
      one: 'इसका 1 आइटम रहेगा। वह \'कोई कैटेगरी नहीं\' में चला जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String catDeleted(String name) {
    return '$name हटाई गई';
  }

  @override
  String get catEmptyTitle => 'अभी कोई कैटेगरी नहीं';

  @override
  String get catEmptyBody =>
      'आइटम को किराना या डेयरी जैसे ग्रुप में रखें, ताकि जल्दी मिलें।';

  @override
  String get catUpdateTitle => 'मौजूदा आइटम भी बदलें?';

  @override
  String catUpdateBody(int count, String tax, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name के $count आइटम पर $tax लगाएँ। पहले के बिलों का GST नहीं बदलेगा।',
      one: '$name के 1 आइटम पर $tax लगाएँ। पहले के बिलों का GST नहीं बदलेगा।',
    );
    return '$_temp0';
  }

  @override
  String get catNewOnly => 'सिर्फ़ नए आइटम';

  @override
  String catUpdateN(int count) {
    return '$count बदलें';
  }

  @override
  String catUpdated(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name के $count आइटम का टैक्स बदला',
      one: '$name के 1 आइटम का टैक्स बदला',
    );
    return '$_temp0';
  }

  @override
  String get accountCheckTitle => 'इस फ़ोन का डेटा जाँचा जा रहा है';

  @override
  String get accountCheckBody =>
      'एक बार इंटरनेट से जुड़ें ताकि Storely जाँच सके कि इस फ़ोन की दुकान किस अकाउंट की है।';

  @override
  String get shopOwnedElsewhereTitle => 'यह दुकान किसी दूसरे अकाउंट की है';

  @override
  String get shopOwnedElsewhereRow => 'दुकान किसी दूसरे अकाउंट की है';

  @override
  String get legacyShopTitle => 'इस फ़ोन की दुकान इस्तेमाल करें?';

  @override
  String legacyShopBody(String shop) {
    return 'इस फ़ोन पर एक दुकान \"$shop\" है जो अभी किसी अकाउंट में नहीं है। क्या इसे इस अकाउंट के लिए इस्तेमाल करें?';
  }

  @override
  String legacyShopCounts(int items, int bills) {
    return '$items आइटम · $bills बिल';
  }

  @override
  String get legacyUseForMe => 'मेरे अकाउंट के लिए इस्तेमाल करें';

  @override
  String get legacyStartFresh => 'नए सिरे से शुरू करें';

  @override
  String get accSection => 'खाता';

  @override
  String accSynced(String time) {
    return 'सिंक हुआ $time';
  }

  @override
  String get accOffline => 'ऑफ़लाइन · बिलिंग चलती रहेगी';

  @override
  String get accSignOut => 'लॉग आउट';

  @override
  String get accSignOutSub => 'आपका डेटा इसी फ़ोन पर रहेगा';

  @override
  String get accRemove => 'इस फ़ोन से इस खाते का डेटा हटाएँ';

  @override
  String get accRemoveSub =>
      'फ़ोन किसी और को देने से पहले इसका इस्तेमाल करें। आपकी क्लाउड कॉपी रहेगी।';

  @override
  String accPendingLine(int count, String shop) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$shop के $count बदलाव अभी क्लाउड तक नहीं पहुँचे।',
      one: '$shop का 1 बदलाव अभी क्लाउड तक नहीं पहुँचा।',
    );
    return '$_temp0';
  }

  @override
  String accHeldLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count आइटम और बिल फ़्री प्लान की सीमा से ऊपर हैं, इसलिए सिर्फ़ इसी फ़ोन पर हैं।',
      one:
          '1 आइटम या बिल फ़्री प्लान की सीमा से ऊपर है, इसलिए सिर्फ़ इसी फ़ोन पर है।',
    );
    return '$_temp0';
  }

  @override
  String get accOfflineLine => 'आप ऑफ़लाइन हैं, इसलिए अभी कुछ सिंक नहीं हुआ।';

  @override
  String get accS2Title => 'लॉग आउट करें?';

  @override
  String get accS2Safe =>
      'ये इसी फ़ोन पर रहेंगे और अगली बार इस खाते से लॉग इन करने पर सिंक होंगे।';

  @override
  String get accS3Title => 'पहले सिंक करें';

  @override
  String accS3Pending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव क्लाउड तक नहीं पहुँचे।',
      one: '1 बदलाव क्लाउड तक नहीं पहुँचा।',
    );
    return '$_temp0';
  }

  @override
  String get accS3Offline => 'आप ऑफ़लाइन हैं।';

  @override
  String get accS3Failed => 'पिछला सिंक पूरा नहीं हुआ।';

  @override
  String get accS3Tail =>
      'इस खाते का डेटा हटाने से पहले इंटरनेट से जुड़ें और सिंक करें।';

  @override
  String get accSyncNow => 'अभी सिंक करें';

  @override
  String get accAllSynced => 'सभी बदलाव सिंक हो गए';

  @override
  String get accS4Title => 'कुछ रिकॉर्ड सिर्फ़ इसी फ़ोन पर हैं';

  @override
  String accS4Body(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count आइटम और बिल फ़्री प्लान की सीमा से ऊपर हैं और क्लाउड में नहीं हैं। इस खाते का डेटा हटाने पर ये हमेशा के लिए मिट जाएँगे।',
      one:
          '1 आइटम या बिल फ़्री प्लान की सीमा से ऊपर है और क्लाउड में नहीं है। इस खाते का डेटा हटाने पर यह हमेशा के लिए मिट जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String get accBackupFile => 'फ़ाइल में बैकअप लें';

  @override
  String get accGetPremium => 'प्रीमियम लें';

  @override
  String get accBackupSavedTitle => 'बैकअप जाँचें';

  @override
  String get accBackupSavedBody =>
      'डेटा हटाने से पहले जाँचें कि फ़ाइल सेव हो गई है। इसे वापस लाने के लिए इसी खाते से लॉग इन करें।';

  @override
  String get accRemoveAnyway => 'फिर भी हटाएँ';

  @override
  String get accS5Title => 'इस खाते का डेटा हटाएँ?';

  @override
  String accS5Body(String email) {
    return '$email की सभी दुकानें इस फ़ोन से हट जाएँगी। आपकी क्लाउड कॉपी रहेगी, और फिर से लॉग इन करने पर डाउनलोड हो जाएगी।';
  }

  @override
  String get accRemoveBtn => 'हटाएँ';

  @override
  String get accRemovedToast => 'इस फ़ोन से हटा दिया। क्लाउड कॉपी रखी गई।';

  @override
  String get accSigningOut => 'लॉग आउट हो रहा है';

  @override
  String accSignedInAs(String email) {
    return '$email से लॉग इन किया';
  }

  @override
  String accR1Body(String shop, String email) {
    return 'इस फ़ोन की \"$shop\" किसी दूसरे Storely खाते से जुड़ी है, इसलिए $email से सिंक नहीं हो सकती।';
  }

  @override
  String get accR1Safe =>
      'इसका डेटा इसी फ़ोन पर सुरक्षित है। कुछ भी नहीं मिटा।';

  @override
  String get accR1Paused => 'नीचे चुनने तक इस दुकान का सिंक रुका रहेगा।';

  @override
  String get accR1New => 'नई दुकान शुरू करें';

  @override
  String get accR1Owner => 'लॉग आउट करें ताकि मालिक लॉग इन कर सके';

  @override
  String accR1Foot(String email, String shop) {
    return 'नई दुकान शुरू करने से $email को अपनी खाली दुकान मिलेगी। \"$shop\" इसी फ़ोन पर छिपी रहेगी और मालिक के लॉग इन करने पर फिर खुलेगी।';
  }

  @override
  String accR1NewDone(String email) {
    return '$email के लिए नई दुकान तैयार है';
  }

  @override
  String get accLoginTagline => 'आपकी दुकान के बिल, स्टॉक और बकाया';

  @override
  String accL1(String email) {
    return '$email का डेटा इस फ़ोन पर सेव है। उसे खोलने के लिए उसी खाते से लॉग इन करें।';
  }

  @override
  String get sessionReplaceTitle => 'इस फ़ोन पर जारी रखें?';

  @override
  String get sessionReplaceAction => 'यहाँ जारी रखें';

  @override
  String get sessionReplaceBody =>
      'फ़्री खाते से एक बार में एक ही फ़ोन पर लॉग इन कर सकते हैं। जारी रखने पर पिछला सेशन बंद हो जाएगा। सिर्फ़ उस फ़ोन पर सेव किए गए रिकॉर्ड वहीं रहेंगे।';

  @override
  String get sessionEnded =>
      'आपका सेशन बंद हो गया है। अपने स्थानीय रिकॉर्ड खोलने के लिए फिर से लॉग इन करें।';

  @override
  String get shopAccessDenied =>
      'आपके पास अब इस कारोबार की अनुमति नहीं है या इसका प्रीमियम प्लान खत्म हो गया है।';

  @override
  String get returnToOwnedShop => 'अपना कारोबार खोलें';

  @override
  String get sessionVerifyTitle => 'कारोबार की अनुमति';

  @override
  String get sessionVerifyBody =>
      'अनुमति जाँचने के लिए इंटरनेट से जुड़ें। स्टाफ़ और एडमिन के लिए इंटरनेट ज़रूरी है।';

  @override
  String get loginLegalStart => 'आगे बढ़ने पर आप हमारी ';

  @override
  String get loginLegalMiddle => ' से सहमत होते हैं और हमारी ';

  @override
  String get loginLegalEnd => ' पढ़ने की पुष्टि करते हैं।';

  @override
  String get termsTitle => 'सेवा की शर्तें';

  @override
  String get privacyTitle => 'गोपनीयता नीति';

  @override
  String get termsIntro =>
      'Google से आगे बढ़कर आप अपना कारोबार संभालने के लिए Storely के इस्तेमाल की इन शर्तों से सहमत होते हैं।';

  @override
  String get termsAccessTitle => 'आपका खाता';

  @override
  String get termsAccess =>
      'अपने Google खाते का इस्तेमाल करें। केवल उन्हीं दुकानों का डेटा खोलें जिनके लिए आपको अनुमति है। फ़ोन सुरक्षित रखें और किसी और को देने से पहले लॉग आउट करें।';

  @override
  String get termsPlanTitle => 'फ़्री और प्रीमियम';

  @override
  String get termsPlan =>
      'फ़्री खाते से एक समय में एक फ़ोन पर लॉग इन कर सकते हैं। हर फ़्री दुकान के 100 आइटम और 500 बिल तक सिंक होते हैं। हटाए गए रिकॉर्ड भी गिने जाते हैं। वेब पर डेटा सिर्फ़ देख सकते हैं। प्रीमियम में कई फ़ोन, स्टाफ़, वेब पर बदलाव और ज़्यादा क्लाउड स्टोरेज की सुविधा मिलती है। प्रीमियम खत्म होने पर फ़्री सीमाएँ दोबारा लागू होती हैं।';

  @override
  String get termsOfflineTitle => 'ऑफ़लाइन इस्तेमाल और बैकअप';

  @override
  String get termsOffline =>
      'सेटअप के बाद मालिक ऑफ़लाइन बिल बना सकते हैं। स्टाफ़ और एडमिन के लिए इंटरनेट ज़रूरी है। फ़ोन बदलने पर बिना सिंक किए रिकॉर्ड अपने आप दूसरे फ़ोन पर नहीं जाते। डेटा मिटाने, ऐप हटाने या फ़ोन बदलने से पहले बैकअप लें। बैकअप फ़ाइलें सुरक्षित रखें।';

  @override
  String get termsRecordsTitle => 'कारोबार के रिकॉर्ड';

  @override
  String get termsRecords =>
      'वही जानकारी दर्ज करें जिसका इस्तेमाल करने और जिसे साझा करने की आपको अनुमति है। बिल, स्टॉक, टैक्स सेटिंग और रिपोर्ट का इस्तेमाल करने या ग्राहकों को भेजने से पहले उनकी जाँच करें।';

  @override
  String get termsAiTitle => 'Storely AI';

  @override
  String get termsAi =>
      'Storely AI वैकल्पिक है और इसकी रोज़ की सीमा है। इससे गलती हो सकती है, और यह टैक्स, कानूनी या वित्तीय सलाह नहीं है। सेव करने, बिल बनाने या उस पर अमल करने से पहले हर आइटम, मात्रा, कीमत, कुल रकम और जवाब जाँच लें। सिर्फ़ वही आवाज़, फ़ोटो और फ़ाइलें भेजें जिन्हें साझा करने की आपको अनुमति है।';

  @override
  String get termsPrivacyTitle => 'आपकी गोपनीयता';

  @override
  String get termsPrivacy =>
      'गोपनीयता नीति में बताया गया है कि Storely आपके डेटा का इस्तेमाल कैसे करता है। खाते बदलने की जानकारी साझा करना वैकल्पिक है। इसके बिना भी आप Storely इस्तेमाल कर सकते हैं।';

  @override
  String get termsHelpTitle => 'Storely से संपर्क करें';

  @override
  String get termsHelp =>
      'इन शर्तों या अपने खाते के बारे में सवालों के लिए business@rosmox.com पर ईमेल करें।';

  @override
  String get analyticsTitle => 'खाते बदलने की जानकारी साझा करें?';

  @override
  String get analyticsBody =>
      'आपकी सहमति मिलने पर ही Storely लॉग इन के समय एक रैंडम इंस्टॉलेशन आईडी और ऐप का वर्ज़न अपने सर्वर पर भेजता है। इससे Storely लॉग इन की गिनती कर सकता है और इस खाते को इसी इंस्टॉलेशन पर सहमति देने वाले दूसरे खातों से जोड़ सकता है।\n\n180 दिनों तक रिपोर्ट न मिलने पर यह संबंध मिट जाता है। मना करने पर भी आप Storely इस्तेमाल कर सकते हैं। अपना फ़ैसला बदलने के लिए ‘और’ में ‘गोपनीयता नीति’ खोलें।';

  @override
  String get analyticsAllow => 'मैं सहमत हूँ';

  @override
  String get analyticsDecline => 'नहीं, धन्यवाद';

  @override
  String get analyticsSetting => 'खाते बदलने की जानकारी';

  @override
  String get analyticsSettingHint =>
      'इस इंस्टॉलेशन पर इस खाते से अगली बार लॉग इन करने पर जानकारी साझा करें।';

  @override
  String get analyticsError =>
      'जानकारी साझा करने का विकल्प अपडेट नहीं हो सका। फिर कोशिश करें।';

  @override
  String get privacyCopy => 'गोपनीयता नीति कॉपी करें';

  @override
  String get privacyCopied => 'गोपनीयता नीति कॉपी हो गई';

  @override
  String get accS6Made => 'इसी फ़ोन पर बनी';

  @override
  String accS6Foot(String shop) {
    return 'नई शुरुआत करने पर \"$shop\" इसी फ़ोन पर छिपी रहेगी, कुछ भी नहीं मिटेगा।';
  }

  @override
  String get accS7Title => 'एक बार इंटरनेट से जुड़ें';

  @override
  String get accS7Body =>
      'Storely को देखना है कि इस फ़ोन की दुकान किस खाते की है। उसके बाद बिलिंग फिर बिना इंटरनेट चलेगी।';

  @override
  String get cloudTitle => 'क्लाउड सिंक';

  @override
  String get cloudUploading => 'आपका मौजूदा डेटा अपलोड हो रहा है…';

  @override
  String get cloudStartingFresh => 'नई शुरुआत — सिर्फ़ नया डेटा सिंक होगा।';

  @override
  String get cloudChecking => 'आपका मौजूदा डेटा जाँचा जा रहा है…';

  @override
  String get cloudSignedOutStage =>
      'आप लॉग आउट हैं। इस दुकान को सिंक करने के लिए Google से लॉग इन करें।';

  @override
  String get cloudSettingUp =>
      'इस दुकान के लिए फ़्री क्लाउड सिंक सेट हो रहा है। इंटरनेट मिलने पर अगले सिंक में पूरा होगा।';

  @override
  String get cloudUploadExisting => 'मेरा मौजूदा डेटा अपलोड करें';

  @override
  String get cloudStartFreshNew => 'नई शुरुआत (सिर्फ़ नया डेटा)';

  @override
  String get cloudUploadLocal => 'फ़ोन का डेटा क्लाउड पर अपलोड करें';

  @override
  String get cloudFull => 'भरा';

  @override
  String get cloudItemsInCloud => 'क्लाउड में आइटम';

  @override
  String get cloudBillsInCloud => 'क्लाउड में बिल';

  @override
  String get cloudOnePhone =>
      'एक समय में एक फ़ोन पर लॉग इन। हटाए गए आइटम और बिल भी गिने जाते हैं।';

  @override
  String cloudNotBackedUp(String what) {
    return 'बैकअप नहीं हुआ: $what, सिर्फ़ इसी फ़ोन पर। बिलिंग चलती रहेगी; बैकअप के लिए अपग्रेड करें।';
  }

  @override
  String cloudItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String cloudBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
      one: '1 बिल',
    );
    return '$_temp0';
  }

  @override
  String cloudAnd(String first, String second) {
    return '$first और $second';
  }

  @override
  String get cloudUpgrade => 'प्रीमियम में अपग्रेड करें';

  @override
  String get cloudFirstSyncPrompt =>
      'इस फ़ोन में पहले से डेटा है। अभी क्लाउड पर अपलोड करें, या नई शुरुआत करें और अब से जोड़ा डेटा ही सिंक करें।';

  @override
  String get cloudSignedIn => 'लॉग इन किया';

  @override
  String promoChipItems(int used, int limit) {
    return 'क्लाउड में $limit में से $used आइटम';
  }

  @override
  String promoChipBills(int used, int limit) {
    return 'क्लाउड में $limit में से $used बिल';
  }

  @override
  String get promoChipStaff => 'स्टाफ़ और भूमिकाएँ';

  @override
  String get promoChipPhone => 'फ़्री प्लान एक फ़ोन पर चलता है';

  @override
  String get promoChipHeld => 'कुछ रिकॉर्ड सिर्फ़ इस फ़ोन पर हैं';

  @override
  String get promoGeneral1 => 'अपनी दुकान बढ़ाएँ';

  @override
  String get promoGeneral2 => 'Storely AI + Premium के साथ';

  @override
  String get promoAi1 => 'बोलकर बिल, फ़ोटो से आइटम';

  @override
  String get promoAi2 => 'और ज़्यादा Storely AI के साथ';

  @override
  String get promoItems1 => 'आपकी दुकान बढ़ रही है!';

  @override
  String get promoItems2 => 'हर आइटम का बैकअप लें';

  @override
  String promoBills1(int count) {
    return '$count बिल पूरे!';
  }

  @override
  String get promoBills2 => 'हर बिल सुरक्षित रखें';

  @override
  String get promoStaff1 => 'अपने स्टाफ़ को भी';

  @override
  String get promoStaff2 => 'बिल बनाने दें';

  @override
  String get promoPhone1 => 'एक दुकान,';

  @override
  String get promoPhone2 => 'कई फ़ोन';

  @override
  String get promoHeld1 => 'कोई बिल न खोएँ';

  @override
  String get promoHeld2 => 'सब कुछ बैकअप करें';

  @override
  String get promoBenCloud => 'असीमित क्लाउड';

  @override
  String get promoBenStaff => 'स्टाफ़ लॉग इन';

  @override
  String get promoBenPhones => 'ज़्यादा फ़ोन पर चलाएँ';

  @override
  String get promoAiVoice => 'बोलकर बिल';

  @override
  String get promoAiPhoto => 'फ़ोटो से आइटम';

  @override
  String get promoAiAsk => 'अपनी दुकान से पूछें';

  @override
  String get promoWeb => 'वेब पर इस्तेमाल';

  @override
  String get promoBusinesses => 'ज़्यादा बिज़नेस';

  @override
  String get promoPerMonth => 'हर महीने';

  @override
  String get promoPerYear => 'हर साल';

  @override
  String get promoMonthly => 'मासिक';

  @override
  String get promoYearly => 'सालाना';

  @override
  String promoSave(int percent) {
    return '$percent% बचाएँ';
  }

  @override
  String get promoPeriod => 'भुगतान अवधि';

  @override
  String get promoGet => 'Premium लें';

  @override
  String get bsShowStorelyMark => '“by Storely” दिखाएं';

  @override
  String get bsShowStorelyMarkHint =>
      'बिल के नीचे छोटा Storely लोगो। Premium दुकानें इसे बंद कर सकती हैं।';

  @override
  String get billBalanceDue => 'बाकी रकम';

  @override
  String get billYourDefault => 'आपका डिफ़ॉल्ट';

  @override
  String get billPreviousDesign => 'पिछला डिज़ाइन';

  @override
  String get billNextDesign => 'अगला डिज़ाइन';

  @override
  String get billIsCancelled => 'बिल रद्द हुआ';

  @override
  String get billEditChoose => 'क्या बदलना है?';

  @override
  String get billEditCustomer => 'ग्राहक की जानकारी और नोट्स';

  @override
  String get billEditCustomerHint => 'बिल नंबर वही रहेगा।';

  @override
  String get billEditItems => 'आइटम और दाम';

  @override
  String get billEditItemsHint =>
      'यह बिल रद्द होगा और इसके आइटम नए नंबर वाले नए बिल में खुलेंगे।';

  @override
  String get billEditItemsConfirm => 'रद्द करके बदलें';

  @override
  String get billPrintReceipt => 'रसीद प्रिंटर';

  @override
  String get billPreviewFailed =>
      'प्रीव्यू नहीं दिख सका। बिल सेव है, आप उसे प्रिंट या शेयर कर सकते हैं।';

  @override
  String get assistManual =>
      'Storely AI उपलब्ध नहीं है। मैन्युअल रूप से जारी रखें।';

  @override
  String get assistSkip => 'छोड़ें';

  @override
  String get assistSignIn => 'Storely AI के लिए साइन इन करें।';

  @override
  String get assistVoiceDenied =>
      'बोलकर बिल बनाने के लिए माइक्रोफ़ोन की अनुमति दें।';

  @override
  String get assistWhich => 'कौन सा?';

  @override
  String get assistNoMatch => 'इस नाम का आइटम नहीं मिला';

  @override
  String get assistPickSearch => 'अपने आइटम खोजें';

  @override
  String get assistPickEmpty =>
      'मिलता-जुलता आइटम नहीं है। दूसरा नाम लिखें या छोड़ दें।';

  @override
  String assistPickStep(int n, int total) {
    return '$total में से $n';
  }

  @override
  String assistPickStock(String quantity) {
    return '$quantity स्टॉक में';
  }

  @override
  String assistPickUnit(String unit, String said) {
    return '$unit में बिकता है, $said में नहीं';
  }

  @override
  String get assistListen => 'सुनें';

  @override
  String get assistListenStop => 'पढ़ना बंद करें';

  @override
  String get assistSpeakerMissing =>
      'इस फ़ोन में इस भाषा की आवाज़ नहीं है। फ़ोन की टेक्स्ट-टू-स्पीच सेटिंग में जोड़ें।';

  @override
  String get aiNoticeTitle => 'Storely AI इस्तेमाल करने से पहले';

  @override
  String get aiNoticeProviders =>
      'Storely AI, Google और OpenAI के मॉडल इस्तेमाल करता है। आपका प्लान कोई भी हो, आपकी भेजी जानकारी इनमें से कोई भी कंपनी प्रोसेस कर सकती है।';

  @override
  String get aiNoticeAnalyst =>
      'Storely Analyst आपका सवाल, उसी चैट के हाल के संदेश और जवाब के लिए ज़रूरी दुकान की जानकारी ही भेजता है। इसमें ग्राहकों और सप्लायर के नाम, फ़ोन नंबर, बिक्री और बाकी रकम हो सकती है।';

  @override
  String get aiNoticeBiller =>
      'Storely Biller माइक चालू रहने तक आवाज़ भेजता है, और आवाज़ से जोड़े गए आइटम के नाम और मात्रा। यह आपके बिल की कीमतें या कुल रकम कभी नहीं भेजता।';

  @override
  String get aiNoticeSpeech =>
      'चैट का माइक आपके फ़ोन की Android स्पीच सेवा इस्तेमाल करता है, जो आवाज़ को ऑनलाइन प्रोसेस कर सकती है। भेजने से पहले टेक्स्ट आपको दिखता है।';

  @override
  String get aiNoticeControl =>
      'Storely AI कभी बिल सेव नहीं करता। पासवर्ड और भुगतान की जानकारी न दें।';

  @override
  String get aiNoticeStocker =>
      'फ़ोटो या फ़ाइल पढ़ने के लिए Storely Stocker आपकी चुनी हुई फ़ोटो या फ़ाइल की पहली 15 पंक्तियाँ भेजता है। इनमें सप्लायर का नाम, GSTIN, आइटम, रेट और रकम दिख सकती है।';

  @override
  String get aiNoticeStockerKept =>
      'Storely अपने सर्वर पर फ़ोटो या पंक्तियों की कॉपी नहीं रखता। आपकी दुकान में सेव आइटम, ग्राहक और कीमतें नहीं भेजी जातीं।';

  @override
  String get aiNoticeStockerControl =>
      'Storely Stocker गलत पढ़ सकता है। हर आइटम, मात्रा और कीमत जाँच लें। जब तक आप सेव नहीं करते, कुछ नहीं बदलता।';

  @override
  String get aiNoticeAgree => 'सहमत हूँ, आगे बढ़ें';

  @override
  String get aiNoticeLater => 'अभी नहीं';

  @override
  String get aiMicSpeak => 'अपना सवाल बोलें';

  @override
  String get aiMicFinish => 'बोलना पूरा करें';

  @override
  String get aiMicListening => 'सुन रहा है…';

  @override
  String get aiMicDenied => 'सवाल बोलने के लिए माइक की अनुमति दें।';

  @override
  String get aiMicNoSpeech =>
      'आवाज़ सुनाई नहीं दी। माइक दबाएँ और फ़ोन के पास बोलें।';

  @override
  String get aiMicOffline =>
      'इस फ़ोन पर बोलकर लिखने के लिए इंटरनेट चाहिए। आप टाइप कर सकते हैं।';

  @override
  String get aiMicLanguage =>
      'यह फ़ोन इस भाषा को नहीं पहचानता। फ़ोन की स्पीच सेटिंग में इसे जोड़ें, या टाइप करें।';

  @override
  String get aiMicUnavailable =>
      'आवाज़ पहचानना रुक गया। फिर कोशिश करें, या सवाल टाइप करें।';

  @override
  String get aiReportTitle => 'इस जवाब की रिपोर्ट करें';

  @override
  String get aiReportWrong => 'गलत जानकारी';

  @override
  String get aiReportOffensive => 'आपत्तिजनक या नुकसानदेह';

  @override
  String get aiReportOther => 'कुछ और';

  @override
  String get aiReportNote => 'और बताएँ (वैकल्पिक)';

  @override
  String get aiReportSent => 'यह सवाल और जवाब Storely टीम को भेजा जाएगा।';

  @override
  String get aiReportSend => 'रिपोर्ट भेजें';

  @override
  String get aiReportThanks => 'धन्यवाद। आपकी रिपोर्ट भेज दी गई।';

  @override
  String get aiReported => 'रिपोर्ट की गई';

  @override
  String get aiReportFailed =>
      'भेजा नहीं जा सका। इंटरनेट जाँचें और फिर कोशिश करें।';

  @override
  String get aiReportLimit =>
      'आपने आज कई रिपोर्ट भेजी हैं। कृपया कल फिर कोशिश करें।';

  @override
  String get billingSettings => 'बिलिंग सेटिंग्स';

  @override
  String get billingSettingsVoice => 'वॉइस';

  @override
  String get billingSettingsPrinting => 'प्रिंटिंग';

  @override
  String get billingLanguages => 'वॉइस बिलिंग की भाषाएँ';

  @override
  String get billingLanguagesTitle => 'आप किन भाषाओं में बिल बनाते हैं?';

  @override
  String get billingLanguagesHint =>
      'English हमेशा चालू रहती है। 2 और भाषाएँ चुन सकते हैं। इसे ऐप सेटिंग्स में बदल सकते हैं।';

  @override
  String get billerStart => 'बोलकर बिल शुरू करें';

  @override
  String get billerStop => 'माइक बंद करें';

  @override
  String get billerOffline =>
      'आवाज़ का कनेक्शन टूट गया। आपके आइटम सुरक्षित हैं। जारी रखने के लिए माइक दबाएँ।';

  @override
  String get billerEndedSilence =>
      'कोई नहीं बोल रहा था, इसलिए माइक बंद हो गया।';

  @override
  String get billerEndedLimit =>
      'आज का वॉइस समय पूरा हो गया। यह रात 12 बजे IST पर फिर मिलेगा। आपके आइटम बिल में हैं।';

  @override
  String get billerEndedAccess =>
      'आपके खाते के लिए वॉइस बिलिंग अब उपलब्ध नहीं है।';

  @override
  String get billerEndedReplaced =>
      'वॉइस बिलिंग किसी दूसरे डिवाइस पर शुरू हुई, इसलिए यहाँ माइक बंद हो गया।';

  @override
  String get billerCapacity =>
      'सभी दुकानों के लिए आज की वॉइस सीमा पूरी हो गई है। आइटम हाथ से जोड़ें।';

  @override
  String get billerBusy => 'वॉइस बिलिंग अभी व्यस्त है। एक मिनट बाद कोशिश करें।';

  @override
  String get billerFailed =>
      'वॉइस बिलिंग रुक गई। बिल देखें, फिर जारी रखने के लिए माइक दबाएँ।';

  @override
  String get billerUnavailable =>
      'वॉइस बिलिंग उपलब्ध नहीं है। आइटम हाथ से जोड़ें।';

  @override
  String get billerLocked => 'यह आइटम आपने हाथ से बदला है। इसे छूकर ठीक करें।';

  @override
  String get billerTooMuch =>
      'यह आवाज़ से जोड़ी गई मात्रा से ज़्यादा है। इसे छूकर ठीक करें।';

  @override
  String get billerUnknown => 'बदलने वाला आइटम नहीं मिला। इसे छूकर ठीक करें।';

  @override
  String get billerChoose => 'आइटम चुनें';

  @override
  String get billerNotFound => 'नहीं मिला। खोजने के लिए दबाएँ।';

  @override
  String get billerRemove => 'हटाएँ';

  @override
  String billerCheck(String name) {
    return 'जाँचें · सुना “$name”';
  }

  @override
  String get billerCheckIt => 'जाँच लें';

  @override
  String get billerChange => 'बदलें';

  @override
  String get billerRight => 'हाँ, सही आइटम';

  @override
  String get billerSearch => 'आइटम खोजें';

  @override
  String get billerNewItem => 'नया आइटम';

  @override
  String billerCheckReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम जाँचने बाकी हैं। क्या वे सही हैं?',
      one: '1 आइटम जाँचना बाकी है। क्या वह सही है?',
    );
    return '$_temp0';
  }

  @override
  String get billerContinue => 'हाँ, आगे बढ़ें';

  @override
  String get billerReview => 'आइटम देखें';

  @override
  String get billerCheckBill =>
      'वॉइस इस्तेमाल करने से पहले बिल में टाइप की गई रकम पूरी करें।';

  @override
  String billerWarning(int seconds) {
    return 'वॉइस समय $seconds सेकंड में पूरा होगा';
  }

  @override
  String billerRemoved(String name) {
    return '$name हटाया गया';
  }

  @override
  String get avatar => 'अवतार';

  @override
  String get avatarTitle => 'अवतार चुनें';

  @override
  String get avatarHint => 'यह सुनता है और आपका बिल भरता है';

  @override
  String get avatarDefault => 'डिफ़ॉल्ट';

  @override
  String get avatarBillBot => 'बिल बॉट';

  @override
  String get avatarFoldedBill => 'मुड़ा बिल';

  @override
  String get avatarDot => 'डॉट';

  @override
  String get avatarPaperBag => 'पेपर बैग';

  @override
  String get billerStateOff => 'बंद';

  @override
  String get billerStateListening => 'सुन रहा है';

  @override
  String get billerStateWorking => 'AI काम कर रहा है';

  @override
  String get billerStateOffline => 'नेटवर्क नहीं है';

  @override
  String get billerItemsSafe => 'आइटम सुरक्षित हैं';

  @override
  String billerAdded(String name) {
    return '$name जोड़ा गया';
  }

  @override
  String billerAddedCount(int count) {
    return '$count आइटम जोड़े गए';
  }

  @override
  String billerUpdated(String name) {
    return '$name बदला गया';
  }

  @override
  String get billerPartyAdded => 'पार्टी जोड़ी गई';

  @override
  String billerWhich(String item) {
    return 'कौन सा $item?';
  }

  @override
  String billerMatches(String count) {
    return '$count आइटम · दबाएँ';
  }

  @override
  String billerPerUnit(String unit) {
    return 'प्रति $unit';
  }

  @override
  String get billerNoStock => 'स्टॉक खत्म';

  @override
  String get manual => 'मैनुअल';

  @override
  String get manualVoice => 'वॉइस';

  @override
  String get manualVoiceIntro => 'आप बोलें, यह बिल भर देगा।';

  @override
  String get manualStart => 'शुरू करें';

  @override
  String get manualStart1 => 'माइक एक बार दबाएँ';

  @override
  String get manualStart2 => 'सामान बोलें';

  @override
  String get manualStart3 => 'रोकने के लिए फिर दबाएँ';

  @override
  String get manualSay => 'आप क्या बोल सकते हैं';

  @override
  String get manualSayAdd => 'सामान जोड़ता है';

  @override
  String get manualSayChange => 'मात्रा बदलता है';

  @override
  String get manualSayReduce => 'थोड़ा कम करता है';

  @override
  String get manualSayRemove => 'आइटम हटाता है';

  @override
  String get manualSayParty => 'पार्टी चुनता है';

  @override
  String get manualMic => 'माइक क्या दिखाता है';

  @override
  String get manualMicOff => 'शुरू करने के लिए दबाएँ';

  @override
  String get manualMicListening => 'आपकी आवाज़ के साथ हिलता है';

  @override
  String get manualMicWorking => 'आप बोलते रह सकते हैं';

  @override
  String get manualMicOffline => 'आपके आइटम सुरक्षित हैं';

  @override
  String get manualGood => 'काम की बातें';

  @override
  String get manualNoSave => 'यह बिल कभी सेव नहीं करता';

  @override
  String get manualNoSaveHint => 'बिल देखें, फिर बिल दबाएँ।';

  @override
  String get manualUnclear => 'आइटम साफ़ नहीं है?';

  @override
  String get manualUnclearHint => 'यह आपसे सूची में से चुनने को कहता है।';

  @override
  String get manualWrong => 'गलत बदलाव?';

  @override
  String get manualWrongHint =>
      'वापस करें दबाएँ। हाथ से बदला आइटम छूकर ठीक करें।';

  @override
  String get manualAvatar => 'अवतार बदलें';

  @override
  String get manualDaily => 'रोज़ का वॉइस समय';

  @override
  String get manualDailyHint => 'कोई न बोले तो भी माइक बंद हो जाता है।';

  @override
  String get manualPrivacy => 'आपकी प्राइवेसी';

  @override
  String get manualPrivacyHint =>
      'आवाज़ सिर्फ़ माइक चालू होने पर Google या OpenAI को जाती है। दाम और कुल रकम कभी नहीं भेजी जाती।';

  @override
  String get manualLanguage => 'भाषा';

  @override
  String get manualLanguageHint => 'अंग्रेज़ी और 2 तक दूसरी भाषाएँ';

  @override
  String get manualSpeak => 'बोलें';

  @override
  String get manualSpeakHint => 'माइक दबाएँ और सामान बोलें।';

  @override
  String get manualScan => 'स्कैन';

  @override
  String get manualScanHint => 'Storely लेबल और बारकोड पढ़ता है।';

  @override
  String get manualChange => 'सामान बदलें';

  @override
  String get manualQuantity => '− और + दबाएँ';

  @override
  String get manualQuantityHint => 'आइटम की मात्रा बदलें।';

  @override
  String get manualDeleteHint => 'आइटम को बिल से हटाता है।';

  @override
  String get manualStock => 'स्टॉक';

  @override
  String get manualOversell => 'स्टॉक से ज़्यादा बेच रहे हैं?';

  @override
  String get manualOversellHint =>
      'चेतावनी दिखती है। फिर स्टॉक शून्य से नीचे चला जाता है।';

  @override
  String get manualFinish => 'बिल पूरा करें';

  @override
  String get manualFinish1 => 'बिल दबाएँ';

  @override
  String get manualFinish2 => 'पार्टी, छूट और भुगतान जोड़ें';

  @override
  String get manualFinish3 => 'बिल सेव करें';

  @override
  String get manualBefore => 'सेव करने से पहले';

  @override
  String get manualDraft => 'आप अभी सब कुछ बदल सकते हैं';

  @override
  String get manualDraftHint => 'यह सिर्फ़ ड्राफ़्ट है।';

  @override
  String manualHoldHint(String path) {
    return '$path इसे बाद के लिए रखता है।';
  }

  @override
  String get manualAfter => 'सेव करने के बाद';

  @override
  String get manualFixed => 'दाम और GST वही रहते हैं';

  @override
  String get manualFixedHint => 'चाहे आप बाद में आइटम बदलें।';

  @override
  String get manualMistake => 'गलती हो गई?';

  @override
  String get manualMistakeHint => 'बिल रद्द करें, फिर उसकी नई कॉपी बनाएँ।';

  @override
  String billerUnclearCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम चुनने बाकी हैं',
      one: '1 आइटम चुनना बाकी है',
    );
    return '$_temp0';
  }

  @override
  String billerReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'बोले गए $count आइटम अभी बिल में नहीं हैं। पहले उन्हें चुनें या हटाएँ।',
      one: 'बोला गया 1 आइटम अभी बिल में नहीं है। पहले उसे चुनें या हटाएँ।',
    );
    return '$_temp0';
  }

  @override
  String partySaid(String name) {
    return 'आपने “$name” कहा। यह कौन है?';
  }

  @override
  String partyCreate(String name) {
    return 'नई पार्टी “$name” बनाएँ';
  }

  @override
  String partyUseName(String name) {
    return 'इस बिल में “$name” नाम रखें';
  }

  @override
  String partySeeAll(int count) {
    return 'सभी $count देखें';
  }

  @override
  String get partyCreateFailed =>
      'पार्टी नहीं बनी। जोड़ने के लिए पार्टी वाले खाने पर टैप करें।';

  @override
  String get partiesAllSettled => 'सब चुकता';

  @override
  String get dayBookCameIn => 'आया';

  @override
  String get dayBookWentOut => 'गया';

  @override
  String get dayBookCash => 'दिन का नकद';

  @override
  String get dayBookCashHint =>
      'मिला नकद, नकद वापसी, नकद खर्च और सप्लायर को दिया नकद घटाकर।';

  @override
  String get dayBookSales => 'बिक्री (बिल)';

  @override
  String get dayBookEmpty => 'इस दिन कुछ दर्ज नहीं है';

  @override
  String get dayBookPrevious => 'पिछला दिन';

  @override
  String get dayBookNext => 'अगला दिन';

  @override
  String dayBookBill(String number) {
    return 'बिल $number';
  }

  @override
  String dayBookCreditNote(String number) {
    return 'क्रेडिट नोट $number';
  }

  @override
  String dayBookPartPaid(String amount) {
    return '$amount बाकी';
  }

  @override
  String get dayBookExpense => 'खर्च';

  @override
  String get reportsSales => 'बिक्री';

  @override
  String get reportsReceived => 'मिला';

  @override
  String get reportsAll => 'सभी रिपोर्ट';

  @override
  String get reportsExplainWeek => 'मेरा हफ़्ता समझाएं';

  @override
  String get reportsProfitLoss => 'लाभ-हानि';

  @override
  String get reportsDues => 'पुराना बकाया';

  @override
  String get reportsStock => 'स्टॉक का मूल्य';

  @override
  String get reportsExpiring => 'एक्सपायरी';

  @override
  String get reportsTax => 'टैक्स सारांश';

  @override
  String get moreGetWebsite => 'वेबसाइट बनवाएं';

  @override
  String get moreStaff => 'स्टाफ़';

  @override
  String get moreWeb => 'वेब पर Storely';

  @override
  String get moreRefer => 'दोस्त को बताएं';

  @override
  String moreReferText(String link) {
    return 'मेरी दुकान के बिल और स्टॉक Storely पर चलते हैं। आप भी देखें: $link';
  }

  @override
  String get cardTitle => 'बिज़नेस कार्ड';

  @override
  String get cardBannerTitle => 'अपना बिज़नेस कार्ड बनाएं';

  @override
  String get cardBannerHint => 'डिज़ाइन चुनें और शेयर करें';

  @override
  String get cardChoose => 'डिज़ाइन चुनें';

  @override
  String cardDesign(int number) {
    return 'कार्ड डिज़ाइन $number';
  }

  @override
  String get cardShare => 'कार्ड शेयर करें';

  @override
  String get cardShareFailed => 'कार्ड शेयर नहीं हुआ। फिर कोशिश करें।';

  @override
  String get cardMissingDetails =>
      'फ़ोन और पता यहां दिखाने के लिए दुकान प्रोफ़ाइल में जोड़ें।';

  @override
  String get calcTitle => 'बिज़नेस कैलकुलेटर';

  @override
  String get calcSum => 'हिसाब';

  @override
  String get calcGst => 'GST';

  @override
  String get calcProfit => 'मुनाफ़ा';

  @override
  String get calcClear => 'साफ़ करें';

  @override
  String get calcDelete => 'आखिरी मिटाएं';

  @override
  String get calcAmount => 'रकम';

  @override
  String get calcGstIncluded => 'रकम में GST शामिल है';

  @override
  String get calcBeforeGst => 'GST से पहले';

  @override
  String get calcWithGst => 'GST के साथ';

  @override
  String get calcCost => 'खरीद मूल्य';

  @override
  String get calcPrice => 'बिक्री मूल्य';

  @override
  String get calcMargin => 'बिक्री मूल्य पर मार्जिन';

  @override
  String get calcMarkup => 'खरीद मूल्य पर मुनाफ़ा';

  @override
  String get waTitle => 'WhatsApp मार्केटिंग';

  @override
  String get waMessage => 'संदेश';

  @override
  String waNameHint(String name) {
    return '$name की जगह ग्राहक का नाम आएगा।';
  }

  @override
  String get waShareGroup => 'ग्रुप या स्टेटस पर शेयर करें';

  @override
  String get waCustomers => 'ग्राहकों को भेजें';

  @override
  String get waHow => 'WhatsApp में संदेश तैयार खुलेगा। वहां आप भेजें दबाएं।';

  @override
  String waAway(int days) {
    return '$days दिन से नहीं आए';
  }

  @override
  String get waNobody => 'यहां कोई ग्राहक नहीं';

  @override
  String get waNobodyHint => 'संदेश भेजने के लिए ग्राहकों के फ़ोन नंबर जोड़ें।';

  @override
  String get waSend => 'भेजें';

  @override
  String get waOpened => 'खोला गया';

  @override
  String get waOffer => 'ऑफ़र';

  @override
  String get waNewStock => 'नया स्टॉक';

  @override
  String get waFestival => 'त्योहार';

  @override
  String get waThanks => 'धन्यवाद';

  @override
  String waOfferText(String name, String shop) {
    return 'नमस्ते $name,\n\n$shop में इस हफ़्ते खास ऑफ़र है। जल्दी आइए!';
  }

  @override
  String waNewStockText(String name, String shop) {
    return 'नमस्ते $name,\n\n$shop में नया स्टॉक आ गया है। देखने ज़रूर आइए!';
  }

  @override
  String waFestivalText(String name, String shop) {
    return 'नमस्ते $name,\n\n$shop की ओर से आपको और आपके परिवार को त्योहार की शुभकामनाएं!';
  }

  @override
  String waThanksText(String name, String shop) {
    return 'नमस्ते $name,\n\n$shop से खरीदारी के लिए धन्यवाद। फिर मिलेंगे!';
  }

  @override
  String get onboardWelcome => 'Storely में स्वागत है';

  @override
  String get reportsLoadFailed => 'यह रिपोर्ट नहीं खुली';

  @override
  String get reportsThisMonth => 'इस महीने';

  @override
  String get reportsThisYear => 'इस साल';

  @override
  String get reportsPickDates => 'तारीख चुनें';

  @override
  String get reportsVsBefore => 'इससे पहले के दिनों से';

  @override
  String reportsMostSales(String when) {
    return 'सबसे ज़्यादा बिक्री: $when';
  }

  @override
  String get reportsProfit => 'मुनाफ़ा';

  @override
  String get reportsAfterExpenses => 'खर्च घटाकर';

  @override
  String get reportsBeforeExpenses => 'खर्च घटाने से पहले';

  @override
  String get reportsProfitPartial => 'बिना खरीद मूल्य वाले आइटम शामिल नहीं';

  @override
  String get reportsCollect => 'लेना है';

  @override
  String reportsOverdue(String amount) {
    return '$amount 30 दिन से पुराना';
  }

  @override
  String reportsCustomerCount(int count) {
    return '$count ग्राहक';
  }

  @override
  String get reportsPay => 'देना है';

  @override
  String reportsSupplierCount(int count) {
    return '$count सप्लायर';
  }

  @override
  String get reportsLowStock => 'कम स्टॉक वाले आइटम';

  @override
  String reportsSoldOut(int count) {
    return '$count खत्म';
  }

  @override
  String get reportsReturns => 'वापसी';

  @override
  String reportsReturnCount(int count) {
    return '$count वापसी';
  }

  @override
  String get reportsAverageBill => 'औसत बिल';

  @override
  String reportsPurchasesUnrecorded(int count) {
    return '$count खरीद में भुगतान की जानकारी नहीं है, इसलिए देना ज़्यादा हो सकता है।';
  }

  @override
  String get reportsItemSales => 'आइटम बिक्री';

  @override
  String get reportsCustomerSales => 'ग्राहक बिक्री';

  @override
  String get reportsBillProfit => 'बिल का मुनाफ़ा';

  @override
  String get reportsSupplierDues => 'सप्लायर बकाया';

  @override
  String get reportsNoSales => 'इन तारीखों में कोई बिक्री नहीं';

  @override
  String get reportsNoSupplierDues => 'किसी सप्लायर को कुछ देना नहीं है';

  @override
  String get reportsBySales => 'ज़्यादा बिक्री';

  @override
  String get reportsByQuantity => 'ज़्यादा मात्रा';

  @override
  String get reportsByProfit => 'ज़्यादा मुनाफ़ा';

  @override
  String get reportsItemsSold => 'कितने तरह के आइटम बिके';

  @override
  String get reportsNoCost => 'खरीद मूल्य नहीं';

  @override
  String reportsProfitAmount(String amount) {
    return 'मुनाफ़ा $amount';
  }

  @override
  String partiesWalkInDues(String amount) {
    return '$amount उन बिलों पर जिनमें ग्राहक सेव नहीं है';
  }

  @override
  String get reportsStockAdded => 'जोड़ा गया स्टॉक';

  @override
  String get reportsNoBill => 'सप्लायर बिल नहीं';

  @override
  String get cardSharePremium => 'शेयर करने के लिए प्रीमियम लें';

  @override
  String get cardPremiumHint =>
      'यह प्रीमियम डिज़ाइन है। आप इसे देख सकते हैं, और प्रीमियम के साथ शेयर कर सकते हैं।';

  @override
  String get cardPremium => 'प्रीमियम';

  @override
  String get promoChipCards => 'प्रीमियम कार्ड डिज़ाइन';

  @override
  String moreWebFailed(String link) {
    return 'ब्राउज़र नहीं खुला। अपने कंप्यूटर पर $link खोलें।';
  }

  @override
  String get webReqTitle => 'वेबसाइट बनवाएं';

  @override
  String get webReqHeading => 'आपकी दुकान की वेबसाइट';

  @override
  String get webReqIntro =>
      'हमें बताएं आपको क्या चाहिए। डिज़ाइन और कीमत के लिए हम आपसे संपर्क करेंगे।';

  @override
  String get webReqShop => 'दुकान का नाम';

  @override
  String get webReqPhone => 'फ़ोन नंबर';

  @override
  String get webReqCity => 'शहर';

  @override
  String get webReqSells => 'आप क्या बेचते हैं?';

  @override
  String get webReqNeeds => 'वेबसाइट पर क्या चाहिए?';

  @override
  String get webReqNeedItems => 'मेरा सामान दिखे';

  @override
  String get webReqNeedOrders => 'ऑर्डर ले सके';

  @override
  String get webReqNeedContact => 'संपर्क और मैप';

  @override
  String get webReqNeedUnsure => 'अभी तय नहीं';

  @override
  String get webReqNote => 'और कुछ बताना है?';

  @override
  String get webReqRequired => 'कृपया इसे भरें';

  @override
  String get webReqPhoneInvalid => 'सही फ़ोन नंबर डालें';

  @override
  String get webReqSend => 'ईमेल से भेजें';

  @override
  String get webReqHow =>
      'आपका ईमेल ऐप इन जानकारियों के साथ खुलेगा। वहां आप भेजें दबाएं।';

  @override
  String webReqNoMail(String email) {
    return 'ईमेल ऐप नहीं मिला। जानकारी कॉपी हो गई। इसे $email पर भेजें।';
  }

  @override
  String moreHi(String name) {
    return 'नमस्ते, $name 👋';
  }

  @override
  String moreProfileDone(int percent) {
    return '$percent% पूरा';
  }

  @override
  String get moreAddGstin => 'GSTIN जोड़ें';

  @override
  String get moreAddPhone => 'फ़ोन जोड़ें';

  @override
  String get moreAddAddress => 'पता जोड़ें';

  @override
  String get moreAddType => 'व्यवसाय का प्रकार जोड़ें';

  @override
  String get moreAddLogo => 'लोगो जोड़ें';

  @override
  String get appSettingsHint => 'थीम, भाषा, ऐप लॉक';

  @override
  String get languageSamePhone => 'फ़ोन की भाषा';

  @override
  String get accDetails => 'आपकी जानकारी';

  @override
  String get accYourName => 'आपका नाम';

  @override
  String get accNameHint => 'ज़रूरी नहीं। बिल पर नहीं दिखेगा';

  @override
  String get accDeleteSub => 'आपका खाता और क्लाउड कॉपी हमेशा के लिए हट जाएगी';

  @override
  String get expAdd => 'खर्च जोड़ें';

  @override
  String get expEdit => 'खर्च बदलें';

  @override
  String get expSpent => 'इस महीने का खर्च';

  @override
  String expSpentIn(String month) {
    return '$month का खर्च';
  }

  @override
  String get expPrevMonth => 'पिछला महीना';

  @override
  String get expNextMonth => 'अगला महीना';

  @override
  String get expAll => 'सभी खर्चे';

  @override
  String get expShowAll => 'सभी दिखाएं';

  @override
  String get expEmpty => 'इस महीने कोई खर्च नहीं';

  @override
  String get expEmptyHint =>
      'असली मुनाफ़ा देखने के लिए किराया, वेतन, चाय या ढुलाई जोड़ें।';

  @override
  String get expDeleteTitle => 'खर्च हटाएं?';

  @override
  String expDeleteBody(String category, String amount) {
    return '$category का $amount का खर्च हटाएं?';
  }

  @override
  String get expDeleted => 'खर्च हटाया गया';

  @override
  String get expLoadFailed => 'खर्चे नहीं खुले';

  @override
  String expDeleteFailed(String error) {
    return 'हटा नहीं: $error';
  }

  @override
  String get expAmount => 'रकम';

  @override
  String get expAmountNeeded => 'रकम डालें';

  @override
  String get expWhatFor => 'किस पर खर्च हुआ?';

  @override
  String get expPaidBy => 'कैसे चुकाया';

  @override
  String get expBank => 'बैंक';

  @override
  String get expYesterday => 'कल';

  @override
  String get expAddNote => 'नोट जोड़ें';

  @override
  String get expNote => 'नोट (वैकल्पिक)';

  @override
  String get expSaving => 'सेव हो रहा है…';

  @override
  String get expSave => 'खर्च सेव करें';

  @override
  String get expCatRent => 'किराया';

  @override
  String get expCatSalary => 'वेतन';

  @override
  String get expCatElectricity => 'बिजली';

  @override
  String get expCatTransport => 'ढुलाई';

  @override
  String get expCatTea => 'चाय-नाश्ता';

  @override
  String get expCatRepairs => 'मरम्मत';

  @override
  String get expCatPhone => 'फ़ोन-इंटरनेट';

  @override
  String get expCatOther => 'अन्य';

  @override
  String get purNew => 'नई खरीद';

  @override
  String get purOwnersOnly => 'खरीदारी सिर्फ़ मालिक और एडमिन देख सकते हैं।';

  @override
  String get purLoadFailed => 'खरीदारी नहीं खुली';

  @override
  String get purEmpty => 'अभी कोई खरीद नहीं';

  @override
  String get purEmptyHint =>
      'सप्लायर का बिल डालें। स्टॉक जुड़ेगा और देना कितना है, यह दिखेगा।';

  @override
  String get purSearch => 'सप्लायर, बिल नंबर या आइटम';

  @override
  String get purClearSearch => 'खोज हटाएं';

  @override
  String get purNothing => 'यहां कुछ नहीं';

  @override
  String get purNothingHint => 'दूसरी खोज या फ़िल्टर आज़माएं।';

  @override
  String get purNoSupplier => 'कोई सप्लायर नहीं';

  @override
  String get purFilterAll => 'सभी';

  @override
  String get purFilterToPay => 'देना है';

  @override
  String get purFilterOverdue => 'देर से';

  @override
  String get purReturned => 'वापस किया';

  @override
  String get purSuppliersToPay => 'सप्लायर जिन्हें देना है';

  @override
  String get purPay => 'चुकाएं';

  @override
  String get purView => 'देखें';

  @override
  String purPayTo(String name) {
    return '$name को चुकाएं';
  }

  @override
  String purViewWho(String name) {
    return '$name देखें';
  }

  @override
  String purDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन की देरी',
      one: '1 दिन की देरी',
    );
    return '$_temp0';
  }

  @override
  String purDueOn(String date) {
    return '$date तक देना है';
  }

  @override
  String get purNoDueDate => 'कोई तारीख तय नहीं';

  @override
  String get purBoughtMonth => 'इस महीने खरीदा';

  @override
  String get purAll => 'सारी खरीदारी';

  @override
  String purBillNo(String number) {
    return 'बिल $number';
  }

  @override
  String purLeft(String amount) {
    return '$amount बाकी';
  }

  @override
  String get purSyncReview => 'सिंक देखना ज़रूरी है';

  @override
  String get purSyncWaiting => 'सिंक का इंतज़ार';

  @override
  String get purOnline => 'ऑनलाइन';

  @override
  String get purReversed => 'रद्द की गई';

  @override
  String purOverdueDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन की देरी',
      one: '1 दिन की देरी',
    );
    return '$_temp0';
  }

  @override
  String get purPartPaid => 'कुछ चुकाया';

  @override
  String get purNotNoted => 'भुगतान नहीं लिखा';

  @override
  String get purErrPayments =>
      'इस पर सप्लायर भुगतान दर्ज हैं। पहले वे भुगतान रद्द करें, फिर यह खरीद।';

  @override
  String get purErrStockUsed =>
      'यह नहीं हो सकता, क्योंकि आए स्टॉक में से कुछ बिक चुका है या बदला गया है।';

  @override
  String get purErrReturns =>
      'यह खरीद रद्द नहीं हो सकती, क्योंकि इसकी वापसी (डेबिट नोट) दर्ज है।';

  @override
  String get purErrReversed => 'यह खरीद पहले ही रद्द हो चुकी है।';

  @override
  String get purErrRefund =>
      'वापसी बाकी रकम से ज़्यादा है, इसलिए रिफ़ंड का तरीका चुनें।';

  @override
  String get purTerms => 'भुगतान की जानकारी लिखें';

  @override
  String get purTaxField => 'GST / टैक्स (₹)';

  @override
  String get purOtherCharges => 'दूसरे चार्ज (₹)';

  @override
  String get purDiscountField => 'छूट (₹)';

  @override
  String get purRoundOffField => 'राउंड-ऑफ़ (₹)';

  @override
  String get purRoundOffHelp => 'बिल कम करके राउंड हुआ हो तो आगे − लगाएं।';

  @override
  String get purPayStatus => 'भुगतान की स्थिति';

  @override
  String get purPaidNowAmount => 'अभी दी गई रकम (₹)';

  @override
  String get purPayMethod => 'भुगतान का तरीका';

  @override
  String get purSetDue => 'देने की तारीख चुनें (वैकल्पिक)';

  @override
  String purDueDate(String date) {
    return 'देने की तारीख: $date';
  }

  @override
  String get purBadAmounts => 'सही रकम डालें, दशमलव के बाद दो अंक तक।';

  @override
  String get purBadPartial => 'दी गई रकम सही डालें।';

  @override
  String get purSaveTerms => 'सेव करें';

  @override
  String get purTermsSaved => 'भुगतान की जानकारी सेव हो गई।';

  @override
  String get purReturnTitle => 'आइटम वापस करें (डेबिट नोट)';

  @override
  String purReturnable(String quantity, String cost) {
    return 'वापस हो सकते हैं: $quantity · $cost';
  }

  @override
  String get purReturnQty => 'कितने वापस';

  @override
  String get purReason => 'कारण (कम से कम 3 अक्षर)';

  @override
  String get purTaxCredit => 'टैक्स / GST क्रेडिट (₹, वैकल्पिक)';

  @override
  String get purReturnTotal => 'वापसी का कुल';

  @override
  String get purRefundDue => 'सप्लायर से रिफ़ंड लेना है';

  @override
  String get purRefundMethod => 'रिफ़ंड का तरीका';

  @override
  String get purReasonShort => 'कम से कम 3 अक्षर का कारण लिखें।';

  @override
  String purBadQty(String name) {
    return '$name की मात्रा सही नहीं है।';
  }

  @override
  String purQtyOver(String name, String limit) {
    return '$name के $limit से ज़्यादा वापस नहीं हो सकते।';
  }

  @override
  String get purReturnNone => 'कम से कम एक आइटम की मात्रा डालें।';

  @override
  String get purBadTax => 'टैक्स की सही रकम डालें।';

  @override
  String get purRecordReturn => 'वापसी दर्ज करें';

  @override
  String get purReturnSaved => 'वापसी दर्ज हो गई।';

  @override
  String get purReverse => 'खरीद रद्द करें';

  @override
  String get purReverseBody =>
      'रद्द करने पर आया स्टॉक घट जाएगा और यह खरीद सप्लायर के बकाया में नहीं गिनी जाएगी।';

  @override
  String get purReverseReason => 'रद्द करने का कारण (कम से कम 3 अक्षर)';

  @override
  String get purReverseDone => 'खरीद रद्द हो गई।';

  @override
  String get purOne => 'खरीद';

  @override
  String get purReversedTitle => 'रद्द की गई खरीद';

  @override
  String purReasonIs(String reason) {
    return 'कारण: $reason';
  }

  @override
  String purReversedOn(String date) {
    return '$date को रद्द';
  }

  @override
  String get purPaySupplier => 'सप्लायर को चुकाएं';

  @override
  String get purReturnItems => 'आइटम वापस करें';

  @override
  String get purNotNotedHint =>
      'भुगतान नहीं लिखा है, इसलिए यह बिल देने की रकम में नहीं गिना गया।';

  @override
  String get purSignInHint =>
      'भुगतान की जानकारी लिखने, आइटम वापस करने या खरीद रद्द करने के लिए साइन इन करके दुकान सिंक करें।';

  @override
  String get purFreight => 'भाड़ा';

  @override
  String get purRoundOff => 'राउंड-ऑफ़';

  @override
  String purItems(int count) {
    return '$count आइटम';
  }

  @override
  String get purPayments => 'भुगतान';

  @override
  String get purDebitNote => 'डेबिट नोट';

  @override
  String purReturnNo(String number) {
    return 'वापसी $number';
  }

  @override
  String get purTakenOff => 'देने की रकम से घटा';

  @override
  String purRefundBy(String method) {
    return 'रिफ़ंड · $method';
  }

  @override
  String purPaidAmount(String amount) {
    return '$amount चुकाए';
  }

  @override
  String purYouOwe(String amount) {
    return 'आपको $amount देने हैं';
  }

  @override
  String get purAllPaid => 'कुछ देना बाकी नहीं';

  @override
  String purPayBy(String date) {
    return '$date तक चुकाएं';
  }

  @override
  String purBatch(String number) {
    return 'बैच $number';
  }

  @override
  String purExpires(String date) {
    return 'एक्सपायरी $date';
  }

  @override
  String purCountReturned(String quantity) {
    return '$quantity वापस किए';
  }

  @override
  String get spayNoAccess =>
      'सप्लायर भुगतान सिर्फ़ मालिक और एडमिन देख सकते हैं।';

  @override
  String get spayLoadFailed => 'सप्लायर भुगतान नहीं खुले';

  @override
  String get spaySaved =>
      'भुगतान इस फ़ोन पर सेव हुआ। दुकान में पक्का करने के लिए सिंक करें।';

  @override
  String get spayReverseTitle => 'सप्लायर भुगतान रद्द करें';

  @override
  String get spayReverseBody =>
      'रद्द करने पर उन बिलों की बाकी रकम फिर से जुड़ जाएगी।';

  @override
  String get spayReverseAction => 'भुगतान रद्द करें';

  @override
  String get spayReversed => 'सप्लायर भुगतान रद्द हो गया।';

  @override
  String get spayNotSynced => 'अभी सिंक नहीं हुआ';

  @override
  String spayLastSynced(String time) {
    return 'आखिरी सिंक: $time';
  }

  @override
  String get spayFailed => 'ध्यान दें / नहीं हुआ';

  @override
  String get spayConfirmed => 'पक्का';

  @override
  String get spayLocal => 'सिर्फ़ इस फ़ोन पर';

  @override
  String get spayPending => 'सिंक बाकी';

  @override
  String spayBalance(String amount) {
    return 'पक्का बकाया: $amount';
  }

  @override
  String spayPendingHere(String amount) {
    return 'इस फ़ोन पर सिंक बाकी: $amount';
  }

  @override
  String spayProjected(String amount) {
    return 'सिंक के बाद बकाया: $amount';
  }

  @override
  String spayUnrecorded(int count) {
    return '$count खरीद में भुगतान नहीं लिखा है, इसलिए वे बकाया में नहीं गिनी गईं।';
  }

  @override
  String spayFailedCount(int count) {
    return '$count भुगतान पर ध्यान देना है।';
  }

  @override
  String get spayReceipts => 'बिल';

  @override
  String get spayNotRecorded => 'नहीं लिखा';

  @override
  String get spayAllocation => 'किस बिल के लिए?';

  @override
  String get spayFifo => 'सबसे पुराने बकाया बिल पहले';

  @override
  String get spayAmount => 'रकम (₹)';

  @override
  String get spayReference => 'रेफ़रेंस (वैकल्पिक)';

  @override
  String spayDate(String date) {
    return 'भुगतान की तारीख: $date';
  }

  @override
  String get spaySave => 'भुगतान सेव करें';

  @override
  String get spaySync => 'भुगतान सिंक करें';

  @override
  String get spayConfirmedList => 'पक्के हुए भुगतान';

  @override
  String spayRef(String reference) {
    return 'रेफ़: $reference';
  }

  @override
  String get spayReverse => 'रद्द करें';

  @override
  String get spayQueue => 'सिंक होने वाले भुगतान';

  @override
  String get spayOneInvoice => 'एक खास बिल';

  @override
  String npDecimals(int places) {
    return 'संख्या डालें, दशमलव के बाद $places अंक तक';
  }

  @override
  String npPercentOf(String amount) {
    return '$amount पर, GST समेत आइटम';
  }

  @override
  String npPercentOff(String amount, String total) {
    return '$total पर $amount छूट';
  }

  @override
  String get npDiscountPercent => 'छूट (%)';

  @override
  String get npMax100 => '100 या कम डालें';

  @override
  String get npPercent => 'प्रतिशत (%)';

  @override
  String get npRupees => 'रुपये (₹)';

  @override
  String get npUnfinished => 'अधूरी खरीदारी';

  @override
  String get npStartNew => 'नई खरीद शुरू करें';

  @override
  String get npAddNewSupplier => 'नया सप्लायर जोड़ें';

  @override
  String npAddNamed(String name) {
    return '“$name” जोड़ें';
  }

  @override
  String get npWhoFrom => 'यह बिल किसका है?';

  @override
  String get npSearchSuppliers => 'सप्लायर खोजें';

  @override
  String get npCashPurchase => 'नकद खरीद, बाद में कुछ देना नहीं';

  @override
  String npMaxLines(int count) {
    return 'एक खरीद में $count लाइन तक हो सकती हैं।';
  }

  @override
  String get npOwnersOnly => 'खरीदारी सिर्फ़ मालिक और एडमिन के लिए है';

  @override
  String get npDraftKept => 'आपका ड्राफ़्ट सुरक्षित है।';

  @override
  String get npItemSearch => 'नाम, कोड या बारकोड';

  @override
  String npFrom(String name) {
    return '$name से';
  }

  @override
  String get npRunningLow => 'कम स्टॉक';

  @override
  String get npNewItem => 'नया आइटम';

  @override
  String get npNoMatch => 'कोई आइटम नहीं मिला';

  @override
  String get npNoMatchHint =>
      'यहां सिर्फ़ स्टॉक वाले आइटम दिखते हैं। दुकान में न हो तो नया आइटम जोड़ें।';

  @override
  String get npAddNewItem => 'नया आइटम जोड़ें';

  @override
  String npOnBill(String items) {
    return 'इस बिल में $items';
  }

  @override
  String npPacksFree(String quantity) {
    return '$quantity मुफ़्त';
  }

  @override
  String npPackEach(String quantity) {
    return 'हर एक में $quantity';
  }

  @override
  String npPercentOffLine(String percent) {
    return '$percent% छूट';
  }

  @override
  String npAmountOffLine(String amount) {
    return '$amount छूट';
  }

  @override
  String npInclGst(String rate) {
    return '$rate% GST समेत';
  }

  @override
  String npPlusGst(String rate) {
    return '+ $rate% GST';
  }

  @override
  String get npNoCost => 'लागत नहीं डाली';

  @override
  String npLastCost(String amount) {
    return 'पिछली लागत $amount';
  }

  @override
  String npStock(String quantity) {
    return 'स्टॉक $quantity';
  }

  @override
  String npCameIn(String name, String size) {
    return '$size के $name में आया था। इस्तेमाल के लिए टैप करें';
  }

  @override
  String get npPacks => 'पैक';

  @override
  String get npPack => 'पैक';

  @override
  String get npAdd => 'जोड़ें';

  @override
  String npLines(int count) {
    return '$count लाइन';
  }

  @override
  String npOneLess(String name) {
    return '$name एक कम';
  }

  @override
  String npOneMore(String name) {
    return '$name एक और';
  }

  @override
  String get npQtyPositive => 'शून्य से ज़्यादा मात्रा डालें';

  @override
  String get npBadCost => 'सही लागत डालें';

  @override
  String npAdds(String quantity, String cost, String mode, String total) {
    return '$quantity जुड़ेंगे, हर एक $cost$mode। लाइन का कुल $total।';
  }

  @override
  String get npModeWith => '(GST समेत)';

  @override
  String get npModeBefore => '(GST से पहले)';

  @override
  String npCostUp(String percent, String amount) {
    return 'लागत $amount से $percent% बढ़ी।';
  }

  @override
  String npCostDown(String percent, String amount) {
    return 'लागत $amount से $percent% घटी।';
  }

  @override
  String get npCostsOwners =>
      'खरीद की लागत सिर्फ़ मालिक और एडमिन देख सकते हैं।';

  @override
  String npInStock(String quantity) {
    return 'स्टॉक में $quantity';
  }

  @override
  String npLastCostSmall(String amount) {
    return 'पिछली लागत $amount';
  }

  @override
  String npCheckBill(String fields) {
    return 'बिल से मिलाएं: $fields';
  }

  @override
  String npQuantity(String unit) {
    return 'मात्रा ($unit)';
  }

  @override
  String npCostPer(String unit) {
    return 'लागत, हर $unit';
  }

  @override
  String get npGstField => 'इस आइटम पर GST % (वैकल्पिक)';

  @override
  String get npGstRate => 'GST दर डालें, जैसे 5, 12, 18 या 28';

  @override
  String get npCostIs => 'ऊपर की लागत';

  @override
  String get npWithGst => 'GST समेत';

  @override
  String get npBeforeGst => 'GST से पहले';

  @override
  String get npBoxTitle => 'डिब्बा, मुफ़्त आइटम और छूट';

  @override
  String npLastPack(String name, String size) {
    return 'पिछली बार $size के $name में खरीदा। यही रखें';
  }

  @override
  String npPerPack(String unit) {
    return 'एक डिब्बे या पैक में $unit';
  }

  @override
  String npPerPackHelp(String unit) {
    return 'बिल में डिब्बे गिने हों तो भरें। स्टॉक $unit में ही गिना जाएगा।';
  }

  @override
  String get npPackName => 'पैक का नाम, जैसे डिब्बा';

  @override
  String get npFree => 'मुफ़्त मात्रा';

  @override
  String get npFreeHelp => '10 + 1 मुफ़्त हो तो ऊपर 10 और यहां 1 डालें।';

  @override
  String npLineDiscount(String unit) {
    return 'इस लाइन पर छूट ($unit)';
  }

  @override
  String get npNewPriceTitle => 'नया बिक्री मूल्य या MRP';

  @override
  String get npNewPrice => 'नया बिक्री मूल्य (₹)';

  @override
  String npNowKeeps(String amount) {
    return 'अभी $amount। खाली छोड़ें तो यही रहेगा।';
  }

  @override
  String get npNewMrp => 'नया MRP (₹)';

  @override
  String get npNoMrp => 'अभी कोई MRP सेव नहीं।';

  @override
  String get npBatchTitle => 'बैच और एक्सपायरी (वैकल्पिक)';

  @override
  String get npBatchNo => 'बैच नंबर';

  @override
  String get npChooseExpiry => 'एक्सपायरी तारीख चुनें';

  @override
  String get npClearExpiry => 'एक्सपायरी हटाएं';

  @override
  String get npAddToPurchase => 'खरीद में जोड़ें';

  @override
  String get npUpdateLine => 'लाइन बदलें';

  @override
  String get npAddAgain => 'दूसरी लागत या बैच में फिर जोड़ें';

  @override
  String get npLeaveTitle => 'नए बदलाव सेव किए बिना निकलें?';

  @override
  String get npLeaveBody =>
      'पहले सेव किया ड्राफ़्ट सुरक्षित है। नए बदलाव सेव नहीं हो सके।';

  @override
  String get npLeave => 'निकलें';

  @override
  String get npBillDiscount => 'पूरे बिल पर छूट';

  @override
  String npMakeIt(String amount) {
    return '$amount करें';
  }

  @override
  String get npHowMuchPaid => 'कितना चुकाया?';

  @override
  String get npPaidNow => 'अभी चुकाया (₹)';

  @override
  String get npPaidNowNeeded => 'अभी चुकाई रकम डालें';

  @override
  String npRemoved(String name) {
    return '$name हटाया गया';
  }

  @override
  String get npTooManySplit => '200 लाइन तक ही चलेंगी। पहले फ़ाइल को बांटें।';

  @override
  String get npTooMany => '200 लाइन तक ही चलेंगी।';

  @override
  String get npMaybeSaved => 'यह बिल शायद पहले से सेव है';

  @override
  String get npPhotosBefore => 'ये फ़ोटो पहले एक खरीद में जोड़ी गई थीं।';

  @override
  String npBeforeFrom(String supplier, String date, String amount) {
    return '$supplier से $date की $amount की खरीद पहले से है।';
  }

  @override
  String get npThisSupplier => 'इस सप्लायर';

  @override
  String get npAddAnyway => 'फिर भी जोड़ें';

  @override
  String get npDoNotAdd => 'न जोड़ें';

  @override
  String get npDiscardTitle => 'खरीद का ड्राफ़्ट हटाएं?';

  @override
  String get npDiscardBody =>
      'सेव किया ड्राफ़्ट और सारी लाइनें हट जाएंगी। स्टॉक नहीं बदला है।';

  @override
  String get npKeepDraft => 'ड्राफ़्ट रखें';

  @override
  String npSaved(String items) {
    return 'खरीद सेव हुई · $items';
  }

  @override
  String get npDiscardDraft => 'ड्राफ़्ट हटाएं';

  @override
  String get npSaving => 'खरीद सेव हो रही है…';

  @override
  String get npStockHint => 'स्टॉक तभी बदलेगा जब आप खरीद सेव करेंगे।';

  @override
  String get npSaveNew => 'सेव और नई';

  @override
  String npWillOwe(String amount) {
    return 'आपको $amount देने होंगे';
  }

  @override
  String get npPaidFull => 'पूरा चुकाया';

  @override
  String get npSavingDraft => 'ड्राफ़्ट सेव हो रहा है…';

  @override
  String get npDraftSaved => 'ड्राफ़्ट इस फ़ोन पर सेव है';

  @override
  String npDraftFailed(String error) {
    return 'ड्राफ़्ट सेव नहीं हुआ: $error';
  }

  @override
  String get npTryAgain => 'फिर से सेव करें';

  @override
  String get npChooseSupplier => 'सप्लायर चुनें';

  @override
  String npOweAlready(String amount) {
    return 'पहले से $amount देने हैं';
  }

  @override
  String get npBillNumber => 'बिल नंबर';

  @override
  String get npAddNumber => 'नंबर डालें';

  @override
  String get npSupplierBillNo => 'सप्लायर का बिल नंबर';

  @override
  String get npBillNoHelp => 'एक ही बिल दो बार सेव नहीं होगा।';

  @override
  String get npScanItem => 'आइटम स्कैन करें';

  @override
  String get npImportFile => 'फ़ाइल जोड़ें';

  @override
  String get npGstTyped => 'GST (आपका डाला)';

  @override
  String get npGstOnBill => 'इस बिल पर GST';

  @override
  String get npGstAmount => 'GST (₹)';

  @override
  String npGstBlank(String amount) {
    return 'खाली छोड़ें तो आइटम का GST लगेगा: $amount';
  }

  @override
  String get npGstLeaveOut => 'जो GST लागत में पहले से है, उसे न डालें।';

  @override
  String get npFreightTitle => 'भाड़ा और दूसरे चार्ज';

  @override
  String get npCharges => 'चार्ज (₹)';

  @override
  String npDiscountPct(String percent) {
    return 'छूट ($percent%)';
  }

  @override
  String npItemsBeforeGst(String items) {
    return '$items, GST से पहले';
  }

  @override
  String get npPrintedTitle => 'बिल पर छपा कुल';

  @override
  String get npPrintedField => 'छपा कुल (₹)';

  @override
  String get npPrintedHelp => 'Storely देखेगा कि खरीद इतनी ही बनती है।';

  @override
  String get npNotYet => 'अभी नहीं';

  @override
  String get npPartOfIt => 'कुछ';

  @override
  String get npInFull => 'पूरा';

  @override
  String get npHavePaid => 'क्या आपने चुका दिया?';

  @override
  String get npUntilChoose =>
      'जब तक नहीं चुनेंगे, यह बिल देने की रकम में नहीं गिना जाएगा।';

  @override
  String get npRestBy => 'बाकी कब तक देना है';

  @override
  String get npNote => 'नोट';

  @override
  String get npNoteField => 'इस खरीद का नोट';

  @override
  String npDays(int count) {
    return '$count दिन';
  }

  @override
  String get npPickDate => 'तारीख चुनें';

  @override
  String get npClearDue => 'तारीख हटाएं';

  @override
  String get npNewToShop => 'आपकी दुकान में नया';

  @override
  String npFileRow(String number) {
    return 'फ़ाइल लाइन $number';
  }

  @override
  String npCheck(String fields) {
    return 'जांचें: $fields';
  }

  @override
  String npLineDetails(String name) {
    return '$name का GST, डिब्बा और छूट';
  }

  @override
  String npRemove(String name) {
    return '$name हटाएं';
  }

  @override
  String get npCheckPrinted => 'छपे कुल से मिलाएं';

  @override
  String npMoreThan(String difference, String total) {
    return 'छपे $total से $difference ज़्यादा';
  }

  @override
  String npLessThan(String difference, String total) {
    return 'छपे $total से $difference कम';
  }

  @override
  String get npMatches => 'छपे कुल से मेल खाता है';

  @override
  String npPutRoundOff(String amount) {
    return '$amount राउंड-ऑफ़ में डालें';
  }

  @override
  String pbCheckDetails(String fields) {
    return 'बिल की ये बातें जांचें: $fields।';
  }

  @override
  String pbCheckLine(String name, String fields) {
    return '$name जांचें: $fields।';
  }

  @override
  String get pbDiscountOver => 'छूट बिल की रकम से ज़्यादा है।';

  @override
  String get pbRoundOffBig => 'राउंड-ऑफ़ बहुत ज़्यादा है। आइटम के रेट जांचें।';

  @override
  String pbMismatch(String printed, String total) {
    return 'बिल पर $printed है पर यहां $total बन रहा है। आइटम, GST, चार्ज, छूट और राउंड-ऑफ़ जांचें।';
  }

  @override
  String get pbNeedSupplier => 'भुगतान लिखने के लिए सप्लायर चुनें।';

  @override
  String get pbNeedPaid => 'अभी चुकाई रकम डालें।';

  @override
  String get pbPaidCovers => 'चुकाई रकम पूरे बिल के बराबर है। \"पूरा\" चुनें।';

  @override
  String get pbDueEarly => 'देने की तारीख खरीद की तारीख से पहले है।';

  @override
  String get pfBillNumber => 'बिल नंबर';

  @override
  String get pfBillDate => 'बिल की तारीख';

  @override
  String get pfFreight => 'भाड़ा';

  @override
  String get pfRoundOff => 'राउंड-ऑफ़';

  @override
  String get pfPrinted => 'छपा कुल';

  @override
  String get pfFree => 'मुफ़्त मात्रा';

  @override
  String get pfPackSize => 'एक डिब्बे या पैक में कितने';

  @override
  String get pfBatch => 'बैच';

  @override
  String get pfExpiry => 'एक्सपायरी';

  @override
  String get pfQuantity => 'मात्रा';

  @override
  String get pfRate => 'रेट';

  @override
  String get pfDiscount => 'छूट';

  @override
  String get brWhich => 'यह कौन सा आइटम है?';

  @override
  String get brNeedName => 'आइटम का नाम डालें';

  @override
  String get brNameTaken =>
      'इस नाम का आइटम पहले से है। उसे चुनने के लिए बदलें दबाएं।';

  @override
  String get brNeedPrice => 'बिक्री मूल्य डालें';

  @override
  String get brNeedUnit => 'यूनिट डालें';

  @override
  String get brNeedPack => 'एक में कितने हैं, यह डालें';

  @override
  String get brLeaveTitle => 'यह बिल छोड़ें?';

  @override
  String get brLeaveBody =>
      'कुछ नहीं जोड़ा गया। बाद में इसकी फ़ोटो फिर से पढ़नी होगी।';

  @override
  String get brStay => 'रुकें';

  @override
  String get brTitle => 'आइटम जांचें';

  @override
  String brWaiting(int count) {
    return '$count का जवाब बाकी';
  }

  @override
  String brAdd(int count) {
    return '$count आइटम खरीद में जोड़ें';
  }

  @override
  String get brIntro =>
      'Storely Stocker बिल गलत पढ़ सकता है। बताएं कि हर लाइन कौन सा आइटम है। फिर Storely रकम मिलाएगा और जो देखना है उसे दिखाएगा।';

  @override
  String brFrom(String name) {
    return '“$name” का बिल';
  }

  @override
  String brOnPurchase(String name) {
    return 'इस खरीद का सप्लायर: $name';
  }

  @override
  String brAddSupplier(String name) {
    return '“$name” को नया सप्लायर जोड़ें';
  }

  @override
  String brShowAll(int count) {
    return 'सभी $count लाइनें दिखाएं';
  }

  @override
  String get brOnBill => 'बिल पर';

  @override
  String get brNoName => 'नाम पढ़ा नहीं गया';

  @override
  String get brLeftOut => 'इस खरीद में नहीं है';

  @override
  String brYourItem(String name) {
    return 'आपका आइटम: $name';
  }

  @override
  String get brNewForShop => 'आपकी दुकान का नया आइटम';

  @override
  String get brItemName => 'आइटम का नाम';

  @override
  String get brSameNew => 'ऊपर वाला ही नया आइटम';

  @override
  String get brPrice => 'बिक्री मूल्य (₹)';

  @override
  String get brUnit => 'यूनिट, जैसे pcs या kg';

  @override
  String brInOne(String unit, String pack) {
    return 'एक $pack में $unit';
  }

  @override
  String brInOneHelp(String unit) {
    return 'स्टॉक $unit में गिना जाता है। बिल भी $unit में हो तो 1 डालें।';
  }

  @override
  String get brChange => 'बदलें';

  @override
  String get brAnother => 'दूसरा आइटम';

  @override
  String get brPutBack => 'वापस लाएं';

  @override
  String get brLeaveOut => 'छोड़ें';

  @override
  String get brSearch => 'अपने आइटम खोजें';

  @override
  String brNewNamed(String name) {
    return 'नया आइटम “$name”';
  }

  @override
  String get irRowLimit =>
      'लाइन नंबर 2020 से ज़्यादा है। फ़ाइल बांटें या इसे हटाएं।';

  @override
  String irExclude(String problem) {
    return '$problem इस लाइन को हटाएं या फ़ाइल ठीक करें।';
  }

  @override
  String get irConflict =>
      'कोड और बारकोड अलग-अलग आइटम के हैं। फ़ाइल ठीक करें या इसे हटाएं।';

  @override
  String get irChoose => 'मौजूदा आइटम चुनें या नया बनाएं।';

  @override
  String get irTracked => 'स्टॉक वाला आइटम चुनें।';

  @override
  String get irDiffers =>
      'कोड या बारकोड इस आइटम से अलग है। फ़ाइल ठीक करें या नया आइटम बनाएं।';

  @override
  String irConvert(String unit) {
    return 'जोड़ने से पहले फ़ाइल में मात्रा $unit में बदलें।';
  }

  @override
  String get irBelongs =>
      'यह कोड या बारकोड किसी आइटम का है। उसे चुनें या फ़ाइल ठीक करें।';

  @override
  String get irNumbers => 'शून्य से ज़्यादा मात्रा और सही लागत डालें।';

  @override
  String get irDecimals => 'सही संख्या डालें, दशमलव के बाद चार अंक तक।';

  @override
  String get irCreate => 'नया आइटम बनाएं';

  @override
  String irExisting(String name, String code) {
    return 'मौजूदा: $name · $code';
  }

  @override
  String get irNoCode => 'कोड नहीं';

  @override
  String irSameAs(int number, String name) {
    return 'लाइन $number वाला ही नया आइटम: $name';
  }

  @override
  String irLinked(String name) {
    return 'जुड़ा आइटम: $name';
  }

  @override
  String get irSelectOne => 'कम से कम एक सही लाइन चुनें।';

  @override
  String irReviewRow(int number) {
    return 'जोड़ने से पहले लाइन $number देखें।';
  }

  @override
  String get irConfirmRepeat => 'बताएं कि यह सच में दूसरी खरीद है।';

  @override
  String get irIdentical =>
      'एक ही नए आइटम की सब लाइनों में जानकारी एक जैसी होनी चाहिए। फ़ाइल ठीक करें या अलग आइटम चुनें।';

  @override
  String get irTitle => 'खरीद की फ़ाइल देखें';

  @override
  String get irOwners => 'यह सिर्फ़ मालिक और एडमिन के लिए है।';

  @override
  String get irIntro =>
      'हर लाइन देखें। जहां सिर्फ़ नाम मिलता है, वहां आप चुनें। मौजूदा आइटम के दाम के नियम वही रहेंगे।';

  @override
  String get irRemember =>
      'लाइनें जोड़ने पर आपके चुनाव सेव होंगे। Storely याद रखेगा कि सप्लायर का कौन सा नाम किस आइटम का है।';

  @override
  String get irMaybe => 'यह फ़ाइल शायद पहले से दर्ज है';

  @override
  String get irMaybeHint => 'तभी हां करें जब यह सच में दूसरी खरीद हो।';

  @override
  String irRow(int number, String name) {
    return 'लाइन $number: $name';
  }

  @override
  String get irInvalid => 'गलत लाइन';

  @override
  String get irIncluded => 'शामिल';

  @override
  String get irExcluded => 'शामिल नहीं';

  @override
  String get irMatch => 'मिलता आइटम';

  @override
  String get irChooseHint => 'आइटम चुनें';

  @override
  String get irUnitCost => 'एक की लागत';

  @override
  String irLineTotal(String amount) {
    return 'लाइन का कुल: $amount';
  }

  @override
  String irBatch(String number) {
    return 'बैच: $number';
  }

  @override
  String irExpiry(String date) {
    return 'एक्सपायरी: $date';
  }

  @override
  String get irAdd => 'देखी हुई लाइनें जोड़ें';

  @override
  String get errGeneric => 'कुछ गड़बड़ हुई। फिर से कोशिश करें।';

  @override
  String get errNetwork =>
      'कनेक्ट नहीं हुआ। इंटरनेट देखें और फिर से कोशिश करें।';

  @override
  String get askHeldTitle => 'रोका हुआ बिल हटाएं?';

  @override
  String askHeldBody(String name) {
    return '“$name” और इसके आइटम हट जाएंगे।';
  }

  @override
  String get askHandoffTitle => 'यह कार्ट हटाएं?';

  @override
  String get askInviteTitle => 'यह न्योता रद्द करें?';

  @override
  String askInviteBody(String email) {
    return '$email इससे आपकी दुकान में नहीं जुड़ पाएंगे।';
  }

  @override
  String get askInviteKeep => 'न्योता रखें';

  @override
  String get askInviteAction => 'न्योता रद्द करें';

  @override
  String askFieldTitle(String name) {
    return '“$name” हटाएं?';
  }

  @override
  String get askFieldBody =>
      'इस फ़ील्ड में भरी जानकारी किसी पार्टी में नहीं दिखेगी।';

  @override
  String get askPriceTitle => 'यह दाम हटाएं?';

  @override
  String askPriceBody(String party, String item) {
    return '$party के बिल में $item का सामान्य दाम लगेगा।';
  }

  @override
  String get askPriceAction => 'हटाएं';

  @override
  String get askUnitBody => 'यह यूनिट बाद में फिर जोड़ सकते हैं।';

  @override
  String get askLeaveTitle => 'बदलाव छोड़ दें?';

  @override
  String get askPartyLeave => 'इस पार्टी की भरी जानकारी अभी सेव नहीं हुई है।';

  @override
  String get inviteBadEmail => 'पूरा ईमेल डालें, जैसे name@gmail.com';

  @override
  String get spayYouOwe => 'आपको देने हैं';

  @override
  String spayWaiting(String amount) {
    return '$amount का भुगतान सिंक होना बाकी है';
  }

  @override
  String profitTitle(String bill) {
    return '$bill का मुनाफ़ा';
  }

  @override
  String get profitSales => 'बिक्री (छूट के बाद)';

  @override
  String get profitCost => 'लागत';

  @override
  String get profitGross => 'सकल मुनाफ़ा';

  @override
  String get profitLoss => 'नुकसान';

  @override
  String get profitNet => 'शुद्ध मुनाफ़ा';

  @override
  String get profitNetLoss => 'शुद्ध नुकसान';

  @override
  String get profitCommissionPercent => 'पार्टनर कमीशन %';

  @override
  String get profitCommission => 'देना है कमीशन';

  @override
  String get profitSave => 'कमीशन सेव करें';

  @override
  String get profitSaved => 'इस बिल का कमीशन सेव हो गया';

  @override
  String get aboutTagline => 'आपकी दुकान के बिल, स्टॉक और बकाया';

  @override
  String aboutVersion(String version) {
    return 'वर्शन $version';
  }

  @override
  String get aboutGoodToKnow => 'काम की बातें';

  @override
  String get aboutOffline => 'मालिक बिना इंटरनेट के भी बिल बना सकते हैं।';

  @override
  String get aboutBackup =>
      'फ़्री में 100 सामान और 500 बिल का ऑनलाइन बैकअप होता है। प्रीमियम में इससे ज़्यादा।';

  @override
  String get aboutData => 'आपकी दुकान का डेटा आपका ही रहता है।';

  @override
  String partyBalanceAfter(String amount) {
    return 'बकाया $amount';
  }

  @override
  String get labelsTitle => 'हर सामान के लेबल';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लेबल',
      one: '1 लेबल',
    );
    return '$_temp0';
  }

  @override
  String labelsItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सामान',
      one: '1 सामान',
    );
    return '$_temp0';
  }

  @override
  String labelsPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पेज',
      one: '1 पेज',
    );
    return '$_temp0 · सामान और संख्या चुनने के लिए दबाएँ';
  }

  @override
  String labelsCopiesOf(String item) {
    return '$item के लेबल';
  }

  @override
  String get labelsSearch => 'सामान खोजें';

  @override
  String get labelsOneEach => 'हर एक का 1';

  @override
  String get labelsMatchStock => 'स्टॉक जितने';

  @override
  String get labelsNone => 'कोई नहीं';

  @override
  String get labelsFewer => 'कम करें';

  @override
  String get labelsMore => 'बढ़ाएँ';

  @override
  String labelsInStock(String quantity) {
    return 'स्टॉक में: $quantity';
  }

  @override
  String get labelsDone => 'हो गया';

  @override
  String staffPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लोग',
      one: '1 व्यक्ति',
    );
    return '$_temp0';
  }

  @override
  String staffWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count और का जुड़ना बाकी है',
      one: '1 और का जुड़ना बाकी है',
    );
    return '$_temp0';
  }

  @override
  String get staffHeroHint => 'वे अपने फ़ोन से बिल बनाते हैं';

  @override
  String get staffManagers => 'मालिक और एडमिन';

  @override
  String get staffNone =>
      'अभी कोई स्टाफ़ नहीं है। जो लोग आपकी दुकान में बिल बनाते हैं, उन्हें जोड़ें।';

  @override
  String get staffWaiting => 'जुड़ना बाकी';

  @override
  String staffYou(String name) {
    return '$name (आप)';
  }

  @override
  String staffSent(String date) {
    return '$date को भेजा';
  }

  @override
  String staffJoined(String date) {
    return '$date को जुड़े';
  }

  @override
  String get staffWhatCanDo => 'वे क्या कर सकते हैं?';

  @override
  String get staffEmailHelp =>
      'वे अपने फ़ोन पर इसी Google खाते से Storely में लॉग इन करके आपकी दुकान से जुड़ते हैं।';

  @override
  String get staffSend => 'न्योता भेजें';

  @override
  String staffInvited(String email) {
    return '$email के लिए न्योता सेव हो गया';
  }

  @override
  String get staffInviteCancelled => 'न्योता रद्द हो गया';

  @override
  String get staffRemoveAction => 'दुकान से हटाएँ';

  @override
  String staffRemoveTitle(String name) {
    return '$name को हटाएँ?';
  }

  @override
  String get staffRemoveBody =>
      'वे आपकी दुकान नहीं खोल पाएँगे। उनके बनाए बिल बने रहेंगे।';

  @override
  String staffRemoved(String name) {
    return '$name को हटा दिया';
  }

  @override
  String staffRoleSaved(String name, String role) {
    return '$name अब $role हैं';
  }

  @override
  String get jobAskOwner => 'दुकान मालिक से कहें';

  @override
  String get jobAskOwnerHint =>
      'यह इस दुकान में आपके काम में शामिल नहीं है। मालिक इसे स्टाफ़ पेज से चालू कर सकते हैं।';

  @override
  String get jobBilling => 'बिलिंग';

  @override
  String get jobBillingHint => 'बिल बनाना, भुगतान लेना';

  @override
  String get jobItems => 'सामान और स्टॉक';

  @override
  String get jobItemsHint => 'सामान जोड़ना और बदलना';

  @override
  String get jobPurchases => 'खरीदारी';

  @override
  String get jobPurchasesHint => 'सप्लायर के बिल जोड़ना, लागत देखना';

  @override
  String get jobReturns => 'वापसी';

  @override
  String get jobReturnsHint => 'बिल रद्द करना, सामान वापस लेना';

  @override
  String get jobExpensesHint => 'दुकान के खर्च जोड़ना';

  @override
  String get jobReportsHint => 'बिक्री और मुनाफ़ा देखना';

  @override
  String staffPersonCan(String name) {
    return '$name क्या कर सकते हैं?';
  }

  @override
  String get staffAllowAll => 'सब चुनें';

  @override
  String get staffLookUp => 'सारा स्टाफ़ सामान और ग्राहक देख सकता है।';

  @override
  String get staffOwnerAllows => 'इससे ज़्यादा सिर्फ़ मालिक दे सकते हैं।';

  @override
  String get staffTabPeople => 'लोग';

  @override
  String get staffTabJobs => 'कौन क्या कर सकता है';

  @override
  String get staffOwnerAll => 'मालिक सब कुछ कर सकते हैं।';

  @override
  String get staffTapPerson => 'किसी का काम बदलने के लिए उनके नाम पर टैप करें।';

  @override
  String get staffLeave => 'इस पेज पर किए बदलाव सेव नहीं हुए हैं।';

  @override
  String staffJobsSaved(String name) {
    return '$name के काम सेव हो गए';
  }

  @override
  String get adminCanAll =>
      'एडमिन स्टाफ़ के सारे काम कर सकते हैं, दुकान की सेटिंग्स बदल सकते हैं और स्टाफ़ जोड़ सकते हैं।';

  @override
  String get staffMakeAdmin => 'एडमिन बनाएँ';

  @override
  String staffMakeAdminTitle(String name) {
    return '$name को एडमिन बनाएँ?';
  }

  @override
  String get staffMakeStaff => 'स्टाफ़ बनाएँ';

  @override
  String staffMakeStaffTitle(String name) {
    return '$name को स्टाफ़ बनाएँ?';
  }

  @override
  String get staffMakeStaffBody =>
      'फिर वे सिर्फ़ बिल बना सकेंगे। उनके पेज पर आप और काम दे सकते हैं।';

  @override
  String get caFilesTitle => 'CA के लिए फ़ाइलें';

  @override
  String get caFilesHint => 'एक महीने का GST, बिक्री, खरीदारी और हिसाब';

  @override
  String get caFixTitle => 'भेजने से पहले ठीक करें';

  @override
  String get caFix => 'ठीक करें';

  @override
  String caNoHsn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम HSN कोड के बिना बिके',
      one: '1 आइटम HSN कोड के बिना बिका',
    );
    return '$_temp0';
  }

  @override
  String caNoGstin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सप्लायर बिलों में GSTIN नहीं है',
      one: '1 सप्लायर बिल में GSTIN नहीं है',
    );
    return '$_temp0';
  }

  @override
  String get caFixItems => 'बिना HSN कोड वाले आइटम';

  @override
  String get caFixSuppliers => 'बिना GSTIN वाले सप्लायर';

  @override
  String get caOneOff => 'बिल पर लिखा गया, इसलिए बदलने के लिए कोई आइटम नहीं है';

  @override
  String get caAllFixed => 'सब ठीक हो गया';

  @override
  String get caAllFixedHint => 'फ़ाइलों में नई जानकारी आएगी।';

  @override
  String get caMonthOpen =>
      'यह महीना अभी खत्म नहीं हुआ है। फ़ाइलों में आज तक का हिसाब है।';

  @override
  String get caGst => 'GST';

  @override
  String get caGstOff =>
      'GST फ़ाइलें रेगुलर GST स्कीम वाली दुकानों के लिए हैं। अपनी स्कीम More में Store Profile में चुनें।';

  @override
  String get caAccounts => 'हिसाब';

  @override
  String get caOptional => 'अगर CA मांगे';

  @override
  String get caGstSummary => 'GSTR-3B के लिए GST सारांश';

  @override
  String get caGstSummaryHint => 'Excel · बिक्री और खरीदारी पर टैक्स';

  @override
  String get caGstSummarySales => 'Excel · बिक्री पर टैक्स';

  @override
  String get caSales => 'बिक्री और वापसी';

  @override
  String caBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
      one: '1 बिल',
    );
    return '$_temp0';
  }

  @override
  String caReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count वापसी',
      one: '1 वापसी',
    );
    return '$_temp0';
  }

  @override
  String caPurchases(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सप्लायर बिल',
      one: '1 सप्लायर बिल',
    );
    return '$_temp0';
  }

  @override
  String caExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खर्चे',
      one: '1 खर्च',
    );
    return '$_temp0';
  }

  @override
  String get caMoney => 'पैसा आया और गया';

  @override
  String get caMoneyHint => 'Excel · कैश, UPI, कार्ड, बैंक';

  @override
  String get caBalances => 'लेना और देना';

  @override
  String get caBalancesHint => 'Excel · हर पार्टी का बकाया';

  @override
  String get caStock => 'महीने के आखिर का स्टॉक';

  @override
  String get caStockHint => 'Excel · आज की खरीद कीमत पर मूल्य';

  @override
  String get caAllBills => 'सभी बिल PDF में';

  @override
  String caAllBillsHint(String bills) {
    return 'बड़ी फ़ाइल · $bills';
  }

  @override
  String caShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें CA को भेजें',
      one: '1 फ़ाइल CA को भेजें',
    );
    return '$_temp0';
  }

  @override
  String get caPick => 'भेजने के लिए फ़ाइलें चुनें';

  @override
  String get caMaking => 'फ़ाइलें बन रही हैं…';

  @override
  String caFailed(String error) {
    return 'फ़ाइलें नहीं बन पाईं: $error';
  }

  @override
  String get caNoPurchases =>
      'सप्लायर के बिल और भुगतान शामिल नहीं हैं, क्योंकि खरीदारी आपके काम में नहीं है।';

  @override
  String get purReturnGstAuto => 'खाली छोड़ें तो बिल का GST लगेगा।';

  @override
  String get purReturnWorking => 'कुल रकम निकाल रहे हैं…';

  @override
  String get purReturnItemsValue => 'सामान की कीमत';

  @override
  String get purReturnDiscount => 'छूट और राउंड-ऑफ़';

  @override
  String get dayBookSuppliers => 'सप्लायर';

  @override
  String get dayBookSupplierPaid => 'सप्लायर को भुगतान';

  @override
  String get dayBookSupplierRefund => 'सप्लायर से रिफ़ंड';

  @override
  String get dayBookNoSuppliers =>
      'सप्लायर को दिए पैसे यहाँ नहीं गिने गए हैं, क्योंकि खरीदारी आपके काम में नहीं है।';

  @override
  String syncWaitingJob(int count, String job) {
    return '$count बदलाव सिंक होने बाकी। मालिक से कहें कि आपके लिए $job चालू करें।';
  }

  @override
  String syncAskOwner(String records, String job) {
    return '$records: मालिक से कहें कि आपके लिए $job चालू करें। तब तक ये इसी फ़ोन पर रहेंगे, फिर अपलोड होंगे।';
  }

  @override
  String get caCess =>
      'इस महीने के कुछ बिलों में सेस है। GSTR-1 फ़ाइल में सेस नहीं आता, इसलिए CA से इसे जोड़ने को कहें। GST सारांश में सेस दिखता है।';

  @override
  String get updateAskTitle => 'नया Storely तैयार है';

  @override
  String get updateMustTitle => 'Storely अपडेट करें';

  @override
  String get updateMustDetail =>
      'आप बिल बनाते रह सकते हैं। वे इस फ़ोन पर रहेंगे और अपडेट के बाद सिंक होंगे।';

  @override
  String get updateAction => 'अपडेट';

  @override
  String get updateLater => 'बाद में';

  @override
  String get updateKeepBilling => 'अभी बिल बनाते रहें';

  @override
  String get updateSyncPaused => 'फिर से सिंक करने के लिए Storely अपडेट करें';

  @override
  String get updateOpenFailed =>
      'Play Store नहीं खुला। उसे खोलकर Storely खोजें।';

  @override
  String get appMaintenance =>
      'Storely की मरम्मत चल रही है। आप बिल बनाते रह सकते हैं।';

  @override
  String get appNoticeClose => 'सूचना बंद करें';
}

/// The translations for Hindi, using the Latin script (`hi_Latn`).
class AppLocalizationsHiLatn extends AppLocalizationsHi {
  AppLocalizationsHiLatn() : super('hi_Latn');

  @override
  String get navHome => 'Home';

  @override
  String get navProducts => 'Items';

  @override
  String get navBills => 'Bills';

  @override
  String get billsTitle => 'Invoice aur Bills';

  @override
  String get navParties => 'Parties';

  @override
  String get navStore => 'Store';

  @override
  String get navScan => 'Scan';

  @override
  String get navStartABill => 'Bill shuru karein';

  @override
  String get navSpeakABill => 'Bolkar bill banayein';

  @override
  String get navComingSoon => 'Jald aa raha hai';

  @override
  String get navNewBillHint => 'Naya bill, aur options ke liye dabaye rakhein';

  @override
  String get navDraftWaiting => 'Ek draft bill baaki hai';

  @override
  String get addProduct => 'Item jodein';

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
  String get expenses => 'Kharche';

  @override
  String get unpaidBills => 'Unpaid bills';

  @override
  String get needsAttention => 'Dhyan dein';

  @override
  String get viewAll => 'Sab dekhein →';

  @override
  String get products => 'Items';

  @override
  String get searchItems => 'Item khojein...';

  @override
  String get notifications => 'Notifications';

  @override
  String get addItems => 'Items jodein';

  @override
  String get holdBill => 'Bill hold karein';

  @override
  String get discard => 'Hata dein';

  @override
  String get undo => 'Undo';

  @override
  String get customerName => 'Customer ka naam';

  @override
  String get discountPercent => 'Discount percent';

  @override
  String get amountReceived => 'Kitna payment mila';

  @override
  String get generateBill => 'Bill banayein';

  @override
  String get grandTotal => 'Kul total';

  @override
  String get items => 'Items';

  @override
  String get received => 'Mila';

  @override
  String get balance => 'Baaki';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get txnIdOptional => 'Transaction ID (optional)';

  @override
  String get billCreated => 'Bill ban gaya!';

  @override
  String get printReceipt => 'Receipt print karein';

  @override
  String get sharePdf => 'PDF share karein (WhatsApp, print…)';

  @override
  String get newBill => 'Naya bill';

  @override
  String get createBill => 'Bill banayein';

  @override
  String get noBillsYet => 'Abhi koi bill nahi';

  @override
  String get createFirstBill => 'Shuru karne ke liye pehla bill banayein';

  @override
  String get searchBills => 'Bill khojein...';

  @override
  String get active => 'Active';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get duplicateAsNew => 'Isse naya bill banayein';

  @override
  String get history => 'History';

  @override
  String get cancel => 'Cancel';

  @override
  String get edit => 'Edit';

  @override
  String get returnItems => 'Return';

  @override
  String get markPaid => 'Paid karein';

  @override
  String get markUnpaid => 'Unpaid karein';

  @override
  String get recordPayment => 'Payment likhein';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get print => 'Print';

  @override
  String get share => 'Share';

  @override
  String get viewProfit => 'Profit dekhein';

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
  String get waitingToSync => 'Phone par save hai · sync baaki';

  @override
  String get unit => 'Unit';

  @override
  String get optional => 'Optional';

  @override
  String get scanBarcode => 'Barcode scan karein';

  @override
  String get trackStock => 'Stock ka hisaab rakhein';

  @override
  String get save => 'Save';

  @override
  String get lowStock => 'Kam';

  @override
  String get outOfStock => 'Khatam';

  @override
  String get more => 'More';

  @override
  String get adjustStock => 'Stock badlein';

  @override
  String get delete => 'Delete';

  @override
  String get language => 'Bhasha';

  @override
  String itemCount(int count) {
    return '$count item';
  }

  @override
  String get allBillsPaid => 'Sab bills ka payment ho gaya!';

  @override
  String get walkIn => 'Walk-in';

  @override
  String get search => 'Khojein';

  @override
  String get createBillInvoice => 'Bill / Invoice banayein';

  @override
  String get billEntryCreated =>
      'Item khojne ya label scan karne ke liye Bill / Invoice banayein par tap karein.';

  @override
  String get billItemSearchHelp =>
      'Item ke naam, code, barcode, HSN ya category se khojein.';

  @override
  String get duplicateBill => 'Bill ki copy banayein';

  @override
  String get clear => 'Clear';

  @override
  String get total => 'Total';

  @override
  String get bill => 'Bill';

  @override
  String get keepBilling => 'Billing jaari rakhein';

  @override
  String get noItemsYet => 'Abhi koi item nahi joda';

  @override
  String get itemAdded => 'Item jud gaya!';

  @override
  String get addProductsFirst => 'Pehle items jodein';

  @override
  String get noMatchingProducts => 'Koi item nahi mila';

  @override
  String get heldBills => 'Hold kiye bills';

  @override
  String get noHeldBills => 'Koi bill hold par nahi';

  @override
  String get done => 'Ho gaya';

  @override
  String get searchItemsBtn => 'Item khojein';

  @override
  String heldCount(int count) {
    return 'Hold par ($count)';
  }

  @override
  String get customerGstin => 'Customer ka GSTIN';

  @override
  String get legalName => 'Business ka legal naam';

  @override
  String get tradeNameOpt => 'Trade name (optional)';

  @override
  String get businessAddress => 'Business ka pata';

  @override
  String get placeOfSupplyCode => 'Place of supply ka state code';

  @override
  String get startFresh => 'Nayi shuruaat';

  @override
  String get shopName => 'Dukaan ka naam';

  @override
  String get required => 'Zaroori';

  @override
  String get continueLabel => 'Aage badhein';

  @override
  String get addSampleProducts => 'Kuch sample items jodein';

  @override
  String get sampleProductsHint =>
      'Turant billing try karein. Inhe kabhi bhi delete kar sakte hain.';

  @override
  String get bsTitle => 'Invoice design aur number';

  @override
  String get bsSave => 'Invoice settings save karein';

  @override
  String get bsSaving => 'Save ho raha hai...';

  @override
  String get bsPreview => 'Preview';

  @override
  String get bsFullScreen => 'Full screen';

  @override
  String get bsPreviewUnavailable => 'Preview nahi dikh raha';

  @override
  String bsPageOf(int page, int count) {
    return 'Page $page / $count';
  }

  @override
  String get bsDiscardTitle => 'Badlav hata dein?';

  @override
  String get bsDiscardBody => 'Invoice settings ke badlav abhi save nahi hue.';

  @override
  String get bsKeepEditing => 'Edit jaari rakhein';

  @override
  String get bsImageTooLarge => 'Image 400 KB se chhoti honi chahiye';

  @override
  String get bsDesign => 'Design';

  @override
  String get bsDesignHint => 'Paper aur invoice template';

  @override
  String get bsDesignThermalHint => 'Receipt printer ka roll aur receipt style';

  @override
  String get bsPaperA4 => 'A4';

  @override
  String get bsPaperA5 => 'A5';

  @override
  String get bsPaperThermal => 'Thermal';

  @override
  String get bsRollWidth => 'Roll ki width';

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
  String get bsColorHexProblem => '6 hex digits likhein, jaise 1F3A5F';

  @override
  String get bsColorHue => 'Hue';

  @override
  String get bsColorUse => 'Yeh colour lagayein';

  @override
  String get bsInvoiceNumbering => 'Invoice number';

  @override
  String get bsNextInvoice => 'Agla invoice';

  @override
  String get bsPrefix => 'Prefix';

  @override
  String get bsPrefixChars => 'Sirf letters, numbers aur \"-\" likhein';

  @override
  String get bsNextNumber => 'Agla number';

  @override
  String get bsNextNumberProblem =>
      'Agla invoice number 1 ya usse zyada hona chahiye';

  @override
  String get bsResetYearly => 'Har financial year mein reset karein';

  @override
  String get bsResetYearlyHint => '1 April ko number phir 1 se shuru hote hain';

  @override
  String bsCustomPattern(String pattern) {
    return 'Custom pattern laga hai: $pattern. Ise Advanced mein badlein.';
  }

  @override
  String get bsUseSimpleFormat => 'Simple format lagayein';

  @override
  String get bsAdvanced => 'Advanced';

  @override
  String get bsAdvancedHint => 'Pattern, digits, reset aur series ka naam';

  @override
  String get bsSeriesName => 'Series ka naam';

  @override
  String get bsPattern => 'Bill number ka pattern';

  @override
  String bsPatternTokens(String tokens) {
    return 'Tokens: $tokens';
  }

  @override
  String get bsSequenceDigits => 'Number ke digits';

  @override
  String get bsReset => 'Reset';

  @override
  String get bsResetDaily => 'Roz';

  @override
  String get bsResetMonthly => 'Har mahine';

  @override
  String get bsResetFinancialYear => 'Financial year';

  @override
  String get bsResetNever => 'Kabhi nahi';

  @override
  String get bsDeviceNote =>
      'Doosre phone par number se pehle ek letter judta hai (INV/2627/B0001), taaki do phone ek hi number na dein. GST mein 16 characters tak chalte hain.';

  @override
  String get bsBusinessDetails => 'Business details';

  @override
  String get bsShopLogo => 'Dukaan ka logo';

  @override
  String get bsShopName => 'Dukaan ka naam';

  @override
  String get bsShopAddress => 'Dukaan ka pata';

  @override
  String get bsShopPhone => 'Dukaan ka phone';

  @override
  String get bsShopEmail => 'Dukaan ka email';

  @override
  String get bsShopGstin => 'Dukaan ka GSTIN';

  @override
  String get bsSignature => 'Signature';

  @override
  String get bsImageAdded => 'Image jud gayi';

  @override
  String get bsImageNone => 'Abhi koi image nahi';

  @override
  String get bsImageChoose => 'Image chunein';

  @override
  String get bsImageChange => 'Image badlein';

  @override
  String get bsImageRemove => 'Hatayein';

  @override
  String get bsPartyDetails => 'Party details';

  @override
  String get bsCustomerName => 'Customer ka naam';

  @override
  String get bsCustomerPhone => 'Customer ka phone';

  @override
  String get bsCustomerAddress => 'Customer ka pata';

  @override
  String get bsCustomerGstin => 'Customer ka GSTIN';

  @override
  String get bsLegalName => 'Business ka legal naam';

  @override
  String get bsTradeName => 'Trade name';

  @override
  String get bsCustomerPlaceOfSupply => 'Customer ka place of supply';

  @override
  String get bsInvoiceInfo => 'Invoice details';

  @override
  String get bsInvoiceNumber => 'Invoice number';

  @override
  String get bsInvoiceDate => 'Invoice ki date';

  @override
  String get bsInvoicePlaceOfSupply => 'Place of supply';

  @override
  String get bsSupplyType => 'Supply type';

  @override
  String get bsItemColumns => 'Item ke columns';

  @override
  String get bsColSerial => 'Serial number';

  @override
  String get bsColItemName => 'Item ka naam';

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
  String get bsTotalsTax => 'Total aur tax';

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
  String get bsGrandTotal => 'Kul total';

  @override
  String get bsGstBreakdown => 'GST breakdown';

  @override
  String get bsHsnSummary => 'HSN tax summary (GST bills)';

  @override
  String get bsAmountInWords => 'Amount shabdon mein';

  @override
  String get bsTaxInclusive => 'GST shaamil';

  @override
  String get bsTaxExclusive => 'GST alag';

  @override
  String get bsPayment => 'Payment';

  @override
  String get bsPaymentDetails => 'Payment details';

  @override
  String get bsPaymentDetailsHint => 'Paid, baaki aur payment ka tareeka';

  @override
  String get bsUpiQr => 'Unpaid bills par UPI QR';

  @override
  String get bsUpiQrHint => 'Baaki amount ke liye QR';

  @override
  String get bsUpiId => 'UPI ID';

  @override
  String get bsUpiProblem => 'UPI ID likhein, jaise shopname@okicici';

  @override
  String get bsBankDetails => 'Bank details (optional)';

  @override
  String get bsBankDetailsHint => 'A/c name, A/c no, IFSC, Bank';

  @override
  String get bsFooter => 'Footer';

  @override
  String get bsShowTitle => 'Invoice title dikhayein';

  @override
  String get bsInvoiceTitle => 'Invoice title';

  @override
  String get bsInvoiceTitleHint =>
      'TAX INVOICE rakhein: bill mein GST na ho to title apne aap BILL OF SUPPLY ya BILL ho jayega';

  @override
  String get bsShowFooter => 'Footer text dikhayein';

  @override
  String get bsFooterText => 'Footer text';

  @override
  String get bsTerms => 'Terms & conditions';

  @override
  String get bsTermsHint => 'jaise: Bika hua maal 7 din mein exchange hoga';

  @override
  String get bsPrint => 'Print';

  @override
  String get bsCopies => 'Copies';

  @override
  String get bsCopyLabels => 'Copies par label';

  @override
  String get bsCopyLabelsHint =>
      'Original for Recipient, Duplicate for Transporter, Triplicate for Supplier. 2 ya 3 copies print karne par dikhte hain.';

  @override
  String get ioButton => 'Invoice options';

  @override
  String get ioTitle => 'Invoice options';

  @override
  String get ioHint =>
      'Sirf is bill ke liye. Aapki saved invoice settings nahi badlengi.';

  @override
  String get ioPaper => 'Paper';

  @override
  String get ioDesign => 'Design';

  @override
  String get ioCopies => 'Copies';

  @override
  String get ioApply => 'Lagayein';

  @override
  String get ioUseSaved => 'Saved settings lagayein';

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
  String get printDialogAction => 'Print (A4/A5 printer ya PDF save)';

  @override
  String get printDialogHint => 'Android ka print dialog khulega';

  @override
  String get printDialogFailed =>
      'Print dialog nahi khula. Phir koshish karein.';

  @override
  String get prTitle => 'Receipt printer';

  @override
  String get prConnection => 'Connection';

  @override
  String get prConnectionHint =>
      'Yeh isi phone ka printer hai. Doosre phone par sync nahi hota.';

  @override
  String get prBluetooth => 'Bluetooth';

  @override
  String get prUsb => 'USB';

  @override
  String get prBluetoothHint =>
      'Pehle Android ki Bluetooth settings mein printer pair karein, phir yahan khojein.';

  @override
  String get prUsbHint =>
      'Printer ko USB OTG cable se jodkar on karein, phir yahan khojein.';

  @override
  String prPrintingTo(String name) {
    return '$name par print hoga';
  }

  @override
  String get prNotChosen => 'Koi printer nahi chuna';

  @override
  String get prFind => 'Printer khojein';

  @override
  String get prNoBluetooth =>
      'Koi paired printer nahi mila. Android ki Bluetooth settings mein printer pair karke phir koshish karein.';

  @override
  String get prNoUsb =>
      'USB printer nahi mila. OTG cable dekhein aur printer on karein.';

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
      'Invoice design aur number mein save hota hai, isliye har phone par ek hi style print hoga.';

  @override
  String get prStyleSaved => 'Receipt style save ho gaya.';

  @override
  String get prStyleFailed => 'Receipt style save nahi hua.';

  @override
  String get prTest => 'Test print';

  @override
  String get prTestSent => 'Test receipt bhej di.';

  @override
  String get prForget => 'Printer hatayein';

  @override
  String get prUnreachable =>
      'Printer se connection nahi hua. Phir koshish karein.';

  @override
  String get homeLoadFailed => 'Home load nahi hua';

  @override
  String get billsLoadFailed => 'Bills load nahi hue';

  @override
  String get billDetailLoadFailed => 'Bill details load nahi hui';

  @override
  String get genericLoadFailed => 'Yeh load nahi hua';

  @override
  String get tryAgainMessage => 'Aapka data safe hai. Phir koshish karein.';

  @override
  String get retry => 'Phir koshish karein';

  @override
  String get details => 'Details';

  @override
  String get close => 'Band karein';

  @override
  String get actionFailed => 'Kuch gadbad hui. Phir koshish karein.';

  @override
  String get loadMore => 'Aur dikhayein';

  @override
  String get noMatchingBills => 'Is khoj se koi bill nahi mila';

  @override
  String get noCancelledBills => 'Koi cancelled bill nahi';

  @override
  String get today => 'Aaj';

  @override
  String get yesterday => 'Kal';

  @override
  String get unpaidBillsSummary => 'Unpaid bills ka summary';

  @override
  String pendingBillsCount(int count) {
    return '$count bill baaki';
  }

  @override
  String get dueByCustomer => 'Customer ke hisaab se baaki';

  @override
  String get payments => 'Payments';

  @override
  String get paymentMethod => 'Payment ka tareeka';

  @override
  String get cardPayment => 'Card';

  @override
  String get creditPayment => 'Udhaar';

  @override
  String get mixedPayment => 'Mixed payment';

  @override
  String get bankPayment => 'Bank transfer';

  @override
  String get howWasBillPaid => 'Is bill ka payment kaise hua?';

  @override
  String get markUnpaidQuestion => 'Unpaid mark karein?';

  @override
  String markUnpaidWarning(String amount) {
    return 'Is bill ke sab likhe hue payments ($amount) hat jayenge. Galti theek karne ke liye hi karein.';
  }

  @override
  String get keepPaid => 'Paid rehne dein';

  @override
  String get transactionId => 'Transaction ID';

  @override
  String get billPrintFailed => 'Print nahi hua. Phir koshish karein.';

  @override
  String billCancelledOn(String date) {
    return '$date ko cancel hua';
  }

  @override
  String billCancelReason(String reason) {
    return 'Wajah: $reason';
  }

  @override
  String get cancelBill => 'Bill cancel karein';

  @override
  String cancelBillQuestion(String billNumber) {
    return '$billNumber cancel karein? Stock aur customer ka hisaab wapas ho jayega.';
  }

  @override
  String get keepBill => 'Bill rehne dein';

  @override
  String get cancelReasonLabel => 'Wajah';

  @override
  String get correctionRequired => 'Sudhaar zaroori hai';

  @override
  String againstInvoice(String billNumber) {
    return '$billNumber ke against';
  }

  @override
  String creditNoteIssued(String billNumber) {
    return 'Credit note $billNumber ban gaya';
  }

  @override
  String get buyerDetailsUpdated => 'Buyer details badal gayi';

  @override
  String get whatsappOpenFailed => 'WhatsApp nahi khula';

  @override
  String get cessAmount => 'Cess';

  @override
  String get skip => 'Skip';

  @override
  String get editBuyerDetails => 'Buyer details badlein';

  @override
  String get editBuyerDetailsHint =>
      'Sirf buyer details badal sakte hain. Items, amount aur GST lock rehte hain.';

  @override
  String get billNotesOptional => 'Notes (optional)';

  @override
  String get storeShopProfile => 'Store Profile';

  @override
  String get storeNoShopName => 'Dukaan ka naam nahi hai';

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
  String get storeGstUnregistered => 'Registered nahi';

  @override
  String get storeGstRegularHint =>
      'Bills TAX INVOICE hote hain, CGST/SGST ya IGST ke saath';

  @override
  String get storeGstCompositionHint =>
      'Bills BILL OF SUPPLY hote hain, bina tax ke. Kharid ka GST cost mein judta hai';

  @override
  String get storeGstUnregisteredHint =>
      'Bills par GST nahi dikhta. Kharid ka GST cost mein judta hai';

  @override
  String get storeGstinRequired =>
      'Dukaan ko GST registered karne ke liye GSTIN jodein';

  @override
  String get storeGstinFirst => 'Pehle upar GSTIN jodein';

  @override
  String get storeInvalidEmail => 'Email sahi nahi hai';

  @override
  String get storeSaveShop => 'Save';

  @override
  String get storeTaxPricing => 'Tax aur pricing';

  @override
  String get storeCategories => 'Categories';

  @override
  String get storePurchases => 'Kharid';

  @override
  String get storeLowStock => 'Low-stock alert';

  @override
  String get storeMinimumStock => 'Minimum stock';

  @override
  String get storeStockUnits => 'units';

  @override
  String get storeInvalidThreshold =>
      '0 se 999999999 tak ka number likhein, decimal ke baad 4 ank tak';

  @override
  String get storeAudit => 'Activity aur audit';

  @override
  String get storeBackup => 'Backup aur restore';

  @override
  String get storeAppSettings => 'App settings';

  @override
  String get storeAppearanceLanguage => 'Theme aur bhasha';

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
  String get storeLockActiveHint => 'Fingerprint ya phone lock zaroori hai.';

  @override
  String get storeLockInactiveHint =>
      'Fingerprint, PIN, pattern ya passcode lagayein.';

  @override
  String get storeLockSetup =>
      'Pehle phone mein PIN, pattern, password ya fingerprint set karein.';

  @override
  String get storeLockEnable =>
      'Storely App Lock on karne ke liye phone lock confirm karein';

  @override
  String get storeLockDisable =>
      'Storely App Lock off karne ke liye phone lock confirm karein';

  @override
  String get storeLockVerifyFailed =>
      'Phone lock verify nahi hua. Phir koshish karein.';

  @override
  String get storeAccount => 'Account';

  @override
  String get storeSignIn => 'Log in';

  @override
  String get storeSignInHint => 'Data ke backup aur sync ke liye log in karein';

  @override
  String get storeCloudSync => 'Cloud Backup aur Sync';

  @override
  String get storeSyncing => 'Sync ho raha hai…';

  @override
  String storeSyncLast(String time) {
    return 'Pichla sync $time';
  }

  @override
  String storeSyncPending(int count) {
    return '$count baaki';
  }

  @override
  String storeSyncConflicts(int count) {
    return '$count sync nahi hue';
  }

  @override
  String get storeSyncNow => 'Abhi sync karne ke liye tap karein';

  @override
  String get storeFreePlanFull => 'Free plan full';

  @override
  String get storeOtherPhone => 'Doosra phone';

  @override
  String storeSyncHeldBack(int count) {
    return '$count sirf isi phone par';
  }

  @override
  String get storeMembers => 'Staff';

  @override
  String get storeReportProblem => 'Problem report karein';

  @override
  String get storeReportProblemHint =>
      'App details aur haal ke errors support ko bhejein';

  @override
  String get storeReportNote => 'Kya hua? (optional)';

  @override
  String get storeReportPrivacy =>
      'Report mein app version, Android version, records ki ginti, sync status, conflicts aur haal ke error logs hote hain. Storely jaan-boojhkar customer list ya bills nahi jodta, phir bhi share karne se pehle report dekh lein, kyunki error text mein kabhi-kabhi kisi failed record ki details aa sakti hain.';

  @override
  String get storeShareReport => 'Report share karein';

  @override
  String get storePrivacy => 'Privacy policy';

  @override
  String get storeAbout => 'App ke baare mein';

  @override
  String get storeSearch => 'Settings khojein';

  @override
  String get storeClearSearch => 'Settings ki khoj clear karein';

  @override
  String get storeNoMatches => 'Koi setting nahi mili';

  @override
  String get storeScopeChanged =>
      'Dukaan badal gayi. Settings phir se khojein.';

  @override
  String get storeHelp => 'Store Help';

  @override
  String get storeHelpIntro =>
      'Items, bills aur sync ke business rules More mein set hote hain.';

  @override
  String get storeHelpSetup => 'Roz ke kaam se pehle';

  @override
  String get storeHelpProfile =>
      'Pehle Store Profile bharein, taaki bills par sahi business details aayein.';

  @override
  String get storeHelpSuppliers =>
      'Supplier ke hisaab se stock history ke liye kharid se pehle Parties mein suppliers jodein.';

  @override
  String get storeHelpPricing =>
      'Category ka GST aur units set karne ke liye Tax aur pricing kholein.';

  @override
  String get storeHelpSettings => 'Settings';

  @override
  String get storeHelpInvoice =>
      'Invoice number, logo, signature, footer aur bill par dikhne wali details Invoice design aur number mein set hoti hain.';

  @override
  String get storeHelpStock =>
      'Stock kitna kam hone par alert aaye, yeh Low-stock alert mein set hota hai.';

  @override
  String get storeHelpSync =>
      'Cloud Sync optional hai. Ise sirf dukaan ke owner ya admin set karein.';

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
  String get helpGotIt => 'Samajh gaye';

  @override
  String get billsHelp => 'Bills Help';

  @override
  String get billsHelpIntro =>
      'Har bill mein sale ka record, payment status aur print hone wala invoice ek saath rehta hai.';

  @override
  String get billsHelpCreate => 'Bill banana';

  @override
  String get billsHelpEntry =>
      'Item khojne ya label scan karne ke liye Bill / Invoice banayein par tap karein.';

  @override
  String get billsHelpDraft =>
      'Bill banayein dabane tak billing screen ek draft hai, jise badal sakte hain.';

  @override
  String get billsHelpPrices =>
      'Bill mein us samay ka price save hota hai, isliye baad mein price badalne par purane bills nahi badalte.';

  @override
  String get billsHelpSettings =>
      'Invoice title, number, logo, signature aur dikhne wali details More ke Invoice design aur number mein set hoti hain.';

  @override
  String get billsHelpAfter => 'Save karne ke baad';

  @override
  String get billsHelpLocked =>
      'Final bill ke amount, GST, items aur customer details waise hi rehte hain.';

  @override
  String get billsHelpCorrection =>
      'Galti ho to wajah likhkar purana bill cancel karein aur uski copy se naya bill banayein.';

  @override
  String get billsHelpPayment =>
      'Unpaid aur partial bills mein Payment likhein se payment jod sakte hain.';

  @override
  String get billsHelpPdf =>
      'PDF share karne par saved bill se print hone wala invoice banta hai.';

  @override
  String get billsHelpWhatsApp =>
      'WhatsApp par bill PDF mein jata hai. Chat WhatsApp mein chunein.';

  @override
  String get booked => 'Kul bikri';

  @override
  String get collected => 'Payment mila';

  @override
  String get homeSevenDays => '7 din';

  @override
  String get homeWeek => 'Hafta';

  @override
  String get homeMonth => 'Mahina';

  @override
  String get homeGrossProfit => 'Gross profit';

  @override
  String get paymentUpi => 'UPI';

  @override
  String get homeOtherPayments => 'Anya';

  @override
  String get homeSales => 'Bikri';

  @override
  String homeBillCount(int count) {
    return '$count bill';
  }

  @override
  String get homeVsYesterday => 'kal ke mukable';

  @override
  String get homeVsPrevious7Days => 'pichle 7 din ke mukable';

  @override
  String get homeVsLastMonth => 'pichle mahine ke inhi dino se';

  @override
  String homeChangeUp(int percent) {
    return '$percent percent zyada';
  }

  @override
  String homeChangeDown(int percent) {
    return '$percent percent kam';
  }

  @override
  String get homeMoneyReceived => 'Paise mile';

  @override
  String get homeNotYetPaid => 'Payment baaki';

  @override
  String get homeSwitchShopHint =>
      'Dukaan badlein ya apne sab business dekhein';

  @override
  String get homeMoreOptions => 'Aur options';

  @override
  String get homeBackupSync => 'Backup aur sync';

  @override
  String get homeShopSettings => 'Dukaan ki settings';

  @override
  String get homeQaRecordPayment => 'Invoices';

  @override
  String get homeQaAddItem => 'Item jodein';

  @override
  String get homeQaAddItemHint => 'Naam, price aur stock';

  @override
  String get homeQaDayBook => 'Day book';

  @override
  String get homeQaBarcodeLabels => 'Labels';

  @override
  String get homeLatestBills => 'Naye bills';

  @override
  String get homeNoBillsYet => 'Abhi koi bill nahi. Naye bills yahan dikhenge.';

  @override
  String get homeWalkInCustomer => 'Walk-in customer';

  @override
  String get homeAssistTitle => 'Aap boliye, bill taiyaar';

  @override
  String get homeAssistExample1 => '“Ramesh ke liye 2 aloo”';

  @override
  String get homeAssistExample2 => '“1 kilo chawal”';

  @override
  String get homeAssistExample3 => '“Do packet doodh”';

  @override
  String get homeAssistLabel => 'Bolkar bill shuru karein';

  @override
  String get homeStorelyAi => 'Storely AI';

  @override
  String get homePreview => 'Preview';

  @override
  String get homeAssistPreviewLabel =>
      'Storely AI: bolkar ya likhkar bill banayein. Preview';

  @override
  String get homeHideBanner => 'Chhupayein';

  @override
  String get bannerHidden => 'Banner chhipa diya.';

  @override
  String get bannerPhotoTitle => 'Photo se supplier ka bill jodein';

  @override
  String get bannerPhotoAction => 'Bill scan karein';

  @override
  String get bannerAskTitle => 'Apni dukaan ke baare mein poochhein';

  @override
  String get bannerAskAction => '“Kisse paise lene hain?”';

  @override
  String get bannerPremiumTitle => 'Har bill safe rakhein';

  @override
  String get bannerStaffLabel => 'Aapka staff';

  @override
  String get bannerStaffTitle => 'Staff ko bhi bill banane dein';

  @override
  String get bannerStaffAction => 'Staff jodein';

  @override
  String get homeYourBusinesses => 'Aapke business';

  @override
  String get homeAddBusiness => 'Business jodein';

  @override
  String get homeAddBusinessHint => 'Isi phone se doosri dukaan bhi chalayein';

  @override
  String get homeMenuTitle => 'Home';

  @override
  String get homeShopSettingsHint => 'Naam, pata, GST';

  @override
  String get homeSyncOff => 'Backup ke liye log in karein';

  @override
  String get homeSyncing => 'Sync ho raha hai…';

  @override
  String get homeSyncProblem => 'Sync mein problem. Dekhne ke liye tap karein';

  @override
  String homeSyncWaiting(int count) {
    return '$count badlav sync hona baaki';
  }

  @override
  String get homeSyncAllSynced => 'Sab sync ho gaya';

  @override
  String get homeShareBill => 'Bill share karein';

  @override
  String shareNamedBill(String number) {
    return '$number share karein';
  }

  @override
  String get shareInvoice => 'Invoice share karein';

  @override
  String get shareAsPdf => 'PDF share karein';

  @override
  String get shareAsImage => 'Image share karein (WhatsApp ke liye)';

  @override
  String sharePaperFormat(String paper) {
    return 'Paper: $paper';
  }

  @override
  String get billFilters => 'Filters';

  @override
  String get billDateRange => 'Bill ki date';

  @override
  String get billThisMonth => 'Is mahine';

  @override
  String get billCustomDates => 'Custom';

  @override
  String get billAllDates => 'Sab dates';

  @override
  String get billPaymentStatus => 'Payment status';

  @override
  String get billAllStatuses => 'Sab';

  @override
  String get billAllMethods => 'Koi bhi tareeka';

  @override
  String get noBillsMatchFilters => 'In filters se koi bill nahi mila';

  @override
  String billDayTotals(String date, int count, String total) {
    return '$date · $count bill · $total';
  }

  @override
  String billFiltersCount(int count) {
    return 'Filters · $count active';
  }

  @override
  String get billEnterAmount => 'Total amount';

  @override
  String get billAmountNeeded => 'Total amount likhein ya item jodein';

  @override
  String get billAmountTooLarge => 'Yeh amount bahut bada hai';

  @override
  String get billAddItemOptional => 'Item jodein (optional)';

  @override
  String get searchBillItemHint => 'Naam, code ya barcode se item khojein';

  @override
  String get searchOrAddParty => 'Party khojein ya jodein';

  @override
  String get walkInCash => 'Walk-in / Cash';

  @override
  String get saveAndNewBill => 'Save aur naya';

  @override
  String get addBillItem => 'ADD';

  @override
  String get enterBillAmount => 'Sirf amount likhein';

  @override
  String get billSaleDescription => 'Bikri';

  @override
  String get billAmount => 'Amount (₹)';

  @override
  String get saleDescriptionOptional => 'Description (optional)';

  @override
  String get saveToMyItems => 'Mere items mein save karein';

  @override
  String get billItemName => 'Item ka naam';

  @override
  String get billUnitPrice => 'Ek unit ka price';

  @override
  String get billOpeningStock => 'Shuruaati stock';

  @override
  String get billItemCost => 'Cost';

  @override
  String get billItemBarcode => 'Barcode';

  @override
  String get billItemMore => 'Aur';

  @override
  String get billNotes => 'Notes';

  @override
  String get billDateLabel => 'Bill ki date';

  @override
  String get billToday => 'Aaj';

  @override
  String get billEditDetails => 'Sirf is bill ke liye badlein';

  @override
  String get billItemInvalid => 'Naam aur sahi amount likhein.';

  @override
  String get billItemOptionalInvalid =>
      'Cost aur shuruaati stock check karein.';

  @override
  String get billCustomAdminOnly =>
      'List ke bahar ke items sirf owner ya admin bill kar sakte hain.';

  @override
  String get billSaveAnotherSuccess => 'Bill save ho gaya';

  @override
  String get billItemCreationError => 'Yeh item nahi juda.';

  @override
  String get billSearchFailed => 'Khoj nahi ho saki. Phir koshish karein.';

  @override
  String get billEdit => 'Edit';

  @override
  String get billNoItemAccess =>
      'Naye items sirf owner ya admin jod sakte hain.';

  @override
  String get billAddNewParty => 'Naya customer jodein';

  @override
  String get billUseForThisBill => 'Is bill mein lagayein';

  @override
  String get billNameRequired => 'Naam likhein';

  @override
  String get billPartyBalance => 'Baaki';

  @override
  String get billNoPartyMatches => 'Koi party nahi mili';

  @override
  String get billBack => 'Wapas';

  @override
  String get billPaymentDetails => 'Payment details';

  @override
  String get billFeeDiscount => 'Discount';

  @override
  String get billPartyPhone => 'Phone (optional)';

  @override
  String billAddItemQuery(String query) {
    return '“$query” ko naya item banayein';
  }

  @override
  String billCheckoutItems(int count) {
    return 'Items ($count)';
  }

  @override
  String billFooterItemCount(int count) {
    return '$count item';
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
  String get billPaidInFull => 'Poora payment mila';

  @override
  String get billCheckoutInvalidItem =>
      'Sahi price, quantity aur discount likhein.';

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
  String get billCashReceived => 'Cash mila';

  @override
  String get billGstTaxPreview => 'GST';

  @override
  String get billPriceMode => 'Tax mode';

  @override
  String get billReviewPayment => 'Check aur payment';

  @override
  String get billPaymentSection => 'Payment';

  @override
  String get billPartCredit => 'Thoda udhaar';

  @override
  String get billOnCredit => 'Udhaar par';

  @override
  String billCreditNotice(String amount, String customer) {
    return 'Poora $amount $customer ke udhaar mein judega.';
  }

  @override
  String get billLineTaxDefault => 'Bill jaisa';

  @override
  String get billLineInclusive => 'Shaamil';

  @override
  String get billLineExclusive => 'Alag';

  @override
  String billLineCustomerPrice(String customer) {
    return '$customer ke liye price';
  }

  @override
  String billLineRegularPrice(String price) {
    return 'Normal price $price. Wahi rakhna ho to khaali chhodein.';
  }

  @override
  String get billApply => 'Lagayein';

  @override
  String billPickerStock(String qty) {
    return 'Stock: $qty';
  }

  @override
  String get spLogo => 'Logo';

  @override
  String get spUploadLogo => 'Logo upload karein';

  @override
  String get spChangeLogo => 'Logo badlein';

  @override
  String get spRemoveLogo => 'Logo hatayein';

  @override
  String get spContact => 'Contact';

  @override
  String get spTax => 'GST aur tax';

  @override
  String get spAddress => 'Business ka pata';

  @override
  String get spBusiness => 'Business';

  @override
  String get spMoreDetails => 'Aur details';

  @override
  String get spMoreDetailsHint =>
      'MSME number ya website jaisi details jodein. Yeh aapke profile ke saath save hoti hain.';

  @override
  String get spPan => 'PAN';

  @override
  String get spInvalidPan => 'PAN galat lag raha hai (jaise ABCDE1234F)';

  @override
  String get spInvalidGstin =>
      'GSTIN galat lag raha hai (jaise 22AAAAA0000A1Z5)';

  @override
  String get spPanFromGstin => 'PAN GSTIN se bhar gaya';

  @override
  String get spStreet => 'Gali, building, area';

  @override
  String get spCity => 'Shehar';

  @override
  String get spPincode => 'Pincode';

  @override
  String get spInvalidPincode => 'Pincode 6 digits ka hona chahiye';

  @override
  String get spState => 'State';

  @override
  String get spBusinessType => 'Business type';

  @override
  String get spIndustry => 'Industry type';

  @override
  String get spIndustryNone => 'Set nahi hai';

  @override
  String get spTdsTcs => 'TDS / TCS';

  @override
  String get spTds => 'TDS (tax deducted at source)';

  @override
  String get spTcs => 'TCS (tax collected at source)';

  @override
  String get spTdsTcsHint =>
      'Profile mein save hai. Bills aur payments mein TDS/TCS jodna jald aa raha hai.';

  @override
  String get spDetailName => 'Naam';

  @override
  String get spDetailValue => 'Value';

  @override
  String get spAddDetail => 'Detail jodein';

  @override
  String get spRemoveDetail => 'Hatayein';

  @override
  String get spDiscardTitle => 'Badlav hata dein?';

  @override
  String get spDiscardBody => 'Store profile ke badlav save nahi hue.';

  @override
  String get spDiscard => 'Hata dein';

  @override
  String get spKeepEditing => 'Edit jaari rakhein';

  @override
  String get spSaved => 'Store profile save ho gaya';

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
  String get indMobile => 'Mobile aur accessories';

  @override
  String get indHardware => 'Hardware aur tools';

  @override
  String get indClothing => 'Kapde aur garments';

  @override
  String get indFootwear => 'Footwear';

  @override
  String get indPharmacy => 'Pharmacy / Medical';

  @override
  String get indCosmetics => 'Cosmetics aur beauty';

  @override
  String get indStationery => 'Books aur stationery';

  @override
  String get indFurniture => 'Furniture aur home';

  @override
  String get indFood => 'Restaurant aur food';

  @override
  String get indJewellery => 'Jewellery';

  @override
  String get indAuto => 'Automobile aur parts';

  @override
  String get indOther => 'Anya';

  @override
  String get storeGroupSettings => 'Settings';

  @override
  String get storePremium => 'Storely Premium';

  @override
  String get storeHelpSupport => 'Help aur support';

  @override
  String get storeHelpGuide => 'Store guide';

  @override
  String get storeSyncFailedShort => 'Sync fail hua';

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
      'Aapke chune hue samay par isi phone par reminder aata hai. Numbers har baar app kholne par update hote hain.';

  @override
  String get remDailySales => 'Roz ki bikri ka summary';

  @override
  String get remDailySalesHint =>
      'Aaj ki bikri aur payments dekhne ka reminder';

  @override
  String get remDues => 'Payment lena baaki';

  @override
  String get remDuesHint => 'Jin customers se paise lene baaki hain';

  @override
  String get remLowStock => 'Kam stock';

  @override
  String get remLowStockHint =>
      'Low-stock alert jitne ya usse kam stock wale items';

  @override
  String get remTime => 'Samay';

  @override
  String get remPermissionDenied =>
      'Reminder paane ke liye phone settings mein Storely ke notifications allow karein.';

  @override
  String get remSaveFailed => 'Reminder set nahi hua. Phir koshish karein.';

  @override
  String get remSalesTitle => 'Aaj ki bikri';

  @override
  String get remSalesBody =>
      'Aaj ki bikri aur mile hue payments dekhne ke liye tap karein.';

  @override
  String remDuesBody(int count, String amount) {
    return '$count customer se $amount lena baaki hai.';
  }

  @override
  String remDuesBodyPrivate(int count) {
    return '$count customer se paise lene baaki hain.';
  }

  @override
  String remLowStockBody(int count) {
    return '$count item ka stock kam hai.';
  }

  @override
  String get remChannel => 'Store reminders';

  @override
  String get remChannelHint => 'Roz ki bikri, payment lena baaki aur kam stock';

  @override
  String get remExactTitle => 'Theek samay par yaad dilayein';

  @override
  String get remExactHint =>
      'Iske bina Android reminder ek ghante tak late bhej sakta hai.';

  @override
  String get remExactAllow => 'Allow karein';

  @override
  String get hsnSearchTitle => 'HSN / SAC khojein';

  @override
  String get hsnSearchTooltip => 'HSN/SAC code khojein';

  @override
  String get hsnSearchHint =>
      'Code ya item ka naam, jaise chawal, shoes ya 1006';

  @override
  String get hsnSearchEmpty =>
      'Code ya item ka naam likhein, English ya Hindi mein.';

  @override
  String get hsnNoResults => 'Koi code nahi mila. Kam ya aasan shabd likhein.';

  @override
  String get hsnUnavailable =>
      'Storely ke is version mein HSN list abhi nahi hai. Code khud likhein.';

  @override
  String get hsnLoadFailed => 'HSN list nahi khuli. Code khud likhein.';

  @override
  String get hsnRatesTitle => 'GST rate ke sujhav';

  @override
  String get hsnNoRates =>
      'Is code ke liye rate ka sujhav nahi hai. GST khud set karein.';

  @override
  String get hsnUseCodeOnly => 'Sirf code lagayein';

  @override
  String hsnUseRate(String rate) {
    return '$rate% GST lagayein';
  }

  @override
  String get hsnRateNotAllowed =>
      'Is rate par Storely mein abhi bill nahi banta';

  @override
  String get hsnBackToResults => 'Results par wapas';

  @override
  String hsnAsOf(String date) {
    return '$date ke rates. Sirf sujhav hain: apne CA se check karein.';
  }

  @override
  String hsnUnder(String code, String description) {
    return '$code ke andar: $description';
  }

  @override
  String hsnCodesAsOf(String date) {
    return '$date ki HSN/SAC list. GST rate ke sujhav abhi nahi hain: rates apne CA se check karein.';
  }

  @override
  String get hsnExempt => 'Tax exempt (nil GST)';

  @override
  String get hsnExemptShort => 'Exempt';

  @override
  String get hsnUseExempt => 'Tax exempt mark karein';

  @override
  String hsnTaxHint(String code, String date) {
    return '$code ke liye sujhav ($date ke rates). Bill banane se pehle check karein.';
  }

  @override
  String get hsnOffline =>
      'Internet nahi hai. HSN list download karne ke liye ek baar connect karein (lagbhag 0.5 MB); uske baad offline bhi chalegi. Code khud bhi likh sakte hain.';

  @override
  String get decreaseQuantity => 'Quantity ghatayein';

  @override
  String get increaseQuantity => 'Quantity badhayein';

  @override
  String get clearSearch => 'Khoj clear karein';

  @override
  String get homeBusinessNamePlaceholder => 'Business ka naam';

  @override
  String get homeNameShopTitle => 'Dukaan ka naam rakhein';

  @override
  String get homeNameShopDetail =>
      'Yeh har bill ke upar chhapta hai. Ise kabhi bhi badal sakte hain.';

  @override
  String get homeNameShopAction => 'Dukaan ka naam jodein';

  @override
  String get homeFirstBillTitle => 'Apna pehla bill banayein';

  @override
  String get homeFirstBillDetail =>
      'Items chunein, payment lein, phir bill share ya print karein.';

  @override
  String get onboardLanguageTitle => 'Apni bhasha chunein';

  @override
  String get onboardLanguageHint =>
      'Choose your language. Ise baad mein More → App settings mein badal sakte hain.';

  @override
  String get loginSubtitle =>
      'Billing shuru karne ke liye log in karein. Bills phone par rehte hain aur offline bhi chalte hain.';

  @override
  String get loginWithGoogle => 'Google se aage badhein';

  @override
  String get loginJoinBusiness => 'Business se judein';

  @override
  String get loginNotAvailable => 'App ke is build mein login set up nahi hai.';

  @override
  String get loginGoogleUnavailable =>
      'Is phone par Google login nahi chala. Google Play services check karke phir koshish karein.';

  @override
  String get loginFailed =>
      'Log in nahi hua. Internet check karke phir koshish karein.';

  @override
  String get joinBusinessTitle => 'Staff ban kar business se judein';

  @override
  String get joinBusinessStep1 =>
      'Owner se kahein ki More → Staff se aapke Gmail address ko invite karein.';

  @override
  String get joinBusinessStep2 =>
      'Phir yahan usi Google account se aage badhein. Aap apne aap unke business se jud jayenge.';

  @override
  String get joinNoInviteTitle => 'Abhi koi invitation nahi';

  @override
  String joinNoInviteBody(String email) {
    return '$email ke liye koi invitation nahi hai. Owner se kahein ki More → Staff se is Gmail address ko invite karein, phir koshish karein.';
  }

  @override
  String get joinTryAgain => 'Phir koshish karein';

  @override
  String get joinStillNoInvite =>
      'Is address ke liye abhi bhi koi invitation nahi.';

  @override
  String get joinUseAnotherAccount => 'Doosra Google account lagayein';

  @override
  String get joinStartOwnBusiness => 'Apna business shuru karein';

  @override
  String get inviteEmailLabel => 'Gmail address';

  @override
  String get inviteEmailHint =>
      'Is address se Google login karne par woh jud jayenge.';

  @override
  String get deleteAccount => 'Account delete karein';

  @override
  String get deleteAccountTitle => 'Apna account delete karein?';

  @override
  String get deleteAccountBody =>
      'Aapka Storely account hamesha ke liye delete ho jayega, aur un business ki cloud copy bhi jinme aap akele member hain. Is phone ke bills aur items rahenge. Yeh wapas nahi ho sakta.';

  @override
  String get deleteAccountConfirm => 'Delete';

  @override
  String get deleteAccountPassword => 'Apna password likhein';

  @override
  String get deleteAccountCode => 'Authenticator app ka code likhein';

  @override
  String get deleteAccountDone => 'Aapka account delete ho gaya';

  @override
  String get bizTitle => 'Businesses';

  @override
  String get bizYours => 'Aapke business';

  @override
  String get bizOpenNow => 'Khula hai';

  @override
  String get bizNotOnPhone => 'Kholne par download hoga (internet chahiye)';

  @override
  String get bizOffline =>
      'Offline: is phone ke business dikh rahe hain. Sab business aur invitations dekhne ke liye internet se connect karein.';

  @override
  String get bizAdd => 'Business jodein';

  @override
  String bizUsed(int used, int limit) {
    return '$limit mein se $used business';
  }

  @override
  String get bizNameLabel => 'Business ka naam';

  @override
  String get bizNeedsPremiumTitle => 'Ek aur business ke liye Premium chahiye';

  @override
  String bizNeedsPremiumBody(int limit) {
    return 'Premium aapke account ke liye hai aur aapke sab business par chalta hai. Premium mein $limit business tak rakh sakte hain.';
  }

  @override
  String get bizLimitTitle => 'Business ki limit poori';

  @override
  String bizLimitBody(int limit) {
    return 'Aapke account mein pehle se $limit business hain. Premium mein itne hi rakh sakte hain.';
  }

  @override
  String get bizNeedsInternet =>
      'Business jodne ya download karne ke liye internet se connect karein.';

  @override
  String get bizJoin => 'Business se judein';

  @override
  String get bizJoinButton => 'Judein';

  @override
  String get bizNoInvites =>
      'Koi invitation nahi. Owner se apne Google email par invite mangein, phir refresh ke liye neeche kheenchein.';

  @override
  String bizInvitedAs(String role) {
    return 'Invite: $role';
  }

  @override
  String get bizUnnamed => 'Ek business';

  @override
  String get bizPlanPremium => 'Premium';

  @override
  String get bizPlanFree => 'Free plan';

  @override
  String get bizPickTitle => 'Kaun sa business?';

  @override
  String get bizPickBody =>
      'Aapke account mein ek se zyada business hain. Is phone par jo kholna hai use chunein. Baad mein More → Store Profile mein badal sakte hain.';

  @override
  String get bizInvitations => 'Invitations';

  @override
  String get bizOpening => 'Business khul raha hai…';

  @override
  String get bizDone => 'Ho gaya';

  @override
  String get bizMine => 'Mera business';

  @override
  String get bizMineHint =>
      'Badalne ya apne sab business dekhne ke liye tap karein';

  @override
  String premiumBenefitBusinesses(int limit) {
    return 'Ek se zyada business, $limit tak';
  }

  @override
  String get premiumBenefitSync =>
      'Unlimited cloud sync, 100 items ya 500 bills ki limit nahi';

  @override
  String get premiumBenefitStaff =>
      'Staff jodein jo apne phone se log in karein';

  @override
  String get premiumBenefitPhones => 'Apna business zyada phones par chalayein';

  @override
  String get premiumBenefitWeb => 'Web app se jodein aur edit karein';

  @override
  String get premiumBenefitMore => 'Aage aane wale naye Premium features bhi';

  @override
  String get premiumUpgradeAction => 'Premium lein';

  @override
  String get premiumReqTitle => 'Premium ke liye request';

  @override
  String get premiumReqAbout =>
      'Free mein ek phone par login aur har business ke 100 items aur 500 bills cloud mein rehte hain. Premium mein cloud ki limit hat jaati hai aur zyada phones, staff, web editing aur 5 business tak milte hain.';

  @override
  String get premiumReqOffline =>
      'Request bhejne ke liye internet aur set up ki hui Storely service chahiye. App offline chalta rahega.';

  @override
  String get premiumReqSignIn => 'Premium ki request ke liye log in karein.';

  @override
  String get premiumReqBusinessName => 'Business ka naam';

  @override
  String get premiumReqBusinessNameError => 'Business ka naam likhein';

  @override
  String get premiumReqContactName => 'Contact ka naam';

  @override
  String get premiumReqContactNameError => 'Contact ka naam likhein';

  @override
  String get premiumReqPhone => 'Phone, country code ke saath';

  @override
  String get premiumReqPhoneError =>
      'Country code lagayein, jaise +919876543210';

  @override
  String get premiumReqConsent =>
      'Storely Premium ke baare mein mujhse contact karne ki anumati hai.';

  @override
  String get premiumReqSend => 'Premium request bhejein';

  @override
  String get premiumReqStatusTitle => 'Aapki request';

  @override
  String get premiumReqStatusPending => 'Pending';

  @override
  String get premiumReqStatusContacted => 'Contact ho gaya';

  @override
  String get premiumReqStatusApproved => 'Approved';

  @override
  String get premiumReqStatusRejected => 'Declined';

  @override
  String get premiumReqStatusActivated => 'Active';

  @override
  String get premiumReqOpenBody =>
      'Hamari team aapke diye number par contact karegi.';

  @override
  String get premiumReqRejectedBody =>
      'Request decline ho gayi. Hamari team se contact karein ya nayi request bhejein.';

  @override
  String get premiumReqOnBody =>
      'Premium aapke account aur sab business ke liye on hai.';

  @override
  String get premiumReqRefresh => 'Status refresh karein';

  @override
  String get premiumReqOwnerOnly =>
      'Premium ki request sirf business ke owner kar sakte hain.';

  @override
  String get premiumReqAlreadyPremium =>
      'Aapke account mein Premium pehle se on hai.';

  @override
  String get premiumReqSent =>
      'Request bhej di gayi. Hamari team jald contact karegi.';

  @override
  String get premiumReqSendError =>
      'Request nahi gayi. Internet check karke phir koshish karein.';

  @override
  String get premiumReqLoadError =>
      'Aapki request load nahi hui. Internet check karke phir koshish karein.';

  @override
  String get googleLinkTitle => 'Confirm karein ki yeh aapka email hai';

  @override
  String googleLinkBody(String email) {
    return '$email se ek Storely account pehle se hai. Usme Google login jodne ke liye is address par email kiya 6-digit code likhein.';
  }

  @override
  String get googleLinkCodeLabel => 'Email mein aaya code';

  @override
  String get googleLinkCodeHint => 'Email mein aaya 6-digit code likhein.';

  @override
  String get googleLinkContinue => 'Confirm karke Google se aage badhein';

  @override
  String get googleLinkResend => 'Naya code bhejein';

  @override
  String get googleLinkCodeSent =>
      'Code bhej diya. Aane mein ek minute lag sakta hai; spam bhi dekhein.';

  @override
  String get googleLinkCancel => 'Cancel';

  @override
  String get apiErrorBusy =>
      'Server abhi busy hai. Thodi der mein phir koshish karein.';

  @override
  String get apiErrorCodeLocked =>
      'Bahut baar galat code dala gaya. Baad mein koshish karein.';

  @override
  String get apiErrorTooLarge =>
      'Yeh bhejne ke liye bahut bada hai. Chhota karke phir koshish karein.';

  @override
  String get apiErrorRateLimited =>
      'Bahut zyada koshish ho gayi. Kuch minute rukkar phir koshish karein.';

  @override
  String get apiErrorInvalidCode => 'Yeh code galat hai ya expire ho gaya hai.';

  @override
  String get apiErrorMfaLocked =>
      'Bahut baar galat verification code dala gaya. Thodi der rukkar phir koshish karein.';

  @override
  String get apiErrorJsonTooDeep =>
      'Yeh data bahut uljha hua hai. Ise simple karke phir koshish karein.';

  @override
  String get apiErrorBillingCodesExhausted =>
      'Bill number ki series khatam ho gayi. Invoice number ki settings badlein.';

  @override
  String get apiErrorValidation =>
      'Kuch details sahi nahi hain. Check karke phir koshish karein.';

  @override
  String itemsSearchCount(int count) {
    return '$count item mein khojein';
  }

  @override
  String get itemsChipLow => 'Kam stock';

  @override
  String get itemsChipCategory => 'Category';

  @override
  String itemsChipCategories(int count) {
    return '$count categories';
  }

  @override
  String get itemsChipFilter => 'Filter';

  @override
  String get itemsAddItem => 'Item jodein';

  @override
  String get itemsEmptyTitle => 'Apne pehle items jodein';

  @override
  String get itemsEmptyMessage =>
      'Items se billing fast hoti hai: tap karke jodein ya barcode scan karein.';

  @override
  String get itemsAddFirst => 'Pehla item jodein';

  @override
  String get itemsMenuTitle => 'Items';

  @override
  String get itemsExportExcel => 'Excel mein export karein';

  @override
  String get itemsExportCsv => 'CSV mein export karein';

  @override
  String get itemsExportHint => 'Aapke items ki poori list';

  @override
  String get itemsImport => 'Excel ya CSV se import karein';

  @override
  String get itemsImportHint => 'Items aur aapka maujooda stock jodta hai';

  @override
  String get itemsAddWithAi => 'AI se jodein';

  @override
  String get itemsAddWithAiHint => 'Items ki photo ya file se';

  @override
  String get stockerTakePhoto => 'Photo kheenchein';

  @override
  String get stockerChoosePhotos => 'Photos chunein';

  @override
  String get stockerFile => 'Excel ya CSV file';

  @override
  String get stockerBillPhotoHint => 'Supplier ka bill, har page ki ek photo';

  @override
  String get stockerBillFileHint => 'File mein save supplier ka bill';

  @override
  String get stockerListPhotoHint =>
      'Item list ya price list, chhapi hui ya haath se likhi';

  @override
  String get stockerListFileHint => 'Koi bhi item list, jaise Tally ki';

  @override
  String stockerReadsLeft(int count) {
    return 'Aaj $count baar aur padh sakte hain';
  }

  @override
  String get stockerChecking => 'Aaj ki limit check ho rahi hai…';

  @override
  String get stockerNoPhotos =>
      'Abhi photo nahi padhi ja sakti. File phir bhi jod sakte hain.';

  @override
  String get isgAddItems => 'Items jodein';

  @override
  String get itemsSelect => 'Items chunein';

  @override
  String get itemsSelectHint =>
      'Labels print karein ya delete karein. Tip: item ko dabaye rakhein.';

  @override
  String get itemsPrintLabels => 'Barcode labels print karein';

  @override
  String get itemsSettings => 'Item settings';

  @override
  String get itemsHelp => 'Help';

  @override
  String itemsSelectedCount(int count) {
    return '$count chune';
  }

  @override
  String get itemsSelectAll => 'Sab chunein';

  @override
  String get itemsClearSelection => 'Selection hatayein';

  @override
  String get itemsScanBarcode => 'Barcode scan karein';

  @override
  String get itemsReset => 'Reset';

  @override
  String itemsShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item dikhayein',
      zero: 'Koi item nahi',
    );
    return '$_temp0';
  }

  @override
  String get itemsCategoryTitle => 'Category';

  @override
  String get itemsSearchCategories => 'Category khojein';

  @override
  String get itemsNoCategories =>
      'Abhi koi category nahi. Item ke Other tab se jodein.';

  @override
  String get itemsClearCategory => 'Category hatayein';

  @override
  String get itemsFilterTitle => 'Filter aur sort';

  @override
  String get itemsSectionType => 'Type';

  @override
  String get itemsSectionSupplier => 'Supplier';

  @override
  String get itemsSectionPurchaseDate => 'Kharid ki date';

  @override
  String get itemsSectionSort => 'Sort karein';

  @override
  String get itemsTypeAll => 'Sab';

  @override
  String get itemsTypeProducts => 'Products';

  @override
  String get itemsTypeServices => 'Services';

  @override
  String get itemsSupplierAny => 'Koi bhi supplier';

  @override
  String itemsSupplierCount(int count) {
    return '$count suppliers';
  }

  @override
  String get itemsNoSuppliers => 'Abhi koi supplier nahi';

  @override
  String get itemsDateAny => 'Koi bhi date';

  @override
  String get itemsSortLastAdded => 'Naye pehle';

  @override
  String get itemsSortFirstAdded => 'Purane pehle';

  @override
  String get itemsSortAZ => 'A se Z';

  @override
  String get itemsSortZA => 'Z se A';

  @override
  String get partiesTitle => 'Parties';

  @override
  String get partiesCustomers => 'Customers';

  @override
  String get partiesSuppliers => 'Suppliers';

  @override
  String get partiesSearchHint => 'Naam ya phone khojein';

  @override
  String get partiesYouWillCollect => 'Aapko lena hai';

  @override
  String get partiesYouWillPay => 'Aapko dena hai';

  @override
  String partiesFromCustomers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customer se',
      zero: 'Kisi se lena nahi',
    );
    return '$_temp0';
  }

  @override
  String partiesToSuppliers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplier ko',
      zero: 'Kisi ko dena nahi',
    );
    return '$_temp0';
  }

  @override
  String get partiesChipAll => 'Sab';

  @override
  String get partiesToCollect => 'Lena hai';

  @override
  String get partiesToPay => 'Dena hai';

  @override
  String get partiesSettled => 'Hisaab barabar';

  @override
  String get partiesCategory => 'Category';

  @override
  String get partiesAllCategories => 'Sab categories';

  @override
  String get partiesAddCustomer => 'Customer jodein';

  @override
  String get partiesAddSupplier => 'Supplier jodein';

  @override
  String get partiesSettings => 'Party settings';

  @override
  String get partiesEmptyTitle => 'Abhi koi party nahi';

  @override
  String get partiesEmptyMessage =>
      'Jinhe aap bechte hain woh customers aur jinse kharidte hain woh suppliers jodein.';

  @override
  String get partiesNoneHere => 'Yahan koi nahi';

  @override
  String partiesNoMatch(String query) {
    return '“$query” se koi party nahi mili.';
  }

  @override
  String get partiesNoneInFilter => 'Is filter mein abhi koi nahi.';

  @override
  String get moreMyBusiness => 'Mera business';

  @override
  String get moreDayBook => 'Day book';

  @override
  String get moreSeePremium => 'Premium dekhein';

  @override
  String get moreItemsBackedUp => 'Items ka backup';

  @override
  String get moreBillsBackedUp => 'Bills ka backup';

  @override
  String get moreOfflineNote =>
      'Owner offline bill bana sakte hain. Cloud limit se upar ke records isi phone par rehte hain.';

  @override
  String get moreFooter => 'Indian dukaanon ke liye bana';

  @override
  String get moreEditShop => 'Dukaan edit karein';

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
  String get isgUnitsSub => 'Pieces, kg, box aur bahut kuch';

  @override
  String get isgLabels => 'Item labels';

  @override
  String get isgLabelsSub => 'Barcode labels print karein';

  @override
  String get isgGodowns => 'Godowns';

  @override
  String get isgGodownsSub => 'Ek se zyada jagah stock';

  @override
  String get isgWholesale => 'Wholesale price';

  @override
  String get isgWholesaleSub => 'Zyada kharidne walon ke liye alag price';

  @override
  String get isgPartyPrice => 'Party-wise price';

  @override
  String get isgPartyPriceSub => 'Har customer ka price yaad rakhein';

  @override
  String get isgPricesAre => 'Items ke price';

  @override
  String get isgIncluding => 'GST shaamil';

  @override
  String get isgPlus => 'GST alag';

  @override
  String get isgDefaultRate => 'Default GST rate';

  @override
  String get isgDefaultRateSub => 'Naye items ke liye';

  @override
  String get isgNotRegistered => 'Aapki dukaan GST registered nahi hai';

  @override
  String get isgByCategory => 'Category se GST';

  @override
  String get isgByCategorySub =>
      'Naye items par unki category ka rate lagta hai. Rates Categories mein set karein.';

  @override
  String get isgTrackSerial => 'Serial number track karein';

  @override
  String get isgTrackSerialSub =>
      'Har unit ko uske apne number se track karein';

  @override
  String get isgSerialName => 'Naam';

  @override
  String get isgSerialNameSub => 'Jaise: IMEI, Serial no., Chassis no.';

  @override
  String get isgShowOnBill => 'Bill par dikhayein';

  @override
  String isgShowOnBillSub(String label) {
    return 'Bills par $label print karein';
  }

  @override
  String isgCouldNotLoad(String error) {
    return 'Item settings load nahi hui: $error';
  }

  @override
  String isgCouldNotSave(String error) {
    return 'Save nahi hua: $error';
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
    return '$count item';
  }

  @override
  String get catNoCategory => 'Bina category';

  @override
  String get catAdd => 'Category jodein';

  @override
  String get catEdit => 'Category edit karein';

  @override
  String get catName => 'Naam';

  @override
  String get catNameRequired => 'Naam likhein';

  @override
  String catDuplicate(String name) {
    return '\"$name\" pehle se hai';
  }

  @override
  String get catGstNew => 'Naye items ka GST';

  @override
  String get catGstNone => 'Koi nahi';

  @override
  String catGstPill(String rate) {
    return 'GST $rate';
  }

  @override
  String catInThis(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Is category mein $count item',
      zero: 'Is category mein koi item nahi',
    );
    return '$_temp0';
  }

  @override
  String get catDelete => 'Category delete karein';

  @override
  String catDeleteTitle(String name) {
    return '$name delete karein?';
  }

  @override
  String catDeleteBody(int count) {
    return 'Iske $count item rahenge aur Bina category mein chale jayenge.';
  }

  @override
  String catDeleted(String name) {
    return '$name delete ho gayi';
  }

  @override
  String get catEmptyTitle => 'Abhi koi category nahi';

  @override
  String get catEmptyBody =>
      'Items ko Grocery ya Dairy jaise group mein rakhein, jaldi milenge.';

  @override
  String get catUpdateTitle => 'Purane items bhi update karein?';

  @override
  String catUpdateBody(int count, String tax, String name) {
    return '$name ke $count item par $tax lagayein. Bane hue bills ka GST nahi badlega.';
  }

  @override
  String get catNewOnly => 'Sirf naye items';

  @override
  String catUpdateN(int count) {
    return '$count update karein';
  }

  @override
  String catUpdated(int count, String name) {
    return '$name ke $count item ka tax badal gaya';
  }

  @override
  String get accountCheckTitle => 'Is phone ka data check ho raha hai';

  @override
  String get accountCheckBody =>
      'Ek baar internet se connect karein, taaki pata chale ki is phone ki dukaan kis account ki hai.';

  @override
  String get shopOwnedElsewhereTitle => 'Yeh dukaan kisi aur account ki hai';

  @override
  String get shopOwnedElsewhereRow => 'Dukaan kisi aur account ki hai';

  @override
  String get legacyShopTitle => 'Is phone ki dukaan lagayein?';

  @override
  String legacyShopBody(String shop) {
    return 'Is phone par ek dukaan \"$shop\" hai jo abhi kisi account mein nahi hai. Ise is account mein lagayein?';
  }

  @override
  String legacyShopCounts(int items, int bills) {
    return '$items items · $bills bills';
  }

  @override
  String get legacyUseForMe => 'Mere account mein lagayein';

  @override
  String get legacyStartFresh => 'Nayi shuruaat karein';

  @override
  String get accSection => 'Account';

  @override
  String accSynced(String time) {
    return '$time sync hua';
  }

  @override
  String get accOffline => 'Offline · billing chalti rahegi';

  @override
  String get accSignOut => 'Log out';

  @override
  String get accSignOutSub => 'Aapka data isi phone par rahega';

  @override
  String get accRemove => 'Is phone se is account ka data hatayein';

  @override
  String get accRemoveSub =>
      'Phone kisi aur ko dene se pehle karein. Cloud copy rahegi.';

  @override
  String accPendingLine(int count, String shop) {
    return '$shop ke $count badlav abhi cloud tak nahi pahunche.';
  }

  @override
  String accHeldLine(int count) {
    return '$count item ya bill free plan ki limit se upar hain, isliye sirf isi phone par hain.';
  }

  @override
  String get accOfflineLine =>
      'Aap offline hain, isliye abhi kuch sync nahi hua.';

  @override
  String get accS2Title => 'Log out karein?';

  @override
  String get accS2Safe =>
      'Yeh isi phone par rahenge aur is account se agli baar log in karne par sync honge.';

  @override
  String get accS3Title => 'Pehle sync karein';

  @override
  String accS3Pending(int count) {
    return '$count badlav cloud tak nahi pahunche.';
  }

  @override
  String get accS3Offline => 'Aap offline hain.';

  @override
  String get accS3Failed => 'Pichla sync poora nahi hua.';

  @override
  String get accS3Tail =>
      'Is account ka data hatane se pehle internet se connect karke sync karein.';

  @override
  String get accSyncNow => 'Abhi sync karein';

  @override
  String get accAllSynced => 'Sab badlav sync ho gaye';

  @override
  String get accS4Title => 'Kuch records sirf isi phone par hain';

  @override
  String accS4Body(int count) {
    return '$count item ya bill free plan ki limit se upar hain aur cloud mein nahi hain. Is account ka data hatane par yeh hamesha ke liye delete ho jayenge.';
  }

  @override
  String get accBackupFile => 'File mein backup lein';

  @override
  String get accGetPremium => 'Premium lein';

  @override
  String get accBackupSavedTitle => 'Apna backup check karein';

  @override
  String get accBackupSavedBody =>
      'Data hatane se pehle dekh lein ki file save hui hai. Ise sirf yahi account restore kar sakta hai.';

  @override
  String get accRemoveAnyway => 'Phir bhi hatayein';

  @override
  String get accS5Title => 'Is account ka data hatayein?';

  @override
  String accS5Body(String email) {
    return '$email ki sab dukaanein is phone se hat jayengi. Cloud copy rahegi, aur phir log in karne par download ho jayegi.';
  }

  @override
  String get accRemoveBtn => 'Hatayein';

  @override
  String get accRemovedToast => 'Is phone se hat gaya. Cloud copy hai.';

  @override
  String get accSigningOut => 'Log out ho raha hai';

  @override
  String accSignedInAs(String email) {
    return '$email se log in hai';
  }

  @override
  String accR1Body(String shop, String email) {
    return 'Is phone ki \"$shop\" kisi aur Storely account se judi hai, isliye $email se sync nahi ho sakti.';
  }

  @override
  String get accR1Safe =>
      'Iska data is phone par safe hai. Kuch delete nahi hua.';

  @override
  String get accR1Paused =>
      'Jab tak aap neeche se nahi chunte, is dukaan ka sync ruka rahega.';

  @override
  String get accR1New => 'Nayi dukaan shuru karein';

  @override
  String get accR1Owner => 'Log out karein taaki owner log in kar sakein';

  @override
  String accR1Foot(String email, String shop) {
    return 'Nayi dukaan shuru karne par $email ko apni khaali dukaan milegi. \"$shop\" isi phone par chhupi rahegi aur owner ke log in karne par phir khulegi.';
  }

  @override
  String accR1NewDone(String email) {
    return '$email ke liye nayi dukaan taiyaar';
  }

  @override
  String get accLoginTagline => 'Aapki dukaan ke bill, stock aur udhaar';

  @override
  String accL1(String email) {
    return '$email ka data is phone par save hai. Kholne ke liye usi account se log in karein.';
  }

  @override
  String get sessionReplaceTitle => 'Is phone par jaari rakhein?';

  @override
  String get sessionReplaceAction => 'Yahan jaari rakhein';

  @override
  String get sessionReplaceBody =>
      'Free account ek samay par ek hi phone mein chalta hai. Aage badhne par pichla phone log out ho jayega. Sirf us phone par save records wahin rahenge.';

  @override
  String get sessionEnded =>
      'Aapka session khatam ho gaya. Apne records kholne ke liye phir log in karein.';

  @override
  String get shopAccessDenied =>
      'Is business ka access ab aapke paas nahi hai, ya iska Premium plan khatam ho gaya hai.';

  @override
  String get returnToOwnedShop => 'Mera business kholein';

  @override
  String get sessionVerifyTitle => 'Business access';

  @override
  String get sessionVerifyBody =>
      'Is business ka access check karne ke liye internet se connect karein. Staff aur admin ke liye internet zaroori hai.';

  @override
  String get loginLegalStart => 'Aage badhne par aap hamari ';

  @override
  String get loginLegalMiddle => ' se sehmat hote hain aur hamari ';

  @override
  String get loginLegalEnd => ' ko maante hain.';

  @override
  String get termsTitle => 'Terms of Service';

  @override
  String get privacyTitle => 'Privacy Policy';

  @override
  String get termsIntro =>
      'Google se aage badhne par aap apna business sambhalne ke liye Storely ke in terms se sehmat hote hain.';

  @override
  String get termsAccessTitle => 'Aapka account';

  @override
  String get termsAccess =>
      'Apna hi Google account lagayein aur sirf wahi business kholein jinhe sambhalne ki aapko anumati hai. Phone secure rakhein aur kisi aur ko dene se pehle log out karein.';

  @override
  String get termsPlanTitle => 'Free aur Premium';

  @override
  String get termsPlan =>
      'Free mein har account par ek active mobile login milta hai. Har Free dukaan 100 items aur 500 bills sync kar sakti hai, delete kiye records bhi isme gine jaate hain. Web par sirf dekh sakte hain. Premium mein ek se zyada mobile login, staff access, web editing aur zyada cloud limit milti hai. Premium khatam hone par Free ki limits phir lagti hain.';

  @override
  String get termsOfflineTitle => 'Offline use aur backup';

  @override
  String get termsOffline =>
      'Setup ke baad owner offline bill bana sakte hain. Staff aur admin ke liye internet zaroori hai. Phone badalne par bina sync wale records nahi jaate. Data clear karne, app uninstall karne ya phone badalne se pehle apne records ka backup lein. Backup private rakhein.';

  @override
  String get termsRecordsTitle => 'Business records';

  @override
  String get termsRecords =>
      'Sirf wahi jaankari daalein jise use aur share karne ki aapko anumati hai. Invoice, stock, tax settings aur reports par bharosa karne ya customers ko bhejne se pehle unhe check karein.';

  @override
  String get termsAiTitle => 'Storely AI';

  @override
  String get termsAi =>
      'Storely AI optional hai aur iski roz ki limit hai. Isse galti ho sakti hai aur yeh tax, legal ya financial salah nahi hai. Save karne, bill banane ya uspar kaam karne se pehle har item, quantity, price, total aur jawab check karein. Sirf wahi voice, photos aur files bhejein jinhe share karne ki aapko anumati hai.';

  @override
  String get termsPrivacyTitle => 'Aapki privacy';

  @override
  String get termsPrivacy =>
      'Storely aapka data kaise use karta hai, yeh Privacy Policy mein hai. Account switching analytics share karna optional hai. Analytics ke liye haan kiye bina bhi Storely chala sakte hain.';

  @override
  String get termsHelpTitle => 'Storely se contact';

  @override
  String get termsHelp =>
      'In terms ya apne account ke sawaalon ke liye business@rosmox.com par email karein.';

  @override
  String get analyticsTitle => 'Account switching data share karein?';

  @override
  String get analyticsBody =>
      'Aap haan karein to har log in par ek random installation ID aur app version hamare server ko jaata hai. Isse hum logins ginte hain aur dekhte hain ki haan karne wale kaun se accounts isi installation par hain.\n\n180 din tak koi report na aaye to yeh links khatam ho jaate hain. Aap mana karke bhi Storely chala sakte hain. Baad mein badalne ke liye More mein Privacy policy kholein.';

  @override
  String get analyticsAllow => 'Sehmat hain';

  @override
  String get analyticsDecline => 'Nahi, thanks';

  @override
  String get analyticsSetting => 'Account switching analytics';

  @override
  String get analyticsSettingHint =>
      'Is installation par is account ke agle logins ka data share karein.';

  @override
  String get analyticsError =>
      'Data sharing ki choice save nahi hui. Phir koshish karein.';

  @override
  String get privacyCopy => 'Privacy policy copy karein';

  @override
  String get privacyCopied => 'Privacy policy copy ho gayi';

  @override
  String get accS6Made => 'is phone par bani';

  @override
  String accS6Foot(String shop) {
    return 'Nayi shuruaat karne par \"$shop\" isi phone par chhupi rahegi, kuch delete nahi hoga.';
  }

  @override
  String get accS7Title => 'Ek baar internet se connect karein';

  @override
  String get accS7Body =>
      'Check karna hai ki is phone ki dukaan kis account ki hai. Uske baad billing phir offline chalegi.';

  @override
  String get cloudTitle => 'Cloud Sync';

  @override
  String get cloudUploading => 'Aapka purana data upload ho raha hai…';

  @override
  String get cloudStartingFresh =>
      'Nayi shuruaat ho rahi hai — sirf naya data sync hoga.';

  @override
  String get cloudChecking => 'Aapka purana data check ho raha hai…';

  @override
  String get cloudSignedOutStage =>
      'Aap log out hain. Is dukaan ko sync karne ke liye Google se log in karein.';

  @override
  String get cloudSettingUp =>
      'Is dukaan ke liye free cloud sync set up ho raha hai. Internet milne par agle sync mein poora hoga.';

  @override
  String get cloudUploadExisting => 'Mera purana data upload karein';

  @override
  String get cloudStartFreshNew => 'Nayi shuruaat (sirf naya data)';

  @override
  String get cloudUploadLocal => 'Phone ka data cloud par upload karein';

  @override
  String get cloudFull => 'Full';

  @override
  String get cloudItemsInCloud => 'Cloud mein items';

  @override
  String get cloudBillsInCloud => 'Cloud mein bills';

  @override
  String get cloudOnePhone =>
      'Ek samay par ek hi phone log in. Delete kiye items aur bills bhi gine jaate hain.';

  @override
  String cloudNotBackedUp(String what) {
    return 'Backup nahi hua: $what, sirf isi phone par hai. Billing chalti rahegi; backup ke liye upgrade karein.';
  }

  @override
  String cloudItemsCount(int count) {
    return '$count item';
  }

  @override
  String cloudBillsCount(int count) {
    return '$count bill';
  }

  @override
  String cloudAnd(String first, String second) {
    return '$first aur $second';
  }

  @override
  String get cloudUpgrade => 'Premium lein';

  @override
  String get cloudFirstSyncPrompt =>
      'Is phone par pehle se data hai. Use abhi cloud par upload karein, ya nayi shuruaat karke sirf aage ka data sync karein.';

  @override
  String get cloudSignedIn => 'Log in hai';

  @override
  String promoChipItems(int used, int limit) {
    return 'Cloud mein $limit mein se $used items';
  }

  @override
  String promoChipBills(int used, int limit) {
    return 'Cloud mein $limit mein se $used bills';
  }

  @override
  String get promoChipStaff => 'Staff aur roles';

  @override
  String get promoChipPhone => 'Free plan ek phone par chalta hai';

  @override
  String get promoChipHeld => 'Kuch records sirf isi phone par hain';

  @override
  String get promoGeneral1 => 'Dukaan badhayein';

  @override
  String get promoGeneral2 => 'Storely AI + Premium se';

  @override
  String get promoAi1 => 'Bolkar bill, photo se items';

  @override
  String get promoAi2 => 'zyada Storely AI ke saath';

  @override
  String get promoItems1 => 'Aapki dukaan badh rahi hai!';

  @override
  String get promoItems2 => 'Har item ka backup lein';

  @override
  String promoBills1(int count) {
    return '$count bills ho gaye!';
  }

  @override
  String get promoBills2 => 'Har bill safe rakhein';

  @override
  String get promoStaff1 => 'Apne staff ko bhi';

  @override
  String get promoStaff2 => 'bill banane dein';

  @override
  String get promoPhone1 => 'Ek dukaan,';

  @override
  String get promoPhone2 => 'kai phone';

  @override
  String get promoHeld1 => 'Koi bill na khoye';

  @override
  String get promoHeld2 => 'Sabka backup lein';

  @override
  String get promoBenCloud => 'Unlimited cloud';

  @override
  String get promoBenStaff => 'Staff login';

  @override
  String get promoBenPhones => 'Zyada phones par';

  @override
  String get promoAiVoice => 'Bolkar bill';

  @override
  String get promoAiPhoto => 'Photo se items';

  @override
  String get promoAiAsk => 'Dukaan se poochhein';

  @override
  String get promoWeb => 'Web access';

  @override
  String get promoBusinesses => 'Zyada business';

  @override
  String get promoPerMonth => 'har mahine';

  @override
  String get promoPerYear => 'har saal';

  @override
  String get promoMonthly => 'Monthly';

  @override
  String get promoYearly => 'Yearly';

  @override
  String promoSave(int percent) {
    return '$percent% bachat';
  }

  @override
  String get promoPeriod => 'Billing period';

  @override
  String get promoGet => 'Premium lein';

  @override
  String get bsShowStorelyMark => '“by Storely” dikhayein';

  @override
  String get bsShowStorelyMarkHint =>
      'Invoice ke neeche Storely ka chhota logo. Premium dukaanein ise off kar sakti hain.';

  @override
  String get billBalanceDue => 'Baaki amount';

  @override
  String get billYourDefault => 'Aapka default';

  @override
  String get billPreviousDesign => 'Pichla design';

  @override
  String get billNextDesign => 'Agla design';

  @override
  String get billIsCancelled => 'Bill cancel ho gaya';

  @override
  String get billEditChoose => 'Aap kya badalna chahte hain?';

  @override
  String get billEditCustomer => 'Customer details aur notes';

  @override
  String get billEditCustomerHint => 'Bill number wahi rahega.';

  @override
  String get billEditItems => 'Items aur prices';

  @override
  String get billEditItemsHint =>
      'Yeh bill cancel hoga aur iske items naye number ke naye bill mein khulenge.';

  @override
  String get billEditItemsConfirm => 'Cancel karke edit karein';

  @override
  String get billPrintReceipt => 'Receipt printer';

  @override
  String get billPreviewFailed =>
      'Preview nahi dikh raha. Bill save hai, aap print ya share kar sakte hain.';

  @override
  String get assistManual =>
      'Storely AI abhi nahi chal raha. Haath se jaari rakhein.';

  @override
  String get assistSkip => 'Skip';

  @override
  String get assistSignIn => 'Storely AI ke liye log in karein.';

  @override
  String get assistVoiceDenied =>
      'Bolkar bill banane ke liye microphone allow karein.';

  @override
  String get assistWhich => 'Kaun sa?';

  @override
  String get assistNoMatch => 'Is naam ka item aapki list mein nahi';

  @override
  String get assistPickSearch => 'Apne items mein khojein';

  @override
  String get assistPickEmpty =>
      'Milta-julta item nahi mila. Doosra naam likhein ya skip karein.';

  @override
  String assistPickStep(int n, int total) {
    return '$total mein se $n';
  }

  @override
  String assistPickStock(String quantity) {
    return 'Stock mein $quantity';
  }

  @override
  String assistPickUnit(String unit, String said) {
    return '$unit mein bikta hai, $said mein nahi';
  }

  @override
  String get assistListen => 'Sunein';

  @override
  String get assistListenStop => 'Padhna rokein';

  @override
  String get assistSpeakerMissing =>
      'Is phone mein is bhasha ki awaaz nahi hai. Phone ki text-to-speech settings mein jodein.';

  @override
  String get aiNoticeTitle => 'Storely AI chalane se pehle';

  @override
  String get aiNoticeProviders =>
      'Storely AI mein Google aur OpenAI ke models hain. Aapka plan koi bhi ho, aapka bheja data inme se koi bhi company process kar sakti hai.';

  @override
  String get aiNoticeAnalyst =>
      'Storely Analyst aapka sawaal, usi chat ke haal ke messages aur jawab ke liye zaroori dukaan ke results hi bhejta hai. Inme customer aur supplier ke naam, phone number, bikri aur baaki amount ho sakte hain.';

  @override
  String get aiNoticeBiller =>
      'Storely Biller mic on rehne par uski awaaz, aur bolkar jode items ke naam aur quantity bhejta hai. Bill ke prices ya total kabhi nahi bheje jaate.';

  @override
  String get aiNoticeSpeech =>
      'Chat ka mic aapke phone ki Android speech service se chalta hai, jo awaaz online process kar sakti hai. Bhejne se pehle text aapko dikhta hai.';

  @override
  String get aiNoticeControl =>
      'Storely AI kabhi bill save nahi karta. Password aur payment details na dein.';

  @override
  String get aiNoticeStocker =>
      'Photo ya file padhne ke liye Storely Stocker aapki chuni photos, ya file ki pehli 15 rows bhejta hai. Inme supplier ka naam, GSTIN, items, rates aur amount dikh sakte hain.';

  @override
  String get aiNoticeStockerKept =>
      'Storely ke server par photos ya rows ki copy nahi rakhi jaati. Aapki dukaan mein save items, customers aur prices nahi bheje jaate.';

  @override
  String get aiNoticeStockerControl =>
      'Storely Stocker se padhne mein galti ho sakti hai. Har item, quantity aur price check karein. Save karne tak kuch nahi badalta.';

  @override
  String get aiNoticeAgree => 'Sehmat hain, aage badhein';

  @override
  String get aiNoticeLater => 'Abhi nahi';

  @override
  String get aiMicSpeak => 'Apna sawaal boliye';

  @override
  String get aiMicFinish => 'Bolna khatam karein';

  @override
  String get aiMicListening => 'Sun rahe hain…';

  @override
  String get aiMicDenied => 'Bolkar poochhne ke liye microphone allow karein.';

  @override
  String get aiMicNoSpeech =>
      'Awaaz nahi aayi. Mic par tap karke phone ke paas boliye.';

  @override
  String get aiMicOffline =>
      'Is phone par bolkar likhne ke liye internet chahiye. Aap type kar sakte hain.';

  @override
  String get aiMicLanguage =>
      'Yeh phone is bhasha ko nahi pehchanta. Phone ki speech settings mein jodein, ya type karein.';

  @override
  String get aiMicUnavailable =>
      'Awaaz pehchanna ruk gaya. Phir koshish karein ya sawaal type karein.';

  @override
  String get aiReportTitle => 'Is jawab ki report karein';

  @override
  String get aiReportWrong => 'Galat jaankari';

  @override
  String get aiReportOffensive => 'Aapattijanak ya nuksaandeh';

  @override
  String get aiReportOther => 'Kuch aur';

  @override
  String get aiReportNote => 'Aur batayein (optional)';

  @override
  String get aiReportSent =>
      'Yeh sawaal aur jawab Storely team ko bheja jayega.';

  @override
  String get aiReportSend => 'Report bhejein';

  @override
  String get aiReportThanks => 'Dhanyavaad. Aapki report bhej di gayi.';

  @override
  String get aiReported => 'Report ki gayi';

  @override
  String get aiReportFailed =>
      'Bheja nahi ja saka. Internet check karke phir koshish karein.';

  @override
  String get aiReportLimit =>
      'Aapne aaj kai reports bheji hain. Kripya kal phir koshish karein.';

  @override
  String get billingSettings => 'Billing settings';

  @override
  String get billingSettingsVoice => 'Voice';

  @override
  String get billingSettingsPrinting => 'Printing';

  @override
  String get billingLanguages => 'Voice billing ki bhasha';

  @override
  String get billingLanguagesTitle => 'Aap kis bhasha mein bill banate hain?';

  @override
  String get billingLanguagesHint =>
      'English hamesha on hai. 2 aur chun sakte hain. Ise App settings mein badal sakte hain.';

  @override
  String get billerStart => 'Voice billing shuru karein';

  @override
  String get billerStop => 'Mic band karein';

  @override
  String get billerOffline =>
      'Voice disconnect ho gaya. Aapke items safe hain. Jaari rakhne ke liye mic par tap karein.';

  @override
  String get billerEndedSilence =>
      'Koi bol nahi raha tha, isliye mic band ho gaya.';

  @override
  String get billerEndedLimit =>
      'Aaj ka voice time khatam. Raat 12 baje (IST) phir milega. Aapke items bill par hain.';

  @override
  String get billerEndedAccess =>
      'Aapke account mein voice billing ab available nahi hai.';

  @override
  String get billerEndedReplaced =>
      'Doosre phone par voice billing shuru hui, isliye yahan mic band ho gaya.';

  @override
  String get billerCapacity =>
      'Voice billing ki sab dukaanon ki aaj ki limit poori ho gayi. Items haath se jodein.';

  @override
  String get billerBusy =>
      'Voice billing abhi busy hai. Ek minute mein phir koshish karein.';

  @override
  String get billerFailed =>
      'Voice billing ruk gayi. Bill check karein, phir jaari rakhne ke liye mic par tap karein.';

  @override
  String get billerUnavailable =>
      'Voice billing abhi available nahi. Items haath se jodein.';

  @override
  String get billerLocked =>
      'Yeh item aapne haath se badla hai. Touch karke theek karein.';

  @override
  String get billerTooMuch =>
      'Aapne bolkar itna nahi joda tha. Touch karke theek karein.';

  @override
  String get billerUnknown =>
      'Badalne wala item nahi mila. Touch karke theek karein.';

  @override
  String get billerChoose => 'Item chunein';

  @override
  String get billerNotFound => 'Nahi mila. Khojne ke liye tap karein.';

  @override
  String get billerRemove => 'Hatayein';

  @override
  String billerCheck(String name) {
    return 'Check karein · suna “$name”';
  }

  @override
  String get billerCheckIt => 'Check kar lein';

  @override
  String get billerChange => 'Badlein';

  @override
  String get billerRight => 'Haan, sahi item';

  @override
  String get billerSearch => 'Item khojein';

  @override
  String get billerNewItem => 'Naya item';

  @override
  String billerCheckReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count item check karne baaki hain. Kya woh sahi hain?',
      one: '1 item check karna baaki hai. Kya woh sahi hai?',
    );
    return '$_temp0';
  }

  @override
  String get billerContinue => 'Haan, aage badhein';

  @override
  String get billerReview => 'Items check karein';

  @override
  String get billerCheckBill =>
      'Voice se pehle bill mein type kiye amount check karein.';

  @override
  String billerWarning(int seconds) {
    return 'Voice time $seconds second mein khatam hoga';
  }

  @override
  String billerRemoved(String name) {
    return '$name hat gaya';
  }

  @override
  String get avatar => 'Avatar';

  @override
  String get avatarTitle => 'Avatar chunein';

  @override
  String get avatarHint => 'Aap boliye, bill bharta jayega';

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
  String get billerStateListening => 'Boliye';

  @override
  String get billerStateWorking => 'AI kaam par hai';

  @override
  String get billerStateOffline => 'Network nahi hai';

  @override
  String get billerItemsSafe => 'Items safe hain';

  @override
  String billerAdded(String name) {
    return '$name jud gaya';
  }

  @override
  String billerAddedCount(int count) {
    return '$count items jud gaye';
  }

  @override
  String billerUpdated(String name) {
    return '$name update hua';
  }

  @override
  String get billerPartyAdded => 'Party jud gayi';

  @override
  String billerWhich(String item) {
    return 'Kaun sa $item?';
  }

  @override
  String billerMatches(String count) {
    return '$count items · Tap karein';
  }

  @override
  String billerPerUnit(String unit) {
    return 'har $unit';
  }

  @override
  String get billerNoStock => 'Stock khatam';

  @override
  String get manual => 'Manual';

  @override
  String get manualVoice => 'Voice';

  @override
  String get manualVoiceIntro => 'Aap boliye, bill apne aap bharega.';

  @override
  String get manualStart => 'Shuru karein';

  @override
  String get manualStart1 => 'Mic par ek baar tap karein';

  @override
  String get manualStart2 => 'Items boliye';

  @override
  String get manualStart3 => 'Rokne ke liye phir tap karein';

  @override
  String get manualSay => 'Aap kya bol sakte hain';

  @override
  String get manualSayAdd => 'Items jodne ke liye';

  @override
  String get manualSayChange => 'Quantity badalne ke liye';

  @override
  String get manualSayReduce => 'Kuch kam karne ke liye';

  @override
  String get manualSayRemove => 'Item hatane ke liye';

  @override
  String get manualSayParty => 'Party chunne ke liye';

  @override
  String get manualMic => 'Mic kya dikhata hai';

  @override
  String get manualMicOff => 'Shuru karne ke liye tap karein';

  @override
  String get manualMicListening => 'Aapki awaaz ke saath hilta hai';

  @override
  String get manualMicWorking => 'Aap bolte reh sakte hain';

  @override
  String get manualMicOffline => 'Aapke items safe hain';

  @override
  String get manualGood => 'Kaam ki baatein';

  @override
  String get manualNoSave => 'Bill apne aap save nahi hota';

  @override
  String get manualNoSaveHint => 'Bill check karein, phir Bill par tap karein.';

  @override
  String get manualUnclear => 'Item pakka nahi?';

  @override
  String get manualUnclearHint => 'Aapko list se chunne ka option milega.';

  @override
  String get manualWrong => 'Galat badlav?';

  @override
  String get manualWrongHint =>
      'Undo par tap karein. Item haath se badla ho to touch karke theek karein.';

  @override
  String get manualAvatar => 'Avatar badlein';

  @override
  String get manualDaily => 'Roz ka voice time';

  @override
  String get manualDailyHint => 'Koi na bole to bhi mic band ho jata hai.';

  @override
  String get manualPrivacy => 'Aapki privacy';

  @override
  String get manualPrivacyHint =>
      'Awaaz sirf mic on rehne par Google ya OpenAI ko jaati hai. Prices aur total kabhi nahi bheje jaate.';

  @override
  String get manualLanguage => 'Bhasha';

  @override
  String get manualLanguageHint => 'English aur 2 aur bhasha tak';

  @override
  String get manualSpeak => 'Bolkar';

  @override
  String get manualSpeakHint => 'Mic par tap karke items boliye.';

  @override
  String get manualScan => 'Scan';

  @override
  String get manualScanHint => 'Storely labels aur barcode scan karein.';

  @override
  String get manualChange => 'Items badlein';

  @override
  String get manualQuantity => '− aur + dabayein';

  @override
  String get manualQuantityHint => 'Item ki quantity badlein.';

  @override
  String get manualDeleteHint => 'Item bill se hat jata hai.';

  @override
  String get manualStock => 'Stock';

  @override
  String get manualOversell => 'Stock se zyada bech rahe hain?';

  @override
  String get manualOversellHint =>
      'Warning dikhegi. Phir stock zero se neeche jayega.';

  @override
  String get manualFinish => 'Bill poora karein';

  @override
  String get manualFinish1 => 'Bill par tap karein';

  @override
  String get manualFinish2 => 'Party, discount, payment jodein';

  @override
  String get manualFinish3 => 'Bill save karein';

  @override
  String get manualBefore => 'Save karne se pehle';

  @override
  String get manualDraft => 'Abhi sab kuch badal sakte hain';

  @override
  String get manualDraftHint => 'Yeh sirf draft hai.';

  @override
  String manualHoldHint(String path) {
    return '$path se bill baad ke liye rakhein.';
  }

  @override
  String get manualAfter => 'Save karne ke baad';

  @override
  String get manualFixed => 'Price aur GST wahi rehte hain';

  @override
  String get manualFixedHint => 'Baad mein item badalne par bhi.';

  @override
  String get manualMistake => 'Galti ho gayi?';

  @override
  String get manualMistakeHint =>
      'Bill cancel karein, phir uski copy se naya bill banayein.';

  @override
  String billerUnclearCount(int count) {
    return '$count item chunna baaki';
  }

  @override
  String billerReminder(int count) {
    return 'Bole gaye $count item abhi bill mein nahi hain. Pehle unhe chunein ya hatayein.';
  }

  @override
  String partySaid(String name) {
    return 'Aapne “$name” kaha. Yeh kaun hain?';
  }

  @override
  String partyCreate(String name) {
    return 'Nayi party “$name” banayein';
  }

  @override
  String partyUseName(String name) {
    return 'Is bill par “$name” likhein';
  }

  @override
  String partySeeAll(int count) {
    return 'Sab $count dekhein';
  }

  @override
  String get partyCreateFailed =>
      'Party nahi bani. Jodne ke liye party box par tap karein.';

  @override
  String get partiesAllSettled => 'Sab chukta';

  @override
  String get dayBookCameIn => 'Aaya';

  @override
  String get dayBookWentOut => 'Gaya';

  @override
  String get dayBookCash => 'Din ka cash';

  @override
  String get dayBookCashHint =>
      'Mila cash, cash wapsi, cash kharch aur supplier ko diya cash ghatakar.';

  @override
  String get dayBookSales => 'Bikri (bills)';

  @override
  String get dayBookEmpty => 'Is din kuch darj nahi hai';

  @override
  String get dayBookPrevious => 'Pichhla din';

  @override
  String get dayBookNext => 'Agla din';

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
    return '$amount baaki';
  }

  @override
  String get dayBookExpense => 'Kharch';

  @override
  String get reportsSales => 'Bikri';

  @override
  String get reportsReceived => 'Mila';

  @override
  String get reportsAll => 'Sabhi reports';

  @override
  String get reportsExplainWeek => 'Mera hafta samjhayein';

  @override
  String get reportsProfitLoss => 'Profit & loss';

  @override
  String get reportsDues => 'Purana baaki';

  @override
  String get reportsStock => 'Stock ki value';

  @override
  String get reportsExpiring => 'Expiry';

  @override
  String get reportsTax => 'Tax summary';

  @override
  String get moreGetWebsite => 'Website banwayein';

  @override
  String get moreStaff => 'Staff';

  @override
  String get moreWeb => 'Web par Storely';

  @override
  String get moreRefer => 'Dost ko batayein';

  @override
  String moreReferText(String link) {
    return 'Meri dukaan ke bill aur stock Storely par chalte hain. Aap bhi dekhein: $link';
  }

  @override
  String get cardTitle => 'Business card';

  @override
  String get cardBannerTitle => 'Apna business card banayein';

  @override
  String get cardBannerHint => 'Design chunein aur share karein';

  @override
  String get cardChoose => 'Design chunein';

  @override
  String cardDesign(int number) {
    return 'Card design $number';
  }

  @override
  String get cardShare => 'Card share karein';

  @override
  String get cardShareFailed => 'Card share nahi hua. Phir koshish karein.';

  @override
  String get cardMissingDetails =>
      'Phone aur address yahan dikhane ke liye shop profile mein jodein.';

  @override
  String get calcTitle => 'Business calculator';

  @override
  String get calcSum => 'Hisaab';

  @override
  String get calcGst => 'GST';

  @override
  String get calcProfit => 'Munafa';

  @override
  String get calcClear => 'Saaf karein';

  @override
  String get calcDelete => 'Aakhri mitayein';

  @override
  String get calcAmount => 'Amount';

  @override
  String get calcGstIncluded => 'Amount mein GST shamil hai';

  @override
  String get calcBeforeGst => 'GST se pehle';

  @override
  String get calcWithGst => 'GST ke saath';

  @override
  String get calcCost => 'Khareed price';

  @override
  String get calcPrice => 'Selling price';

  @override
  String get calcMargin => 'Selling price par margin';

  @override
  String get calcMarkup => 'Khareed price par munafa';

  @override
  String get waTitle => 'WhatsApp marketing';

  @override
  String get waMessage => 'Message';

  @override
  String waNameHint(String name) {
    return '$name ki jagah customer ka naam aayega.';
  }

  @override
  String get waShareGroup => 'Group ya status par share karein';

  @override
  String get waCustomers => 'Customers ko bhejein';

  @override
  String get waHow =>
      'WhatsApp mein message taiyaar khulega. Wahan aap send dabayein.';

  @override
  String waAway(int days) {
    return '$days din se nahi aaye';
  }

  @override
  String get waNobody => 'Yahan koi customer nahi';

  @override
  String get waNobodyHint =>
      'Message bhejne ke liye customers ke phone number jodein.';

  @override
  String get waSend => 'Bhejein';

  @override
  String get waOpened => 'Khola gaya';

  @override
  String get waOffer => 'Offer';

  @override
  String get waNewStock => 'Naya stock';

  @override
  String get waFestival => 'Tyohaar';

  @override
  String get waThanks => 'Dhanyavaad';

  @override
  String waOfferText(String name, String shop) {
    return 'Namaste $name,\n\n$shop mein is hafte khaas offer hai. Jaldi aaiye!';
  }

  @override
  String waNewStockText(String name, String shop) {
    return 'Namaste $name,\n\n$shop mein naya stock aa gaya hai. Dekhne zaroor aaiye!';
  }

  @override
  String waFestivalText(String name, String shop) {
    return 'Namaste $name,\n\n$shop ki taraf se aapko aur aapke parivaar ko tyohaar ki shubhkamnayein!';
  }

  @override
  String waThanksText(String name, String shop) {
    return 'Namaste $name,\n\n$shop se kharidari ke liye dhanyavaad. Phir milenge!';
  }

  @override
  String get onboardWelcome => 'Storely mein aapka swagat hai';

  @override
  String get reportsLoadFailed => 'Yeh report nahi khuli';

  @override
  String get reportsThisMonth => 'Is mahine';

  @override
  String get reportsThisYear => 'Is saal';

  @override
  String get reportsPickDates => 'Tareekh chunein';

  @override
  String get reportsVsBefore => 'isse pehle ke dino se';

  @override
  String reportsMostSales(String when) {
    return 'Sabse zyada bikri: $when';
  }

  @override
  String get reportsProfit => 'Munafa';

  @override
  String get reportsAfterExpenses => 'Kharch ghatakar';

  @override
  String get reportsBeforeExpenses => 'Kharch ghatane se pehle';

  @override
  String get reportsProfitPartial =>
      'Bina khareed price wale items shamil nahi';

  @override
  String get reportsCollect => 'Lena hai';

  @override
  String reportsOverdue(String amount) {
    return '$amount 30 din se purana';
  }

  @override
  String reportsCustomerCount(int count) {
    return '$count customer';
  }

  @override
  String get reportsPay => 'Dena hai';

  @override
  String reportsSupplierCount(int count) {
    return '$count supplier';
  }

  @override
  String get reportsLowStock => 'Kam stock wale items';

  @override
  String reportsSoldOut(int count) {
    return '$count khatam';
  }

  @override
  String get reportsReturns => 'Wapsi';

  @override
  String reportsReturnCount(int count) {
    return '$count wapsi';
  }

  @override
  String get reportsAverageBill => 'Average bill';

  @override
  String reportsPurchasesUnrecorded(int count) {
    return '$count purchase mein payment ki jaankari nahi hai, isliye dena zyada ho sakta hai.';
  }

  @override
  String get reportsItemSales => 'Item bikri';

  @override
  String get reportsCustomerSales => 'Customer bikri';

  @override
  String get reportsBillProfit => 'Bill ka munafa';

  @override
  String get reportsSupplierDues => 'Supplier baaki';

  @override
  String get reportsNoSales => 'In tareekhon mein koi bikri nahi';

  @override
  String get reportsNoSupplierDues => 'Kisi supplier ko kuch dena nahi hai';

  @override
  String get reportsBySales => 'Zyada bikri';

  @override
  String get reportsByQuantity => 'Zyada quantity';

  @override
  String get reportsByProfit => 'Zyada munafa';

  @override
  String get reportsItemsSold => 'Kitne tarah ke item bike';

  @override
  String get reportsNoCost => 'Khareed price nahi';

  @override
  String reportsProfitAmount(String amount) {
    return 'Munafa $amount';
  }

  @override
  String partiesWalkInDues(String amount) {
    return '$amount un bills par jinmein customer save nahi hai';
  }

  @override
  String get reportsStockAdded => 'Joda gaya stock';

  @override
  String get reportsNoBill => 'Supplier bill nahi';

  @override
  String get cardSharePremium => 'Share karne ke liye Premium lein';

  @override
  String get cardPremiumHint =>
      'Yeh Premium design hai. Aap ise dekh sakte hain, aur Premium ke saath share kar sakte hain.';

  @override
  String get cardPremium => 'Premium';

  @override
  String get promoChipCards => 'Premium card designs';

  @override
  String moreWebFailed(String link) {
    return 'Browser nahi khula. Apne computer par $link kholein.';
  }

  @override
  String get webReqTitle => 'Website banwayein';

  @override
  String get webReqHeading => 'Aapki dukaan ki website';

  @override
  String get webReqIntro =>
      'Humein batayein aapko kya chahiye. Design aur price ke liye hum aapse contact karenge.';

  @override
  String get webReqShop => 'Dukaan ka naam';

  @override
  String get webReqPhone => 'Phone number';

  @override
  String get webReqCity => 'City';

  @override
  String get webReqSells => 'Aap kya bechte hain?';

  @override
  String get webReqNeeds => 'Website par kya chahiye?';

  @override
  String get webReqNeedItems => 'Mera saamaan dikhe';

  @override
  String get webReqNeedOrders => 'Order le sake';

  @override
  String get webReqNeedContact => 'Contact aur map';

  @override
  String get webReqNeedUnsure => 'Abhi tay nahi';

  @override
  String get webReqNote => 'Aur kuch batana hai?';

  @override
  String get webReqRequired => 'Kripya ise bharein';

  @override
  String get webReqPhoneInvalid => 'Sahi phone number daalein';

  @override
  String get webReqSend => 'Email se bhejein';

  @override
  String get webReqHow =>
      'Aapka email app in details ke saath khulega. Wahan aap send dabayein.';

  @override
  String webReqNoMail(String email) {
    return 'Email app nahi mila. Details copy ho gayi. Inhe $email par bhejein.';
  }

  @override
  String moreHi(String name) {
    return 'Namaste, $name 👋';
  }

  @override
  String moreProfileDone(int percent) {
    return '$percent% poora';
  }

  @override
  String get moreAddGstin => 'GSTIN jodein';

  @override
  String get moreAddPhone => 'Phone jodein';

  @override
  String get moreAddAddress => 'Pata jodein';

  @override
  String get moreAddType => 'Business type jodein';

  @override
  String get moreAddLogo => 'Logo jodein';

  @override
  String get appSettingsHint => 'Theme, bhasha, app lock';

  @override
  String get languageSamePhone => 'Phone ki bhasha';

  @override
  String get accDetails => 'Aapki jaankari';

  @override
  String get accYourName => 'Aapka naam';

  @override
  String get accNameHint => 'Zaroori nahi. Bill par nahi dikhega';

  @override
  String get accDeleteSub =>
      'Aapka account aur cloud copy hamesha ke liye hat jayegi';

  @override
  String get expAdd => 'Kharcha jodein';

  @override
  String get expEdit => 'Kharcha badlein';

  @override
  String get expSpent => 'Is mahine ka kharcha';

  @override
  String expSpentIn(String month) {
    return '$month ka kharcha';
  }

  @override
  String get expPrevMonth => 'Pichhla mahina';

  @override
  String get expNextMonth => 'Agla mahina';

  @override
  String get expAll => 'Saare kharche';

  @override
  String get expShowAll => 'Sab dikhayein';

  @override
  String get expEmpty => 'Is mahine koi kharcha nahi';

  @override
  String get expEmptyHint =>
      'Asli munafa dekhne ke liye rent, salary, chai ya transport jodein.';

  @override
  String get expDeleteTitle => 'Kharcha delete karein?';

  @override
  String expDeleteBody(String category, String amount) {
    return '$category ka $amount ka kharcha hatayein?';
  }

  @override
  String get expDeleted => 'Kharcha delete ho gaya';

  @override
  String get expLoadFailed => 'Kharche nahi khule';

  @override
  String expDeleteFailed(String error) {
    return 'Delete nahi hua: $error';
  }

  @override
  String get expAmount => 'Amount';

  @override
  String get expAmountNeeded => 'Amount daalein';

  @override
  String get expWhatFor => 'Kis cheez par kharcha hua?';

  @override
  String get expPaidBy => 'Kaise diya';

  @override
  String get expBank => 'Bank';

  @override
  String get expYesterday => 'Kal';

  @override
  String get expAddNote => 'Note jodein';

  @override
  String get expNote => 'Note (optional)';

  @override
  String get expSaving => 'Save ho raha hai…';

  @override
  String get expSave => 'Kharcha save karein';

  @override
  String get expCatRent => 'Kiraya';

  @override
  String get expCatSalary => 'Salary';

  @override
  String get expCatElectricity => 'Bijli';

  @override
  String get expCatTransport => 'Transport';

  @override
  String get expCatTea => 'Chai-nashta';

  @override
  String get expCatRepairs => 'Repair';

  @override
  String get expCatPhone => 'Phone-internet';

  @override
  String get expCatOther => 'Baaki';

  @override
  String get purNew => 'Nayi kharid';

  @override
  String get purOwnersOnly => 'Kharid sirf owner aur admin dekh sakte hain.';

  @override
  String get purLoadFailed => 'Kharid nahi khuli';

  @override
  String get purEmpty => 'Abhi koi kharid nahi';

  @override
  String get purEmptyHint =>
      'Supplier ka bill daalein. Stock judega aur kitna dena hai, yeh dikhega.';

  @override
  String get purSearch => 'Supplier, bill number ya item';

  @override
  String get purClearSearch => 'Search hatayein';

  @override
  String get purNothing => 'Yahan kuch nahi';

  @override
  String get purNothingHint => 'Doosri search ya filter try karein.';

  @override
  String get purNoSupplier => 'Koi supplier nahi';

  @override
  String get purFilterAll => 'Sab';

  @override
  String get purFilterToPay => 'Dena hai';

  @override
  String get purFilterOverdue => 'Late';

  @override
  String get purReturned => 'Wapas';

  @override
  String get purSuppliersToPay => 'Suppliers jinhe dena hai';

  @override
  String get purPay => 'Pay karein';

  @override
  String get purView => 'Dekhein';

  @override
  String purPayTo(String name) {
    return '$name ko pay karein';
  }

  @override
  String purViewWho(String name) {
    return '$name dekhein';
  }

  @override
  String purDaysLate(int count) {
    return '$count din late';
  }

  @override
  String purDueOn(String date) {
    return '$date tak dena hai';
  }

  @override
  String get purNoDueDate => 'Koi date tay nahi';

  @override
  String get purBoughtMonth => 'Is mahine kharida';

  @override
  String get purAll => 'Saari kharid';

  @override
  String purBillNo(String number) {
    return 'Bill $number';
  }

  @override
  String purLeft(String amount) {
    return '$amount baaki';
  }

  @override
  String get purSyncReview => 'Sync check karna zaroori hai';

  @override
  String get purSyncWaiting => 'Sync hona baaki';

  @override
  String get purOnline => 'Online';

  @override
  String get purReversed => 'Reverse ho gaya';

  @override
  String purOverdueDays(int count) {
    return '$count din late';
  }

  @override
  String get purPartPaid => 'Thoda diya';

  @override
  String get purNotNoted => 'Payment nahi likha';

  @override
  String get purErrPayments =>
      'Is par supplier payment darj hain. Pehle woh payment reverse karein, phir yeh kharid.';

  @override
  String get purErrStockUsed =>
      'Yeh nahi ho sakta, kyunki aaye stock mein se kuch bik chuka hai ya badla gaya hai.';

  @override
  String get purErrReturns =>
      'Yeh kharid reverse nahi ho sakti, kyunki iski wapasi (debit note) darj hai.';

  @override
  String get purErrReversed => 'Yeh kharid pehle hi reverse ho chuki hai.';

  @override
  String get purErrRefund =>
      'Wapasi baaki amount se zyada hai, isliye refund ka tareeka chunein.';

  @override
  String get purTerms => 'Payment ki details likhein';

  @override
  String get purTaxField => 'GST / Tax (₹)';

  @override
  String get purOtherCharges => 'Doosre charges (₹)';

  @override
  String get purDiscountField => 'Discount (₹)';

  @override
  String get purRoundOffField => 'Round-off (₹)';

  @override
  String get purRoundOffHelp =>
      'Bill kam karke round hua ho to aage minus lagayein.';

  @override
  String get purPayStatus => 'Payment status';

  @override
  String get purPaidNowAmount => 'Abhi diya amount (₹)';

  @override
  String get purPayMethod => 'Payment ka tareeka';

  @override
  String get purSetDue => 'Due date chunein (optional)';

  @override
  String purDueDate(String date) {
    return 'Due date: $date';
  }

  @override
  String get purBadAmounts => 'Sahi amount daalein, do decimal tak.';

  @override
  String get purBadPartial => 'Diya gaya amount sahi daalein.';

  @override
  String get purSaveTerms => 'Save karein';

  @override
  String get purTermsSaved => 'Payment ki details save ho gayi.';

  @override
  String get purReturnTitle => 'Item wapas karein (Debit note)';

  @override
  String purReturnable(String quantity, String cost) {
    return 'Wapas ho sakte hain: $quantity · $cost';
  }

  @override
  String get purReturnQty => 'Kitne wapas';

  @override
  String get purReason => 'Reason (kam se kam 3 akshar)';

  @override
  String get purTaxCredit => 'Tax / GST credit (₹, optional)';

  @override
  String get purReturnTotal => 'Wapasi ka total';

  @override
  String get purRefundDue => 'Supplier se refund lena hai';

  @override
  String get purRefundMethod => 'Refund ka tareeka';

  @override
  String get purReasonShort => 'Kam se kam 3 akshar ka reason likhein.';

  @override
  String purBadQty(String name) {
    return '$name ki quantity sahi nahi hai.';
  }

  @override
  String purQtyOver(String name, String limit) {
    return '$name ke $limit se zyada wapas nahi ho sakte.';
  }

  @override
  String get purReturnNone => 'Kam se kam ek item ki quantity daalein.';

  @override
  String get purBadTax => 'Tax ka sahi amount daalein.';

  @override
  String get purRecordReturn => 'Wapasi likhein';

  @override
  String get purReturnSaved => 'Wapasi darj ho gayi.';

  @override
  String get purReverse => 'Kharid reverse karein';

  @override
  String get purReverseBody =>
      'Reverse karne par aaya stock ghat jayega aur yeh kharid supplier ke baaki mein nahi ginegi.';

  @override
  String get purReverseReason =>
      'Reverse karne ka reason (kam se kam 3 akshar)';

  @override
  String get purReverseDone => 'Kharid reverse ho gayi.';

  @override
  String get purOne => 'Kharid';

  @override
  String get purReversedTitle => 'Reverse ki gayi kharid';

  @override
  String purReasonIs(String reason) {
    return 'Reason: $reason';
  }

  @override
  String purReversedOn(String date) {
    return '$date ko reverse kiya';
  }

  @override
  String get purPaySupplier => 'Supplier ko pay karein';

  @override
  String get purReturnItems => 'Item wapas karein';

  @override
  String get purNotNotedHint =>
      'Payment nahi likha hai, isliye yeh bill dene wale amount mein nahi gina gaya.';

  @override
  String get purSignInHint =>
      'Payment details likhne, item wapas karne ya kharid reverse karne ke liye sign in karke shop sync karein.';

  @override
  String get purFreight => 'Bhada';

  @override
  String get purRoundOff => 'Round-off';

  @override
  String purItems(int count) {
    return '$count item';
  }

  @override
  String get purPayments => 'Payments';

  @override
  String get purDebitNote => 'Debit note';

  @override
  String purReturnNo(String number) {
    return 'Wapasi $number';
  }

  @override
  String get purTakenOff => 'Dene wale amount se ghata';

  @override
  String purRefundBy(String method) {
    return 'Refund · $method';
  }

  @override
  String purPaidAmount(String amount) {
    return '$amount diye';
  }

  @override
  String purYouOwe(String amount) {
    return 'Aapko $amount dene hain';
  }

  @override
  String get purAllPaid => 'Kuch dena baaki nahi';

  @override
  String purPayBy(String date) {
    return '$date tak pay karein';
  }

  @override
  String purBatch(String number) {
    return 'Batch $number';
  }

  @override
  String purExpires(String date) {
    return 'Expiry $date';
  }

  @override
  String purCountReturned(String quantity) {
    return '$quantity wapas kiye';
  }

  @override
  String get spayNoAccess =>
      'Supplier payment sirf owner aur admin dekh sakte hain.';

  @override
  String get spayLoadFailed => 'Supplier payment nahi khule';

  @override
  String get spaySaved =>
      'Payment is phone par save hua. Shop mein pakka karne ke liye sync karein.';

  @override
  String get spayReverseTitle => 'Supplier payment reverse karein';

  @override
  String get spayReverseBody =>
      'Reverse karne par un bills ka baaki amount phir jud jayega.';

  @override
  String get spayReverseAction => 'Payment reverse karein';

  @override
  String get spayReversed => 'Supplier payment reverse ho gaya.';

  @override
  String get spayNotSynced => 'Abhi sync nahi hua';

  @override
  String spayLastSynced(String time) {
    return 'Aakhri sync: $time';
  }

  @override
  String get spayFailed => 'Dhyan dein / Nahi hua';

  @override
  String get spayConfirmed => 'Pakka';

  @override
  String get spayLocal => 'Sirf is phone par';

  @override
  String get spayPending => 'Sync baaki';

  @override
  String spayBalance(String amount) {
    return 'Pakka baaki: $amount';
  }

  @override
  String spayPendingHere(String amount) {
    return 'Is phone par sync baaki: $amount';
  }

  @override
  String spayProjected(String amount) {
    return 'Sync ke baad baaki: $amount';
  }

  @override
  String spayUnrecorded(int count) {
    return '$count kharid mein payment nahi likha hai, isliye baaki mein nahi gini gayi.';
  }

  @override
  String spayFailedCount(int count) {
    return '$count payment par dhyan dena hai.';
  }

  @override
  String get spayReceipts => 'Bills';

  @override
  String get spayNotRecorded => 'Nahi likha';

  @override
  String get spayAllocation => 'Kis bill ke liye?';

  @override
  String get spayFifo => 'Sabse purane baaki bill pehle';

  @override
  String get spayAmount => 'Amount (₹)';

  @override
  String get spayReference => 'Reference (optional)';

  @override
  String spayDate(String date) {
    return 'Payment ki date: $date';
  }

  @override
  String get spaySave => 'Payment save karein';

  @override
  String get spaySync => 'Payment sync karein';

  @override
  String get spayConfirmedList => 'Pakke hue payment';

  @override
  String spayRef(String reference) {
    return 'Ref: $reference';
  }

  @override
  String get spayReverse => 'Reverse';

  @override
  String get spayQueue => 'Sync hone wale payments';

  @override
  String get spayOneInvoice => 'Ek khaas bill';

  @override
  String npDecimals(int places) {
    return 'Number daalein, $places decimal tak';
  }

  @override
  String npPercentOf(String amount) {
    return '$amount par, GST ke saath items';
  }

  @override
  String npPercentOff(String amount, String total) {
    return '$total par $amount discount';
  }

  @override
  String get npDiscountPercent => 'Discount (%)';

  @override
  String get npMax100 => '100 ya kam daalein';

  @override
  String get npPercent => 'Percent (%)';

  @override
  String get npRupees => 'Rupaye (₹)';

  @override
  String get npUnfinished => 'Adhoori kharid';

  @override
  String get npStartNew => 'Nayi kharid shuru karein';

  @override
  String get npAddNewSupplier => 'Naya supplier jodein';

  @override
  String npAddNamed(String name) {
    return '“$name” jodein';
  }

  @override
  String get npWhoFrom => 'Yeh bill kiska hai?';

  @override
  String get npSearchSuppliers => 'Supplier khojein';

  @override
  String get npCashPurchase => 'Cash kharid, baad mein kuch dena nahi';

  @override
  String npMaxLines(int count) {
    return 'Ek kharid mein $count line tak ho sakti hain.';
  }

  @override
  String get npOwnersOnly => 'Kharid sirf owner aur admin ke liye hai';

  @override
  String get npDraftKept => 'Aapka draft safe hai.';

  @override
  String get npItemSearch => 'Naam, code ya barcode';

  @override
  String npFrom(String name) {
    return '$name se';
  }

  @override
  String get npRunningLow => 'Kam stock';

  @override
  String get npNewItem => 'Naya item';

  @override
  String get npNoMatch => 'Koi item nahi mila';

  @override
  String get npNoMatchHint =>
      'Yahan sirf stock wale items dikhte hain. Shop mein na ho to naya item jodein.';

  @override
  String get npAddNewItem => 'Naya item jodein';

  @override
  String npOnBill(String items) {
    return 'Is bill mein $items';
  }

  @override
  String npPacksFree(String quantity) {
    return '$quantity free';
  }

  @override
  String npPackEach(String quantity) {
    return 'har ek mein $quantity';
  }

  @override
  String npPercentOffLine(String percent) {
    return '$percent% discount';
  }

  @override
  String npAmountOffLine(String amount) {
    return '$amount discount';
  }

  @override
  String npInclGst(String rate) {
    return '$rate% GST ke saath';
  }

  @override
  String npPlusGst(String rate) {
    return '+ $rate% GST';
  }

  @override
  String get npNoCost => 'Cost nahi daali';

  @override
  String npLastCost(String amount) {
    return 'Pichhli cost $amount';
  }

  @override
  String npStock(String quantity) {
    return 'stock $quantity';
  }

  @override
  String npCameIn(String name, String size) {
    return '$size ke $name mein aaya tha. Use karne ke liye tap karein';
  }

  @override
  String get npPacks => 'pack';

  @override
  String get npPack => 'pack';

  @override
  String get npAdd => 'Jodein';

  @override
  String npLines(int count) {
    return '$count line';
  }

  @override
  String npOneLess(String name) {
    return '$name ek kam';
  }

  @override
  String npOneMore(String name) {
    return '$name ek aur';
  }

  @override
  String get npQtyPositive => 'Zero se zyada quantity daalein';

  @override
  String get npBadCost => 'Sahi cost daalein';

  @override
  String npAdds(String quantity, String cost, String mode, String total) {
    return '$quantity judenge, har ek $cost$mode. Line total $total.';
  }

  @override
  String get npModeWith => '(GST ke saath)';

  @override
  String get npModeBefore => '(GST se pehle)';

  @override
  String npCostUp(String percent, String amount) {
    return 'Cost $amount se $percent% badhi.';
  }

  @override
  String npCostDown(String percent, String amount) {
    return 'Cost $amount se $percent% ghati.';
  }

  @override
  String get npCostsOwners =>
      'Kharid ki cost sirf owner aur admin dekh sakte hain.';

  @override
  String npInStock(String quantity) {
    return 'Stock mein $quantity';
  }

  @override
  String npLastCostSmall(String amount) {
    return 'pichhli cost $amount';
  }

  @override
  String npCheckBill(String fields) {
    return 'Bill se milayein: $fields';
  }

  @override
  String npQuantity(String unit) {
    return 'Quantity ($unit)';
  }

  @override
  String npCostPer(String unit) {
    return 'Cost, har $unit';
  }

  @override
  String get npGstField => 'Is item par GST % (optional)';

  @override
  String get npGstRate => 'GST rate daalein, jaise 5, 12, 18 ya 28';

  @override
  String get npCostIs => 'Upar ki cost';

  @override
  String get npWithGst => 'GST ke saath';

  @override
  String get npBeforeGst => 'GST se pehle';

  @override
  String get npBoxTitle => 'Box, free item aur discount';

  @override
  String npLastPack(String name, String size) {
    return 'Pichhli baar $size ke $name mein kharida. Yahi rakhein';
  }

  @override
  String npPerPack(String unit) {
    return 'Ek box ya pack mein $unit';
  }

  @override
  String npPerPackHelp(String unit) {
    return 'Bill mein box gine hon to bharein. Stock $unit mein hi gina jayega.';
  }

  @override
  String get npPackName => 'Pack ka naam, jaise Box';

  @override
  String get npFree => 'Free quantity';

  @override
  String get npFreeHelp => '10 + 1 free ho to upar 10 aur yahan 1 daalein.';

  @override
  String npLineDiscount(String unit) {
    return 'Is line par discount ($unit)';
  }

  @override
  String get npNewPriceTitle => 'Naya selling price ya MRP';

  @override
  String get npNewPrice => 'Naya selling price (₹)';

  @override
  String npNowKeeps(String amount) {
    return 'Abhi $amount. Khaali chhodein to yahi rahega.';
  }

  @override
  String get npNewMrp => 'Naya MRP (₹)';

  @override
  String get npNoMrp => 'Abhi koi MRP save nahi.';

  @override
  String get npBatchTitle => 'Batch aur expiry (optional)';

  @override
  String get npBatchNo => 'Batch number';

  @override
  String get npChooseExpiry => 'Expiry date chunein';

  @override
  String get npClearExpiry => 'Expiry hatayein';

  @override
  String get npAddToPurchase => 'Kharid mein jodein';

  @override
  String get npUpdateLine => 'Line update karein';

  @override
  String get npAddAgain => 'Doosri cost ya batch mein phir jodein';

  @override
  String get npLeaveTitle => 'Naye badlaav save kiye bina niklein?';

  @override
  String get npLeaveBody =>
      'Pehle save kiya draft safe hai. Naye badlaav save nahi ho sake.';

  @override
  String get npLeave => 'Niklein';

  @override
  String get npBillDiscount => 'Poore bill par discount';

  @override
  String npMakeIt(String amount) {
    return '$amount karein';
  }

  @override
  String get npHowMuchPaid => 'Kitna diya?';

  @override
  String get npPaidNow => 'Abhi diya (₹)';

  @override
  String get npPaidNowNeeded => 'Abhi diya amount daalein';

  @override
  String npRemoved(String name) {
    return '$name hata diya';
  }

  @override
  String get npTooManySplit =>
      '200 line tak hi chalengi. Pehle file ko split karein.';

  @override
  String get npTooMany => '200 line tak hi chalengi.';

  @override
  String get npMaybeSaved => 'Yeh bill shayad pehle se save hai';

  @override
  String get npPhotosBefore => 'Yeh photos pehle ek kharid mein jodi gayi thi.';

  @override
  String npBeforeFrom(String supplier, String date, String amount) {
    return '$supplier se $date ki $amount ki kharid pehle se hai.';
  }

  @override
  String get npThisSupplier => 'is supplier';

  @override
  String get npAddAnyway => 'Phir bhi jodein';

  @override
  String get npDoNotAdd => 'Na jodein';

  @override
  String get npDiscardTitle => 'Kharid ka draft hatayein?';

  @override
  String get npDiscardBody =>
      'Save kiya draft aur saari lines hat jayengi. Stock nahi badla hai.';

  @override
  String get npKeepDraft => 'Draft rakhein';

  @override
  String npSaved(String items) {
    return 'Kharid save hui · $items';
  }

  @override
  String get npDiscardDraft => 'Draft hatayein';

  @override
  String get npSaving => 'Kharid save ho rahi hai…';

  @override
  String get npStockHint => 'Stock tabhi badlega jab aap kharid save karenge.';

  @override
  String get npSaveNew => 'Save aur nayi';

  @override
  String npWillOwe(String amount) {
    return 'Aapko $amount dene honge';
  }

  @override
  String get npPaidFull => 'Poora diya';

  @override
  String get npSavingDraft => 'Draft save ho raha hai…';

  @override
  String get npDraftSaved => 'Draft is phone par save hai';

  @override
  String npDraftFailed(String error) {
    return 'Draft save nahi hua: $error';
  }

  @override
  String get npTryAgain => 'Phir se save karein';

  @override
  String get npChooseSupplier => 'Supplier chunein';

  @override
  String npOweAlready(String amount) {
    return 'Pehle se $amount dene hain';
  }

  @override
  String get npBillNumber => 'Bill number';

  @override
  String get npAddNumber => 'Number daalein';

  @override
  String get npSupplierBillNo => 'Supplier ka bill number';

  @override
  String get npBillNoHelp => 'Ek hi bill do baar save nahi hoga.';

  @override
  String get npScanItem => 'Item scan karein';

  @override
  String get npImportFile => 'File jodein';

  @override
  String get npGstTyped => 'GST (aapka daala)';

  @override
  String get npGstOnBill => 'Is bill par GST';

  @override
  String get npGstAmount => 'GST (₹)';

  @override
  String npGstBlank(String amount) {
    return 'Khaali chhodein to items ka GST lagega: $amount';
  }

  @override
  String get npGstLeaveOut => 'Jo GST cost mein pehle se hai, use na daalein.';

  @override
  String get npFreightTitle => 'Bhada aur doosre charges';

  @override
  String get npCharges => 'Charges (₹)';

  @override
  String npDiscountPct(String percent) {
    return 'Discount ($percent%)';
  }

  @override
  String npItemsBeforeGst(String items) {
    return '$items, GST se pehle';
  }

  @override
  String get npPrintedTitle => 'Bill par chhapa total';

  @override
  String get npPrintedField => 'Chhapa total (₹)';

  @override
  String get npPrintedHelp => 'Storely dekhega ki kharid itni hi banti hai.';

  @override
  String get npNotYet => 'Abhi nahi';

  @override
  String get npPartOfIt => 'Thoda';

  @override
  String get npInFull => 'Poora';

  @override
  String get npHavePaid => 'Kya aapne pay kar diya?';

  @override
  String get npUntilChoose =>
      'Jab tak nahi chunenge, yeh bill dene wale amount mein nahi ginega.';

  @override
  String get npRestBy => 'Baaki kab tak dena hai';

  @override
  String get npNote => 'Note';

  @override
  String get npNoteField => 'Is kharid ka note';

  @override
  String npDays(int count) {
    return '$count din';
  }

  @override
  String get npPickDate => 'Date chunein';

  @override
  String get npClearDue => 'Due date hatayein';

  @override
  String get npNewToShop => 'Aapki shop mein naya';

  @override
  String npFileRow(String number) {
    return 'File line $number';
  }

  @override
  String npCheck(String fields) {
    return 'Check karein: $fields';
  }

  @override
  String npLineDetails(String name) {
    return '$name ka GST, box aur discount';
  }

  @override
  String npRemove(String name) {
    return '$name hatayein';
  }

  @override
  String get npCheckPrinted => 'Chhape total se milayein';

  @override
  String npMoreThan(String difference, String total) {
    return 'Chhape $total se $difference zyada';
  }

  @override
  String npLessThan(String difference, String total) {
    return 'Chhape $total se $difference kam';
  }

  @override
  String get npMatches => 'Chhape total se match karta hai';

  @override
  String npPutRoundOff(String amount) {
    return '$amount round-off mein daalein';
  }

  @override
  String pbCheckDetails(String fields) {
    return 'Bill ki yeh details check karein: $fields.';
  }

  @override
  String pbCheckLine(String name, String fields) {
    return '$name check karein: $fields.';
  }

  @override
  String get pbDiscountOver => 'Discount bill ke amount se zyada hai.';

  @override
  String get pbRoundOffBig =>
      'Round-off bahut zyada hai. Item ke rate check karein.';

  @override
  String pbMismatch(String printed, String total) {
    return 'Bill par $printed hai par yahan $total ban raha hai. Items, GST, charges, discount aur round-off check karein.';
  }

  @override
  String get pbNeedSupplier => 'Payment likhne ke liye supplier chunein.';

  @override
  String get pbNeedPaid => 'Abhi diya amount daalein.';

  @override
  String get pbPaidCovers =>
      'Diya amount poore bill ke barabar hai. \"Poora\" chunein.';

  @override
  String get pbDueEarly => 'Due date kharid ki date se pehle hai.';

  @override
  String get pfBillNumber => 'bill number';

  @override
  String get pfBillDate => 'bill ki date';

  @override
  String get pfFreight => 'bhada';

  @override
  String get pfRoundOff => 'round-off';

  @override
  String get pfPrinted => 'chhapa total';

  @override
  String get pfFree => 'free quantity';

  @override
  String get pfPackSize => 'ek box ya pack mein kitne';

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
  String get brWhich => 'Yeh kaun sa item hai?';

  @override
  String get brNeedName => 'Item ka naam daalein';

  @override
  String get brNameTaken =>
      'Is naam ka item pehle se hai. Use chunne ke liye Badlein dabayein.';

  @override
  String get brNeedPrice => 'Selling price daalein';

  @override
  String get brNeedUnit => 'Unit daalein';

  @override
  String get brNeedPack => 'Ek mein kitne hain, yeh daalein';

  @override
  String get brLeaveTitle => 'Yeh bill chhodein?';

  @override
  String get brLeaveBody =>
      'Kuch nahi joda gaya. Baad mein iski photo phir se padhni hogi.';

  @override
  String get brStay => 'Rukein';

  @override
  String get brTitle => 'Items check karein';

  @override
  String brWaiting(int count) {
    return '$count ka jawab baaki';
  }

  @override
  String brAdd(int count) {
    return '$count item kharid mein jodein';
  }

  @override
  String get brIntro =>
      'Storely Stocker bill galat padh sakta hai. Batayein ki har line kaun sa item hai. Phir Storely amount milayega aur jo dekhna hai use dikhayega.';

  @override
  String brFrom(String name) {
    return '“$name” ka bill';
  }

  @override
  String brOnPurchase(String name) {
    return 'Is kharid ka supplier: $name';
  }

  @override
  String brAddSupplier(String name) {
    return '“$name” ko naya supplier jodein';
  }

  @override
  String brShowAll(int count) {
    return 'Saari $count lines dikhayein';
  }

  @override
  String get brOnBill => 'Bill par';

  @override
  String get brNoName => 'Naam padha nahi gaya';

  @override
  String get brLeftOut => 'Is kharid mein nahi hai';

  @override
  String brYourItem(String name) {
    return 'Aapka item: $name';
  }

  @override
  String get brNewForShop => 'Aapki shop ka naya item';

  @override
  String get brItemName => 'Item ka naam';

  @override
  String get brSameNew => 'Upar wala hi naya item';

  @override
  String get brPrice => 'Selling price (₹)';

  @override
  String get brUnit => 'Unit, jaise pcs ya kg';

  @override
  String brInOne(String unit, String pack) {
    return 'Ek $pack mein $unit';
  }

  @override
  String brInOneHelp(String unit) {
    return 'Stock $unit mein gina jaata hai. Bill bhi $unit mein ho to 1 daalein.';
  }

  @override
  String get brChange => 'Badlein';

  @override
  String get brAnother => 'Doosra item';

  @override
  String get brPutBack => 'Wapas layein';

  @override
  String get brLeaveOut => 'Chhod dein';

  @override
  String get brSearch => 'Apne items khojein';

  @override
  String brNewNamed(String name) {
    return 'Naya item “$name”';
  }

  @override
  String get irRowLimit =>
      'Line number 2020 se zyada hai. File split karein ya ise hatayein.';

  @override
  String irExclude(String problem) {
    return '$problem Is line ko hatayein ya file theek karein.';
  }

  @override
  String get irConflict =>
      'Code aur barcode alag-alag item ke hain. File theek karein ya ise hatayein.';

  @override
  String get irChoose => 'Maujooda item chunein ya naya banayein.';

  @override
  String get irTracked => 'Stock wala item chunein.';

  @override
  String get irDiffers =>
      'Code ya barcode is item se alag hai. File theek karein ya naya item banayein.';

  @override
  String irConvert(String unit) {
    return 'Jodne se pehle file mein quantity $unit mein badlein.';
  }

  @override
  String get irBelongs =>
      'Yeh code ya barcode kisi item ka hai. Use chunein ya file theek karein.';

  @override
  String get irNumbers => 'Zero se zyada quantity aur sahi cost daalein.';

  @override
  String get irDecimals => 'Sahi number daalein, chaar decimal tak.';

  @override
  String get irCreate => 'Naya item banayein';

  @override
  String irExisting(String name, String code) {
    return 'Maujooda: $name · $code';
  }

  @override
  String get irNoCode => 'code nahi';

  @override
  String irSameAs(int number, String name) {
    return 'Line $number wala hi naya item: $name';
  }

  @override
  String irLinked(String name) {
    return 'Juda item: $name';
  }

  @override
  String get irSelectOne => 'Kam se kam ek sahi line chunein.';

  @override
  String irReviewRow(int number) {
    return 'Jodne se pehle line $number dekhein.';
  }

  @override
  String get irConfirmRepeat => 'Batayein ki yeh sach mein doosri kharid hai.';

  @override
  String get irIdentical =>
      'Ek hi naye item ki sab lines mein details ek jaisi honi chahiye. File theek karein ya alag item chunein.';

  @override
  String get irTitle => 'Kharid ki file dekhein';

  @override
  String get irOwners => 'Yeh sirf owner aur admin ke liye hai.';

  @override
  String get irIntro =>
      'Har line dekhein. Jahan sirf naam milta hai, wahan aap chunein. Maujooda items ke daam ke rules wahi rahenge.';

  @override
  String get irRemember =>
      'Lines jodne par aapke chunaav save honge. Storely yaad rakhega ki supplier ka kaun sa naam kis item ka hai.';

  @override
  String get irMaybe => 'Yeh file shayad pehle se darj hai';

  @override
  String get irMaybeHint =>
      'Tabhi haan karein jab yeh sach mein doosri kharid ho.';

  @override
  String irRow(int number, String name) {
    return 'Line $number: $name';
  }

  @override
  String get irInvalid => 'Galat line';

  @override
  String get irIncluded => 'Shaamil';

  @override
  String get irExcluded => 'Shaamil nahi';

  @override
  String get irMatch => 'Milta item';

  @override
  String get irChooseHint => 'Item chunein';

  @override
  String get irUnitCost => 'Ek ki cost';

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
  String get irAdd => 'Dekhi hui lines jodein';

  @override
  String get errGeneric => 'Kuch gadbad hui. Phir se try karein.';

  @override
  String get errNetwork =>
      'Connect nahi hua. Internet dekhein aur phir se try karein.';

  @override
  String get askHeldTitle => 'Hold kiya bill hatayein?';

  @override
  String askHeldBody(String name) {
    return '“$name” aur iske items hat jayenge.';
  }

  @override
  String get askHandoffTitle => 'Yeh cart hatayein?';

  @override
  String get askInviteTitle => 'Yeh invite cancel karein?';

  @override
  String askInviteBody(String email) {
    return '$email isse aapki shop mein nahi jud payenge.';
  }

  @override
  String get askInviteKeep => 'Invite rakhein';

  @override
  String get askInviteAction => 'Invite cancel karein';

  @override
  String askFieldTitle(String name) {
    return '“$name” hatayein?';
  }

  @override
  String get askFieldBody =>
      'Is field mein bhari details kisi party mein nahi dikhengi.';

  @override
  String get askPriceTitle => 'Yeh price hatayein?';

  @override
  String askPriceBody(String party, String item) {
    return '$party ke bill mein $item ka normal price lagega.';
  }

  @override
  String get askPriceAction => 'Hatayein';

  @override
  String get askUnitBody => 'Yeh unit baad mein phir jod sakte hain.';

  @override
  String get askLeaveTitle => 'Badlaav chhod dein?';

  @override
  String get askPartyLeave =>
      'Is party ki bhari details abhi save nahi hui hain.';

  @override
  String get inviteBadEmail => 'Poora email daalein, jaise name@gmail.com';

  @override
  String get spayYouOwe => 'Aapko dena hai';

  @override
  String spayWaiting(String amount) {
    return '$amount payment sync hona baaki hai';
  }

  @override
  String profitTitle(String bill) {
    return '$bill ka profit';
  }

  @override
  String get profitSales => 'Sale (discount ke baad)';

  @override
  String get profitCost => 'Laagat';

  @override
  String get profitGross => 'Gross profit';

  @override
  String get profitLoss => 'Nuksaan';

  @override
  String get profitNet => 'Net profit';

  @override
  String get profitNetLoss => 'Net nuksaan';

  @override
  String get profitCommissionPercent => 'Partner commission %';

  @override
  String get profitCommission => 'Commission dena hai';

  @override
  String get profitSave => 'Commission save karein';

  @override
  String get profitSaved => 'Is bill ka commission save ho gaya';

  @override
  String get aboutTagline => 'Aapki dukaan ke bill, stock aur baaki';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutGoodToKnow => 'Kaam ki baatein';

  @override
  String get aboutOffline => 'Owner bina internet ke bhi bill bana sakte hain.';

  @override
  String get aboutBackup =>
      'Free mein 100 items aur 500 bills ka online backup hota hai. Premium mein isse zyada.';

  @override
  String get aboutData => 'Aapki dukaan ka data aapka hi rehta hai.';

  @override
  String partyBalanceAfter(String amount) {
    return 'Baaki $amount';
  }

  @override
  String get labelsTitle => 'Har item ke labels';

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
    return '$_temp0 · items aur copies chunne ke liye tap karein';
  }

  @override
  String labelsCopiesOf(String item) {
    return '$item ke labels';
  }

  @override
  String get labelsSearch => 'Items khojein';

  @override
  String get labelsOneEach => 'Har ek ka 1';

  @override
  String get labelsMatchStock => 'Stock jitne';

  @override
  String get labelsNone => 'Koi nahi';

  @override
  String get labelsFewer => 'Kam karein';

  @override
  String get labelsMore => 'Badhayein';

  @override
  String labelsInStock(String quantity) {
    return 'Stock mein: $quantity';
  }

  @override
  String get labelsDone => 'Ho gaya';

  @override
  String staffPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count log',
      one: '1 vyakti',
    );
    return '$_temp0';
  }

  @override
  String staffWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aur ka judna baaki hai',
      one: '1 aur ka judna baaki hai',
    );
    return '$_temp0';
  }

  @override
  String get staffHeroHint => 'Woh apne phone se bill banate hain';

  @override
  String get staffManagers => 'Owner aur admin';

  @override
  String get staffNone =>
      'Abhi koi staff nahi hai. Jo log aapki dukaan mein bill banate hain, unhe jodein.';

  @override
  String get staffWaiting => 'Judna baaki';

  @override
  String staffYou(String name) {
    return '$name (aap)';
  }

  @override
  String staffSent(String date) {
    return '$date ko bheja';
  }

  @override
  String staffJoined(String date) {
    return '$date ko jude';
  }

  @override
  String get staffWhatCanDo => 'Woh kya kar sakte hain?';

  @override
  String get staffEmailHelp =>
      'Woh apne phone par isi Google account se Storely mein login karke aapki dukaan se judte hain.';

  @override
  String get staffSend => 'Invite bhejein';

  @override
  String staffInvited(String email) {
    return '$email ke liye invite save ho gaya';
  }

  @override
  String get staffInviteCancelled => 'Invite cancel ho gaya';

  @override
  String get staffRemoveAction => 'Dukaan se hatayein';

  @override
  String staffRemoveTitle(String name) {
    return '$name ko hatayein?';
  }

  @override
  String get staffRemoveBody =>
      'Woh aapki dukaan nahi khol payenge. Unke banaye bills bane rahenge.';

  @override
  String staffRemoved(String name) {
    return '$name ko hata diya';
  }

  @override
  String staffRoleSaved(String name, String role) {
    return '$name ab $role hain';
  }

  @override
  String get jobAskOwner => 'Dukaan ke owner se kahein';

  @override
  String get jobAskOwnerHint =>
      'Yeh is dukaan mein aapke kaam mein shaamil nahi hai. Owner ise Staff page se allow kar sakte hain.';

  @override
  String get jobBilling => 'Billing';

  @override
  String get jobBillingHint => 'Bill banana, payment lena';

  @override
  String get jobItems => 'Items aur stock';

  @override
  String get jobItemsHint => 'Items jodna aur badalna';

  @override
  String get jobPurchases => 'Purchases';

  @override
  String get jobPurchasesHint => 'Supplier ke bill jodna, laagat dekhna';

  @override
  String get jobReturns => 'Returns';

  @override
  String get jobReturnsHint => 'Bill cancel karna, returns lena';

  @override
  String get jobExpensesHint => 'Dukaan ke kharche jodna';

  @override
  String get jobReportsHint => 'Sales aur profit dekhna';

  @override
  String staffPersonCan(String name) {
    return '$name kya kar sakte hain?';
  }

  @override
  String get staffAllowAll => 'Sab allow karein';

  @override
  String get staffLookUp => 'Saara staff items aur customers dekh sakta hai.';

  @override
  String get staffOwnerAllows => 'Isse zyada sirf owner allow kar sakte hain.';

  @override
  String get staffTabPeople => 'Log';

  @override
  String get staffTabJobs => 'Kaun kya kar sakta hai';

  @override
  String get staffOwnerAll => 'Owner sab kuch kar sakte hain.';

  @override
  String get staffTapPerson =>
      'Kisi ka kaam badalne ke liye unke naam par tap karein.';

  @override
  String get staffLeave => 'Is page par kiye badlav save nahi hue hain.';

  @override
  String staffJobsSaved(String name) {
    return '$name ke kaam save ho gaye';
  }

  @override
  String get adminCanAll =>
      'Admin staff ke saare kaam kar sakte hain, dukaan ki settings badal sakte hain aur staff jod sakte hain.';

  @override
  String get staffMakeAdmin => 'Admin banayein';

  @override
  String staffMakeAdminTitle(String name) {
    return '$name ko admin banayein?';
  }

  @override
  String get staffMakeStaff => 'Staff banayein';

  @override
  String staffMakeStaffTitle(String name) {
    return '$name ko staff banayein?';
  }

  @override
  String get staffMakeStaffBody =>
      'Phir woh sirf bill bana sakenge. Unke page par aap aur kaam de sakte hain.';

  @override
  String get caFilesTitle => 'CA ke liye files';

  @override
  String get caFilesHint => 'Ek mahine ka GST, bikri, kharid aur hisaab';

  @override
  String get caFixTitle => 'Bhejne se pehle theek karein';

  @override
  String get caFix => 'Theek karein';

  @override
  String caNoHsn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items HSN code ke bina bike',
      one: '1 item HSN code ke bina bika',
    );
    return '$_temp0';
  }

  @override
  String caNoGstin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplier bills mein GSTIN nahi hai',
      one: '1 supplier bill mein GSTIN nahi hai',
    );
    return '$_temp0';
  }

  @override
  String get caFixItems => 'Bina HSN code wale items';

  @override
  String get caFixSuppliers => 'Bina GSTIN wale suppliers';

  @override
  String get caOneOff =>
      'Bill par likha gaya, isliye badalne ke liye koi item nahi hai';

  @override
  String get caAllFixed => 'Sab theek ho gaya';

  @override
  String get caAllFixedHint => 'Files mein nayi jaankari aayegi.';

  @override
  String get caMonthOpen =>
      'Yeh mahina abhi khatam nahi hua hai. Files mein aaj tak ka hisaab hai.';

  @override
  String get caGst => 'GST';

  @override
  String get caGstOff =>
      'GST files regular GST scheme wali dukaanon ke liye hain. Apni scheme More mein Store Profile mein chunein.';

  @override
  String get caAccounts => 'Hisaab';

  @override
  String get caOptional => 'Agar CA maange';

  @override
  String get caGstSummary => 'GSTR-3B ke liye GST summary';

  @override
  String get caGstSummaryHint => 'Excel · bikri aur kharid par tax';

  @override
  String get caGstSummarySales => 'Excel · bikri par tax';

  @override
  String get caSales => 'Bikri aur wapsi';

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
      other: '$count wapsi',
      one: '1 wapsi',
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
      other: '$count kharche',
      one: '1 kharcha',
    );
    return '$_temp0';
  }

  @override
  String get caMoney => 'Paisa aaya aur gaya';

  @override
  String get caMoneyHint => 'Excel · cash, UPI, card, bank';

  @override
  String get caBalances => 'Lena aur dena';

  @override
  String get caBalancesHint => 'Excel · har party ka baaki';

  @override
  String get caStock => 'Mahine ke aakhir ka stock';

  @override
  String get caStockHint => 'Excel · aaj ke khareed price par value';

  @override
  String get caAllBills => 'Sabhi bills PDF mein';

  @override
  String caAllBillsHint(String bills) {
    return 'Badi file · $bills';
  }

  @override
  String caShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files CA ko bhejein',
      one: '1 file CA ko bhejein',
    );
    return '$_temp0';
  }

  @override
  String get caPick => 'Bhejne ke liye files chunein';

  @override
  String get caMaking => 'Files ban rahi hain…';

  @override
  String caFailed(String error) {
    return 'Files nahi ban paayi: $error';
  }

  @override
  String get caNoPurchases =>
      'Supplier ke bill aur payment shaamil nahi hain, kyunki purchases aapke kaam mein nahi hai.';

  @override
  String get purReturnGstAuto => 'Khaali chhodein to bill ka GST lagega.';

  @override
  String get purReturnWorking => 'Total nikaal rahe hain…';

  @override
  String get purReturnItemsValue => 'Items ki value';

  @override
  String get purReturnDiscount => 'Discount aur round-off';

  @override
  String get dayBookSuppliers => 'Suppliers';

  @override
  String get dayBookSupplierPaid => 'Supplier ko payment';

  @override
  String get dayBookSupplierRefund => 'Supplier se refund';

  @override
  String get dayBookNoSuppliers =>
      'Supplier ko diye paise yahan nahi gine gaye, kyunki purchases aapke kaam mein nahi hai.';

  @override
  String syncWaitingJob(int count, String job) {
    return '$count badlav sync hona baaki. Owner se kahein ki aapke liye $job chalu karein.';
  }

  @override
  String syncAskOwner(String records, String job) {
    return '$records: owner se kahein ki aapke liye $job chalu karein. Tab tak ye isi phone par rahenge, phir upload honge.';
  }

  @override
  String get caCess =>
      'Is mahine ke kuch bills mein cess hai. GSTR-1 file mein cess nahi aata, isliye CA se ise jodne ko kahein. GST summary mein cess dikhta hai.';

  @override
  String get updateAskTitle => 'Naya Storely taiyaar hai';

  @override
  String get updateMustTitle => 'Storely update karein';

  @override
  String get updateMustDetail =>
      'Aap bill banate reh sakte hain. Woh is phone par rahenge aur update ke baad sync honge.';

  @override
  String get updateAction => 'Update';

  @override
  String get updateLater => 'Baad mein';

  @override
  String get updateKeepBilling => 'Abhi bill banate rahein';

  @override
  String get updateSyncPaused =>
      'Phir se sync karne ke liye Storely update karein';

  @override
  String get updateOpenFailed =>
      'Play Store nahi khula. Use kholkar Storely dhoondhein.';

  @override
  String get appMaintenance =>
      'Storely ka maintenance chal raha hai. Aap bill banate reh sakte hain.';

  @override
  String get appNoticeClose => 'Notice band karein';
}

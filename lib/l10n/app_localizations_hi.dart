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
  String get welcomeTitle => 'Storely में आपका स्वागत है';

  @override
  String get welcomeCreate => 'शुरू करने के लिए अपनी दुकान का नाम लिखें';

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
  String get storeEditShopRestricted => 'केवल एडमिन या मालिक बदलाव कर सकते हैं';

  @override
  String get storeRoleOwner => 'मालिक';

  @override
  String get storeRoleAdmin => 'एडमिन';

  @override
  String get storeRoleStaff => 'कर्मचारी';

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
  String get storeThemeHint => 'फ़ोन की थीम, हल्की थीम या गहरी थीम चुनें।';

  @override
  String get storeThemeSystem => 'फ़ोन की थीम';

  @override
  String get storeThemeLight => 'हल्की';

  @override
  String get storeThemeDark => 'गहरी';

  @override
  String get storeLanguageAuto => 'अपने आप';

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
  String get storeMembers => 'टीम के सदस्य';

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
      'दुकान टैब में सामान, बिल और सिंक की सेटिंग्स तय करें।';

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
  String get homeQaNewPurchase => 'नई खरीद';

  @override
  String get homeQaAddExpense => 'खर्चा जोड़ें';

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
      'Choose your language. इसे बाद में स्टोर सेटिंग में बदल सकते हैं।';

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
      'मालिक से कहें कि स्टोर → टीम के सदस्य से आपका Gmail पता आमंत्रित करें।';

  @override
  String get joinBusinessStep2 =>
      'फिर उसी Google खाते से यहाँ जारी रखें। आप अपने-आप उनके व्यवसाय से जुड़ जाएँगे।';

  @override
  String get joinNoInviteTitle => 'अभी कोई आमंत्रण नहीं';

  @override
  String joinNoInviteBody(String email) {
    return '$email के लिए कोई आमंत्रण नहीं है। मालिक से कहें कि स्टोर → टीम के सदस्य से यह Gmail पता आमंत्रित करें, फिर दोबारा कोशिश करें।';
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
      'आपके खाते में एक से ज़्यादा व्यवसाय हैं। इस फ़ोन पर खोलने के लिए एक चुनें। बाद में स्टोर, व्यवसाय में बदल सकते हैं।';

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
  String get moreGstinMissing =>
      'GSTIN नहीं जोड़ा · टैक्स इनवॉइस छापने के लिए जोड़ें';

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
  String accPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव सिंक होना बाकी',
      one: '1 बदलाव सिंक होना बाकी',
    );
    return '$_temp0';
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
  String get dayBookCashHint => 'मिला नकद, नकद वापसी और नकद खर्च घटाकर।';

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
  String get reportsToCollect => 'सभी बिलों का बाकी';

  @override
  String get reportsLastWeek => 'पिछले 7 दिनों की बिक्री';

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
  String get moreGetWebsiteSoon => 'आपकी दुकान की वेबसाइट जल्द आ रही है।';

  @override
  String get moreStaff => 'स्टाफ़';

  @override
  String get moreWeb => 'वेब पर Storely';

  @override
  String get moreWebSoon => 'कंप्यूटर के ब्राउज़र पर Storely जल्द आ रहा है।';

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
  String get calcTitle => 'कैलकुलेटर';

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
}

import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';

/// Stable search targets keep matching independent of the displayed locale.
enum SettingsSearchTarget {
  shopProfile(
    'shop store profile name address city pincode state phone email GSTIN PAN logo business type industry TDS TCS MSME website details '
    'दुकान की जानकारी दुकान का नाम स्टोर प्रोफ़ाइल पता शहर पिनकोड राज्य फ़ोन ईमेल जीएसटी पैन',
  ),
  billSettings(
    'bill settings billing invoice layout logo footer signature number paper size '
    'template design theme colour color copies duplicate triplicate '
    'numbering invoice number prefix thermal receipt style '
    'बिल सेटिंग्स बिलिंग इनवॉइस चालान नंबर लोगो फ़ुटर हस्ताक्षर डिज़ाइन पेपर आकार रसीद की शैली',
  ),
  printer(
    'printing thermal bluetooth usb otg 58 mm 80 mm paper test print '
    'प्रिंटर प्रिंटिंग थर्मल ब्लूटूथ यूएसबी 58 मिमी 80 मिमी परीक्षण प्रिंट',
  ),
  reminders(
    'reminders notification alert daily sales summary dues payments collect low stock time '
    'रिमाइंडर सूचना याद बिक्री वसूली कम स्टॉक समय',
  ),
  taxPricing(
    'tax pricing GST default GST tax mode category units inclusive exclusive '
    'टैक्स जीएसटी टैक्स मोड श्रेणी इकाई कीमत मूल्य दर',
  ),
  categories('catalog category कैटलॉग श्रेणी सामान'),
  purchases('catalog purchase returns stock-in खरीद आपूर्तिकर्ता वापसी'),
  lowStock(
    'catalog low stock threshold inventory warning कम भंडार स्टॉक सीमा न्यूनतम स्टॉक',
  ),
  audit('data & security activity audit history logs ऑडिट गतिविधि इतिहास'),
  backup(
    'data & security file export import backup restore बैकअप फ़ाइल बहाल निर्यात आयात',
  ),
  appSettings(
    'data & security theme appearance dark light language lock security '
    'थीम भाषा डार्क लाइट लॉक सुरक्षा',
  ),
  account('account sign in login premium subscription खाता लॉगिन प्रीमियम'),
  signIn('account sign in login premium subscription खाता लॉगिन प्रीमियम'),
  cloudSync('account cloud backup sync synchronization खाता क्लाउड बैकअप सिंक'),
  businesses(
    'account business businesses shop shops switch add join multiple branch '
    'खाता व्यवसाय दुकान दुकानें बदलें जोड़ें जुड़ें शाखा',
  ),
  members(
    'account staff invite members access permissions खाता कर्मचारी सदस्य टीम अनुमति',
  ),
  premium(
    'premium subscription plan upgrade cloud web app प्रीमियम सदस्यता क्लाउड',
  ),
  help(
    'help & about support report a problem error bug guide '
    'मदद सहायता समस्या रिपोर्ट गाइड',
  ),
  privacy('help & about privacy data policy मदद गोपनीयता डेटा'),
  about('help & about app version मदद संस्करण');

  const SettingsSearchTarget(this.aliases);
  final String aliases;

  String title(AppLocalizations l10n) => switch (this) {
    shopProfile => l10n.storeShopProfile,
    billSettings => l10n.bsTitle,
    printer => l10n.prTitle,
    reminders => l10n.reminders,
    taxPricing => l10n.storeTaxPricing,
    categories => l10n.storeCategories,
    purchases => l10n.storePurchases,
    lowStock => l10n.storeLowStock,
    audit => l10n.storeAudit,
    backup => l10n.storeBackup,
    appSettings => l10n.storeAppSettings,
    account => l10n.storeAccount,
    signIn => l10n.storeSignIn,
    cloudSync => l10n.storeCloudSync,
    businesses => l10n.bizTitle,
    members => l10n.storeMembers,
    premium => l10n.storePremium,
    help => l10n.storeHelpSupport,
    privacy => l10n.storePrivacy,
    about => l10n.storeAbout,
  };

  Iterable<String> _labels(AppLocalizations l10n) sync* {
    yield title(l10n);
    if (this == help) yield l10n.storeReportProblem;
    if (this == appSettings) {
      yield l10n.storeAppearanceLanguage;
      yield l10n.storeSecurity;
    }
  }

  static final _searchTerms = {
    for (final target in values)
      target: [
        ...target._labels(lookupAppLocalizations(const Locale('en'))),
        ...target._labels(lookupAppLocalizations(const Locale('hi'))),
        ...target._labels(lookupAppLocalizations(hinglishLocale)),
        target.aliases,
      ].join(' ').toLowerCase(),
  };
}

/// Search only task labels and fixed aliases, never stored settings values.
bool matchesSettingsSearch(String query, SettingsSearchTarget target) {
  final needle = String.fromCharCodes(
    query.trim().runes.take(60),
  ).toLowerCase();
  return SettingsSearchTarget._searchTerms[target]!.contains(needle);
}

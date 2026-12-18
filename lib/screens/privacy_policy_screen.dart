import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../services/auth/installation_consent.dart';
import 'terms_screen.dart';

Future<bool?> showAnalyticsChoice(BuildContext context) {
  final strings = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      title: Text(strings.analyticsTitle),
      content: Text(strings.analyticsBody),
      actions: [
        TextButton(
          key: const ValueKey('analytics-decline'),
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(strings.analyticsDecline),
        ),
        TextButton(
          key: const ValueKey('analytics-accept'),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(strings.analyticsAllow),
        ),
      ],
    ),
  );
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key, this.userId});

  /// Only supplied when opened from an authenticated account's settings.
  final String? userId;

  static const String _english = '''
Storely Privacy Policy
Updated December 18, 2026

Optional account switching analytics
Continuing with Google does not turn on analytics. If you separately agree, Storely sends a random identifier for this app installation and the app version to our server after login. We use them to count logins and identify which consenting Storely accounts use the same installation, including on shared phones.

You can decline and still use Storely. To change your choice for this account, open Privacy policy under More. Turning it off stops future reports on this installation. It does not delete existing reports.

We store a protected form of the identifier (a keyed hash), your Storely account ID, app version, platform, login count, and first and last report times. Authorized Storely operators can see these links. This does not give another account access to your shop. We remove each link when you delete your account or after 180 days without a report for that account on this installation. Logging out does not delete it.

1. Introduction
Storely is designed to help store owners manage inventory, purchases, suppliers, customers, billing, and store settings. This Privacy Policy explains how Storely handles information that you enter into the app.

2. Data Stored Locally
Storely keeps a separate local database for each account. Switching or signing out closes the database and keeps its records on this phone. Signed-in shops synchronize eligible records with Storely. Owners can use their own business offline after setup. Staff and admins need an internet connection. Storely caches shared business data on the phone. Unsynced work may remain stored after access ends. Local data may include:
- Store details, including shop profile, GST settings, bill settings, invoice numbering settings, logo, and digital signature files selected by you
- Product details, including product name, product code, barcode, price, purchase price, quantity, unit, category, supplier, HSN/SAC details, and pricing settings
- Purchase and stock movement history, including purchase date, supplier, quantity, and unit cost
- Supplier and customer details that you choose to enter, such as names, phone numbers, email addresses, GSTIN, and balances
- Billing information created in the app, including bill items, bill number, totals, discounts, GST snapshots, payment status, payment method, and customer details entered for the bill
- Imported CSV or Excel product data and exported or shared PDF bills

3. Storely Cloud
Signed-in users synchronize eligible shop, product, supplier, customer, billing and settings records with Storely. Free sync is limited to 100 products and 500 bills per shop, including deleted records. Unsynced records can be lost if the device is cleared or lost.
- A premium request sends your shop name, contact name and phone number with your consent so our team can contact you. It does not upload products, customers or bills. A private receipt is stored securely on your phone for request status.
- Storely uses your Google identity to sign you in on Android.
- Authorized shop members can access cloud records according to their roles.
- You are responsible for having permission to store and synchronize the business and contact information you enter.

4. Permissions Used
- Camera: Used exclusively for scanning barcodes and QR codes. Camera images are not saved by Storely or uploaded by Storely for this feature.
- Network State & Internet: Used to check connectivity and synchronize data to the Storely API.
- Storage/Files/Photos: Used only when you choose files, such as importing CSV/XLSX product files, selecting bill logo or digital signature images, or saving/sharing PDF bills.

5. Data Sharing
Storely does not sell your personal data. Storely does not contain advertising SDKs or third-party trackers. Storely does not share data with third parties by default.
- Submitted records are processed by the Storely backend.
- If you export a file or share a bill through another app, the information you share is governed by that app's privacy policy.
- If you add staff members to your shop, those members may access the shop data according to the role and permissions assigned to them in your Storely shop.

6. Data Security
Secure your device and account credentials. API connections use HTTPS. Cloud access is controlled by shop membership and permissions. Keep a separate backup of important records, especially any changes that have not synchronized successfully. Manual ZIP exports are unencrypted and contain data from your own businesses. Share them only with trusted destinations.

7. Data Deletion & Retention
- Local Data: You can delete all your local data at any time by uninstalling the Storely app or clearing the app data in your device settings.
- Cloud Data: Signing out, uninstalling the app or clearing local data does not delete cloud records. Use the cloud account deletion controls or contact support for assistance with shop data deletion and retention.
- Shared Files: PDF bills, exported files, or files sent through other apps remain wherever you saved or shared them. Delete those copies from the destination app or storage location if needed.
- Assistance: For privacy questions or help understanding deletion steps, contact rosmoxx@gmail.com.

8. Children's Privacy
Storely is a business tool and is not designed for children under 13.

9. Policy Updates
This Privacy Policy may be updated in future releases. Any changes will be reflected in the latest app version and the Play Store listing.

10. Contact
For any privacy-related questions, data deletion requests, or concerns, contact us at:
rosmoxx@gmail.com
''';

  static const String _hindi = '''
Storely की गोपनीयता नीति
अपडेट 18 दिसंबर 2026

खाते बदलने की जानकारी साझा करना वैकल्पिक है
Google से लॉग इन करने पर यह सुविधा अपने आप चालू नहीं होती। अलग से सहमति देने पर ही Storely लॉग इन के बाद इस इंस्टॉलेशन की रैंडम आईडी और ऐप का वर्ज़न हमारे सर्वर पर भेजता है। इससे हम लॉग इन की गिनती करते हैं और देख सकते हैं कि एक ही इंस्टॉलेशन पर सहमति देने वाले किन खातों का इस्तेमाल होता है। यह साझा फ़ोन पर भी लागू होता है।

आप मना करने पर भी Storely इस्तेमाल कर सकते हैं। अपना फ़ैसला बदलने के लिए ‘और’ में ‘गोपनीयता नीति’ खोलें। इसे बंद करने से इस इंस्टॉलेशन पर इस खाते की नई रिपोर्ट भेजना रुक जाता है। पुरानी रिपोर्ट नहीं मिटतीं।

हम आईडी का सुरक्षित रूप (कीड हैश), आपके Storely खाते की आईडी, ऐप का वर्ज़न, प्लेटफ़ॉर्म, लॉग इन की गिनती और पहली व आखिरी रिपोर्ट का समय रखते हैं। केवल Storely के अधिकृत कर्मचारी खातों के बीच यह संबंध देख सकते हैं। इससे किसी दूसरे खाते को आपकी दुकान का डेटा देखने की अनुमति नहीं मिलती। खाता हटाने पर या इस इंस्टॉलेशन पर उस खाते की 180 दिनों तक कोई रिपोर्ट न मिलने पर हम यह संबंध हटा देते हैं। लॉग आउट करने से यह जानकारी नहीं मिटती।

1. परिचय
Storely में आप स्टॉक, खरीद, सप्लायर, ग्राहक, बिल और दुकान की सेटिंग संभाल सकते हैं। यहाँ बताया गया है कि हम आपकी जानकारी का इस्तेमाल कैसे करते हैं।

2. फ़ोन पर रखा डेटा
हर खाते का डेटा अलग रहता है। लॉग आउट करने पर खाते की फ़ाइल बंद हो जाती है और रिकॉर्ड फ़ोन पर रहते हैं। मालिक सेटअप के बाद ऑफ़लाइन काम कर सकते हैं। स्टाफ़ और एडमिन को इंटरनेट चाहिए। साझा कारोबार का डेटा फ़ोन पर कैश होता है। अनुमति हटने के बाद भी बिना सिंक किए रिकॉर्ड फ़ोन पर रह सकते हैं। फ़ोन पर ये जानकारियाँ हो सकती हैं।
- दुकान की प्रोफ़ाइल, GST और बिल सेटिंग, बिल नंबर, लोगो और हस्ताक्षर
- आइटम, बारकोड, कीमतें, स्टॉक, यूनिट, श्रेणी, सप्लायर, HSN/SAC और टैक्स
- खरीद और स्टॉक में बदलाव की तारीख, मात्रा और लागत
- ग्राहक और सप्लायर के नाम, फ़ोन नंबर, ईमेल, GSTIN और बकाया
- बिल के आइटम, छूट, टैक्स, भुगतान की स्थिति, तरीका और रकम
- इम्पोर्ट की गई CSV या Excel फ़ाइलें और एक्सपोर्ट या शेयर किए गए PDF बिल

3. Storely क्लाउड
Storely दुकान, आइटम, सप्लायर, ग्राहक, बिल और सेटिंग का डेटा सिंक करता है। फ़्री प्लान में हर दुकान के 100 आइटम और 500 बिल तक सिंक होते हैं। हटाए गए रिकॉर्ड भी गिने जाते हैं। फ़ोन खोने या ऐप का डेटा मिटाने से बिना सिंक किए रिकॉर्ड खो सकते हैं।
- प्रीमियम का अनुरोध करने पर आपकी सहमति से दुकान का नाम, संपर्क का नाम और फ़ोन नंबर हमारी टीम को भेजे जाते हैं। इस अनुरोध में आइटम, ग्राहक या बिल नहीं भेजे जाते। स्थिति जाँचने के लिए फ़ोन पर एक निजी रसीद रखी जाती है।
- Android पर लॉग इन के लिए हम आपकी Google पहचान का इस्तेमाल करते हैं।
- दुकान के अधिकृत सदस्य अपनी भूमिका के अनुसार डेटा देख सकते हैं।
- संपर्क और कारोबार की जानकारी दर्ज और सिंक करने की अनुमति लेना आपकी ज़िम्मेदारी है।

4. अनुमतियाँ
- कैमरे का इस्तेमाल सिर्फ़ बारकोड और QR कोड स्कैन करने के लिए होता है। स्कैन की तस्वीरें सेव या अपलोड नहीं की जातीं।
- इंटरनेट और नेटवर्क की जानकारी कनेक्शन जाँचने और डेटा सिंक करने के लिए इस्तेमाल होती है।
- फ़ाइलों और फ़ोटो का इस्तेमाल आपके चुने हुए इम्पोर्ट, लोगो, हस्ताक्षर या PDF बिल के लिए होता है।

5. डेटा साझा करना
हम आपकी निजी जानकारी नहीं बेचते। Storely में विज्ञापन के SDK या तीसरे पक्ष के ट्रैकर नहीं हैं। हम डिफ़ॉल्ट रूप से तीसरे पक्षों को आपका डेटा नहीं देते। भेजे गए रिकॉर्ड Storely के सर्वर पर प्रोसेस होते हैं। दुकान के स्टाफ़ को उनकी भूमिका के अनुसार डेटा मिलता है। किसी दूसरे ऐप से फ़ाइल या बिल शेयर करने पर उस ऐप की गोपनीयता नीति लागू होती है।

6. डेटा की सुरक्षा
फ़ोन और खाते की जानकारी सुरक्षित रखें। सर्वर से कनेक्शन के लिए HTTPS का इस्तेमाल होता है। ज़रूरी रिकॉर्ड का अलग बैकअप रखें, ख़ासकर जो अभी सिंक नहीं हुए हैं। मैन्युअल ZIP बैकअप में आपके अपने कारोबार का डेटा होता है और यह एन्क्रिप्टेड नहीं होता। इसे सिर्फ़ भरोसेमंद जगह पर रखें।

7. डेटा रखना और हटाना
ऐप अनइंस्टॉल करने या उसका डेटा मिटाने से फ़ोन पर रखे रिकॉर्ड हट जाते हैं। लॉग आउट करने, ऐप हटाने या डेटा मिटाने से क्लाउड रिकॉर्ड नहीं मिटते। क्लाउड डेटा हटाने के लिए खाता हटाने का विकल्प चुनें या सहायता लें। शेयर या एक्सपोर्ट की गई फ़ाइलें जहाँ सेव की गई हैं, वहाँ से अलग से हटानी होंगी।

8. बच्चों की गोपनीयता
Storely कारोबार के लिए है। यह 13 साल से कम उम्र के बच्चों के लिए नहीं है।

9. नीति में बदलाव
बदलाव ऐप के नए वर्ज़न और Play Store की लिस्टिंग में दिखेंगे।

10. संपर्क
गोपनीयता या डेटा हटाने से जुड़े सवालों के लिए ईमेल करें।
rosmoxx@gmail.com
''';

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final policy = Localizations.localeOf(context).languageCode == 'hi'
        ? _hindi
        : _english;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(strings.storePrivacy),
        actions: [
          IconButton(
            tooltip: strings.privacyCopy,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: policy));
              if (!context.mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(strings.privacyCopied)));
            },
            icon: const Icon(Icons.copy_all_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AppCard(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (userId != null) ...[
                  _AnalyticsSetting(key: ValueKey(userId), userId: userId!),
                  const Divider(),
                ],
                SelectableText(
                  policy,
                  style: AppText.body.copyWith(height: 1.55),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const TermsScreen()),
                  ),
                  child: Text(strings.termsTitle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnalyticsSetting extends StatefulWidget {
  const _AnalyticsSetting({super.key, required this.userId});
  final String userId;

  @override
  State<_AnalyticsSetting> createState() => _AnalyticsSettingState();
}

class _AnalyticsSettingState extends State<_AnalyticsSetting> {
  late final _choice = InstallationConsent(widget.userId);
  bool? _enabled;
  bool _busy = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final enabled = await _choice.read() ?? false;
      if (mounted) {
        setState(() {
          _enabled = enabled;
          _error = false;
        });
      }
    } on Object {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _change(bool enabled) async {
    setState(() => _busy = true);
    try {
      if (enabled && await showAnalyticsChoice(context) != true) return;
      if (!mounted) return;
      await _choice.save(enabled);
      if (mounted) {
        setState(() {
          _enabled = enabled;
          _error = false;
        });
      }
    } on Object {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return Column(
      children: [
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            key: const ValueKey('analytics-setting'),
            contentPadding: EdgeInsets.zero,
            title: Text(strings.analyticsSetting),
            subtitle: Text(strings.analyticsSettingHint),
            value: _enabled ?? false,
            onChanged: _enabled == null || _busy ? null : _change,
          ),
        ),
        if (_error) ...[
          Text(strings.analyticsError),
          TextButton(onPressed: _load, child: Text(strings.retry)),
        ],
      ],
    );
  }
}

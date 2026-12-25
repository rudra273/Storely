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
Updated December 25, 2026

This policy applies to the Storely Android app and the Storely web app, operated by ROSMOX. The hosted public copy is available at https://rosmox.com/products/storely/privacy-policy.

Optional account switching analytics
Continuing with Google does not turn on analytics. If you separately agree, Storely sends a random identifier for this app installation and the app version to our server after login. We use them to count logins and identify which consenting Storely accounts use the same installation, including on shared phones.

You can decline and still use Storely. To change your choice for this account, open Privacy policy under More. Turning it off stops future reports on this installation. It does not delete existing reports.

We store a protected form of the identifier (a keyed hash), your Storely account ID, app version, platform, login count, and first and last report times. Authorized ROSMOX operators can see these links. This does not give another account access to your shop. We remove each link when you delete your account or after 180 days without a report for that account on this installation. Logging out does not delete it.

1. Introduction
Storely (operated by ROSMOX) helps store owners manage inventory, purchases, expenses, suppliers, customers, billing, reports, and store settings on Android and the Storely web app. This Privacy Policy explains how Storely handles information you enter and technical data needed to run the service.

2. Data Stored Locally
On Android, Storely keeps a separate local database for each account. Switching accounts or signing out closes the database and keeps its records on this phone. Owners can use their own business offline after initial setup. Staff and admins need an internet connection. Storely caches shared business data on the phone, and unsynced work may remain stored after access ends. Android automatic cloud backup and device-to-device transfer are disabled. Local data may include:
- Store details: shop profile, address, city, state, pincode, GST settings, GSTIN, PAN, TDS/TCS settings, extra details, bank details, UPI ID, bill settings, invoice numbering settings, logo, and digital signature images selected by you
- Product and stock details: product name, product code, barcode, prices, MRP, purchase price, quantity, stock-tracking and reorder settings, unit, category, supplier, godowns, HSN/SAC details, GST/cess tax settings, and party-specific prices
- Purchase, supplier payment, and stock movement history: purchase receipts, supplier invoices, payment terms, purchase returns, batch/expiry details, stock adjustments, quantities, and unit costs
- Supplier and customer details you choose to enter: names, phone numbers, email addresses, GSTIN, GST legal and trade names, PAN, billing and shipping addresses, credit limits and periods, opening balances, custom fields, and notes
- Billing and expense information: bills, credit notes, held bills/drafts, bill items, bill numbers, totals, discounts, GST and cess snapshots, payment status, payment methods, payment references, notes, customer details entered for the bill, and business expenses
- Activity history (audit log): edits, deletions, payments, and stock adjustments along with the acting user's email address
- App files and hints: your account email stored locally to show a masked login hint (such as a•••@gmail.com) on the login screen after sign-out, a temporary Premium request draft ID stored in app preferences until submission completes, reminder preferences, a local error log (storely_log.txt, up to 300 lines), imported CSV or Excel files, and exported or shared files

On the Storely web app, access tokens stay in memory only, refresh sessions use a secure HttpOnly cookie, and local drafts are cleared when you deliberately sign out.

3. Storely Cloud & Account Data
- Sign-in and account info: On Android, Storely uses Google Sign-In (verified with a one-time nonce). On the web app, you can sign in with Google or a one-time email code (legacy password accounts, if any, remain supported by the API). We store your email address, full name, Google account identifier (subject ID), verification status, and (for operator accounts only) two-factor authentication settings.
- Synced business records: Signed-in users synchronize eligible records with Storely Cloud, including shop profiles (with PAN and extra details), bill settings (with logo, digital signature, UPI ID, and bank details), app settings, categories, units, godowns, products, party-specific prices, customers, suppliers (with addresses and PAN), invoice series, bills, bill items, bill payments, stock movements, purchase documents and supplier payments/returns, expenses, held bills/drafts, audit log entries (with actor email), and synced user preferences. Free sync is limited to 100 products and 500 bills per shop, including deleted records. Unsynced records can be lost if the device is cleared or lost.
- Technical and session data (non-optional): Even if you decline optional account switching analytics, Storely automatically collects technical data required to operate, secure, and synchronize accounts: a randomly generated billing device ID (x-storely-device) registered per shop to assign conflict-free bill numbers, IP address, User-Agent (app name and version/build), device label, session timestamps, rate-limit counters (including hashed phone numbers for Premium request limits), and security event logs.
- Usage counts (non-optional): For each day you use Storely, we record your account, the shop, whether it was the Android app or the website, and the app version. We also count Storely AI uses for each shop, and server errors and emails without naming anyone. We use these counts to keep the service working and to improve it. They do not include your products, bills, customers or what you type. The app also asks our server for update messages and notices.
- Premium requests: A Premium request sends your shop ID, shop name, contact name, phone number, request kind, and consent confirmation so our team can contact you. It does not upload products, customers, or bills. A temporary draft ID is kept in local app preferences until submission finishes so retries do not create duplicates. Request status is retrieved using your signed-in account.
- Premium payments and support notes: If you pay for Premium, an authorized ROSMOX operator may record the amount, date, payment method, period, any payment reference and the reason. Operators may also write short support notes about an account or shop.
- Authorized shop members can access cloud records according to their assigned roles (owner, admin, or staff). You are responsible for having permission to store and synchronize the business and contact information you enter.

4. Storely AI
- Storely AI is optional. Nothing is sent to it until you agree to the AI notice and use it. It has three helpers: Storely Analyst answers questions about your shop, Storely Biller adds items to a bill by voice, and Storely Stocker reads purchase bills, item lists and files. Some helpers may not be available on every device or in every version.
- Storely AI uses models from Google (Gemini) and OpenAI. Either company may process what you send, whichever plan you have. They handle it under their own terms and may keep it for a limited time, for example to detect abuse.
- Storely Analyst: we send your question, recent messages of the same chat with the shop results used in them, and only the new shop results needed to answer. These can include customer and supplier names, phone numbers, sales and balances.
- Storely Biller: we send sound from the microphone while it is on, and the names and quantities of the items you added by voice. Customer names and prices you say aloud are part of that sound. We do not send the prices or totals on your bill.
- Storely Stocker: we send the photos you choose or take, or the first 15 rows of the file. They can show a supplier's name, GSTIN, items, rates and amounts. Location details are removed from photos first. We do not send the items, customers and prices saved in your shop.
- The mic in Storely Analyst, in the Android app only, uses your phone's speech service, which may process the sound online under its own policy. You see the text before you send it.
- Our server passes this content on and does not store your questions, answers, sound, photos or file rows. We keep usage records, such as your account, the shop, the time and the number of uses, to apply daily limits and prevent misuse. Chats are kept only on your device. On the website, a chat is gone when you reload or close the page or sign out.
- If you report an answer from Storely Analyst, the question, the answer, your reason and note, the shop name and the app version are emailed to the Storely team. We use them to check and improve the answers. We do not keep reports in your shop's data.
- Older versions of the app or website may use an earlier bill helper. It also saves the items it suggests, and any customer name with them, on our server until you delete your account.
- AI can make mistakes. It never saves a bill, purchase or item by itself. Check every item, quantity, price and total before you save.
- Do not send passwords, card numbers or other information you do not have permission to share.

5. Permissions Used (Android)
- Camera: Used to scan barcodes and QR codes, and to take photos of bills or item lists for Storely Stocker. Barcode images are processed on your device and are not saved or uploaded. Photos for Storely Stocker are sent only when you choose to read them, as described under Storely AI.
- Microphone: Used only while you use Storely Biller or the mic in Storely Analyst. Storely does not listen at any other time.
- Internet & Network State: Used to check connectivity and synchronize data with the Storely API over HTTPS.
- Storage/Files/Photos: Used only when you choose files, such as importing CSV/XLSX product files, choosing photos or files for Storely Stocker, selecting bill logo or digital signature images, backing up or restoring data, or saving/sharing exports and PDF bills.
- Bluetooth / Nearby Devices: Used to connect to already-paired Bluetooth thermal receipt printers (BLUETOOTH and BLUETOOTH_ADMIN on Android 11 and older, BLUETOOTH_CONNECT, and BLUETOOTH_SCAN marked neverForLocation). Storely does not use Bluetooth for location tracking.
- USB (OTG) Access: Used only when you attach and approve a wired USB thermal receipt printer.
- Biometrics / Device Lock: Used only if you enable optional App Lock (USE_BIOMETRIC / USE_FINGERPRINT). Verification is performed locally by Android; Storely never receives or stores fingerprints, face data, PINs, or passcodes.
- Notifications, Exact Alarms, Boot Completed & Vibrate: Used only for optional daily local reminders (sales, customer dues, and low stock) and to reschedule them after your phone restarts. When App Lock is off, dues reminder notifications show the customer count and total pending amount; when App Lock is on, the amount is hidden.

6. Data Sharing, Service Providers & Exports
Storely does not sell your personal data and does not contain advertising SDKs.
- Service providers: We use trusted providers strictly to run Storely:
  • Google (Google Sign-In, Credential Manager, Google Play Services, and on-device ML Kit Barcode Scanning on Android; note that ML Kit bundles Google's diagnostics transport, com.google.android.datatransport / Clearcut, which may send technical diagnostic and usage metrics to Google, though Storely does not upload barcode images)
  • Google (Gemini) and OpenAI: AI models that process what you send to Storely AI, only if you use it. See Storely AI.
  • Render (API hosting at storelyapi.rosmox.com)
  • Neon (PostgreSQL cloud database hosting)
  • Vercel (Storely web app hosting)
  • Brevo (transactional email delivery for sign-in/verification codes, security notices, deletion confirmations, and staff invitations)
- Authorized ROSMOX operators: Operators can view account and shop details (names, owner and member email addresses, roles, sign-in method, signed-in devices, app version, sign-in and security history without IP addresses, days of use, last sync time, plan status and dates, and the number of items, bills, purchases and Storely AI uses), Premium requests (contact name, phone, shop name, requesting email, and consent timestamp), Premium payments, support notes, and opted-in account switching analytics links. They can also sign an account out of every device or block it, for example to stop misuse. A blocked account cannot sign in or sync until it is unblocked. Each change they make is recorded with a reason. Operators do not have console access to the contents of your shop's business tables (products, bills, customers, or expenses).
- Shop members and staff invites: If you invite staff or admins by email, their email address and role are stored and sent via Brevo. Members access shop data according to the role and permissions assigned to them.
- Exports and external sharing: If you share or export data — including PDF or PNG bills, system printing, WhatsApp (wa.me) bill summaries or dues reminders (which pass the customer's phone number, name, shop name, pending amount, bill count, oldest date, and your UPI ID to WhatsApp), GSTR-1 Excel exports (which include recipient GSTIN, legal name, invoice details, and place of supply), product/report CSV or Excel exports, manual ZIP backups, or problem report .txt files (app and OS version, optional note, record counts, sync status/errors, up to 20 conflict messages, and up to 150 recent error log lines, which may occasionally include text from a failed record) — that information is governed by the destination app or recipient's privacy policy.
- Legal requirements: We may disclose information if required by law or to protect rights, safety, and security.

7. Data Security
Secure your device and account credentials. API connections enforce HTTPS (TLS); Android disallows cleartext traffic and trusts only system certificate authorities in release builds. On Android, refresh tokens are stored in encrypted Keystore-backed storage and access tokens remain in memory only. Cloud access is controlled by authentication, shop membership, permissions, and PostgreSQL row-level security. Keep a separate backup of important records, especially any changes that have not synchronized successfully. Manual ZIP backups are unencrypted and contain data from your own businesses (excluding shared shops where you are staff or admin). Share them only with trusted destinations.

8. Data Deletion, Retention & Your Rights
- Local Data: You can remove an account's local database from More > Account > Remove this account's data (after syncing or backing up), or delete all local data by uninstalling Storely or clearing app data in Android settings. Removing local account data clears that account's database, installation analytics choice, and restore snapshot; app-level logs or preferences (such as storely_log.txt, reminder preferences, Storely Analyst chats, or an in-progress draft ID) are cleared only when app data is cleared or the app is uninstalled.
- Cloud Account Deletion: You can permanently delete your account inside the app (More > Cloud Sync / Account > Delete account) or on the web via the /delete-account page of the Storely web app. Deleting your account removes your user profile, sessions, refresh tokens, sign-in identities, Premium requests, installation analytics links, usage records, support notes about you, and cloud shops where you are the sole member.
- Deletion limits:
  • Account deletion is blocked while you own a shop that has other members. Transfer or delete that shop first.
  • Signing out, uninstalling, or clearing local data does not delete cloud records. Deleting your cloud account does not remove the local database or locally stored login-hint email on your phone until you remove that account's data, clear app data, or uninstall.
  • In shared shops, historical audit log entries may retain your email address as the actor.
  • Append-only security event logs retain past security records with your user ID removed (including IP address and User-Agent), and the account_deleted event retains the deleted account ID and IP address. Platform audit logs retain subscription, payment, blocking and review metadata, including the reason typed by the operator, with the account ID removed. Premium payment records are kept for our accounts with the account link removed.
- Retention: Optional account switching analytics links expire after 180 days without a report (or upon account deletion). Usage counts are deleted after 400 days. Rate-limit counters expire after 2 days. Generated background report files expire after 24 hours and their records are deleted 7 days later. Other server logs, security events, audit records, and backups are kept for as long as needed for security, recovery, and legal compliance.
- Your Rights: Depending on applicable law (including India's Digital Personal Data Protection Act), you may request access, correction, export, or deletion of your personal data. Account metadata export is available through your account (GET /v1/me/export, covering profile, shop memberships, two-factor flag, active sessions, and recent security events). For additional help or requests (including about Premium requests or installation links), email business@rosmox.com.
- Shared Files: PDF bills, exported files, backups, WhatsApp messages, or problem reports sent through other apps remain wherever you saved or shared them. Delete those copies from the destination app or storage location if needed.

9. Children's Privacy
Storely is a business tool and is not designed for anyone under 18. We do not knowingly collect personal information from children under 18.

10. Policy Updates
This Privacy Policy may be updated in future releases. Any changes will be reflected in the latest app version, at https://rosmox.com/products/storely/privacy-policy, on the Storely web app, and in the Play Store listing.

11. Contact
Storely is operated by ROSMOX. For any privacy-related questions, data access or deletion requests, or concerns, contact us at:
business@rosmox.com
''';

  static const String _hindi = '''
Storely की गोपनीयता नीति
अपडेट 25 दिसंबर 2026

यह नीति Storely Android ऐप और Storely वेब ऐप पर लागू होती है, जिन्हें ROSMOX द्वारा संचालित किया जाता है। सार्वजनिक कॉपी https://rosmox.com/products/storely/privacy-policy पर उपलब्ध है।

खाते बदलने की जानकारी साझा करना वैकल्पिक है
Google से लॉग इन करने पर यह सुविधा अपने आप चालू नहीं होती। अलग से सहमति देने पर ही Storely लॉग इन के बाद इस इंस्टॉलेशन की रैंडम आईडी और ऐप का वर्ज़न हमारे सर्वर पर भेजता है। इससे हम लॉग इन की गिनती करते हैं और देख सकते हैं कि एक ही इंस्टॉलेशन पर सहमति देने वाले किन खातों का इस्तेमाल होता है। यह साझा फ़ोन पर भी लागू होता है।

आप मना करने पर भी Storely इस्तेमाल कर सकते हैं। अपना फ़ैसला बदलने के लिए ‘और’ में ‘गोपनीयता नीति’ खोलें। इसे बंद करने से इस इंस्टॉलेशन पर इस खाते की नई रिपोर्ट भेजना रुक जाता है। पुरानी रिपोर्ट नहीं मिटतीं।

हम आईडी का सुरक्षित रूप (कीड हैश), आपके Storely खाते की आईडी, ऐप का वर्ज़न, प्लेटफ़ॉर्म, लॉग इन की गिनती और पहली व आखिरी रिपोर्ट का समय रखते हैं। केवल ROSMOX के अधिकृत कर्मचारी खातों के बीच यह संबंध देख सकते हैं। इससे किसी दूसरे खाते को आपकी दुकान का डेटा देखने की अनुमति नहीं मिलती। खाता हटाने पर या इस इंस्टॉलेशन पर उस खाते की 180 दिनों तक कोई रिपोर्ट न मिलने पर हम यह संबंध हटा देते हैं। लॉग आउट करने से यह जानकारी नहीं मिटती।

1. परिचय
Storely (ROSMOX द्वारा संचालित) दुकान मालिकों को Android और Storely वेब ऐप पर स्टॉक, खरीद, खर्च, सप्लायर, ग्राहक, बिल, रिपोर्ट और दुकान की सेटिंग संभालने में मदद करता है। यहाँ बताया गया है कि हम आपकी जानकारी और सेवा चलाने के लिए ज़रूरी तकनीकी डेटा का इस्तेमाल कैसे करते हैं।

2. फ़ोन और ब्राउज़र पर रखा डेटा
Android पर हर खाते का लोकल डेटाबेस अलग रहता है। खाता बदलने या लॉग आउट करने पर खाते की फ़ाइल बंद हो जाती है और रिकॉर्ड फ़ोन पर रहते हैं। मालिक सेटअप के बाद ऑफ़लाइन काम कर सकते हैं। स्टाफ़ और एडमिन को इंटरनेट चाहिए। साझा कारोबार का डेटा फ़ोन पर कैश होता है और अनुमति हटने के बाद भी बिना सिंक किए रिकॉर्ड फ़ोन पर रह सकते हैं। Android का ऑटोमैटिक क्लाउड बैकअप और डिवाइस ट्रांसफ़र बंद रखा गया है। फ़ोन पर ये जानकारियाँ हो सकती हैं।
- दुकान की प्रोफ़ाइल, पता, शहर, राज्य, पिनकोड, GST सेटिंग, GSTIN, PAN, TDS/TCS सेटिंग, अतिरिक्त विवरण, बैंक विवरण, UPI आईडी, बिल सेटिंग, बिल नंबर सेटिंग, लोगो और हस्ताक्षर की चुनी हुई इमेज
- आइटम का नाम, कोड, बारकोड, कीमतें, MRP, खरीद मूल्य, मात्रा, स्टॉक ट्रैकिंग और रीऑर्डर सेटिंग, यूनिट, श्रेणी, सप्लायर, गोदाम, HSN/SAC विवरण, GST/सेस टैक्स और ग्राहक-विशेष कीमतें
- खरीद रसीदें, सप्लायर इनवॉइस, भुगतान की शर्तें, खरीद रिटर्न, बैच/एक्सपायरी विवरण, स्टॉक बदलाव, तारीख, मात्रा और लागत
- ग्राहक और सप्लायर के नाम, फ़ोन नंबर, ईमेल, GSTIN, GST कानूनी और ट्रेड नाम, PAN, बिलिंग व शिपिंग पते, क्रेडिट सीमा और अवधि, शुरुआती बकाया, कस्टम फ़ील्ड और नोट्स
- बिल, क्रेडिट नोट, होल्ड बिल/ड्राफ़्ट, बिल के आइटम, बिल नंबर, कुल रकम, छूट, GST/सेस स्नैपशॉट, भुगतान की स्थिति, तरीका, संदर्भ, नोट्स, बिल में दर्ज ग्राहक विवरण और कारोबार के खर्च
- गतिविधि इतिहास (ऑडिट लॉग): बदलाव, डिलीट, भुगतान और स्टॉक समायोजन के साथ काम करने वाले उपयोगकर्ता का ईमेल
- ऐप फ़ाइलें और संकेत: लॉग आउट के बाद लॉग इन स्क्रीन पर मास्क किया हुआ संकेत (जैसे a•••@gmail.com) दिखाने के लिए सेव किया गया ईमेल, प्रीमियम अनुरोध पूरा होने तक लोकल ऐप सेटिंग में रखा अस्थायी ड्राफ़्ट आईडी, रिमाइंडर सेटिंग, लोकल एरर लॉग (storely_log.txt, अधिकतम 300 लाइनें), इम्पोर्ट की गई CSV/Excel फ़ाइलें और एक्सपोर्ट या शेयर की गई फ़ाइलें

Storely वेब ऐप पर एक्सेस टोकन सिर्फ़ मेमोरी में रहता है, रिफ़्रेश सेशन सुरक्षित HttpOnly कुकी से चलता है और जानबूझकर लॉग आउट करने पर लोकल ड्राफ़्ट हट जाते हैं।

3. Storely क्लाउड और खाते का डेटा
- लॉग इन और खाते की जानकारी: Android पर Google Sign-In (एक बार के nonce से जाँचा गया) का उपयोग होता है। वेब ऐप पर Google या ईमेल पर आए कोड से लॉग इन कर सकते हैं (पुराने पासवर्ड खातों के लिए API समर्थन बना हुआ है)। हम आपका ईमेल, पूरा नाम, Google खाता आईडी (subject ID), सत्यापन स्थिति और केवल ऑपरेटर खातों के लिए टू-फ़ैक्टर सेटिंग रखते हैं।
- सिंक होने वाला कारोबार का डेटा: दुकान की प्रोफ़ाइल (PAN और अतिरिक्त विवरण सहित), बिल सेटिंग (लोगो, डिजिटल हस्ताक्षर, UPI आईडी और बैंक विवरण सहित), ऐप सेटिंग, श्रेणी, यूनिट, गोदाम, आइटम, ग्राहक-विशेष कीमतें, ग्राहक, सप्लायर (पते और PAN सहित), बिल सीरीज़, बिल, बिल आइटम, बिल भुगतान, स्टॉक बदलाव, खरीद दस्तावेज़ और सप्लायर भुगतान/रिटर्न, खर्च, होल्ड बिल/ड्राफ़्ट, ऑडिट लॉग (ईमेल सहित) और सिंक की गई सेटिंग क्लाउड से सिंक होती हैं। फ़्री प्लान में हर दुकान के 100 आइटम और 500 बिल तक सिंक होते हैं (हटाए गए रिकॉर्ड भी गिने जाते हैं)। फ़ोन खोने या ऐप का डेटा मिटाने से बिना सिंक किए रिकॉर्ड खो सकते हैं।
- तकनीकी और सेशन डेटा (अनिवार्य): वैकल्पिक खाते बदलने की जानकारी बंद रखने पर भी Storely सेवा चलाने, सुरक्षित रखने और सिंक करने के लिए कुछ तकनीकी डेटा लेता है: बिना टकराव वाले बिल नंबर बनाने के लिए हर दुकान में रजिस्टर होने वाला रैंडम बिलिंग डिवाइस आईडी (x-storely-device), IP पता, User-Agent (ऐप का नाम और वर्ज़न/बिल्ड), डिवाइस लेबल, सेशन का समय, रेट-लिमिट काउंटर (प्रीमियम अनुरोध लिमिट के लिए हैश किया हुआ फ़ोन नंबर सहित) और सुरक्षा इवेंट लॉग।
- इस्तेमाल की गिनती (अनिवार्य): जिस दिन आप Storely इस्तेमाल करते हैं, हम आपका खाता, दुकान, Android ऐप या वेबसाइट, और ऐप का वर्ज़न दर्ज करते हैं। हम हर दुकान के Storely AI इस्तेमाल की गिनती भी रखते हैं, और किसी का नाम जोड़े बिना सर्वर की गड़बड़ियों और ईमेल की गिनती रखते हैं। इससे हम सेवा को चालू रखते और बेहतर बनाते हैं। इसमें आपके आइटम, बिल, ग्राहक या आपका लिखा हुआ कुछ भी शामिल नहीं होता। अपडेट के संदेश और सूचनाएँ दिखाने के लिए भी ऐप हमारे सर्वर से पूछता है।
- प्रीमियम अनुरोध: प्रीमियम का अनुरोध करने पर आपकी सहमति से दुकान का आईडी, दुकान का नाम, संपर्क का नाम, फ़ोन नंबर, अनुरोध का प्रकार और सहमति की पुष्टि हमारी टीम को भेजी जाती है। इसमें आइटम, ग्राहक या बिल नहीं भेजे जाते। डुप्लीकेट अनुरोध रोकने के लिए भेजने से पहले एक अस्थायी ड्राफ़्ट आईडी लोकल ऐप सेटिंग में रखा जाता है। स्थिति आपके लॉग-इन खाते से सर्वर से देखी जाती है।
- प्रीमियम भुगतान और सहायता नोट: अगर आप प्रीमियम के लिए भुगतान करते हैं, तो ROSMOX के अधिकृत ऑपरेटर रकम, तारीख, भुगतान का तरीका, अवधि, भुगतान का रेफ़रेंस (अगर हो) और कारण दर्ज कर सकते हैं। ऑपरेटर किसी खाते या दुकान के बारे में छोटे सहायता नोट भी लिख सकते हैं।
- दुकान के अधिकृत सदस्य अपनी भूमिका (मालिक, एडमिन या स्टाफ़) के अनुसार क्लाउड डेटा देख सकते हैं। दर्ज और सिंक की गई संपर्क व कारोबार जानकारी के उपयोग की अनुमति लेना आपकी ज़िम्मेदारी है।

4. Storely AI
- Storely AI वैकल्पिक है। जब तक आप AI की सूचना से सहमत होकर इसे इस्तेमाल नहीं करते, इसे कुछ नहीं भेजा जाता। इसमें तीन सहायक हैं: Storely Analyst आपकी दुकान के सवालों के जवाब देता है, Storely Biller आवाज़ से बिल में आइटम जोड़ता है, और Storely Stocker खरीद के बिल, आइटम की सूची और फ़ाइलें पढ़ता है। हो सकता है कि कुछ सहायक हर डिवाइस या हर वर्शन में न हों।
- Storely AI, Google (Gemini) और OpenAI के मॉडल इस्तेमाल करता है। आपका प्लान कोई भी हो, आपकी भेजी जानकारी इनमें से कोई भी कंपनी प्रोसेस कर सकती है। वे इसे अपनी शर्तों के अनुसार संभालती हैं और कुछ समय तक रख सकती हैं, जैसे दुरुपयोग पहचानने के लिए।
- Storely Analyst: हम आपका सवाल, उसी चैट के हाल के संदेश व उनमें इस्तेमाल हुई दुकान की जानकारी, और नए जवाब के लिए ज़रूरी दुकान की जानकारी ही भेजते हैं। इसमें ग्राहकों और सप्लायर के नाम, फ़ोन नंबर, बिक्री और बाकी रकम हो सकती है।
- Storely Biller: माइक चालू रहने तक हम आवाज़ भेजते हैं, और आवाज़ से जोड़े गए आइटम के नाम और मात्रा। आप जो ग्राहक के नाम या कीमतें बोलते हैं, वे इसी आवाज़ का हिस्सा होती हैं। हम आपके बिल की कीमतें या कुल रकम नहीं भेजते।
- Storely Stocker: हम आपकी चुनी या खींची हुई फ़ोटो, या फ़ाइल की पहली 15 पंक्तियाँ भेजते हैं। इनमें सप्लायर का नाम, GSTIN, आइटम, दर और रकम हो सकती है। भेजने से पहले फ़ोटो से जगह की जानकारी हटा दी जाती है। आपकी दुकान में सेव आइटम, ग्राहक और कीमतें नहीं भेजी जातीं।
- Storely Analyst का माइक सिर्फ़ Android ऐप में है और आपके फ़ोन की आवाज़ पहचानने वाली सेवा इस्तेमाल करता है, जो अपनी नीति के अनुसार आवाज़ को ऑनलाइन प्रोसेस कर सकती है। भेजने से पहले आपको लिखा हुआ सवाल दिखता है।
- हमारा सर्वर यह जानकारी आगे भेजता है और आपके सवाल, जवाब, आवाज़, फ़ोटो या फ़ाइल की पंक्तियाँ सेव नहीं करता। रोज़ की सीमा लागू करने और दुरुपयोग रोकने के लिए हम इस्तेमाल का रिकॉर्ड रखते हैं, जैसे आपका अकाउंट, दुकान, समय और कितनी बार इस्तेमाल हुआ। चैट सिर्फ़ आपके डिवाइस पर रहती है। वेबसाइट पर, पेज दोबारा लोड करने, बंद करने या साइन आउट करने पर चैट मिट जाती है।
- अगर आप Storely Analyst के किसी जवाब की रिपोर्ट करते हैं, तो सवाल, जवाब, आपकी चुनी वजह और नोट, दुकान का नाम और ऐप का वर्शन Storely टीम को ईमेल किए जाते हैं। हम इनसे जवाबों की जाँच करते हैं और उन्हें बेहतर बनाते हैं। हम रिपोर्ट को आपकी दुकान के डेटा में नहीं रखते।
- ऐप या वेबसाइट के पुराने वर्शन बिल का पुराना सहायक इस्तेमाल कर सकते हैं। यह अपने सुझाए आइटम और उनके साथ ग्राहक का नाम भी हमारे सर्वर पर सेव करता है, जब तक आप अपना अकाउंट नहीं हटाते।
- AI से गलती हो सकती है। यह बिल, खरीद या आइटम अपने आप कभी सेव नहीं करता। सेव करने से पहले हर आइटम, मात्रा, कीमत और कुल रकम जाँच लें।
- पासवर्ड, कार्ड नंबर या ऐसी जानकारी न भेजें जिसे साझा करने की आपको अनुमति नहीं है।

5. अनुमतियाँ (Android)
- कैमरा: बारकोड और QR कोड स्कैन करने, और Storely Stocker के लिए बिल या आइटम की सूची की फ़ोटो लेने के लिए। बारकोड की तस्वीरें आपके डिवाइस पर ही प्रोसेस होती हैं; वे न सेव होती हैं, न अपलोड। Storely Stocker की फ़ोटो तभी भेजी जाती हैं जब आप उन्हें पढ़वाते हैं, जैसा Storely AI में बताया गया है।
- माइक्रोफ़ोन: सिर्फ़ तब, जब आप Storely Biller या Storely Analyst का माइक इस्तेमाल करते हैं। Storely और किसी समय आवाज़ नहीं सुनता।
- इंटरनेट और नेटवर्क स्थिति: कनेक्शन जाँचने और HTTPS से Storely API पर डेटा सिंक करने के लिए।
- फ़ाइलें और फ़ोटो: केवल आपके द्वारा CSV/XLSX इम्पोर्ट करने, Storely Stocker के लिए फ़ोटो या फ़ाइल चुनने, लोगो या हस्ताक्षर चुनने, बैकअप/रिस्टोर करने या PDF और रिपोर्ट एक्सपोर्ट/शेयर करने पर।
- ब्लूटूथ / आस-पास के डिवाइस: पहले से पेयर किए गए ब्लूटूथ थर्मल प्रिंटर से जुड़ने के लिए (Android 11 और उससे पहले BLUETOOTH/BLUETOOTH_ADMIN, नए वर्ज़न में BLUETOOTH_CONNECT और BLUETOOTH_SCAN जिसे neverForLocation के रूप में घोषित किया गया है)। Storely इसका उपयोग लोकेशन ट्रैकिंग के लिए नहीं करता।
- USB (OTG): केवल आपके द्वारा जोड़े गए और स्वीकृत USB थर्मल प्रिंटर से प्रिंट करने के लिए।
- बायोमेट्रिक / डिवाइस लॉक: केवल वैकल्पिक ऐप लॉक चालू होने पर (USE_BIOMETRIC / USE_FINGERPRINT)। सत्यापन Android खुद करता है; Storely फिंगरप्रिंट, चेहरा, PIN या पासकोड प्राप्त या सेव नहीं करता।
- नोटिफ़िकेशन, सटीक अलार्म, बूट पर चालू होना और वाइब्रेट: केवल वैकल्पिक दैनिक लोकल रिमाइंडर (बिक्री, बकाया और कम स्टॉक) के लिए और फ़ोन रीस्टार्ट होने पर उन्हें दोबारा सेट करने के लिए। ऐप लॉक बंद होने पर बकाया रिमाइंडर में ग्राहक संख्या और कुल बकाया रकम दिखती है; ऐप लॉक चालू होने पर रकम छिपी रहती है।

6. डेटा साझा करना, सेवा प्रदाता और एक्सपोर्ट
हम आपकी निजी जानकारी नहीं बेचते और Storely में विज्ञापन के SDK नहीं हैं।
- सेवा प्रदाता: Storely चलाने के लिए हम इन प्रदाताओं का उपयोग करते हैं:
  • Google (Google Sign-In, Credential Manager, Google Play Services और Android पर ऑन-डिवाइस ML Kit बारकोड स्कैनिंग; ध्यान दें कि ML Kit में Google का डायग्नोस्टिक्स ट्रांसपोर्ट com.google.android.datatransport / Clearcut शामिल है, जो तकनीकी डायग्नोस्टिक और उपयोग मेट्रिक्स Google को भेज सकता है, जबकि Storely बारकोड की तस्वीरें अपलोड नहीं करता)
  • Google (Gemini) और OpenAI: AI मॉडल, जो Storely AI को भेजी गई आपकी जानकारी प्रोसेस करते हैं, सिर्फ़ जब आप इसे इस्तेमाल करते हैं। Storely AI वाला हिस्सा देखें।
  • Render (storelyapi.rosmox.com पर API होस्टिंग)
  • Neon (PostgreSQL क्लाउड डेटाबेस होस्टिंग)
  • Vercel (Storely वेब ऐप होस्टिंग)
  • Brevo (लॉग इन/सत्यापन कोड, सुरक्षा सूचनाएँ, खाता हटाने की पुष्टि और स्टाफ़ आमंत्रण ईमेल भेजने के लिए)
- ROSMOX के अधिकृत ऑपरेटर: ऑपरेटर खाते और दुकान की जानकारी (नाम, मालिक और सदस्यों के ईमेल, भूमिकाएँ, लॉग इन का तरीका, लॉग इन किए हुए डिवाइस, ऐप का वर्ज़न, IP पते के बिना लॉग इन और सुरक्षा का इतिहास, इस्तेमाल के दिन, आखिरी सिंक समय, प्लान की स्थिति व तारीखें, और आइटम, बिल, खरीद व Storely AI इस्तेमाल की संख्या), प्रीमियम अनुरोध (संपर्क नाम, फ़ोन, दुकान नाम, अनुरोधकर्ता ईमेल और सहमति समय), प्रीमियम भुगतान, सहायता नोट और सहमति वाले खाते बदलने की जानकारी के लिंक देख सकते हैं। वे किसी खाते को सभी डिवाइस से लॉग आउट कर सकते हैं या उसे ब्लॉक कर सकते हैं, जैसे गलत इस्तेमाल रोकने के लिए। ब्लॉक किया हुआ खाता अनब्लॉक होने तक लॉग इन या सिंक नहीं कर सकता। उनका हर बदलाव कारण के साथ दर्ज होता है। ऑपरेटरों को कंसोल से आपकी दुकान की बिज़नेस तालिकाओं (आइटम, बिल, ग्राहक या खर्च) की सामग्री तक पहुँच नहीं होती।
- दुकान के सदस्य और स्टाफ़ आमंत्रण: स्टाफ़ या एडमिन को ईमेल से आमंत्रित करने पर उनका ईमेल और भूमिका सेव होती है और Brevo के ज़रिए ईमेल भेजा जाता है। सदस्य अपनी भूमिका के अनुसार डेटा देख सकते हैं।
- एक्सपोर्ट और बाहरी शेयरिंग: जब आप PDF/PNG बिल, प्रिंट, WhatsApp (wa.me) बिल सारांश या बकाया रिमाइंडर (जिसमें ग्राहक का फ़ोन नंबर, नाम, दुकान का नाम, बकाया रकम, बिल संख्या, सबसे पुरानी तारीख और आपका UPI आईडी WhatsApp को जाता है), GSTR-1 Excel फ़ाइल (ग्राहक GSTIN, कानूनी नाम, इनवॉइस विवरण और सप्लाई का राज्य), आइटम/रिपोर्ट CSV या Excel एक्सपोर्ट, मैन्युअल ZIP बैकअप या समस्या रिपोर्ट .txt फ़ाइल (ऐप/OS वर्ज़न, आपका नोट, रिकॉर्ड संख्या, सिंक स्थिति/एरर, अधिकतम 20 कॉन्फ़्लिक्ट संदेश और अधिकतम 150 हालिया एरर लॉग लाइनें, जिनमें कभी-कभी फ़ेल हुए रिकॉर्ड का टेक्स्ट आ सकता है) शेयर करते हैं, तो संबंधित ऐप या प्राप्तकर्ता की गोपनीयता नीति लागू होती है।
- कानूनी आवश्यकताएँ: कानून के अनुसार या अधिकारों, सुरक्षा और बचाव के लिए आवश्यक होने पर हम जानकारी साझा कर सकते हैं।

7. डेटा की सुरक्षा
फ़ोन और खाते की जानकारी सुरक्षित रखें। सर्वर कनेक्शन के लिए HTTPS (TLS) अनिवार्य है; Android रिलीज़ बिल्ड में असुरक्षित (cleartext) ट्रैफ़िक बंद रहता है और केवल सिस्टम सर्टिफ़िकेट अथॉरिटी पर भरोसा किया जाता है। Android पर रिफ़्रेश टोकन एन्क्रिप्टेड Keystore-आधारित स्टोरेज में रहता है और एक्सेस टोकन सिर्फ़ मेमोरी में। क्लाउड पहुँच को लॉग इन, दुकान की सदस्यता, अनुमतियों और PostgreSQL row-level security से नियंत्रित किया जाता है। ज़रूरी रिकॉर्ड का अलग बैकअप रखें, ख़ासकर जो अभी सिंक नहीं हुए हैं। मैन्युअल ZIP बैकअप में केवल आपके अपने कारोबार का डेटा होता है (स्टाफ़/एडमिन वाली साझा दुकानें छोड़कर) और यह एन्क्रिप्टेड नहीं होता। इसे सिर्फ़ भरोसेमंद जगह पर रखें।

8. डेटा रखना, हटाना और आपके अधिकार
- फ़ोन का डेटा: सिंक या बैकअप करने के बाद ‘और > खाता > इस खाते का डेटा हटाएँ’ से उस खाते का लोकल डेटाबेस हटाया जा सकता है, या ऐप अनइंस्टॉल/डेटा मिटाकर सारा लोकल डेटा हटा सकते हैं। लोकल खाता डेटा हटाने से डेटाबेस, इंस्टॉलेशन एनालिटिक्स विकल्प और रिस्टोर स्नैपशॉट हट जाते हैं; ऐप-स्तरीय लॉग या सेटिंग (जैसे storely_log.txt, रिमाइंडर सेटिंग, Storely Analyst की चैट या अधूरा ड्राफ़्ट आईडी) ऐप डेटा मिटाने या अनइंस्टॉल करने पर ही हटते हैं।
- क्लाउड खाता हटाना: आप ऐप के अंदर (‘और > क्लाउड सिंक / खाता > खाता हटाएँ’) या Storely वेब ऐप के /delete-account पेज से अपना खाता हमेशा के लिए हटा सकते हैं। खाता हटाने पर आपकी प्रोफ़ाइल, सेशन, रिफ़्रेश टोकन, लॉग इन पहचान, प्रीमियम अनुरोध, इंस्टॉलेशन एनालिटिक्स लिंक, इस्तेमाल के रिकॉर्ड, आपके बारे में सहायता नोट और वे क्लाउड दुकानें हट जाती हैं जिनमें केवल आप सदस्य हैं।
- हटाने की सीमाएँ:
  • यदि आपकी किसी दुकान में अन्य सदस्य भी हैं, तो खाता हटाने से पहले उस दुकान को ट्रांसफ़र या डिलीट करना ज़रूरी है।
  • लॉग आउट करने, ऐप हटाने या फ़ोन का डेटा मिटाने से क्लाउड रिकॉर्ड नहीं मिटते। इसी तरह क्लाउड खाता हटाने से फ़ोन का डेटाबेस और लॉग इन संकेत ईमेल अपने आप नहीं मिटते; उन्हें हटाने के लिए लोकल डेटा हटाएँ या ऐप डेटा मिटाएँ/अनइंस्टॉल करें।
  • साझा दुकानों के पुराने ऑडिट लॉग में आपका ईमेल दर्ज रह सकता है।
  • append-only सुरक्षा इवेंट लॉग में आपका user ID हटाकर (NULL) पुराने रिकॉर्ड (IP पता व User-Agent सहित) रखे जाते हैं, और account_deleted इवेंट में हटाए गए खाते की आईडी व IP पता दर्ज रहता है। प्लेटफ़ॉर्म ऑडिट लॉग में account ID हटाकर प्लान, भुगतान, ब्लॉक करने और समीक्षा का मेटाडेटा रखा जाता है, जिसमें ऑपरेटर का लिखा कारण भी शामिल है। प्रीमियम भुगतान के रिकॉर्ड खाते से लिंक हटाकर हमारे हिसाब के लिए रखे जाते हैं।
- डेटा रखने की अवधि: वैकल्पिक खाते बदलने की जानकारी के लिंक आखिरी रिपोर्ट के 180 दिनों बाद (या खाता हटाने पर) हट जाते हैं। इस्तेमाल की गिनती 400 दिनों बाद हटा दी जाती है। रेट-लिमिट काउंटर 2 दिनों में साफ होते हैं। बैकग्राउंड रिपोर्ट फ़ाइलें 24 घंटे बाद समाप्त होती हैं और उनके रिकॉर्ड 7 दिन बाद हटा दिए जाते हैं। अन्य सर्वर लॉग, सुरक्षा इवेंट, ऑडिट रिकॉर्ड और बैकअप सुरक्षा, रिकवरी और कानूनी अनुपालन के लिए आवश्यक समय तक रखे जाते हैं।
- आपके अधिकार: लागू कानून (भारत के डिजिटल व्यक्तिगत डेटा संरक्षण अधिनियम सहित) के तहत आप अपने डेटा तक पहुँच, सुधार, एक्सपोर्ट या उसे हटाने का अनुरोध कर सकते हैं। खाते का मेटाडेटा एक्सपोर्ट GET /v1/me/export के माध्यम से उपलब्ध है (प्रोफ़ाइल, दुकान सदस्यताएँ, टू-फ़ैक्टर स्थिति, सक्रिय सेशन और हालिया सुरक्षा इवेंट)। अतिरिक्त मदद या अनुरोधों (प्रीमियम अनुरोध या इंस्टॉलेशन लिंक सहित) के लिए business@rosmox.com पर ईमेल करें।
- शेयर की गई फ़ाइलें: PDF बिल, एक्सपोर्ट फ़ाइलें, बैकअप, WhatsApp संदेश या समस्या रिपोर्ट जहाँ सेव या शेयर किए गए हैं, वहाँ से अलग से हटाने होंगे।

9. बच्चों की गोपनीयता
Storely कारोबार के लिए है। यह 18 साल से कम उम्र के किसी भी व्यक्ति के लिए नहीं है। हम जानबूझकर 18 साल से कम उम्र के बच्चों से निजी जानकारी एकत्र नहीं करते।

10. नीति में बदलाव
Storely के विकास के साथ यह नीति समय-समय पर अपडेट की जा सकती है। बदलाव ऐप के नए वर्ज़न, https://rosmox.com/products/storely/privacy-policy, Storely वेब ऐप और Play Store की लिस्टिंग में दिखेंगे।

11. संपर्क
Storely का संचालन ROSMOX द्वारा किया जाता है। गोपनीयता, डेटा एक्सेस या डेटा हटाने से जुड़े सवालों के लिए ईमेल करें:
business@rosmox.com
''';

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    // Hinglish readers get the English text: it is in letters they read.
    final policy = Localizations.localeOf(context).isHindi ? _hindi : _english;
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

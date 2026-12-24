import '../config/features.dart';
import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../theme/app_theme.dart';

class AboutAppScreen extends StatefulWidget {
  const AboutAppScreen({super.key});

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Storely', style: AppText.title),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Offline-first inventory, purchase, billing, and customer management for small stores.',
                  style: AppText.caption,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Storely is built for shop owners who need a practical mobile workflow: set up the shop, add stock through purchases, bill customers, track unpaid balances, and keep product pricing consistent.',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                const AppIconTile(icon: Icons.verified_outlined),
                const SizedBox(width: AppSpacing.md),
                Text('Version', style: AppText.subtitle),
                const Spacer(),
                FutureBuilder<PackageInfo>(
                  future: _packageInfo,
                  builder: (context, snapshot) {
                    final info = snapshot.data;
                    return Text(
                      info == null ? '' : '${info.version}+${info.buildNumber}',
                      style: AppText.body.copyWith(
                        color: AppColors.secondaryLabel,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What You Can Do', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '• Create purchases with date and supplier, then add or import products.\n'
                  '• Set each item\'s own selling price, with or without tax.\n'
                  '• Generate bills with payment status, discounts, GST snapshots, and customer balances.\n'
                  '• Print or share PDF bills with optional shop logo and digital signature.\n'
                  '• Generate product QR or barcode label sheets for scanning.\n'
                  '• Track low stock, unpaid bills, customers, suppliers, and analytics.',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How Data Works', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Owners can work offline after initial setup and store business data on their device. Staff and admins need an internet connection. Signed-in Free shops sync up to 100 items and 500 bills per business (including deleted records) through Storely Cloud. Request Premium for higher cloud limits, multiple phones, staff access, and web editing.',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recommended Setup', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '1. Complete Shop Profile and GST status.\n'
                  '2. Set Invoice design & number, and Item settings if you need them.\n'
                  '3. Add suppliers, categories, and units as needed.\n'
                  '4. Add stock through Products > New Purchase.\n'
                  '5. ${context.l10n.billEntryCreated}',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Support', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'For privacy questions, setup help, or production support, contact business@rosmox.com.',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Release Notes', style: AppText.subtitle),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Storely 1.1.0 — '
                  '${storelyAiEnabled ? 'Storely AI answers questions about your shop, adds items to a bill by voice, and reads purchase bills and item lists. ' : ''}'
                  'Purchases have new bill, item and history screens.',
                  style: AppText.body.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

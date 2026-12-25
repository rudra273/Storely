import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/features.dart';
import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/checkout_settlement.dart';
import '../models/report_period.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import 'ai/storely_ai.dart';
import 'expenses_screen.dart';
import 'products_screen.dart';
import 'reports_screens.dart';
import 'job_gate.dart';
import '../models/shop_job.dart';

part 'reports_overview.dart';

/// Reports: sales for a period, the figures an owner acts on, then every
/// report. Formulas: docs/reports-kpis.md.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  ReportRange _range = ReportRange(ReportRangeChoice.today);
  late Future<ReportOverview> _future = _load();

  static bool get _allowed => canDo(ShopJob.reports);

  /// Purchases and supplier dues: only a phone that holds the supplier bills
  /// can add them up.
  static bool get _showPurchases => canDo(ShopJob.purchases);

  Future<ReportOverview> _load() => DatabaseHelper.instance.reportOverview(
    _range.period,
    includeCosts: _allowed,
    includePurchases: _showPurchases,
  );

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  /// Opens [screen] and refreshes the figures afterwards: a payment or a new
  /// expense there changes them.
  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_allowed) return AskOwnerPage(title: l10n.reports);
    final purchases = _showPurchases;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: navyAppBar(title: l10n.reports),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          ReportRangeChips(
            range: _range,
            onChanged: (range) {
              _range = range;
              _reload();
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FutureBuilder<ReportOverview>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return AppErrorState(
                        title: l10n.reportsLoadFailed,
                        error: snapshot.error,
                        onRetry: _reload,
                      );
                    }
                    // Figures of another period would mislead while loading.
                    final data =
                        snapshot.connectionState == ConnectionState.done
                        ? snapshot.data
                        : null;
                    return _Overview(
                      range: _range,
                      data: data,
                      showCosts: true,
                      showPurchases: purchases,
                      onOpen: _open,
                    );
                  },
                ),
                if (storelyAiEnabled) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    onTap: () => openStorelyAi(context, start: AiStart.week),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        const StorelyAiMark(),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            l10n.reportsExplainWeek,
                            style: AppText.subtitle,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.tertiaryLabelOf(context),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  key: const ValueKey('reports-ca-files'),
                  onTap: () => _open(const CaFilesScreen()),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const AppIconTile(
                        icon: Icons.folder_shared_outlined,
                        brand: true,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.caFilesTitle, style: AppText.subtitle),
                            Text(
                              l10n.caFilesHint,
                              style: AppText.footnote.copyWith(
                                color: AppColors.secondaryLabelOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.tertiaryLabelOf(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(l10n.reportsAll, style: AppText.headline),
                const SizedBox(height: AppSpacing.md),
                ReportShortcuts(
                  range: _range,
                  showCosts: true,
                  showPurchases: purchases,
                  onOpen: _open,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

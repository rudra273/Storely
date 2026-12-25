import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/shop_job.dart';
import '../services/cloud_service.dart';
import '../services/sync_status.dart';
import '../theme/app_theme.dart';

/// Whether this person may do [job], or [or] when given. Owners, admins and a
/// shop that is only on this phone may do everything.
bool canDo(ShopJob job, [ShopJob? or]) {
  final state = CloudService.instance.state.value;
  bool one(ShopJob job) =>
      state.can(job) && DatabaseHelper.instance.allows(job);
  return one(job) || or != null && one(or);
}

/// Whether this person may see cost price and profit.
bool get canSeeCost => canDo(ShopJob.purchases, ShopJob.reports);

String shopJobName(AppLocalizations l10n, ShopJob job) => switch (job) {
  ShopJob.billing => l10n.jobBilling,
  ShopJob.items => l10n.jobItems,
  ShopJob.purchases => l10n.jobPurchases,
  ShopJob.returns => l10n.jobReturns,
  ShopJob.expenses => l10n.expenses,
  ShopJob.reports => l10n.reports,
};

/// How many changes wait to upload, and the job the owner must turn on first
/// when some of them wait for one.
String syncWaitingText(AppLocalizations l10n, int count) {
  final jobs = SyncStatus.instance.waitingForJob.keys;
  return jobs.isEmpty
      ? l10n.homeSyncWaiting(count)
      : l10n.syncWaitingJob(
          count,
          jobs.map((job) => shopJobName(l10n, job)).join(', '),
        );
}

/// Tells a staff member that the owner has not given them this work.
void showAskOwner(BuildContext context) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(context.l10n.jobAskOwnerHint)));

/// The whole page for a staff member without the job: what it is and who can
/// allow it.
class AskOwnerPage extends StatelessWidget {
  final String title;

  const AskOwnerPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.backgroundOf(context),
    appBar: navyAppBar(title: title),
    body: AppEmptyState(
      key: const ValueKey('ask-owner'),
      icon: Icons.lock_outline_rounded,
      title: context.l10n.jobAskOwner,
      message: context.l10n.jobAskOwnerHint,
    ),
  );
}

/// What a staff member may do in the shop, one tick each on the Staff page.
/// Owners and admins may do everything. Looking up items and customers needs
/// no job.
enum ShopJob {
  /// Make bills and take payments.
  billing,

  /// Add and change items, categories, units and stock.
  items,

  /// Supplier bills, suppliers and paying them. Shows the cost price.
  purchases,

  /// Credit notes, cancelling a bill and marking it unpaid.
  returns,

  /// See and add shop expenses.
  expenses,

  /// All reports, with cost and profit.
  reports;

  static const Set<ShopJob> all = {
    billing,
    items,
    purchases,
    returns,
    expenses,
    reports,
  };

  /// What staff could do before the owner could choose.
  static const Set<ShopJob> usual = {billing};

  /// The jobs in a server answer or in the saved copy of one. Names this app
  /// does not know are skipped. Null when the server did not send any.
  static Set<ShopJob>? parse(Object? raw) => raw is List
      ? {
          for (final job in values)
            if (raw.contains(job.name)) job,
        }
      : null;

  static List<String> names(Set<ShopJob> jobs) => [
    for (final job in values)
      if (jobs.contains(job)) job.name,
  ];
}

/// The jobs of [role]: everything for an owner or admin, else what the owner
/// ticked, else the usual ones.
Set<ShopJob> jobsFor(String? role, Set<ShopJob>? given) =>
    role == 'owner' || role == 'admin' ? ShopJob.all : given ?? ShopJob.usual;

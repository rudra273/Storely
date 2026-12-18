/// Billing period chosen in the Storely Premium pop-up.
enum PremiumPeriod { monthly, yearly }

/// Storely Premium prices, in whole rupees: the one place to change them.
///
/// There is no Google Play Billing yet, so these are fixed. When billing is
/// added, read the prices from Play's product details instead (shown in the
/// local format) and keep this as the fallback.
abstract final class PremiumPrices {
  static const monthlyRupees = 199;
  static const yearlyRupees = 1999;

  static int rupeesFor(PremiumPeriod period) => switch (period) {
    PremiumPeriod.monthly => monthlyRupees,
    PremiumPeriod.yearly => yearlyRupees,
  };

  /// How much a year costs less than twelve months, rounded down (16 for
  /// ₹199 / ₹1,999).
  static int get yearlySavingPercent =>
      100 - (yearlyRupees * 100 / (monthlyRupees * 12)).ceil();
}

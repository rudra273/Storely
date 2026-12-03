enum BillStatusFilter {
  paid('paid'),
  unpaid('unpaid'),
  partial('partial'),

  /// Home's dues link includes both unpaid and partially paid bills.
  outstanding(null);

  const BillStatusFilter(this.code);
  final String? code;
}

enum BillMethodFilter { cash, upi, card, credit }

/// Local ISO day boundaries. The end day is exclusive.
typedef BillDateRange = ({String start, String end});

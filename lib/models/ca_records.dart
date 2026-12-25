import 'bill_totals.dart';
import 'checkout_settlement.dart';

/// One amount received or paid, for the accountant's money file.
class CaMoneyEntry {
  final DateTime date;

  /// 'cash', 'upi', 'card', 'bank'...
  final String method;

  /// What it was, in the file's own words: 'Bill payment', 'Expense'...
  final String what;
  final String party;
  final String reference;

  /// Received is positive, paid is negative.
  final double amount;

  const CaMoneyEntry({
    required this.date,
    required this.method,
    required this.what,
    this.party = '',
    this.reference = '',
    required this.amount,
  });

  String get methodLabel => paymentMethodLabel(method);
}

/// What one party owed the shop (positive) or was owed (negative).
class CaBalance {
  final String name;
  final String phone;
  final String gstin;
  final bool isSupplier;
  final double amount;

  const CaBalance({
    required this.name,
    this.phone = '',
    this.gstin = '',
    this.isSupplier = false,
    required this.amount,
  });

  double get toCollect => amount > 0 ? roundMoney(amount) : 0;
  double get toPay => amount < 0 ? roundMoney(-amount) : 0;
}

import '../models/bill_totals.dart';

/// Adds [key] to [expression] the way a pocket calculator does: one operator
/// at a time, one decimal point per number.
String calculatorInput(String expression, String key) {
  final last = expression.isEmpty ? '' : expression[expression.length - 1];
  final afterOperator = last.isEmpty || '+−×÷'.contains(last);
  if ('+−×÷'.contains(key)) {
    if (expression.isEmpty) return key == '−' ? key : expression;
    if (expression == '−') return expression;
    return afterOperator
        ? expression.substring(0, expression.length - 1) + key
        : expression + key;
  }
  if (key == '%') {
    return afterOperator || last == '%' ? expression : '$expression%';
  }
  if (last == '%') return expression;
  final number = expression.split(RegExp('[+−×÷]')).last;
  if (key == '.') {
    if (number.contains('.')) return expression;
    return number.isEmpty ? '${expression}0.' : '$expression.';
  }
  if (number.length >= 12) return expression;
  // No leading zeros: 0 then 7 is 7, and 00 on its own is 0.
  final digits = number.isEmpty && key == '00' ? '0' : key;
  if (number == '0') {
    return expression.substring(0, expression.length - 1) +
        (digits.startsWith('0') ? '0' : digits);
  }
  return expression + digits;
}

/// Works out [expression] (`+ − × ÷ %`), × and ÷ first. `200 + 10%` is 220,
/// as shopkeepers expect. Null while it is incomplete or divides by zero.
double? calculate(String expression) {
  final tokens = RegExp(
    r'\d+(?:\.\d*)?%?|[+−×÷]',
  ).allMatches(expression).map((m) => m[0]!).toList();
  if (tokens.isEmpty) return null;
  if (tokens.first == '−') tokens.insert(0, '0');
  if (tokens.length.isEven) return null;

  double number(String token) => token.endsWith('%')
      ? double.parse(token.substring(0, token.length - 1)) / 100
      : double.parse(token);

  var total = 0.0;
  var sign = 1;
  var i = 0;
  while (i < tokens.length) {
    var term = number(tokens[i]);
    final lonePercent =
        tokens[i].endsWith('%') &&
        i > 0 &&
        (i + 1 >= tokens.length || '+−'.contains(tokens[i + 1]));
    i++;
    while (i < tokens.length && '×÷'.contains(tokens[i])) {
      final right = number(tokens[i + 1]);
      if (tokens[i] == '÷' && right == 0) return null;
      term = tokens[i] == '×' ? term * right : term / right;
      i += 2;
    }
    if (lonePercent) term *= total;
    total += sign * term;
    if (i < tokens.length) sign = tokens[i++] == '+' ? 1 : -1;
  }
  return total.isFinite ? total : null;
}

/// GST on [amount] at [rate] percent, added on top or taken out of it.
({double base, double gst, double total}) gstSplit(
  double amount,
  double rate, {
  required bool included,
}) {
  final base = included ? roundMoney(amount / (1 + rate / 100)) : amount;
  final total = included ? amount : roundMoney(amount * (1 + rate / 100));
  return (base: base, gst: roundMoney(total - base), total: total);
}

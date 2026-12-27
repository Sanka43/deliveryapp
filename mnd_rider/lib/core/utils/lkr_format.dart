/// LKR / Rs. display helpers for rider UI.
///
/// Matches the server format (`Rs. 1,250`): comma thousands separator,
/// the same in every locale.
abstract final class LkrFormat {
  static String money(num value) => 'Rs. ${_group(value.round().toString())}';

  static String moneyDecimal(double value) {
    final s = value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2);
    final dot = s.indexOf('.');
    final whole = dot < 0 ? s : s.substring(0, dot);
    final frac = dot < 0 ? '' : s.substring(dot);
    return 'Rs. ${_group(whole)}$frac';
  }

  static String _group(String digits) {
    final neg = digits.startsWith('-');
    final d = neg ? digits.substring(1) : digits;
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && (d.length - i) % 3 == 0) b.write(',');
      b.write(d[i]);
    }
    return neg ? '-$b' : b.toString();
  }
}

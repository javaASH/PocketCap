/// ₹ with Indian grouping (1,00,000), rounded to whole rupees.
String formatInr(int paise) {
  final rupees = (paise.abs() + 50) ~/ 100;
  var s = rupees.toString();
  if (s.length > 3) {
    final head = s.substring(0, s.length - 3);
    final groups = <String>[];
    for (var i = head.length; i > 0; i -= 2) {
      groups.insert(0, head.substring(i - 2 < 0 ? 0 : i - 2, i));
    }
    s = '${groups.join(',')},${s.substring(s.length - 3)}';
  }
  return '${paise < 0 ? '−' : ''}₹$s';
}

/// Parses what the user typed in rupees ("30,000", "250.5") into paise; null if invalid.
int? parseRupees(String input) {
  final v = double.tryParse(input.replaceAll(',', '').trim());
  if (v == null || v < 0 || v.isNaN || v.isInfinite) return null;
  return (v * 100).round();
}

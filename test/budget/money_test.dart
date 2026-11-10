import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/budget/money.dart';

void main() {
  test('formats with Indian digit grouping', () {
    expect(formatInr(3000000), '₹30,000');
    expect(formatInr(1000000000), '₹1,00,00,000');
    expect(formatInr(12345600), '₹1,23,456');
    expect(formatInr(30000), '₹300');
    expect(formatInr(0), '₹0');
  });
  test('rounds paise to the nearest rupee', () {
    expect(formatInr(12345), '₹123');
    expect(formatInr(15050), '₹151');
  });
  test('negative amounts', () {
    expect(formatInr(-12000), '−₹120');
  });
  test('parses rupee input to paise', () {
    expect(parseRupees('30000'), 3000000);
    expect(parseRupees(' 30,000 '), 3000000);
    expect(parseRupees('250.5'), 25050);
    expect(parseRupees(''), isNull);
    expect(parseRupees('abc'), isNull);
    expect(parseRupees('-5'), isNull);
  });
}

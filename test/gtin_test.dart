import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/utils/gtin.dart';

void main() {
  test('supprime les zéros de tête', () {
    expect(normalizeGtin('0200837000000'), '200837000000');
  });
  test('retire espaces', () {
    expect(normalizeGtin(' 3 017620 422003 '), '3017620422003');
  });
  test('retire tirets', () {
    expect(normalizeGtin('3017-620-422003'), '3017620422003');
  });
  test('rejette URL, vide, zéros, trop long', () {
    expect(normalizeGtin('https://x.y/abc'), isNull);
    expect(normalizeGtin(''), isNull);
    expect(normalizeGtin('0000'), isNull);
    expect(normalizeGtin('123456789012345'), isNull);
  });
}

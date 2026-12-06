import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/services/widget_link.dart';

void main() {
  WidgetLink? p(String s) => parseWidgetLink(Uri.parse(s));

  test('rappel valide', () {
    final l = p('vigilconso://rappel?id=42');
    expect(l, isA<WidgetLinkRappel>());
    expect((l as WidgetLinkRappel).id, 42);
  });
  test('home', () => expect(p('vigilconso://home'), isA<WidgetLinkHome>()));
  test('rejets', () {
    for (final s in [
      'vigilconso://rappel',
      'vigilconso://rappel?id=abc',
      'vigilconso://rappel?id=-3',
      'vigilconso://rappel?id=0',
      'vigilconso://rappel?id=1234567890',
      'http://rappel?id=42',
      'javascript:alert(1)',
      'vigilconso://autre?id=42',
    ]) {
      expect(p(s), isNull, reason: s);
    }
    expect(parseWidgetLink(null), isNull);
  });
}

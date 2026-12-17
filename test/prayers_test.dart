import 'package:flutter_test/flutter_test.dart';
import 'package:unchained/features/prayer/domain/prayers.dart';

void main() {
  test('every prayer builds in every language with its own type', () {
    for (final c in prayerChoices) {
      for (final lang in Lang.values) {
        final g = buildGuide(c.type, lang);
        expect(g.type, c.type);
        expect(g.title, isNotEmpty);
        expect(g.steps, isNotEmpty);
        for (final s in g.steps) {
          expect(s.heading, isNotEmpty);
          expect(s.body, isNotEmpty);
        }
      }
    }
  });

  test('every prayer needs at least a minute before Amen', () {
    for (final c in prayerChoices) {
      expect(c.minSeconds, greaterThanOrEqualTo(60), reason: c.type);
      expect(c.minSeconds, lessThanOrEqualTo(c.minutes * 60), reason: c.type);
    }
  });

  test('blessed sacrament visit: praise, 3 rounds, praise, communion', () {
    final g = buildGuide('blessed_sacrament', Lang.pt);
    expect(g.steps, hasLength(6));
    expect(g.steps.first.body, contains('Graças e louvores'));
    expect(g.steps[4].body, contains('Graças e louvores'));
    expect(g.steps.last.body, startsWith('Eu quisera, Senhor'));
  });

  test('unknown types fall back to the rosary', () {
    expect(buildGuide('nope', Lang.en).type, 'rosary');
  });
}

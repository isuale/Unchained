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

  test('blessed sacrament visit: praise, then 3x (round + praise), communion',
      () {
    final g = buildGuide('blessed_sacrament', Lang.pt);
    expect(g.steps, hasLength(8));
    // Opening praise, and the praise again after every round.
    for (final i in [0, 2, 4, 6]) {
      expect(g.steps[i].body, contains('Graças e louvores'), reason: '$i');
    }
    // Each round is Pai Nosso + Ave Maria + Glória.
    for (final i in [1, 3, 5]) {
      expect(g.steps[i].body, startsWith('Pai nosso'), reason: '$i');
      expect(g.steps[i].body, contains('Ave Maria'), reason: '$i');
      expect(g.steps[i].body, contains('Glória ao Pai'), reason: '$i');
    }
    expect(g.steps.last.body, startsWith('Eu quisera, Senhor'));
  });

  test('talk with God: before prayer, own conversation, after prayer', () {
    final g = buildGuide('talk_with_god', Lang.pt);
    expect(g.title, 'Fala com Deus');
    expect(g.steps, hasLength(3));
    expect(g.steps.first.body, startsWith('Meu Senhor e meu Deus'));
    expect(g.steps.last.body, startsWith('Dou-Te graças, meu Deus'));
  });

  test('unknown types fall back to the rosary', () {
    expect(buildGuide('nope', Lang.en).type, 'rosary');
  });
}

// Christian prayer content in three languages (English, Spanish, Portuguese)
// shown on the prayer gate. Pure data — no Flutter, no I/O — so it's trivially
// editable and testable. Guides are BUILT for a given language (and, for the
// Rosary, a set of mysteries) by the builders at the bottom.

/// The three supported languages.
enum Lang { en, es, pt }

Lang langFromCode(String? code) => switch (code) {
      'en' => Lang.en,
      'pt' => Lang.pt,
      _ => Lang.es,
    };

/// A localized string: the text in each language.
typedef L10n = Map<Lang, String>;

String tr(L10n m, Lang lang) => m[lang] ?? m[Lang.es] ?? m.values.first;

/// A single block of the guided prayer: a short heading and the words to pray.
class PrayerStep {
  const PrayerStep(this.heading, this.body);
  final String heading;
  final String body;
}

/// A named prayer guide (a sequence of steps to pray through), already resolved
/// to one language.
class PrayerGuide {
  const PrayerGuide(
      this.type, this.title, this.minutes, this.minSeconds, this.steps);

  /// Stored on each PrayerLog row: one of [prayerChoices]' types.
  final String type;
  final String title;

  /// Full session length, in minutes (the countdown).
  final int minutes;

  /// Minimum seconds prayed before the finish button unlocks. Equal to
  /// [minutes] for the Rosary (no early exit — you pray the whole thing).
  final int minSeconds;

  final List<PrayerStep> steps;
}

/// One entry in the "What do you want to pray?" menu. Both menus (the home
/// screen's sheet and the locked-app gate) render from [prayerChoices], so a
/// prayer added here shows up everywhere at once.
class PrayerChoice {
  const PrayerChoice(
      this.type, this.title, this.subtitle, this.minutes, this.minSeconds);

  /// Stable id, stored on each PrayerLog row. Never rename an existing one.
  final String type;
  final L10n title;
  final L10n subtitle;

  /// Full session length, in minutes (the countdown).
  final int minutes;

  /// Minimum seconds prayed before the finish button unlocks. Every prayer
  /// has a floor of at least a minute: finishing ANY prayer opens the 24-hour
  /// unlock window, so a 15-second prayer must not be a 15-second bypass.
  final int minSeconds;
}

const prayerChoices = <PrayerChoice>[
  PrayerChoice(
    'rosary',
    {Lang.es: 'Santo Rosario', Lang.en: 'Holy Rosary', Lang.pt: 'Santo Rosário'},
    {Lang.es: 'Oración completa · 20 min', Lang.en: 'Full prayer · 20 min', Lang.pt: 'Oração completa · 20 min'},
    20,
    20 * 60,
  ),
  PrayerChoice(
    'thanksgiving',
    {Lang.es: 'Acción de Gracias', Lang.en: 'Thanksgiving', Lang.pt: 'Ação de Graças'},
    {Lang.es: 'Salmos y gratitud · 5 min', Lang.en: 'Psalms and gratitude · 5 min', Lang.pt: 'Salmos e gratidão · 5 min'},
    5,
    90,
  ),
  PrayerChoice(
    'talk_with_god',
    {Lang.es: 'Habla con Dios', Lang.en: 'Talk with God', Lang.pt: 'Fala com Deus'},
    {Lang.es: 'Oración personal · 10 min', Lang.en: 'Personal prayer · 10 min', Lang.pt: 'Oração pessoal · 10 min'},
    10,
    5 * 60,
  ),
  PrayerChoice(
    'blessed_sacrament',
    {Lang.es: 'Visita al Santísimo Sacramento', Lang.en: 'Visit to the Blessed Sacrament', Lang.pt: 'Visita ao Santíssimo Sacramento'},
    {Lang.es: 'Con comunión espiritual · 5 min', Lang.en: 'With spiritual communion · 5 min', Lang.pt: 'Com comunhão espiritual · 5 min'},
    5,
    120,
  ),
  PrayerChoice(
    'holy_virgin',
    {Lang.es: 'Oración a la Santísima Virgen', Lang.en: 'Prayer to the Most Holy Virgin', Lang.pt: 'Oração à Santíssima Virgem'},
    {Lang.es: 'Después de comulgar · 3 min', Lang.en: 'After Holy Communion · 3 min', Lang.pt: 'Depois de comungar · 3 min'},
    3,
    60,
  ),
  PrayerChoice(
    'saint_michael',
    {Lang.es: 'Oración a San Miguel Arcángel', Lang.en: 'Prayer to Saint Michael the Archangel', Lang.pt: 'Oração a São Miguel Arcanjo'},
    {Lang.es: 'Protección en el combate · 2 min', Lang.en: 'Protection in battle · 2 min', Lang.pt: 'Proteção no combate · 2 min'},
    2,
    60,
  ),
  PrayerChoice(
    'saint_joseph',
    {Lang.es: 'Oración a San José', Lang.en: 'Prayer to Saint Joseph', Lang.pt: 'Oração a São José'},
    {Lang.es: 'Por la pureza · 2 min', Lang.en: 'For purity · 2 min', Lang.pt: 'Pela pureza · 2 min'},
    2,
    60,
  ),
  PrayerChoice(
    'before_meals',
    {Lang.es: 'Antes de las comidas', Lang.en: 'Before meals', Lang.pt: 'Antes das refeições'},
    {Lang.es: 'Bendición de la mesa · 2 min', Lang.en: 'Blessing of the table · 2 min', Lang.pt: 'Bênção da mesa · 2 min'},
    2,
    60,
  ),
  PrayerChoice(
    'after_meals',
    {Lang.es: 'Después de las comidas', Lang.en: 'After meals', Lang.pt: 'Depois das refeições'},
    {Lang.es: 'Acción de gracias · 2 min', Lang.en: 'Giving thanks · 2 min', Lang.pt: 'Ação de graças · 2 min'},
    2,
    60,
  ),
];

/// The catalog entry for [type]; unknown types fall back to the Rosary.
PrayerChoice choiceFor(String type) => prayerChoices
    .firstWhere((c) => c.type == type, orElse: () => prayerChoices.first);

int fullMinutesFor(String type) => choiceFor(type).minutes;
int minSecondsFor(String type) => choiceFor(type).minSeconds;

// --- Core prayers ---------------------------------------------------------

const _signOfCross = {
  Lang.es: 'En el nombre del Padre, y del Hijo, y del Espíritu Santo. Amén.',
  Lang.en: 'In the name of the Father, and of the Son, and of the Holy '
      'Spirit. Amen.',
  Lang.pt: 'Em nome do Pai, e do Filho, e do Espírito Santo. Amém.',
};

const _ourFather = {
  Lang.es: 'Padre nuestro, que estás en el cielo, santificado sea tu Nombre; '
      'venga a nosotros tu reino; hágase tu voluntad en la tierra como en el '
      'cielo. Danos hoy nuestro pan de cada día; perdona nuestras ofensas, como '
      'también nosotros perdonamos a los que nos ofenden; no nos dejes caer en '
      'la tentación, y líbranos del mal. Amén.',
  Lang.en: 'Our Father, who art in heaven, hallowed be thy name; thy kingdom '
      'come; thy will be done on earth as it is in heaven. Give us this day our '
      'daily bread, and forgive us our trespasses, as we forgive those who '
      'trespass against us; and lead us not into temptation, but deliver us '
      'from evil. Amen.',
  Lang.pt: 'Pai nosso que estais nos céus, santificado seja o vosso nome; '
      'venha a nós o vosso reino; seja feita a vossa vontade, assim na terra '
      'como no céu. O pão nosso de cada dia nos dai hoje; perdoai-nos as nossas '
      'ofensas, assim como nós perdoamos a quem nos tem ofendido; e não nos '
      'deixeis cair em tentação, mas livrai-nos do mal. Amém.',
};

const _hailMary = {
  Lang.es: 'Dios te salve, María, llena eres de gracia, el Señor es contigo. '
      'Bendita tú eres entre todas las mujeres, y bendito es el fruto de tu '
      'vientre, Jesús. Santa María, Madre de Dios, ruega por nosotros, '
      'pecadores, ahora y en la hora de nuestra muerte. Amén.',
  Lang.en: 'Hail Mary, full of grace, the Lord is with thee. Blessed art thou '
      'among women, and blessed is the fruit of thy womb, Jesus. Holy Mary, '
      'Mother of God, pray for us sinners, now and at the hour of our death. '
      'Amen.',
  Lang.pt: 'Ave Maria, cheia de graça, o Senhor é convosco. Bendita sois vós '
      'entre as mulheres, e bendito é o fruto do vosso ventre, Jesus. Santa '
      'Maria, Mãe de Deus, rogai por nós pecadores, agora e na hora da nossa '
      'morte. Amém.',
};

const _gloryBe = {
  Lang.es: 'Gloria al Padre, y al Hijo, y al Espíritu Santo. Como era en el '
      'principio, ahora y siempre, por los siglos de los siglos. Amén.',
  Lang.en: 'Glory be to the Father, and to the Son, and to the Holy Spirit. As '
      'it was in the beginning, is now, and ever shall be, world without end. '
      'Amen.',
  Lang.pt: 'Glória ao Pai, e ao Filho, e ao Espírito Santo. Como era no '
      'princípio, agora e sempre, pelos séculos dos séculos. Amém.',
};

// Said at the end of each mystery, BEFORE the Fátima prayer.
const _oMaria = {
  Lang.es: 'Oh María, concebida sin pecado, ruega por nosotros que recurrimos '
      'a Ti.',
  Lang.en: 'O Mary, conceived without sin, pray for us who have recourse to '
      'thee.',
  Lang.pt: 'Ó Maria, concebida sem pecado, rogai por nós que recorremos a Vós.',
};

const _fatima = {
  Lang.es: 'Oh Jesús mío, perdónanos nuestros pecados, líbranos del fuego del '
      'infierno, lleva al cielo a todas las almas, especialmente a las más '
      'necesitadas de tu misericordia.',
  Lang.en: 'O my Jesus, forgive us our sins, save us from the fires of hell; '
      'lead all souls to Heaven, especially those in most need of Thy mercy.',
  Lang.pt: 'Ó meu Jesus, perdoai-nos, livrai-nos do fogo do inferno; levai as '
      'almas todas para o Céu, principalmente as que mais precisarem da vossa '
      'misericórdia.',
};

const _creed = {
  Lang.es: 'Creo en Dios, Padre todopoderoso, Creador del cielo y de la '
      'tierra. Creo en Jesucristo, su único Hijo, nuestro Señor, que fue '
      'concebido por obra del Espíritu Santo, nació de Santa María Virgen, '
      'padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y '
      'sepultado, descendió a los infiernos, al tercer día resucitó de entre '
      'los muertos, subió a los cielos y está sentado a la derecha de Dios, '
      'Padre todopoderoso. Creo en el Espíritu Santo, la santa Iglesia '
      'católica, la comunión de los santos, el perdón de los pecados, la '
      'resurrección de la carne y la vida eterna. Amén.',
  Lang.en: 'I believe in God, the Father almighty, Creator of heaven and '
      'earth, and in Jesus Christ, his only Son, our Lord, who was conceived by '
      'the Holy Spirit, born of the Virgin Mary, suffered under Pontius Pilate, '
      'was crucified, died and was buried; he descended into hell; on the third '
      'day he rose again from the dead; he ascended into heaven and is seated '
      'at the right hand of God the Father almighty. I believe in the Holy '
      'Spirit, the holy catholic Church, the communion of saints, the '
      'forgiveness of sins, the resurrection of the body, and life everlasting. '
      'Amen.',
  Lang.pt: 'Creio em Deus Pai todo-poderoso, criador do céu e da terra; e em '
      'Jesus Cristo, seu único Filho, nosso Senhor, que foi concebido pelo '
      'poder do Espírito Santo, nasceu da Virgem Maria, padeceu sob Pôncio '
      'Pilatos, foi crucificado, morto e sepultado; desceu à mansão dos '
      'mortos; ressuscitou ao terceiro dia; subiu aos céus e está sentado à '
      'direita de Deus Pai todo-poderoso. Creio no Espírito Santo, na santa '
      'Igreja Católica, na comunhão dos santos, na remissão dos pecados, na '
      'ressurreição da carne e na vida eterna. Amém.',
};

const _hailHolyQueen = {
  Lang.es: 'Dios te salve, Reina y Madre de misericordia, vida, dulzura y '
      'esperanza nuestra; Dios te salve. A ti clamamos los desterrados hijos '
      'de Eva; a ti suspiramos, gimiendo y llorando, en este valle de '
      'lágrimas. Ea, pues, Señora, abogada nuestra, vuelve a nosotros esos tus '
      'ojos misericordiosos. Amén.',
  Lang.en: 'Hail, holy Queen, Mother of mercy, our life, our sweetness and our '
      'hope. To thee do we cry, poor banished children of Eve; to thee do we '
      'send up our sighs, mourning and weeping in this valley of tears. Turn '
      'then, most gracious advocate, thine eyes of mercy toward us. Amen.',
  Lang.pt: 'Salve, Rainha, Mãe de misericórdia, vida, doçura e esperança '
      'nossa, salve! A vós bradamos os degredados filhos de Eva; a vós '
      'suspiramos, gemendo e chorando neste vale de lágrimas. Eia, pois, '
      'advogada nossa, esses vossos olhos misericordiosos a nós volvei. Amém.',
};

// Three Hail Marys to the Most Holy Trinity, traditionally prayed at the end
// of the Rosary (before the Salve), each addressed to Mary through one Person
// of the Trinity, otherwise following the standard Hail Mary text.
const _trinityHailMary = [
  {
    Lang.es: 'Dios te salve, María, hija de Dios Padre, llena eres de gracia, '
        'el Señor es contigo. Bendita tú eres entre todas las mujeres, y '
        'bendito es el fruto de tu vientre, Jesús. Santa María, Madre de '
        'Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra '
        'muerte. Amén.',
    Lang.en: 'Hail Mary, daughter of God the Father, full of grace, the Lord '
        'is with thee. Blessed art thou among women, and blessed is the '
        'fruit of thy womb, Jesus. Holy Mary, Mother of God, pray for us '
        'sinners, now and at the hour of our death. Amen.',
    Lang.pt: 'Ave Maria, filha de Deus Pai, cheia de graça, o Senhor é '
        'convosco. Bendita sois vós entre as mulheres, e bendito é o fruto '
        'do vosso ventre, Jesus. Santa Maria, Mãe de Deus, rogai por nós '
        'pecadores, agora e na hora da nossa morte. Amém.',
  },
  {
    Lang.es: 'Dios te salve, María, madre de Dios Hijo, llena eres de '
        'gracia, el Señor es contigo. Bendita tú eres entre todas las '
        'mujeres, y bendito es el fruto de tu vientre, Jesús. Santa María, '
        'Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de '
        'nuestra muerte. Amén.',
    Lang.en: 'Hail Mary, mother of God the Son, full of grace, the Lord is '
        'with thee. Blessed art thou among women, and blessed is the fruit '
        'of thy womb, Jesus. Holy Mary, Mother of God, pray for us sinners, '
        'now and at the hour of our death. Amen.',
    Lang.pt: 'Ave Maria, mãe de Deus Filho, cheia de graça, o Senhor é '
        'convosco. Bendita sois vós entre as mulheres, e bendito é o fruto '
        'do vosso ventre, Jesus. Santa Maria, Mãe de Deus, rogai por nós '
        'pecadores, agora e na hora da nossa morte. Amém.',
  },
  {
    Lang.es: 'Dios te salve, María, esposa de Dios Espíritu Santo, llena '
        'eres de gracia, el Señor es contigo. Bendita tú eres entre todas '
        'las mujeres, y bendito es el fruto de tu vientre, Jesús. Santa '
        'María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la '
        'hora de nuestra muerte. Amén.',
    Lang.en: 'Hail Mary, spouse of God the Holy Spirit, full of grace, the '
        'Lord is with thee. Blessed art thou among women, and blessed is '
        'the fruit of thy womb, Jesus. Holy Mary, Mother of God, pray for us '
        'sinners, now and at the hour of our death. Amen.',
    Lang.pt: 'Ave Maria, esposa de Deus Espírito Santo, cheia de graça, o '
        'Senhor é convosco. Bendita sois vós entre as mulheres, e bendito é '
        'o fruto do vosso ventre, Jesus. Santa Maria, Mãe de Deus, rogai por '
        'nós pecadores, agora e na hora da nossa morte. Amém.',
  },
];

const _hTrinityHail = {
  Lang.es: 'Avemaría a la Santísima Trinidad',
  Lang.en: 'Hail Mary to the Most Holy Trinity',
  Lang.pt: 'Ave-Maria à Santíssima Trindade',
};

// --- Section headings -----------------------------------------------------

const _hSign = {Lang.es: 'Señal de la Cruz', Lang.en: 'Sign of the Cross', Lang.pt: 'Sinal da Cruz'};
const _hCreed = {Lang.es: 'Credo', Lang.en: "Apostles' Creed", Lang.pt: 'Credo'};
const _hOurFather = {Lang.es: 'Padre Nuestro', Lang.en: 'Our Father', Lang.pt: 'Pai Nosso'};
const _hThreeHail = {Lang.es: 'Tres Avemarías (fe, esperanza y caridad)', Lang.en: 'Three Hail Marys (faith, hope, charity)', Lang.pt: 'Três Ave-Marias (fé, esperança e caridade)'};
const _hTenHail = {Lang.es: 'Diez Avemarías', Lang.en: 'Ten Hail Marys', Lang.pt: 'Dez Ave-Marias'};
const _hGloryFatima = {Lang.es: 'Gloria y jaculatoria', Lang.en: 'Glory Be and Fátima Prayer', Lang.pt: 'Glória e jaculatória'};
const _hSalve = {Lang.es: 'Salve', Lang.en: 'Hail, Holy Queen', Lang.pt: 'Salve Rainha'};
const _hThanks = {Lang.es: 'Acción de gracias', Lang.en: 'Thanksgiving', Lang.pt: 'Ação de graças'};
const _mysteryWord = {Lang.es: 'misterio', Lang.en: 'mystery', Lang.pt: 'mistério'};
const _decadeHint = {
  Lang.es: 'Contempla este misterio mientras rezas un Padre Nuestro, diez '
      'Avemarías y un Gloria.',
  Lang.en: 'Contemplate this mystery while you pray one Our Father, ten Hail '
      'Marys and a Glory Be.',
  Lang.pt: 'Contempla este mistério enquanto rezas um Pai Nosso, dez '
      'Ave-Marias e um Glória.',
};

// --- The four sets of mysteries -------------------------------------------

/// One set of mysteries (Joyful / Sorrowful / Glorious / Luminous), each with
/// its localized set name and five localized mystery titles.
class MysterySet {
  const MysterySet(this.type, this.name, this.mysteries);
  final String type;
  final L10n name;
  final List<L10n> mysteries;
}

const gozosos = MysterySet(
  'gozosos',
  {Lang.es: 'Misterios Gozosos', Lang.en: 'Joyful Mysteries', Lang.pt: 'Mistérios Gozosos'},
  [
    {Lang.es: 'La anunciación del ángel a la Virgen Nuestra Señora', Lang.en: 'The Annunciation of the angel to the Virgin Mary', Lang.pt: 'A anunciação do anjo à Virgem Nossa Senhora'},
    {Lang.es: 'La visitación de Nuestra Señora a su prima santa Isabel', Lang.en: 'The Visitation of Our Lady to her cousin Saint Elizabeth', Lang.pt: 'A visitação de Nossa Senhora à sua prima santa Isabel'},
    {Lang.es: 'El nacimiento del Hijo de Dios en Belén', Lang.en: 'The Nativity of the Son of God in Bethlehem', Lang.pt: 'O nascimento do Filho de Deus em Belém'},
    {Lang.es: 'La presentación de Jesús en el Templo', Lang.en: 'The Presentation of Jesus in the Temple', Lang.pt: 'A apresentação de Jesus no Templo'},
    {Lang.es: 'El Niño Dios perdido y hallado en el Templo', Lang.en: 'The Child Jesus lost and found in the Temple', Lang.pt: 'O Menino Deus perdido e achado no Templo'},
  ],
);

const dolorosos = MysterySet(
  'dolorosos',
  {Lang.es: 'Misterios Dolorosos', Lang.en: 'Sorrowful Mysteries', Lang.pt: 'Mistérios Dolorosos'},
  [
    {Lang.es: 'La oración de Jesús en el Huerto', Lang.en: 'The Agony of Jesus in the Garden', Lang.pt: 'A oração de Jesus no Horto'},
    {Lang.es: 'La flagelación del Señor', Lang.en: 'The Scourging at the Pillar', Lang.pt: 'A flagelação'},
    {Lang.es: 'La coronación de espinas', Lang.en: 'The Crowning with Thorns', Lang.pt: 'A coroação de espinhos'},
    {Lang.es: 'Jesús con la cruz a cuestas', Lang.en: 'Jesus carrying the Cross', Lang.pt: 'Jesus com a cruz às costas'},
    {Lang.es: 'Jesús muere en la cruz', Lang.en: 'Jesus dies on the Cross', Lang.pt: 'Jesus morre na cruz'},
  ],
);

const gloriosos = MysterySet(
  'gloriosos',
  {Lang.es: 'Misterios Gloriosos', Lang.en: 'Glorious Mysteries', Lang.pt: 'Mistérios Gloriosos'},
  [
    {Lang.es: 'La resurrección del Señor', Lang.en: 'The Resurrection of the Lord', Lang.pt: 'A ressurreição do Senhor'},
    {Lang.es: 'La ascensión de Jesús al cielo', Lang.en: 'The Ascension of Jesus into Heaven', Lang.pt: 'A ascensão de Jesus ao céu'},
    {Lang.es: 'La venida del Espíritu Santo', Lang.en: 'The Descent of the Holy Spirit', Lang.pt: 'A vinda do Espírito Santo'},
    {Lang.es: 'La asunción de Nuestra Señora', Lang.en: 'The Assumption of Our Lady', Lang.pt: 'A assunção de Nossa Senhora'},
    {Lang.es: 'La coronación de María Santísima', Lang.en: 'The Coronation of Mary Most Holy', Lang.pt: 'A coroação de Maria Santíssima'},
  ],
);

const luminosos = MysterySet(
  'luminosos',
  {Lang.es: 'Misterios Luminosos', Lang.en: 'Luminous Mysteries', Lang.pt: 'Mistérios Luminosos'},
  [
    {Lang.es: 'El bautismo en el Jordán', Lang.en: 'The Baptism in the Jordan', Lang.pt: 'O batismo no Jordão'},
    {Lang.es: 'La autorrevelación en las bodas de Caná', Lang.en: 'The self-revelation at the wedding of Cana', Lang.pt: 'A autorrevelação nas bodas de Caná'},
    {Lang.es: 'El anuncio del reino de Dios con invitación a la conversión', Lang.en: 'The proclamation of the Kingdom of God with the call to conversion', Lang.pt: 'O anúncio do reino de Deus com convite à conversão'},
    {Lang.es: 'La transfiguración', Lang.en: 'The Transfiguration', Lang.pt: 'A transfiguração'},
    {Lang.es: 'La institución de la Eucaristía', Lang.en: 'The Institution of the Eucharist', Lang.pt: 'A instituição da Eucaristia'},
  ],
);

const allMysterySets = [gozosos, dolorosos, gloriosos, luminosos];

/// The mysteries traditionally prayed on a given weekday (DateTime.weekday:
/// Mon=1 … Sun=7): Joyful Mon/Sat, Sorrowful Tue/Fri, Glorious Wed/Sun,
/// Luminous Thu.
MysterySet mysterySetForWeekday(int weekday) {
  switch (weekday) {
    case DateTime.monday:
    case DateTime.saturday:
      return gozosos;
    case DateTime.tuesday:
    case DateTime.friday:
      return dolorosos;
    case DateTime.thursday:
      return luminosos;
    default: // Wednesday, Sunday
      return gloriosos;
  }
}

MysterySet mysterySetByType(String type) =>
    allMysterySets.firstWhere((s) => s.type == type, orElse: () => gozosos);

// --- Guide builders -------------------------------------------------------

const _rosaryTitle = {Lang.es: 'Santo Rosario', Lang.en: 'Holy Rosary', Lang.pt: 'Santo Rosário'};
const _thanksTitle = {Lang.es: 'Acción de Gracias', Lang.en: 'Thanksgiving', Lang.pt: 'Ação de Graças'};

const _ordinals = {
  Lang.es: ['Primer', 'Segundo', 'Tercer', 'Cuarto', 'Quinto'],
  Lang.en: ['First', 'Second', 'Third', 'Fourth', 'Fifth'],
  Lang.pt: ['Primeiro', 'Segundo', 'Terceiro', 'Quarto', 'Quinto'],
};

/// Build the Rosary for [lang], meditating on [set]'s five mysteries.
PrayerGuide buildRosary(Lang lang, MysterySet set) {
  final steps = <PrayerStep>[
    PrayerStep(tr(_hSign, lang), tr(_signOfCross, lang)),
    PrayerStep(tr(_hCreed, lang), tr(_creed, lang)),
    PrayerStep(tr(_hOurFather, lang), tr(_ourFather, lang)),
    PrayerStep(tr(_hThreeHail, lang), tr(_hailMary, lang)),
    PrayerStep(tr(_hGloryFatima, lang), tr(_gloryBe, lang)),
  ];
  for (var i = 0; i < 5; i++) {
    final ord = _ordinals[lang]![i];
    final mystery = tr(set.mysteries[i], lang);
    steps.add(PrayerStep(
      '$ord ${tr(_mysteryWord, lang)}: $mystery',
      tr(_decadeHint, lang),
    ));
    steps.add(PrayerStep(tr(_hOurFather, lang), tr(_ourFather, lang)));
    steps.add(PrayerStep(tr(_hTenHail, lang), tr(_hailMary, lang)));
    steps.add(PrayerStep(
      tr(_hGloryFatima, lang),
      '${tr(_gloryBe, lang)}\n\n${tr(_oMaria, lang)}\n\n${tr(_fatima, lang)}',
    ));
  }
  for (var i = 0; i < 3; i++) {
    steps.add(PrayerStep(
      '${tr(_hTrinityHail, lang)} (${i + 1}/3)',
      tr(_trinityHailMary[i], lang),
    ));
  }
  steps.add(PrayerStep(tr(_hSalve, lang), tr(_hailHolyQueen, lang)));
  return PrayerGuide('rosary', tr(_rosaryTitle, lang), 20, minSecondsFor('rosary'), steps);
}

const _psalm100 = {
  Lang.es: 'Aclamad a Dios con alegría, habitantes de toda la tierra; servid al '
      'Señor con gozo, entrad en su presencia con cánticos. Reconoced que el '
      'Señor es Dios: Él nos hizo y somos suyos. Entrad por sus puertas con '
      'acción de gracias. Porque el Señor es bueno, su misericordia es eterna.',
  Lang.en: 'Shout for joy to the Lord, all the earth. Worship the Lord with '
      'gladness; come before him with joyful songs. Know that the Lord is God. '
      'It is he who made us, and we are his. Enter his gates with thanksgiving. '
      'For the Lord is good and his love endures forever.',
  Lang.pt: 'Aclamai o Senhor, ó terra inteira; servi ao Senhor com alegria, '
      'entrai na sua presença com cânticos. Reconhecei que o Senhor é Deus: Ele '
      'nos fez e somos dele. Entrai por suas portas com ação de graças. Porque '
      'o Senhor é bom, eterna é a sua misericórdia.',
};

const _psalm23 = {
  Lang.es: 'El Señor es mi pastor, nada me falta: en verdes praderas me hace '
      'recostar; me conduce hacia fuentes tranquilas y repara mis fuerzas. '
      'Aunque camine por cañadas oscuras, nada temo, porque tú vas conmigo.',
  Lang.en: 'The Lord is my shepherd, I lack nothing. He makes me lie down in '
      'green pastures, he leads me beside quiet waters, he refreshes my soul. '
      'Even though I walk through the darkest valley, I will fear no evil, for '
      'you are with me.',
  Lang.pt: 'O Senhor é meu pastor, nada me faltará. Em verdes pastagens me faz '
      'repousar; para as águas tranquilas me conduz e restaura as minhas '
      'forças. Ainda que eu ande por vales tenebrosos, nada temerei, pois estás '
      'comigo.',
};

const _thanksClosing = {
  Lang.es: 'Gracias te doy, Dios mío, por tu amor y tu fidelidad. Gracias por '
      'la vida, por este día, por los que amo. En todo momento, gracias a Dios. '
      'Amén.',
  Lang.en: 'I thank you, my God, for your love and faithfulness. Thank you for '
      'life, for this day, for those I love. In all things, thanks be to God. '
      'Amen.',
  Lang.pt: 'Eu te dou graças, meu Deus, pelo teu amor e tua fidelidade. '
      'Obrigado pela vida, por este dia, por aqueles que amo. Em tudo, graças a '
      'Deus. Amém.',
};

const _psalm100Head = {Lang.es: 'Salmo 100', Lang.en: 'Psalm 100', Lang.pt: 'Salmo 100'};
const _psalm23Head = {Lang.es: 'Salmo 23', Lang.en: 'Psalm 23', Lang.pt: 'Salmo 23'};

/// Build the short thanksgiving guide for [lang].
PrayerGuide buildThanksgiving(Lang lang) {
  final steps = <PrayerStep>[
    PrayerStep(tr(_hSign, lang), tr(_signOfCross, lang)),
    PrayerStep(tr(_psalm100Head, lang), tr(_psalm100, lang)),
    PrayerStep(tr(_hOurFather, lang), tr(_ourFather, lang)),
    PrayerStep(tr(_psalm23Head, lang), tr(_psalm23, lang)),
    PrayerStep(tr(_hThanks, lang), tr(_thanksClosing, lang)),
    PrayerStep(tr(_hGloryFatima, lang), tr(_gloryBe, lang)),
  ];
  return PrayerGuide(
      'thanksgiving', tr(_thanksTitle, lang), 5, minSecondsFor('thanksgiving'), steps);
}

// --- Daily prayers --------------------------------------------------------
// Portuguese text is taken word for word from the user's prayer books
// (European Portuguese, hence "Amen"); Spanish and English follow the
// traditional wording of the same prayers. "V/." is the versicle (said by the
// leader) and "R/." the response (said by everyone).

const _beforeMeals = {
  Lang.pt: 'Oremos: abençoai-nos, Senhor, e a estes alimentos, que recebemos '
      'das vossas mãos. Por Cristo nosso Senhor.\n'
      'R/. Amen.\n\n'
      'V/. Que o Rei da eterna glória nos faça participantes da mesa '
      'celestial.\n'
      'R/. Amen.',
  Lang.es: 'Oremos: bendícenos, Señor, y bendice estos alimentos que vamos a '
      'recibir de tus manos. Por Cristo nuestro Señor.\n'
      'R/. Amén.\n\n'
      'V/. El Rey de la eterna gloria nos haga partícipes de la mesa '
      'celestial.\n'
      'R/. Amén.',
  Lang.en: 'Let us pray: bless us, O Lord, and these thy gifts, which we '
      'receive from thy hands. Through Christ our Lord.\n'
      'R/. Amen.\n\n'
      'V/. May the King of eternal glory make us partakers of the heavenly '
      'table.\n'
      'R/. Amen.',
};

const _afterMeals = {
  Lang.pt: 'Damo-Vos graças, Deus omnipotente, por todos os vossos '
      'benefícios. Vós que viveis e reinais pelos séculos dos séculos.\n'
      'R/. Amen.\n\n'
      'V/. Que o Senhor nos dê a sua paz.\n'
      'R/. E a vida eterna. Amen.',
  Lang.es: 'Te damos gracias, Dios todopoderoso, por todos tus beneficios. '
      'Tú que vives y reinas por los siglos de los siglos.\n'
      'R/. Amén.\n\n'
      'V/. El Señor nos dé su paz.\n'
      'R/. Y la vida eterna. Amén.',
  Lang.en: 'We give thee thanks, almighty God, for all thy benefits, who '
      'livest and reignest for ever and ever.\n'
      'R/. Amen.\n\n'
      'V/. May the Lord grant us his peace.\n'
      'R/. And life everlasting. Amen.',
};

const _sacramentPraise = {
  Lang.pt: 'V/. Graças e louvores se deem a todo o momento.\n'
      'R/. Ao Santíssimo e Diviníssimo Sacramento.',
  Lang.es: 'V/. Gracias y alabanzas se den en todo momento.\n'
      'R/. Al Santísimo y Divinísimo Sacramento.',
  Lang.en: 'V/. Thanks and praise be given at every moment.\n'
      'R/. To the most holy and most divine Sacrament.',
};

const _spiritualCommunion = {
  Lang.pt: 'Eu quisera, Senhor, receber-Vos com aquela pureza, humildade e '
      'devoção com que Vos recebeu a vossa Santíssima Mãe, com o espírito e o '
      'fervor dos santos.',
  Lang.es: 'Yo quisiera, Señor, recibiros con aquella pureza, humildad y '
      'devoción con que os recibió vuestra Santísima Madre, con el espíritu y '
      'fervor de los santos.',
  Lang.en: 'I wish, my Lord, to receive you with the purity, humility and '
      'devotion with which your most holy Mother received you, with the '
      'spirit and fervour of the saints.',
};

const _saintMichael = {
  Lang.pt: 'São Miguel arcanjo, defendei-nos neste combate; sede nossa guarda '
      'contra as maldades e ciladas do demónio. Instante e humildemente '
      'pedimos que Deus sobre ele impere, e vós, príncipe da milícia celeste, '
      'com esse poder divino precipitai no Inferno a Satanás com os outros '
      'espíritos malignos, que vagueiam pelo mundo para perdição das almas. '
      'Amen.',
  Lang.es: 'San Miguel Arcángel, defiéndenos en este combate; sé nuestro '
      'amparo contra la perversidad y asechanzas del demonio. Reprímale Dios, '
      'pedimos suplicantes, y tú, Príncipe de la milicia celestial, arroja al '
      'infierno con el divino poder a Satanás y a los otros espíritus '
      'malignos que andan dispersos por el mundo para la perdición de las '
      'almas. Amén.',
  Lang.en: 'Saint Michael the Archangel, defend us in battle; be our '
      'protection against the wickedness and snares of the devil. May God '
      'rebuke him, we humbly pray; and do thou, O Prince of the heavenly '
      'host, by the power of God, cast into hell Satan and all the evil '
      'spirits who prowl about the world seeking the ruin of souls. Amen.',
};

const _holyVirgin = {
  Lang.pt: 'Ó Maria, Virgem e Mãe Santíssima, acabo de receber o Vosso '
      'amabilíssimo Filho, que concebestes no Vosso seio imaculado, destes à '
      'luz, aleitastes e em suavíssimos abraços estreitastes.\n\n'
      'Esse, cuja vista Vos enchia de puro gozo e Vos cumulava de toda a '
      'espécie de delícias, eu Vo-lo apresento com humildade e amor, para O '
      'apertardes nos braços e Lhe manifestardes o amor do Vosso coração, e '
      'depois O apresentardes à Santíssima Trindade, em supremo culto de '
      'adoração, para a Vossa honra e glória, e pelas minhas necessidades e as '
      'do mundo inteiro.\n\n'
      'Mãe cheia de bondade, alcançai-me, por favor, o perdão de todos os '
      'meus pecados, uma abundância de graças que me levem a servi-Lo '
      'doravante com mais perfeita fidelidade, e, enfim, a graça suprema de O '
      'louvar convosco pelos séculos dos séculos. Amen.',
  Lang.es: 'Oh María, Virgen y Madre santísima, acabo de recibir a vuestro '
      'amabilísimo Hijo, que concebisteis en vuestro seno inmaculado, disteis '
      'a luz, amamantasteis y estrechasteis en suavísimos abrazos.\n\n'
      'A Aquel cuya vista os llenaba de puro gozo y os colmaba de toda clase '
      'de delicias, os lo presento con humildad y amor, para que lo '
      'estrechéis en vuestros brazos y le manifestéis el amor de vuestro '
      'corazón, y después lo presentéis a la Santísima Trinidad, en supremo '
      'culto de adoración, para vuestra honra y gloria, y por mis necesidades '
      'y las del mundo entero.\n\n'
      'Madre llena de bondad, alcanzadme, os lo ruego, el perdón de todos mis '
      'pecados, abundancia de gracias que me lleven a servirle en adelante '
      'con más perfecta fidelidad y, por fin, la gracia suprema de alabarle '
      'con vos por los siglos de los siglos. Amén.',
  Lang.en: 'O Mary, Virgin and most holy Mother, I have just received your '
      'most lovable Son, whom you conceived in your immaculate womb, brought '
      'forth, nursed and held in your most tender embrace.\n\n'
      'He whose sight filled you with pure joy and heaped upon you every '
      'delight, I now present to you with humility and love, that you may '
      'clasp Him in your arms and show Him the love of your heart, and then '
      'offer Him to the Most Holy Trinity in supreme worship of adoration, '
      'for your honour and glory, and for my needs and those of the whole '
      'world.\n\n'
      'Mother full of kindness, obtain for me, I pray, the forgiveness of all '
      'my sins and an abundance of graces to serve Him from now on with more '
      'perfect faithfulness, and at last the supreme grace of praising Him '
      'with you for ever and ever. Amen.',
};

const _saintJoseph = {
  Lang.pt: 'Ó glorioso São José, Pai e protector das virgens, guarda fiel a '
      'quem Deus confiou Jesus, a própria inocência, e Maria, Virgem das '
      'virgens! Em nome de Jesus e de Maria — este duplo tesouro que vos foi '
      'tão caro —, Vos suplico que me conserveis livre de toda a impureza, '
      'para que com alma pura e com corpo casto, sirva fielmente, a Jesus e a '
      'Maria. Amen.',
  Lang.es: 'Oh glorioso San José, padre y protector de las vírgenes, guardián '
      'fiel a quien Dios confió a Jesús, la inocencia misma, y a María, Virgen '
      'de las vírgenes. En nombre de Jesús y de María —este doble tesoro que '
      'tan querido os fue—, os suplico que me conservéis libre de toda '
      'impureza, para que con alma pura y cuerpo casto sirva fielmente a Jesús '
      'y a María. Amén.',
  Lang.en: 'O glorious Saint Joseph, father and protector of virgins, faithful '
      'guardian to whom God entrusted Jesus, innocence itself, and Mary, '
      'Virgin of virgins! In the name of Jesus and Mary — this double '
      'treasure so dear to you — I beg you to keep me free from all '
      'impurity, so that with a pure soul and a chaste body I may serve Jesus '
      'and Mary faithfully. Amen.',
};

// "Talk with God": the opening and closing prayers of a time of personal
// (mental) prayer, with the user's own conversation with God in between.
const _beforePrayer = {
  Lang.pt: 'Meu Senhor e meu Deus, creio firmemente que estás aqui, que me '
      'vês, que me ouves; adoro-Te com profunda reverência. Peço-Te perdão '
      'dos meus pecados e graça para fazer com fruto este tempo de oração. '
      'Minha Mãe imaculada, são José, meu pai e senhor, anjo da minha guarda, '
      'intercedei por mim.',
  Lang.es: 'Señor mío y Dios mío, creo firmemente que estás aquí, que me ves, '
      'que me oyes; te adoro con profunda reverencia. Te pido perdón de mis '
      'pecados y gracia para hacer con fruto este rato de oración. Madre mía '
      'Inmaculada, san José, mi padre y señor, ángel de mi guarda, interceded '
      'por mí.',
  Lang.en: 'My Lord and my God, I firmly believe that you are here, that you '
      'see me, that you hear me; I adore you with profound reverence. I ask '
      'your pardon for my sins and the grace to make this time of prayer '
      'fruitful. My Immaculate Mother, Saint Joseph, my father and lord, my '
      'guardian angel, intercede for me.',
};

const _conversation = {
  Lang.pt: 'Agora fala com Deus com as tuas próprias palavras, como um filho '
      'fala com o seu Pai. Conta-Lhe o teu dia, as tuas lutas, o que te '
      'preocupa e o que te faz dar graças. Pede-Lhe ajuda para o que mais '
      'precisas. Depois fica em silêncio e escuta.',
  Lang.es: 'Ahora habla con Dios con tus propias palabras, como un hijo habla '
      'con su Padre. Cuéntale tu día, tus luchas, lo que te preocupa y lo que '
      'te hace dar gracias. Pídele ayuda para lo que más necesitas. Después '
      'quédate en silencio y escucha.',
  Lang.en: 'Now talk with God in your own words, as a child talks with their '
      'Father. Tell Him about your day, your struggles, what worries you and '
      'what makes you grateful. Ask Him for help with what you need most. '
      'Then stay in silence and listen.',
};

const _afterPrayer = {
  Lang.pt: 'Dou-Te graças, meu Deus, pelos bons propósitos, afetos e '
      'inspirações que me comunicaste neste tempo de oração; peço-Te ajuda '
      'para os pôr em prática. Minha Mãe imaculada, são José, meu pai e '
      'senhor, anjo da minha guarda, intercedei por mim.',
  Lang.es: 'Te doy gracias, Dios mío, por los buenos propósitos, afectos e '
      'inspiraciones que me has comunicado en este rato de oración; te pido '
      'ayuda para ponerlos por obra. Madre mía Inmaculada, san José, mi padre '
      'y señor, ángel de mi guarda, interceded por mí.',
  Lang.en: 'I thank you, my God, for the good resolutions, affections and '
      'inspirations that you have given me in this time of prayer; I ask '
      'your help to put them into practice. My Immaculate Mother, Saint '
      'Joseph, my father and lord, my guardian angel, intercede for me.',
};

const _hBeforePrayer = {Lang.es: 'Antes de la oración', Lang.en: 'Before prayer', Lang.pt: 'Antes da oração'};
const _hConversation = {Lang.es: 'Tu conversación con Dios', Lang.en: 'Your conversation with God', Lang.pt: 'A tua conversa com Deus'};
const _hAfterPrayer = {Lang.es: 'Después de la oración', Lang.en: 'After prayer', Lang.pt: 'Depois da oração'};

const _hBeforeMeals = {Lang.es: 'Bendición de la mesa', Lang.en: 'Grace before meals', Lang.pt: 'Antes das refeições'};
const _hAfterMeals = {Lang.es: 'Acción de gracias', Lang.en: 'Grace after meals', Lang.pt: 'Depois das refeições'};
const _hPraise = {Lang.es: 'Alabanza al Santísimo', Lang.en: 'Praise to the Blessed Sacrament', Lang.pt: 'Louvor ao Santíssimo'};
const _hRound = {Lang.es: 'Padre Nuestro, Avemaría y Gloria', Lang.en: 'Our Father, Hail Mary and Glory Be', Lang.pt: 'Pai Nosso, Ave Maria e Glória'};
const _hSpiritualCommunion = {Lang.es: 'Comunión espiritual', Lang.en: 'Spiritual communion', Lang.pt: 'Comunhão espiritual'};

PrayerGuide _guideOf(String type, Lang lang, List<PrayerStep> steps) {
  final c = choiceFor(type);
  return PrayerGuide(type, tr(c.title, lang), c.minutes, c.minSeconds, steps);
}

/// A single prayer said once, framed by the sign of the cross.
PrayerGuide _single(String type, Lang lang, L10n heading, L10n body) =>
    _guideOf(type, lang, [
      PrayerStep(tr(_hSign, lang), tr(_signOfCross, lang)),
      PrayerStep(tr(heading, lang), tr(body, lang)),
    ]);

/// Visit to the Blessed Sacrament: the opening praise, then three times the
/// Our Father, Hail Mary and Glory Be — each round followed by the praise
/// again — and finally a spiritual communion.
PrayerGuide buildBlessedSacramentVisit(Lang lang) {
  final round = '${tr(_ourFather, lang)}\n\n${tr(_hailMary, lang)}\n\n'
      '${tr(_gloryBe, lang)}';
  final praise = PrayerStep(tr(_hPraise, lang), tr(_sacramentPraise, lang));
  return _guideOf('blessed_sacrament', lang, [
    praise,
    for (var i = 1; i <= 3; i++) ...[
      PrayerStep('${tr(_hRound, lang)} ($i/3)', round),
      praise,
    ],
    PrayerStep(tr(_hSpiritualCommunion, lang), tr(_spiritualCommunion, lang)),
  ]);
}

/// Talk with God: the prayer before, a time of the user's own conversation
/// with God, and the prayer after.
PrayerGuide buildTalkWithGod(Lang lang) => _guideOf('talk_with_god', lang, [
      PrayerStep(tr(_hBeforePrayer, lang), tr(_beforePrayer, lang)),
      PrayerStep(tr(_hConversation, lang), tr(_conversation, lang)),
      PrayerStep(tr(_hAfterPrayer, lang), tr(_afterPrayer, lang)),
    ]);

/// Build a guide by type. [set] is used only for the Rosary; when null the
/// Rosary defaults to the Joyful mysteries.
PrayerGuide buildGuide(String type, Lang lang, {MysterySet? set}) =>
    switch (type) {
      'thanksgiving' => buildThanksgiving(lang),
      'blessed_sacrament' => buildBlessedSacramentVisit(lang),
      'holy_virgin' => _single(type, lang,
          choiceFor(type).title, _holyVirgin),
      'talk_with_god' => buildTalkWithGod(lang),
      'saint_joseph' => _single(type, lang,
          choiceFor(type).title, _saintJoseph),
      'saint_michael' => _single(type, lang,
          choiceFor(type).title, _saintMichael),
      'before_meals' => _single(type, lang, _hBeforeMeals, _beforeMeals),
      'after_meals' => _single(type, lang, _hAfterMeals, _afterMeals),
      _ => buildRosary(lang, set ?? gozosos),
    };

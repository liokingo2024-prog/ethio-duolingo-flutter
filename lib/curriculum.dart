/// The Amharic course: a fixed, Duolingo-style path of 100 levels.
///
/// Levels are generated from a curated word bank so every learner walks the
/// same sequence, from one-word greetings to full phrases. Difficulty drives
/// the question formats: early levels only ask the learner to tap, later levels
/// add tile building, typing and free speaking.
library;

/// Question formats a level can use.
enum LessonQuestionKind { recognize, meaning, build, write, speak }

/// A vocabulary item in the course.
class CurriculumWord {
  const CurriculumWord(
    this.amharic,
    this.english,
    this.pronunciation, {
    this.tip,
  });

  final String amharic;
  final String english;
  final String pronunciation;
  final String? tip;

  /// Phrases become tile-build questions, single words become typing ones.
  List<String> get tiles => amharic.split(' ');

  bool get isPhrase => tiles.length > 1;
}

/// One question inside a level.
class LessonQuestion {
  const LessonQuestion({
    required this.kind,
    required this.prompt,
    required this.answer,
    required this.word,
    this.options = const <String>[],
    this.tiles = const <String>[],
    this.targetTiles = const <String>[],
    this.hint,
  });

  final LessonQuestionKind kind;
  final String prompt;
  final String answer;
  final CurriculumWord word;
  final List<String> options;
  final List<String> tiles;
  final List<String> targetTiles;
  final String? hint;

  bool get isTapAnswer =>
      kind == LessonQuestionKind.recognize ||
      kind == LessonQuestionKind.meaning;
}

/// One level of the path.
class LevelSpec {
  const LevelSpec({
    required this.number,
    required this.focus,
    required this.review,
    required this.unit,
    required this.unitTitle,
    required this.questions,
  });

  final int number;
  final CurriculumWord focus;
  final List<CurriculumWord> review;
  final int unit;
  final String unitTitle;
  final List<LessonQuestion> questions;

  int get questionCount => questions.length;

  /// 1 beginner … 5 expert.
  int get tier => (number - 1) ~/ 20 + 1;

  String get difficulty => switch (tier) {
    1 => 'Beginner',
    2 => 'Elementary',
    3 => 'Intermediate',
    4 => 'Advanced',
    _ => 'Expert',
  };

  int get xp => 10 + (tier - 1) * 5;

  /// Short, friendly goal shown on the path and the learn card.
  String get goal => switch (tier) {
    1 => 'Say “${focus.english}” in Amharic.',
    2 => 'Use “${focus.english}” with people around you.',
    3 => 'Talk about “${focus.english}” in daily life.',
    4 => 'Describe things with “${focus.english}”.',
    _ => 'Handle “${focus.english}” in real conversation.',
  };
}

/// One unit per difficulty tier, twenty levels each.
const _unitTitles = <String>[
  'First hellos',
  'Family & numbers',
  'Daily life',
  'Describing things',
  'Real conversations',
];

const _beginner = <CurriculumWord>[
  CurriculumWord(
    'ሰላም',
    'Hello',
    'selam',
    tip: 'A greeting that works all day, and also means “peace”.',
  ),
  CurriculumWord(
    'አመሰግናለሁ',
    'Thank you',
    'ameseginalehu',
    tip: 'Say it slowly: a-me-se-gi-na-le-hu.',
  ),
  CurriculumWord('አዎ', 'Yes', 'awo', tip: 'Short and friendly, like “yep”.'),
  CurriculumWord(
    'አይደለም',
    'No',
    'aydelem',
    tip: 'Softer than a plain refusal; it means “it is not”.',
  ),
  CurriculumWord(
    'እባክዎ',
    'Please',
    'ebakwo',
    tip: 'Used when asking politely with someone older.',
  ),
  CurriculumWord('ውሃ', 'Water', 'wuha', tip: 'Two sounds: wu-ha.'),
  CurriculumWord(
    'ይቅርታ',
    'Sorry',
    'yikerta',
    tip: 'Also used to mean “excuse me”.',
  ),
  CurriculumWord('ደህና ሁን', 'Goodbye', 'dehna hun', tip: 'Literally “be well”.'),
  CurriculumWord(
    'እንዴት ነህ',
    'How are you?',
    'endet neh',
    tip: 'Said to one person; the reply is “ደህና ነኝ”.',
  ),
  CurriculumWord(
    'ደህና ነኝ',
    'I am fine',
    'dehna nen',
    tip: 'The answer you will use most.',
  ),
];

const _elementary = <CurriculumWord>[
  CurriculumWord('እናት', 'Mother', 'enat'),
  CurriculumWord('አባት', 'Father', 'abat'),
  CurriculumWord('ወንድም', 'Brother', 'wendim'),
  CurriculumWord('እህት', 'Sister', 'ehit'),
  CurriculumWord('ልጅ', 'Child', 'lij'),
  CurriculumWord('ጓደኛ', 'Friend', 'gwadenya'),
  CurriculumWord('አንድ', 'One', 'and'),
  CurriculumWord('ሁለት', 'Two', 'hulet'),
  CurriculumWord('ሶስት', 'Three', 'sost'),
  CurriculumWord('አራት', 'Four', 'arat'),
];

const _intermediate = <CurriculumWord>[
  CurriculumWord('ቤት', 'House', 'bet'),
  CurriculumWord(
    'ትምህርት ቤት',
    'School',
    'timihirt bet',
    tip: 'Literally “house of learning”.',
  ),
  CurriculumWord('ገበያ', 'Market', 'gebeya'),
  CurriculumWord(
    'ቡና',
    'Coffee',
    'buna',
    tip: 'The heart of an Ethiopian morning.',
  ),
  CurriculumWord('ዳቦ', 'Bread', 'dabo'),
  CurriculumWord('ምግብ', 'Food', 'migib'),
  CurriculumWord('ወተት', 'Milk', 'wetet'),
  CurriculumWord('መጽሐፍ', 'Book', 'metshaf'),
  CurriculumWord('ቀን', 'Day', 'ken'),
  CurriculumWord('ሌሊት', 'Night', 'lelit'),
];

const _advanced = <CurriculumWord>[
  CurriculumWord('ጥሩ', 'Good', 'tiru'),
  CurriculumWord('ትልቅ', 'Big', 'tilik'),
  CurriculumWord('ትንሽ', 'Small', 'tinish'),
  CurriculumWord('ቀይ', 'Red', 'key'),
  CurriculumWord('አረንጓዴ', 'Green', 'arengwade'),
  CurriculumWord('ሰማያዊ', 'Blue', 'semayawi'),
  CurriculumWord('ነጭ', 'White', 'nech'),
  CurriculumWord('ጥቁር', 'Black', 'tikut'),
  CurriculumWord('ፈጣን', 'Fast', 'fetan'),
  CurriculumWord('ቀስ', 'Slow', 'kes'),
];

const _expert = <CurriculumWord>[
  CurriculumWord('እወድሃለሁ', 'I love you', 'ewedihalehu'),
  CurriculumWord(
    'እንኳን ደህና መጡ',
    'Welcome',
    'enkuan dehna metu',
    tip: 'Said to a group, or politely to one guest.',
  ),
  CurriculumWord('አስተማሪ', 'Teacher', 'astemari'),
  CurriculumWord('ተማሪ', 'Student', 'temari'),
  CurriculumWord('ከተማ', 'City', 'ketema'),
  CurriculumWord('ሀገር', 'Country', 'hager'),
  CurriculumWord('መንገድ', 'Road', 'menged'),
  CurriculumWord('ሆስፒታል', 'Hospital', 'hospital'),
  CurriculumWord('ጊዜ', 'Time', 'gize'),
  CurriculumWord('ስራ', 'Work', 'sira'),
];

const _pools = <List<CurriculumWord>>[
  _beginner,
  _elementary,
  _intermediate,
  _advanced,
  _expert,
];

final List<CurriculumWord> _bank = <CurriculumWord>[
  ..._beginner,
  ..._elementary,
  ..._intermediate,
  ..._advanced,
  ..._expert,
];

/// The single path every learner follows: levels 1 to 100.
final List<LevelSpec> curriculum = _buildCurriculum();

List<LevelSpec> _buildCurriculum() {
  final levels = <LevelSpec>[];
  final learned = <CurriculumWord>[];

  for (var number = 1; number <= 100; number++) {
    final tier = (number - 1) ~/ 20;
    final pool = _pools[tier];
    final focus = pool[(number - 1) % pool.length];

    final review = <CurriculumWord>[];
    for (var back = 1; back <= learned.length && review.length < 2; back++) {
      final candidate = learned[learned.length - back];
      if (candidate.amharic != focus.amharic) review.add(candidate);
    }
    learned.add(focus);

    levels.add(
      LevelSpec(
        number: number,
        focus: focus,
        review: review,
        unit: (number - 1) ~/ 20 + 1,
        unitTitle: _unitTitles[(number - 1) ~/ 20],
        questions: _buildQuestions(
          number: number,
          focus: focus,
          review: review,
          tier: tier + 1,
        ),
      ),
    );
  }

  return levels;
}

List<LessonQuestion> _buildQuestions({
  required int number,
  required CurriculumWord focus,
  required List<CurriculumWord> review,
  required int tier,
}) {
  final target = switch (tier) {
    1 => 5,
    2 => 5,
    3 => 6,
    4 => 7,
    _ => 8,
  };

  // Ordered from easiest to hardest: recognise, understand, review, speak,
  // then build and type as tiers unlock. Variants keep filling until the tier's
  // question count is met, so no level is ever short.
  final candidates = <LessonQuestion>[
    _recognize(focus, 0),
    _meaning(focus, 0),
    if (review.isNotEmpty) _recognize(review.first, 0),
    if (review.isNotEmpty) _meaning(review.first, 0),
    _speak(focus),
    if (tier >= 3) _build(focus),
    if (tier >= 4) _write(focus),
    if (review.length > 1) _recognize(review[1], 1),
    if (review.length > 1) _meaning(review[1], 1),
    _recognize(focus, 1),
    _meaning(focus, 1),
    _recognize(focus, 2),
    _meaning(focus, 2),
    if (tier >= 4 && review.isNotEmpty) _write(review.first),
    if (tier >= 3 && review.isNotEmpty) _build(review.first),
  ];

  final questions = <LessonQuestion>[];
  for (final candidate in candidates) {
    if (questions.length >= target) break;
    if (questions.any((q) => q.prompt == candidate.prompt)) continue;
    questions.add(candidate);
  }

  assert(
    questions.length == target,
    'level $number built ${questions.length} of $target questions',
  );
  return questions;
}

bool _selfPunctuated(String text) =>
    text.endsWith('?') || text.endsWith('.') || text.endsWith('!');

/// `lead “text”?`
String _ask(String lead, String text) =>
    '$lead “$text”${_selfPunctuated(text) ? '' : '?'}';

/// `lead “text”.`
String _tell(String lead, String text) =>
    '$lead “$text”${_selfPunctuated(text) ? '' : '.'}';

String _nounFor(CurriculumWord word) => word.isPhrase ? 'phrase' : 'word';

List<String> _rotate(List<String> items, int offset) {
  if (items.isEmpty) return items;
  final shift = offset % items.length;
  return <String>[...items.sublist(shift), ...items.sublist(0, shift)];
}

List<String> _distractors(CurriculumWord word, int count, int variant) {
  final start = _bank.indexWhere((w) => w.amharic == word.amharic);
  final options = <String>[word.amharic];
  for (var step = 1; step < _bank.length && options.length < count; step++) {
    final candidate = _bank[(start + step * 7 + variant * 3) % _bank.length];
    if (!options.contains(candidate.amharic)) options.add(candidate.amharic);
  }
  return _rotate(options, word.english.length + variant);
}

LessonQuestion _recognize(CurriculumWord word, int variant) {
  const leads = <String>[
    'Which Amharic %s means',
    'Pick the Amharic %s for',
    'Tap the %s that means',
  ];
  return LessonQuestion(
    kind: LessonQuestionKind.recognize,
    prompt: _ask(
      leads[variant % leads.length].replaceFirst('%s', _nounFor(word)),
      word.english,
    ),
    answer: word.amharic,
    word: word,
    options: _distractors(word, 4, variant),
  );
}

LessonQuestion _meaning(CurriculumWord word, int variant) {
  final options = <String>[word.english];
  final start = _bank.indexWhere((w) => w.amharic == word.amharic);
  for (var step = 1; step < _bank.length && options.length < 4; step++) {
    final candidate = _bank[(start + step * 5 + variant * 2) % _bank.length];
    if (!options.contains(candidate.english)) options.add(candidate.english);
  }

  const leads = <String>[
    'What does “%s” mean?',
    'Choose the English meaning of “%s”.',
    'Which meaning matches “%s”?',
  ];
  return LessonQuestion(
    kind: LessonQuestionKind.meaning,
    prompt: leads[variant % leads.length].replaceFirst('%s', word.amharic),
    answer: word.english,
    word: word,
    options: _rotate(options, word.amharic.length + variant),
  );
}

LessonQuestion _build(CurriculumWord word) {
  if (!word.isPhrase) {
    // A single word has no word order to practise, so build a phrase with it.
    return _meaning(word, 0);
  }

  final tiles = word.tiles.reversed.toList();
  return LessonQuestion(
    kind: LessonQuestionKind.build,
    prompt: _tell('Build the Amharic phrase for', word.english),
    answer: word.amharic,
    word: word,
    tiles: tiles,
    targetTiles: word.tiles,
  );
}

LessonQuestion _write(CurriculumWord word) {
  return LessonQuestion(
    kind: LessonQuestionKind.write,
    prompt: _tell('Type the Amharic ${_nounFor(word)} for', word.english),
    answer: word.amharic,
    word: word,
    hint: 'Tap the letters on your keyboard, or paste the word.',
  );
}

LessonQuestion _speak(CurriculumWord word) {
  return LessonQuestion(
    kind: LessonQuestionKind.speak,
    prompt: 'Say it out loud.',
    answer: word.amharic,
    word: word,
    hint: 'Hear the word, then tap the microphone and repeat it back.',
  );
}

/// Progress labels shown on the path header.
String difficultyForLevel(int number) => number <= 20
    ? 'Beginner'
    : number <= 40
    ? 'Elementary'
    : number <= 60
    ? 'Intermediate'
    : number <= 80
    ? 'Advanced'
    : 'Expert';

/// The Amharic course: five ordered tracks that every learner walks in turn.
///
/// 1. Alphabet — the fidäl script, one family and its seven vowel orders.
/// 2. Trace    — draw the letters that were just learned.
/// 3. Words    — everyday vocabulary, with spelling tiles.
/// 4. Sentences— build and understand full sentences.
/// 5. Speaking — say phrases clearly, checked by the microphone.
///
/// A track unlocks only when the one before it is finished, which the path
/// enforces because the levels are one fixed sequence of 100.
library;

/// Question formats a level can use.
enum LessonQuestionKind { recognize, meaning, build, write, speak, trace }

/// The five parts of the course, in teaching order.
enum LessonTrack { alphabet, trace, words, sentences, speaking }

/// A vocabulary item, a sentence, or a letter form in the course.
class CurriculumWord {
  const CurriculumWord(
    this.amharic,
    this.english,
    this.pronunciation, {
    this.tip,
    this.isLetter = false,
  });

  final String amharic;
  final String english;
  final String pronunciation;
  final String? tip;

  /// True for a single Amharic character taught in the alphabet track.
  final bool isLetter;

  /// Phrases become tile-build questions, single words become spelling ones.
  List<String> get tiles => amharic.split(' ');

  bool get isPhrase => tiles.length > 1;

  /// The individual characters of a single word, used by spelling tiles.
  List<String> get characters => amharic.runes
      .map(String.fromCharCode)
      .where((String character) => character.trim().isNotEmpty)
      .toList();
}

/// One consonant family: the base letter and its seven vowel orders.
class AmharicLetter {
  const AmharicLetter(this.base, this.forms, this.sounds, {this.tip});

  final String base;
  final List<String> forms;
  final List<String> sounds;
  final String? tip;

  String get name => sounds.first;

  CurriculumWord word(int form) => CurriculumWord(
    forms[form],
    sounds[form],
    sounds[form],
    isLetter: true,
    tip: tip,
  );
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
    this.traceForm,
    this.tileHint,
  });

  final LessonQuestionKind kind;
  final String prompt;
  final String answer;
  final CurriculumWord word;
  final List<String> options;
  final List<String> tiles;
  final List<String> targetTiles;
  final String? hint;

  /// The exact glyph to draw for [LessonQuestionKind.trace].
  final String? traceForm;

  /// Instruction above tile questions ("Tap the letters…").
  final String? tileHint;

  bool get isTapAnswer =>
      kind == LessonQuestionKind.recognize ||
      kind == LessonQuestionKind.meaning;
}

/// A track's place in the course.
class TrackSpec {
  const TrackSpec({
    required this.track,
    required this.firstLevel,
    required this.levelCount,
    required this.blurb,
  });

  final LessonTrack track;
  final int firstLevel;
  final int levelCount;
  final String blurb;

  int get lastLevel => firstLevel + levelCount - 1;

  String get title => switch (track) {
    LessonTrack.alphabet => 'Alphabet',
    LessonTrack.trace => 'Trace',
    LessonTrack.words => 'Words',
    LessonTrack.sentences => 'Sentences',
    LessonTrack.speaking => 'Speaking',
  };

  String get goal => switch (track) {
    LessonTrack.alphabet => 'Read the fidäl script',
    LessonTrack.trace => 'Write it by hand',
    LessonTrack.words => 'Everyday vocabulary',
    LessonTrack.sentences => 'Put words in order',
    LessonTrack.speaking => 'Say it out loud',
  };
}

/// The course split into its five tracks, in order.
const List<TrackSpec> tracks = <TrackSpec>[
  TrackSpec(
    track: LessonTrack.alphabet,
    firstLevel: 1,
    levelCount: 20,
    blurb: 'Every letter has seven vowel orders. Learn them family by family.',
  ),
  TrackSpec(
    track: LessonTrack.trace,
    firstLevel: 21,
    levelCount: 10,
    blurb: 'Draw each letter with your finger until it is yours.',
  ),
  TrackSpec(
    track: LessonTrack.words,
    firstLevel: 31,
    levelCount: 25,
    blurb: 'Greetings, family, food, numbers and daily life.',
  ),
  TrackSpec(
    track: LessonTrack.sentences,
    firstLevel: 56,
    levelCount: 25,
    blurb: 'Build whole sentences from the words you know.',
  ),
  TrackSpec(
    track: LessonTrack.speaking,
    firstLevel: 81,
    levelCount: 20,
    blurb: 'Say real phrases clearly and be understood.',
  ),
];

/// The track that contains [number] (1-based).
TrackSpec trackOfLevel(int number) => tracks.firstWhere(
  (TrackSpec spec) => number >= spec.firstLevel && number <= spec.lastLevel,
  orElse: () => number < 1 ? tracks.first : tracks.last,
);

/// The number of the first level after [track].
int? nextTrackLevel(LessonTrack track) {
  final int index = tracks.indexWhere((TrackSpec s) => s.track == track);
  if (index < 0 || index + 1 >= tracks.length) return null;
  return tracks[index + 1].firstLevel;
}

/// One level of the path.
class LevelSpec {
  const LevelSpec({
    required this.number,
    required this.track,
    required this.trackLevel,
    required this.focus,
    required this.review,
    required this.unit,
    required this.unitTitle,
    required this.questions,
    this.letters = const <AmharicLetter>[],
  });

  final int number;
  final LessonTrack track;
  final int trackLevel;
  final CurriculumWord focus;
  final List<CurriculumWord> review;
  final int unit;
  final String unitTitle;
  final List<LessonQuestion> questions;

  /// Letters taught or drawn in this level (one or two).
  final List<AmharicLetter> letters;

  AmharicLetter? get letter => letters.isEmpty ? null : letters.first;

  TrackSpec get trackSpec => trackOfLevel(number);

  int get questionCount => questions.length;

  int get trackLevelCount => trackSpec.levelCount;

  String get difficulty => switch (track) {
    LessonTrack.alphabet || LessonTrack.trace => 'Beginner',
    LessonTrack.words => 'Elementary',
    LessonTrack.sentences => 'Intermediate',
    LessonTrack.speaking => 'Advanced',
  };

  int get xp => 10 + tracks.indexOf(trackSpec) * 4;

  /// Short, friendly goal shown on the path and the learn card.
  String get goal => switch (track) {
    LessonTrack.alphabet =>
      'Learn ${letters.map((AmharicLetter l) => l.base).join(' and ')} '
          'and the seven vowel orders.',
    LessonTrack.trace =>
      'Trace ${letters.map((AmharicLetter letter) => letter.base).join(' and ')} '
          'with your finger.',
    LessonTrack.words => 'Learn “${focus.english}” and use it today.',
    LessonTrack.sentences => 'Build “${focus.english}” from its words.',
    LessonTrack.speaking => 'Say “${focus.english}” clearly.',
  };
}

// ---------------------------------------------------------------- letters

/// The 25 consonant families, ordered for teaching: common sounds first.
const List<AmharicLetter> amharicLetters = <AmharicLetter>[
  AmharicLetter(
    'ሀ',
    <String>['ሀ', 'ሁ', 'ሂ', 'ሃ', 'ሄ', 'ህ', 'ሆ'],
    <String>['he', 'hu', 'hi', 'ha', 'hay', 'h', 'ho'],
    tip: 'A soft h from the throat.',
  ),
  AmharicLetter(
    'ለ',
    <String>['ለ', 'ሉ', 'ሊ', 'ላ', 'ሌ', 'ል', 'ሎ'],
    <String>['le', 'lu', 'li', 'la', 'lay', 'l', 'lo'],
    tip: 'The l family. The vowel changes with the shape of the foot.',
  ),
  AmharicLetter(
    'መ',
    <String>['መ', 'ሙ', 'ሚ', 'ማ', 'ሜ', 'ም', 'ሞ'],
    <String>['me', 'mu', 'mi', 'ma', 'may', 'm', 'mo'],
  ),
  AmharicLetter(
    'ሰ',
    <String>['ሰ', 'ሱ', 'ሲ', 'ሳ', 'ሴ', 'ስ', 'ሶ'],
    <String>['se', 'su', 'si', 'sa', 'say', 's', 'so'],
  ),
  AmharicLetter(
    'ረ',
    <String>['ረ', 'ሩ', 'ሪ', 'ራ', 'ሬ', 'ር', 'ሮ'],
    <String>['re', 'ru', 'ri', 'ra', 'ray', 'r', 'ro'],
  ),
  AmharicLetter(
    'በ',
    <String>['በ', 'ቡ', 'ቢ', 'ባ', 'ቤ', 'ብ', 'ቦ'],
    <String>['be', 'bu', 'bi', 'ba', 'bay', 'b', 'bo'],
  ),
  AmharicLetter(
    'ተ',
    <String>['ተ', 'ቱ', 'ቲ', 'ታ', 'ቴ', 'ት', 'ቶ'],
    <String>['te', 'tu', 'ti', 'ta', 'tay', 't', 'to'],
  ),
  AmharicLetter(
    'ነ',
    <String>['ነ', 'ኑ', 'ኒ', 'ና', 'ኔ', 'ን', 'ኖ'],
    <String>['ne', 'nu', 'ni', 'na', 'nay', 'n', 'no'],
  ),
  AmharicLetter(
    'አ',
    <String>['አ', 'ኡ', 'ኢ', 'ኣ', 'ኤ', 'እ', 'ኦ'],
    <String>['a', 'u', 'i', 'aa', 'ay', 'ah', 'o'],
    tip: 'A glottal stop: the vowel carries the sound.',
  ),
  AmharicLetter(
    'ከ',
    <String>['ከ', 'ኩ', 'ኪ', 'ካ', 'ኬ', 'ክ', 'ኮ'],
    <String>['ke', 'ku', 'ki', 'ka', 'kay', 'k', 'ko'],
  ),
  AmharicLetter(
    'ወ',
    <String>['ወ', 'ዉ', 'ዊ', 'ዋ', 'ዌ', 'ው', 'ዎ'],
    <String>['we', 'wu', 'wi', 'wa', 'way', 'w', 'wo'],
  ),
  AmharicLetter(
    'የ',
    <String>['የ', 'ዩ', 'ዪ', 'ያ', 'ዬ', 'ይ', 'ዮ'],
    <String>['ye', 'yu', 'yi', 'ya', 'yay', 'y', 'yo'],
  ),
  AmharicLetter(
    'ደ',
    <String>['ደ', 'ዱ', 'ዲ', 'ዳ', 'ዴ', 'ድ', 'ዶ'],
    <String>['de', 'du', 'di', 'da', 'day', 'd', 'do'],
  ),
  AmharicLetter(
    'ገ',
    <String>['ገ', 'ጉ', 'ጊ', 'ጋ', 'ጌ', 'ግ', 'ጎ'],
    <String>['ge', 'gu', 'gi', 'ga', 'gay', 'g', 'go'],
  ),
  AmharicLetter(
    'ሸ',
    <String>['ሸ', 'ሹ', 'ሺ', 'ሻ', 'ሼ', 'ሽ', 'ሾ'],
    <String>['she', 'shu', 'shi', 'sha', 'shay', 'sh', 'sho'],
    tip: 'The sh sound.',
  ),
  AmharicLetter(
    'ሐ',
    <String>['ሐ', 'ሑ', 'ሒ', 'ሓ', 'ሔ', 'ሕ', 'ሖ'],
    <String>['hhe', 'hhu', 'hhi', 'hha', 'hhay', 'hh', 'hho'],
  ),
  AmharicLetter(
    'ሠ',
    <String>['ሠ', 'ሡ', 'ሢ', 'ሣ', 'ሤ', 'ሥ', 'ሦ'],
    <String>['sse', 'ssu', 'ssi', 'ssa', 'ssay', 'ss', 'sso'],
    tip: 'An older s that sounds like ሰ today.',
  ),
  AmharicLetter(
    'ቀ',
    <String>['ቀ', 'ቁ', 'ቂ', 'ቃ', 'ቄ', 'ቅ', 'ቆ'],
    <String>['qe', 'qu', 'qi', 'qa', 'qay', 'q', 'qo'],
    tip: 'A k made further back in the throat.',
  ),
  AmharicLetter(
    'ጠ',
    <String>['ጠ', 'ጡ', 'ጢ', 'ጣ', 'ጤ', 'ጥ', 'ጦ'],
    <String>['tte', 'ttu', 'tti', 'tta', 'ttay', 'tt', 'tto'],
    tip: 'A t with the tongue pulled back.',
  ),
  AmharicLetter(
    'ዐ',
    <String>['ዐ', 'ዑ', 'ዒ', 'ዓ', 'ዔ', 'ዕ', 'ዖ'],
    <String>['a', 'u', 'i', 'aa', 'ay', 'ah', 'o'],
  ),
  AmharicLetter(
    'ዘ',
    <String>['ዘ', 'ዙ', 'ዚ', 'ዛ', 'ዜ', 'ዝ', 'ዞ'],
    <String>['ze', 'zu', 'zi', 'za', 'zay', 'z', 'zo'],
  ),
  AmharicLetter(
    'ጸ',
    <String>['ጸ', 'ጹ', 'ጺ', 'ጻ', 'ጼ', 'ጽ', 'ጾ'],
    <String>['tse', 'tsu', 'tsi', 'tsa', 'tsay', 'ts', 'tso'],
    tip: 'A ts sound, like the end of “cats”.',
  ),
  AmharicLetter(
    'ፈ',
    <String>['ፈ', 'ፉ', 'ፊ', 'ፋ', 'ፌ', 'ፍ', 'ፎ'],
    <String>['fe', 'fu', 'fi', 'fa', 'fay', 'f', 'fo'],
  ),
  AmharicLetter(
    'ፐ',
    <String>['ፐ', 'ፑ', 'ፒ', 'ፓ', 'ፔ', 'ፕ', 'ፖ'],
    <String>['pe', 'pu', 'pi', 'pa', 'pay', 'p', 'po'],
    tip: 'Used in loanwords; the second form is rare.',
  ),
  AmharicLetter(
    'ዠ',
    <String>['ዠ', 'ዡ', 'ዢ', 'ዣ', 'ዤ', 'ዥ', 'ዦ'],
    <String>['zhe', 'zhu', 'zhi', 'zha', 'zhay', 'zh', 'zho'],
    tip: 'The zh in “measure”.',
  ),
];

// ---------------------------------------------------------------- words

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

const _wordBank = <CurriculumWord>[
  ..._beginner,
  ..._elementary,
  ..._intermediate,
  ..._advanced,
  ..._expert,
];

// ---------------------------------------------------------------- sentences

const _sentences = <CurriculumWord>[
  CurriculumWord('እኔ ተማሪ ነኝ', 'I am a student', 'ene temari nen'),
  CurriculumWord(
    'አንተ ማን ነህ',
    'Who are you?',
    'ante man neh',
    tip: 'To a man; say “አንቺ ማን ነሽ” to a woman.',
  ),
  CurriculumWord('ስሜ ሳራ ነው', 'My name is Sara', 'sime sara new'),
  CurriculumWord('ውሃ እፈልጋለሁ', 'I want water', 'wuha efelgalehu'),
  CurriculumWord('ቡና እፈልጋለሁ', 'I want coffee', 'buna efelgalehu'),
  CurriculumWord('ወደ ቤት እሄዳለሁ', 'I am going home', 'wede bet ehedalehu'),
  CurriculumWord(
    'ወደ ገበያ እሄዳለሁ',
    'I am going to the market',
    'wede gebeya ehedalehu',
  ),
  CurriculumWord('አማርኛ እማራለሁ', 'I am learning Amharic', 'amarenya emaralehu'),
  CurriculumWord(
    'አማርኛ ትናገራለህ',
    'Do you speak Amharic?',
    'amarenya tenageraleh',
  ),
  CurriculumWord('አልገባኝም', 'I do not understand', 'algebanim'),
  CurriculumWord('ደግመህ ተናገር', 'Say it again', 'degmeh tenager'),
  CurriculumWord('ቀስ ብለህ ተናገር', 'Speak slowly', 'kes bileh tenager'),
  CurriculumWord('ዛሬ ምን ቀን ነው', 'What day is today?', 'zare min ken new'),
  CurriculumWord('ዛሬ ሰኞ ነው', 'Today is Monday', 'zare seno new'),
  CurriculumWord('ነገ እመጣለሁ', 'I will come tomorrow', 'nege emetalehu'),
  CurriculumWord('አሁን እመጣለሁ', 'I am coming now', 'ahun emetalehu'),
  CurriculumWord(
    'ቤቴ በዚህ አጠገብ ነው',
    'My house is near here',
    'bete bezih ategb new',
  ),
  CurriculumWord('ይህ ስንት ነው', 'How much is this?', 'yih sint new'),
  CurriculumWord('አስር ብር ነው', 'It is ten birr', 'asir birr new'),
  CurriculumWord('በጣም ጥሩ ነው', 'It is very good', 'betam tiru new'),
  CurriculumWord('እናቴ ምግብ ትሰራለች', 'My mother cooks', 'enate migib tiseralech'),
  CurriculumWord(
    'አባቴ ቡና ይጠጣል',
    'My father drinks coffee',
    'abate buna yitet\'al',
  ),
  CurriculumWord(
    'ጓደኛዬ ተማሪ ነው',
    'My friend is a student',
    'gwadenyaye temari new',
  ),
  CurriculumWord('ቤቱ ትልቅ ነው', 'The house is big', 'betu tilik new'),
  CurriculumWord('መኪናዬ አዲስ ነው', 'My car is new', 'mekinaye adis new'),
];

/// Words and phrases used by the speaking track.
const _phrases = <CurriculumWord>[
  ..._sentences,
  CurriculumWord('ሰላም', 'Hello', 'selam'),
  CurriculumWord('አመሰግናለሁ', 'Thank you', 'ameseginalehu'),
  CurriculumWord('ይቅርታ', 'Sorry', 'yikerta'),
  CurriculumWord('እባክዎ', 'Please', 'ebakwo'),
  CurriculumWord('አዎ', 'Yes', 'awo'),
  CurriculumWord('አይደለም', 'No', 'aydelem'),
  CurriculumWord('ደህና ሁን', 'Goodbye', 'dehna hun'),
  CurriculumWord('እንደምን ነህ', 'How are you?', 'endet neh'),
  CurriculumWord('ደህና ነኝ', 'I am fine', 'dehna nen'),
  CurriculumWord('እንኳን ደህና መጡ', 'Welcome', 'enkuan dehna metu'),
  CurriculumWord('እወድሃለሁ', 'I love you', 'ewedihalehu'),
  CurriculumWord('ስምህ ማን ነው', 'What is your name?', 'simih man new'),
  CurriculumWord('መልካም ቀን', 'Good day', 'melkam ken'),
  CurriculumWord('መልካም ምሽት', 'Good evening', 'melkam misht'),
  CurriculumWord('እሺ', 'Okay', 'eshi'),
];

// ---------------------------------------------------------------- build

/// The single path every learner follows: levels 1 to 100.
final List<LevelSpec> curriculum = _buildCurriculum();

List<LevelSpec> _buildCurriculum() {
  final levels = <LevelSpec>[
    ..._buildAlphabet(),
    ..._buildTrace(),
    ..._buildWords(),
    ..._buildSentences(),
    ..._buildSpeaking(),
  ];
  for (var index = 0; index < levels.length; index++) {
    assert(
      levels[index].number == index + 1,
      'level ${levels[index].number} is out of order',
    );
  }
  return levels;
}

LevelSpec _level({
  required int number,
  required LessonTrack track,
  required CurriculumWord focus,
  required List<CurriculumWord> review,
  required List<LessonQuestion> questions,
  List<AmharicLetter> letters = const <AmharicLetter>[],
}) {
  final TrackSpec spec = trackOfLevel(number);
  return LevelSpec(
    number: number,
    track: track,
    trackLevel: number - spec.firstLevel + 1,
    focus: focus,
    review: review,
    unit: tracks.indexOf(spec) + 1,
    unitTitle: spec.title,
    questions: questions,
    letters: letters,
  );
}

// Letters are introduced in this order: the everyday consonants first, the
// rarer families later, two at a time.
List<LevelSpec> _buildAlphabet() {
  final List<List<AmharicLetter>> plan = <List<AmharicLetter>>[
    for (var index = 0; index < 15; index++)
      <AmharicLetter>[amharicLetters[index]],
    for (var index = 15; index < amharicLetters.length; index += 2)
      <AmharicLetter>[
        amharicLetters[index],
        if (index + 1 < amharicLetters.length) amharicLetters[index + 1],
      ],
  ];

  final levels = <LevelSpec>[];
  for (var index = 0; index < plan.length; index++) {
    final List<AmharicLetter> letters = plan[index];
    final CurriculumWord focus = letters.first.word(0);
    final List<CurriculumWord> review = index == 0
        ? const <CurriculumWord>[]
        : <CurriculumWord>[plan[index - 1].first.word(0)];

    final candidates = <LessonQuestion>[
      for (final AmharicLetter letter in letters) ...<LessonQuestion>[
        _letterRecognize(letter, 0, 0),
        _letterMeaning(letter, 0, 0),
      ],
      if (letters.length == 1) ...<LessonQuestion>[
        _letterRecognize(letters.first, 2, 1),
        _letterMeaning(letters.first, 4, 1),
        _letterRecognize(letters.first, 4, 2),
        _letterMeaning(letters.first, 2, 2),
        if (review.isNotEmpty) _letterRecognize(plan[index - 1].first, 0, 2),
      ] else ...<LessonQuestion>[
        _letterMeaning(letters.last, 2, 2),
        _letterRecognize(letters.first, 1, 1),
      ],
    ];

    levels.add(
      _level(
        number: index + 1,
        track: LessonTrack.alphabet,
        focus: focus,
        review: review,
        questions: candidates.take(5).toList(),
        letters: letters,
      ),
    );
  }

  assert(levels.length == 20);
  return levels;
}

List<LevelSpec> _buildTrace() {
  const int firstLevel = 21;
  final List<List<AmharicLetter>> pairs = <List<AmharicLetter>>[
    for (var index = 0; index < 20; index += 2)
      <AmharicLetter>[amharicLetters[index], amharicLetters[index + 1]],
  ];

  final levels = <LevelSpec>[];
  for (var index = 0; index < pairs.length; index++) {
    final List<AmharicLetter> pair = pairs[index];
    // The second half of the track traces a vowel order instead of the base,
    // so the learner is not just copying the same shape.
    final int form = index < 5 ? 0 : 2;
    final int number = firstLevel + index;

    final questions = <LessonQuestion>[
      _traceQuestion(pair[0], form),
      _traceQuestion(pair[1], form),
      _letterMeaning(pair[0], 0, index),
      _letterRecognize(pair[1], 0, index),
    ];

    levels.add(
      _level(
        number: number,
        track: LessonTrack.trace,
        focus: pair[0].word(form),
        review: <CurriculumWord>[pair[1].word(0)],
        questions: questions,
        letters: pair,
      ),
    );
  }

  assert(levels.length == 10);
  return levels;
}

List<LevelSpec> _buildWords() {
  const int firstLevel = 31;
  final levels = <LevelSpec>[];
  final List<CurriculumWord> learned = <CurriculumWord>[];

  for (var index = 0; index < _wordBank.length; index += 2) {
    final CurriculumWord a = _wordBank[index];
    final CurriculumWord b = _wordBank[index + 1];
    final int number = firstLevel + levels.length;
    final List<CurriculumWord> review = learned.reversed.take(2).toList();

    final questions = <LessonQuestion>[
      _recognize(a, 0, _wordBank),
      _meaning(a, 0, _wordBank),
      _recognize(b, 1, _wordBank),
      _meaning(b, 1, _wordBank),
      if (review.isNotEmpty) _recognize(review.first, 2, _wordBank),
      if (!a.isPhrase) _spell(a) else _build(a),
      if (b.isPhrase) _build(b) else _speak(b),
    ];

    levels.add(
      _level(
        number: number,
        track: LessonTrack.words,
        focus: a,
        review: review,
        questions: questions.take(6).toList(),
      ),
    );
    learned
      ..add(a)
      ..add(b);
  }

  assert(levels.length == 25);
  return levels;
}

List<LevelSpec> _buildSentences() {
  const int firstLevel = 56;
  final levels = <LevelSpec>[];

  for (var index = 0; index < _sentences.length; index++) {
    final CurriculumWord sentence = _sentences[index];
    final CurriculumWord previous =
        _sentences[(index - 1 + _sentences.length) % _sentences.length];
    final int number = firstLevel + index;

    final questions = <LessonQuestion>[
      _meaning(sentence, 0, _sentences),
      _buildSentence(sentence),
      _recognize(sentence, 0, _sentences),
      _speak(sentence),
      index == 0
          ? _recognize(sentence, 1, _sentences)
          : _meaning(previous, 1, _sentences),
    ];

    levels.add(
      _level(
        number: number,
        track: LessonTrack.sentences,
        focus: sentence,
        review: index == 0
            ? const <CurriculumWord>[]
            : <CurriculumWord>[previous],
        questions: questions,
      ),
    );
  }

  assert(levels.length == 25);
  return levels;
}

List<LevelSpec> _buildSpeaking() {
  const int firstLevel = 81;
  final levels = <LevelSpec>[];

  for (var index = 0; index < 20; index++) {
    final CurriculumWord a = _phrases[index * 2];
    final CurriculumWord b = _phrases[index * 2 + 1];
    final int number = firstLevel + index;

    final questions = <LessonQuestion>[
      _meaning(a, 0, _phrases),
      _speak(a),
      _recognize(b, index % 3, _phrases),
      _speak(b),
    ];

    levels.add(
      _level(
        number: number,
        track: LessonTrack.speaking,
        focus: a,
        review: <CurriculumWord>[b],
        questions: questions,
      ),
    );
  }

  assert(levels.length == 20);
  return levels;
}

// ---------------------------------------------------------------- helpers

bool _selfPunctuated(String text) =>
    text.endsWith('?') || text.endsWith('.') || text.endsWith('!');

/// `lead “text”?`
String _ask(String lead, String text) =>
    '$lead “$text”${_selfPunctuated(text) ? '' : '?'}';

/// `lead “text”.`
String _tell(String lead, String text) =>
    '$lead “$text”${_selfPunctuated(text) ? '' : '.'}';

String _nounFor(CurriculumWord word) => word.isLetter
    ? 'letter'
    : word.isPhrase
    ? 'phrase'
    : 'word';

List<T> _rotate<T>(List<T> items, int offset) {
  if (items.isEmpty) return items;
  final int shift = offset % items.length;
  return <T>[...items.sublist(shift), ...items.sublist(0, shift)];
}

List<String> _distractors(
  CurriculumWord word,
  int count,
  int variant,
  List<CurriculumWord> bank,
) {
  final int start = bank.indexWhere(
    (CurriculumWord candidate) => candidate.amharic == word.amharic,
  );
  final options = <String>[word.amharic];
  for (var step = 1; step < bank.length && options.length < count; step++) {
    final CurriculumWord candidate =
        bank[(start + step * 7 + variant * 3) % bank.length];
    if (!options.contains(candidate.amharic)) options.add(candidate.amharic);
  }
  return _rotate(options, word.english.length + variant);
}

LessonQuestion _recognize(
  CurriculumWord word,
  int variant,
  List<CurriculumWord> bank,
) {
  const leads = <String>[
    'Which Amharic %s means',
    'Pick the Amharic %s for',
    'Tap the %s that means',
  ];
  final String lead = leads[variant % 3].replaceFirst('%s', _nounFor(word));
  return LessonQuestion(
    kind: LessonQuestionKind.recognize,
    prompt: variant % 3 == 0
        ? _ask(lead, word.english)
        : _tell(lead, word.english),
    answer: word.amharic,
    word: word,
    options: _distractors(word, 4, variant, bank),
  );
}

LessonQuestion _meaning(
  CurriculumWord word,
  int variant,
  List<CurriculumWord> bank,
) {
  final options = <String>[word.english];
  final int start = bank.indexWhere(
    (CurriculumWord candidate) => candidate.amharic == word.amharic,
  );
  for (var step = 1; step < bank.length && options.length < 4; step++) {
    final CurriculumWord candidate =
        bank[(start + step * 5 + variant * 2) % bank.length];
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
  return LessonQuestion(
    kind: LessonQuestionKind.build,
    prompt: _tell('Build the Amharic phrase for', word.english),
    answer: word.amharic,
    word: word,
    tiles: word.tiles.reversed.toList(),
    targetTiles: word.tiles,
    tileHint: 'Tap the words in the right order',
  );
}

LessonQuestion _buildSentence(CurriculumWord sentence) {
  final List<String> extra = _sentences
      .firstWhere(
        (CurriculumWord other) =>
            !other.tiles.any((String tile) => sentence.tiles.contains(tile)),
        orElse: () => _sentences.first,
      )
      .tiles;
  return LessonQuestion(
    kind: LessonQuestionKind.build,
    prompt: _tell('Build the sentence for', sentence.english),
    answer: sentence.amharic,
    word: sentence,
    tiles: <String>[
      ...sentence.tiles.reversed,
      if (sentence.tiles.length < 5) extra.first,
    ],
    targetTiles: sentence.tiles,
    tileHint: 'Tap the words in the right order',
  );
}

LessonQuestion _spell(CurriculumWord word) {
  final List<String> letters = word.characters;
  return LessonQuestion(
    kind: LessonQuestionKind.build,
    prompt: _tell('Spell the Amharic word for', word.english),
    answer: word.amharic,
    word: word,
    tiles: letters.reversed.toList(),
    targetTiles: letters,
    tileHint: 'Tap the letters in the right order',
  );
}

LessonQuestion _speak(CurriculumWord word) {
  return LessonQuestion(
    kind: LessonQuestionKind.speak,
    prompt: word.isPhrase ? 'Say the phrase out loud.' : 'Say it out loud.',
    answer: word.amharic,
    word: word,
    hint: 'Hear it, then tap the microphone and repeat it back.',
  );
}

// ---------------------------------------------------------------- letters

LessonQuestion _letterRecognize(AmharicLetter letter, int form, int variant) {
  return LessonQuestion(
    kind: LessonQuestionKind.recognize,
    prompt: _ask('Which letter is', letter.sounds[form]),
    answer: letter.forms[form],
    word: letter.word(form),
    options: _letterFormOptions(letter, form, variant),
  );
}

LessonQuestion _letterMeaning(AmharicLetter letter, int form, int variant) {
  return LessonQuestion(
    kind: LessonQuestionKind.meaning,
    prompt: 'What sound does “${letter.forms[form]}” make?',
    answer: letter.sounds[form],
    word: letter.word(form),
    options: _letterSoundOptions(letter, form, variant),
  );
}

LessonQuestion _traceQuestion(AmharicLetter letter, int form) {
  final String glyph = letter.forms[form];
  return LessonQuestion(
    kind: LessonQuestionKind.trace,
    prompt: 'Trace “$glyph” with your finger.',
    answer: glyph,
    word: letter.word(form),
    traceForm: glyph,
    hint: 'Follow the faint letter. Cover most of it to pass.',
  );
}

List<String> _letterFormOptions(AmharicLetter letter, int form, int variant) {
  final options = <String>[letter.forms[form]];
  // First mix in the other orders of the same family, then other letters.
  for (var step = 1; step < 7 && options.length < 4; step++) {
    final String candidate = letter.forms[(form + step) % 7];
    if (!options.contains(candidate)) options.add(candidate);
  }
  final int start = amharicLetters.indexOf(letter);
  for (
    var step = 1;
    step < amharicLetters.length && options.length < 4;
    step++
  ) {
    final AmharicLetter other =
        amharicLetters[(start + step + variant) % amharicLetters.length];
    // አ and ዐ share a sound; never make both correct answers at once.
    if (other.sounds.first == letter.sounds.first) continue;
    final String candidate = other.forms[(form + variant) % 7];
    if (!options.contains(candidate)) options.add(candidate);
  }
  return _rotate(options, variant + form);
}

List<String> _letterSoundOptions(AmharicLetter letter, int form, int variant) {
  final options = <String>[letter.sounds[form]];
  for (var step = 1; step < 7 && options.length < 4; step++) {
    final String candidate = letter.sounds[(form + step) % 7];
    if (!options.contains(candidate)) options.add(candidate);
  }
  final int start = amharicLetters.indexOf(letter);
  for (
    var step = 1;
    step < amharicLetters.length && options.length < 4;
    step++
  ) {
    final AmharicLetter other =
        amharicLetters[(start + step + variant) % amharicLetters.length];
    final String candidate = other.sounds[(form + variant) % 7];
    if (!options.contains(candidate)) options.add(candidate);
  }
  return _rotate(options, variant + form);
}

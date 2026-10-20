enum ExerciseKind { choice, wordBuilding, pronunciation, writing }

enum LearningCategory { spelling, wordBuilding, pronunciation, writing }

class CategoryExercise {
  const CategoryExercise({
    required this.kind,
    required this.prompt,
    required this.correctAnswer,
    this.amharicPrompt,
    this.options = const <String>[],
    this.tiles = const <String>[],
    this.targetTiles = const <String>[],
    this.pronunciation,
    this.hint,
  });

  final ExerciseKind kind;
  final String prompt;
  final String correctAnswer;
  final String? amharicPrompt;
  final List<String> options;
  final List<String> tiles;
  final List<String> targetTiles;
  final String? pronunciation;
  final String? hint;
}

class CategoryDefinition {
  const CategoryDefinition({
    required this.category,
    required this.title,
    required this.description,
    required this.icon,
    required this.exercises,
  });

  final LearningCategory category;
  final String title;
  final String description;
  final String icon;
  final List<CategoryExercise> exercises;
}

const categoryDefinitions = <CategoryDefinition>[
  CategoryDefinition(
    category: LearningCategory.spelling,
    title: 'Spelling',
    description: 'Recognize the right Amharic word.',
    icon: 'Aa',
    exercises: <CategoryExercise>[
      CategoryExercise(
        kind: ExerciseKind.choice,
        prompt: 'Choose the correctly spelled word for “Hello”.',
        options: <String>['ሰላም', 'ሰላን', 'ሰለም', 'ሰላማ'],
        correctAnswer: 'ሰላም',
        pronunciation: 'selam',
      ),
      CategoryExercise(
        kind: ExerciseKind.choice,
        prompt: 'Choose the word for “Thank you”.',
        options: <String>['እባክዎ', 'አመሰግናለሁ', 'ደህና', 'ሰላም'],
        correctAnswer: 'አመሰግናለሁ',
        pronunciation: 'ameseginalehu',
      ),
      CategoryExercise(
        kind: ExerciseKind.choice,
        prompt: 'Choose the word for “Water”.',
        options: <String>['ቤት', 'ውሃ', 'ሰላም', 'እባክዎ'],
        correctAnswer: 'ውሃ',
        pronunciation: 'wuha',
      ),
    ],
  ),
  CategoryDefinition(
    category: LearningCategory.wordBuilding,
    title: 'Word building',
    description: 'Put Amharic words in the right order.',
    icon: '▦',
    exercises: <CategoryExercise>[
      CategoryExercise(
        kind: ExerciseKind.wordBuilding,
        prompt: 'Build the Amharic phrase for “I am fine.”',
        tiles: <String>['ነኝ', 'ደህና'],
        targetTiles: <String>['ደህና', 'ነኝ'],
        correctAnswer: 'ደህና ነኝ',
      ),
      CategoryExercise(
        kind: ExerciseKind.wordBuilding,
        prompt: 'Build the Amharic phrase for “How are you?”',
        tiles: <String>['ነህ', 'እንዴት'],
        targetTiles: <String>['እንዴት', 'ነህ'],
        correctAnswer: 'እንዴት ነህ',
      ),
      CategoryExercise(
        kind: ExerciseKind.wordBuilding,
        prompt: 'Build the Amharic greeting.',
        tiles: <String>['ነህ', 'ሰላም'],
        targetTiles: <String>['ሰላም', 'ነህ'],
        correctAnswer: 'ሰላም ነህ',
      ),
    ],
  ),
  CategoryDefinition(
    category: LearningCategory.pronunciation,
    title: 'Pronouncing',
    description: 'Practice saying useful words aloud.',
    icon: '◉',
    exercises: <CategoryExercise>[
      CategoryExercise(
        kind: ExerciseKind.pronunciation,
        prompt: 'Say this greeting aloud.',
        amharicPrompt: 'ሰላም',
        correctAnswer: 'ሰላም',
        pronunciation: 'selam',
        hint: 'Use the pronunciation guide, then say it out loud.',
      ),
      CategoryExercise(
        kind: ExerciseKind.pronunciation,
        prompt: 'Practice this polite phrase aloud.',
        amharicPrompt: 'አመሰግናለሁ',
        correctAnswer: 'አመሰግናለሁ',
        pronunciation: 'ameseginalehu',
        hint: 'Take it slowly: a-me-se-gi-na-le-hu.',
      ),
      CategoryExercise(
        kind: ExerciseKind.pronunciation,
        prompt: 'Say this everyday word aloud.',
        amharicPrompt: 'ውሃ',
        correctAnswer: 'ውሃ',
        pronunciation: 'wuha',
        hint: 'Repeat the word twice before continuing.',
      ),
    ],
  ),
  CategoryDefinition(
    category: LearningCategory.writing,
    title: 'Writing',
    description: 'Type the Amharic word you have learned.',
    icon: '✎',
    exercises: <CategoryExercise>[
      CategoryExercise(
        kind: ExerciseKind.writing,
        prompt: 'Type the Amharic word for “Hello”.',
        correctAnswer: 'ሰላም',
        pronunciation: 'selam',
        hint: 'You can switch to an Amharic keyboard or paste the word.',
      ),
      CategoryExercise(
        kind: ExerciseKind.writing,
        prompt: 'Type the Amharic word for “Water”.',
        correctAnswer: 'ውሃ',
        pronunciation: 'wuha',
        hint: 'You can switch to an Amharic keyboard or paste the word.',
      ),
      CategoryExercise(
        kind: ExerciseKind.writing,
        prompt: 'Type the Amharic word for “House”.',
        correctAnswer: 'ቤት',
        pronunciation: 'bet',
        hint: 'You can switch to an Amharic keyboard or paste the word.',
      ),
    ],
  ),
];

CategoryDefinition categoryDefinitionFor(LearningCategory category) {
  return categoryDefinitions.firstWhere(
    (definition) => definition.category == category,
  );
}

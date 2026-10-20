class LessonQuestion {
  const LessonQuestion({
    required this.prompt,
    required this.options,
    required this.correctAnswer,
    this.amharicPrompt,
    this.pronunciation,
  });

  final String prompt;
  final String? amharicPrompt;
  final List<String> options;
  final String correctAnswer;
  final String? pronunciation;
}

const greetingLesson = <LessonQuestion>[
  LessonQuestion(
    prompt: 'How do you say “Hello”?',
    options: <String>['ሰላም', 'ውሃ', 'ቤት', 'አመሰግናለሁ'],
    correctAnswer: 'ሰላም',
    pronunciation: 'selam',
  ),
  LessonQuestion(
    prompt: 'How do you say “Thank you”?',
    options: <String>['እባክዎ', 'ደህና', 'አመሰግናለሁ', 'ሰላም'],
    correctAnswer: 'አመሰግናለሁ',
    pronunciation: 'ameseginalehu',
  ),
  LessonQuestion(
    prompt: 'What does this word mean?',
    amharicPrompt: 'ውሃ',
    options: <String>['Water', 'House', 'Please', 'Thank you'],
    correctAnswer: 'Water',
    pronunciation: 'wuha',
  ),
  LessonQuestion(
    prompt: 'How do you say “House”?',
    options: <String>['ቤት', 'ውሃ', 'እባክዎ', 'ሰላም'],
    correctAnswer: 'ቤት',
    pronunciation: 'bet',
  ),
  LessonQuestion(
    prompt: 'What does this word mean?',
    amharicPrompt: 'እባክዎ',
    options: <String>['Hello', 'Please', 'House', 'Water'],
    correctAnswer: 'Please',
    pronunciation: 'ebakwo',
  ),
];

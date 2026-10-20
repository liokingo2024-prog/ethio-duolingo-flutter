import 'package:flutter/material.dart';

import 'category_data.dart';
import 'category_lesson.dart';
import 'lesson_data.dart';

const _forestGreen = Color(0xFF16834B);
const _softBackground = Color(0xFFF7F9F6);

void main() {
  runApp(const FlutterApp());
}

class FlutterApp extends StatelessWidget {
  const FlutterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ethio Amharic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _forestGreen),
        scaffoldBackgroundColor: _softBackground,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _lessonCompleted = false;
  final Set<LearningCategory> _completedCategories = <LearningCategory>{};

  Future<void> _startLesson() async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const LessonPage(questions: greetingLesson),
      ),
    );

    if (completed == true && mounted) {
      setState(() => _lessonCompleted = true);
    }
  }

  Future<void> _openCategory(LearningCategory category) async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            CategoryLessonPage(definition: categoryDefinitionFor(category)),
      ),
    );

    if (completed == true && mounted) {
      setState(() => _completedCategories.add(category));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ethio Amharic'),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Profile',
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(
            'Learn Amharic',
            key: const Key('home-title'),
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'English interface · Amharic lessons',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          _DailyGoalCard(completed: _lessonCompleted),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your learning path',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                'Unit 1 of 1',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: _forestGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _LessonCard(completed: _lessonCompleted, onPressed: _startLesson),
          const SizedBox(height: 12),
          const _LockedLessonCard(),
          const SizedBox(height: 28),
          Text(
            'Practice skills',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Strengthen spelling, speaking, and writing.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Colors.black54),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.08,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: categoryDefinitions.map((definition) {
              return _SkillCard(
                definition: definition,
                completed: _completedCategories.contains(definition.category),
                onPressed: () => _openCategory(definition.category),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final progress = completed ? 1.0 : 0.0;

    return Card(
      elevation: 0,
      color: const Color(0xFFE8F4EC),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_fire_department, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  completed ? 'Great start!' : 'Build your daily habit',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  completed ? '10 XP' : '0 XP',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: _forestGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.white,
                color: _forestGreen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              completed
                  ? 'Daily goal complete · 1 lesson finished'
                  : 'Complete one short lesson today',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.completed, required this.onPressed});

  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _forestGreen,
                  foregroundColor: Colors.white,
                  child: Icon(completed ? Icons.check : Icons.waving_hand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Foundations',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: _forestGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Greetings & essentials',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Text(
                  'አማርኛ',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Hello, thank you, water, and other useful first words.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('start-lesson-button'),
                onPressed: onPressed,
                icon: Icon(completed ? Icons.refresh : Icons.play_arrow),
                label: Text(completed ? 'Practice again' : 'Start lesson'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedLessonCard extends StatelessWidget {
  const _LockedLessonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.black.withValues(alpha: 0.04),
      child: const ListTile(
        leading: CircleAvatar(child: Icon(Icons.lock_outline)),
        title: Text('Introductions'),
        subtitle: Text('Complete Foundations to unlock'),
      ),
    );
  }
}

class _SkillCard extends StatelessWidget {
  const _SkillCard({
    required this.definition,
    required this.completed,
    required this.onPressed,
  });

  final CategoryDefinition definition;
  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        key: Key('category-card-${definition.category.name}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFE8F4EC),
                    foregroundColor: _forestGreen,
                    child: Text(
                      definition.icon,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (completed)
                    const Icon(Icons.check_circle, color: _forestGreen),
                ],
              ),
              const Spacer(),
              Text(
                definition.title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                completed
                    ? 'Completed · Practice again'
                    : definition.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.questions});

  final List<LessonQuestion> questions;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  int _questionIndex = 0;
  int _correctAnswers = 0;
  int? _selectedOption;
  bool _answered = false;
  bool _completed = false;

  LessonQuestion get _question => widget.questions[_questionIndex];

  void _checkAnswer() {
    if (_selectedOption == null || _answered) return;

    setState(() {
      _answered = true;
      if (_question.options[_selectedOption!] == _question.correctAnswer) {
        _correctAnswers++;
      }
    });
  }

  void _continue() {
    if (!_answered) return;

    if (_questionIndex == widget.questions.length - 1) {
      setState(() => _completed = true);
      return;
    }

    setState(() {
      _questionIndex++;
      _selectedOption = null;
      _answered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_completed) return _buildCompletion(context);

    final progress = (_questionIndex + 1) / widget.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Foundations'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: progress),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(
            'Lesson ${_questionIndex + 1} of ${widget.questions.length}',
            key: const Key('lesson-progress'),
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: _forestGreen, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 22),
          Text(
            _question.prompt,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (_question.amharicPrompt != null) ...[
            const SizedBox(height: 20),
            Text(
              _question.amharicPrompt!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
          const SizedBox(height: 28),
          ...List.generate(_question.options.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AnswerButton(
                key: ValueKey('answer-$index'),
                label: _question.options[index],
                selected: _selectedOption == index,
                answered: _answered,
                correct: _question.options[index] == _question.correctAnswer,
                onPressed: () => setState(() => _selectedOption = index),
              ),
            );
          }),
          if (_answered)
            _FeedbackCard(
              question: _question,
              selectedAnswer: _question.options[_selectedOption!],
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey(
                _answered ? 'continue-button' : 'check-answer-button',
              ),
              onPressed: _selectedOption == null
                  ? null
                  : (_answered ? _continue : _checkAnswer),
              child: Text(_answered ? 'Continue' : 'Check answer'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletion(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lesson complete')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: Color(0xFFE8F4EC),
                foregroundColor: _forestGreen,
                child: Icon(Icons.celebration, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Lesson complete',
                key: const Key('completion-title'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '$_correctAnswers/${widget.questions.length} correct',
                key: const Key('lesson-score'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'You earned ${_correctAnswers * 10} XP',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('back-to-path-button'),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Back to path'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    super.key,
    required this.label,
    required this.selected,
    required this.answered,
    required this.correct,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final bool answered;
  final bool correct;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final showCorrect = answered && correct;
    final showWrong = answered && selected && !correct;
    final borderColor = showCorrect
        ? _forestGreen
        : showWrong
        ? Theme.of(context).colorScheme.error
        : selected
        ? _forestGreen
        : Colors.black26;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: answered ? null : onPressed,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          backgroundColor: showCorrect
              ? const Color(0xFFE8F4EC)
              : showWrong
              ? Theme.of(context).colorScheme.errorContainer
              : selected
              ? const Color(0xFFE8F4EC)
              : Colors.white,
          foregroundColor: Colors.black87,
          side: BorderSide(color: borderColor, width: selected ? 2 : 1),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        ),
        child: Text(label, style: const TextStyle(fontSize: 17)),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.question, required this.selectedAnswer});

  final LessonQuestion question;
  final String selectedAnswer;

  @override
  Widget build(BuildContext context) {
    final isCorrect = selectedAnswer == question.correctAnswer;

    return Card(
      color: const Color(0xFFE8F4EC),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isCorrect ? 'Correct!' : 'Not quite',
              key: const Key('feedback-title'),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: isCorrect
                    ? _forestGreen
                    : Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text('Correct answer'),
            const SizedBox(height: 4),
            Text(
              question.correctAnswer,
              key: const Key('correct-answer-value'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (question.pronunciation != null) ...[
              const SizedBox(height: 4),
              Text('Pronunciation: ${question.pronunciation}'),
            ],
          ],
        ),
      ),
    );
  }
}

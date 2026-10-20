import 'package:flutter/material.dart';

import 'lesson_data.dart';

const _lessonGreen = Color(0xFF16834B);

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
                ?.copyWith(color: _lessonGreen, fontWeight: FontWeight.bold),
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
                foregroundColor: _lessonGreen,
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
        ? _lessonGreen
        : showWrong
        ? Theme.of(context).colorScheme.error
        : selected
        ? _lessonGreen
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
                    ? _lessonGreen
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

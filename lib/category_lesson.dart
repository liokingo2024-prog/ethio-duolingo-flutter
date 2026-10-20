import 'package:flutter/material.dart';

import 'category_data.dart';

const _categoryGreen = Color(0xFF16834B);

class CategoryLessonPage extends StatefulWidget {
  const CategoryLessonPage({super.key, required this.definition});

  final CategoryDefinition definition;

  @override
  State<CategoryLessonPage> createState() => _CategoryLessonPageState();
}

class _CategoryLessonPageState extends State<CategoryLessonPage> {
  int _exerciseIndex = 0;
  int _score = 0;
  int? _selectedOption;
  final List<String> _selectedTiles = <String>[];
  final TextEditingController _writingController = TextEditingController();
  bool _submitted = false;
  bool _wasCorrect = false;
  bool _completed = false;

  CategoryExercise get _exercise => widget.definition.exercises[_exerciseIndex];

  @override
  void dispose() {
    _writingController.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    switch (_exercise.kind) {
      case ExerciseKind.choice:
        return _selectedOption != null;
      case ExerciseKind.wordBuilding:
        return _selectedTiles.isNotEmpty;
      case ExerciseKind.pronunciation:
        return true;
      case ExerciseKind.writing:
        return _writingController.text.trim().isNotEmpty;
    }
  }

  String get _correctAnswerLabel {
    if (_exercise.kind == ExerciseKind.wordBuilding) {
      return _exercise.targetTiles.join(' ');
    }
    return _exercise.correctAnswer;
  }

  bool _isCorrect() {
    switch (_exercise.kind) {
      case ExerciseKind.choice:
        return _exercise.options[_selectedOption!] == _exercise.correctAnswer;
      case ExerciseKind.wordBuilding:
        return _selectedTiles.length == _exercise.targetTiles.length &&
            _selectedTiles.asMap().entries.every(
              (entry) => entry.value == _exercise.targetTiles[entry.key],
            );
      case ExerciseKind.pronunciation:
        return true;
      case ExerciseKind.writing:
        return _writingController.text.trim() == _exercise.correctAnswer;
    }
  }

  void _submit() {
    if (!_canSubmit || _submitted) return;

    final correct = _isCorrect();
    setState(() {
      _submitted = true;
      _wasCorrect = correct;
      if (correct) _score++;
    });
  }

  void _continue() {
    if (!_submitted) return;

    if (_exerciseIndex == widget.definition.exercises.length - 1) {
      setState(() => _completed = true);
      return;
    }

    setState(() {
      _exerciseIndex++;
      _selectedOption = null;
      _selectedTiles.clear();
      _writingController.clear();
      _submitted = false;
      _wasCorrect = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_completed) return _buildCompletion(context);

    final progress = (_exerciseIndex + 1) / widget.definition.exercises.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.definition.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: progress),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Text(
            'Exercise ${_exerciseIndex + 1} of ${widget.definition.exercises.length}',
            key: const Key('category-progress'),
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: _categoryGreen, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 22),
          Text(
            _exercise.prompt,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (_exercise.amharicPrompt != null) ...[
            const SizedBox(height: 20),
            Text(
              _exercise.amharicPrompt!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
          const SizedBox(height: 28),
          _buildExercise(context),
          if (_submitted) ...[
            const SizedBox(height: 20),
            _FeedbackCard(
              correct: _wasCorrect,
              answer: _correctAnswerLabel,
              pronunciation: _exercise.pronunciation,
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey(
                _submitted
                    ? 'category-continue-button'
                    : 'category-submit-button',
              ),
              onPressed: _canSubmit ? (_submitted ? _continue : _submit) : null,
              child: Text(
                _submitted
                    ? 'Continue'
                    : _exercise.kind == ExerciseKind.pronunciation
                    ? 'I practiced it'
                    : 'Check answer',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExercise(BuildContext context) {
    switch (_exercise.kind) {
      case ExerciseKind.choice:
        return Column(
          children: List.generate(_exercise.options.length, (index) {
            final option = _exercise.options[index];
            final selected = _selectedOption == index;
            final correct = option == _exercise.correctAnswer;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _CategoryAnswerButton(
                key: ValueKey('category-answer-$index'),
                label: option,
                selected: selected,
                submitted: _submitted,
                correct: correct,
                onPressed: () => setState(() => _selectedOption = index),
              ),
            );
          }),
        );
      case ExerciseKind.wordBuilding:
        return _buildWordBuilding(context);
      case ExerciseKind.pronunciation:
        return _buildPronunciation(context);
      case ExerciseKind.writing:
        return _buildWriting(context);
    }
  }

  Widget _buildWordBuilding(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _selectedTiles.isEmpty
              ? 'Tap the tiles in order'
              : 'Your answer: ${_selectedTiles.join(' ')}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _selectedTiles.asMap().entries.map((entry) {
            return InputChip(
              key: ValueKey('selected-tile-${entry.key}'),
              label: Text(entry.value),
              onDeleted: _submitted
                  ? null
                  : () => setState(() => _selectedTiles.removeAt(entry.key)),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _exercise.tiles.asMap().entries.map((entry) {
            final tile = entry.value;
            final used = _selectedTiles.contains(tile);
            return OutlinedButton(
              key: ValueKey('word-tile-${entry.key}'),
              onPressed: _submitted || used
                  ? null
                  : () => setState(() => _selectedTiles.add(tile)),
              child: Text(tile, style: const TextStyle(fontSize: 17)),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPronunciation(BuildContext context) {
    return Card(
      color: const Color(0xFFE8F4EC),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.record_voice_over,
              size: 42,
              color: _categoryGreen,
            ),
            const SizedBox(height: 12),
            Text(
              'Pronunciation: ${_exercise.pronunciation}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (_exercise.hint != null) ...[
              const SizedBox(height: 8),
              Text(_exercise.hint!, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 12),
            const Text(
              'Microphone scoring will be added in a future version. For now, practice aloud and mark it complete.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWriting(BuildContext context) {
    return TextField(
      key: const Key('writing-input'),
      controller: _writingController,
      enabled: !_submitted,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        labelText: 'Type your answer in Amharic',
        hintText: _exercise.hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildCompletion(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.definition.title} complete')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: Color(0xFFE8F4EC),
                foregroundColor: _categoryGreen,
                child: Icon(Icons.celebration, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Category complete',
                key: const Key('category-completion-title'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                '$_score/${widget.definition.exercises.length} correct',
                key: const Key('category-score'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('You earned ${_score * 10} XP'),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('category-back-button'),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Back to skills'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryAnswerButton extends StatelessWidget {
  const _CategoryAnswerButton({
    super.key,
    required this.label,
    required this.selected,
    required this.submitted,
    required this.correct,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final bool submitted;
  final bool correct;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final showCorrect = submitted && correct;
    final showWrong = submitted && selected && !correct;
    final borderColor = showCorrect
        ? _categoryGreen
        : showWrong
        ? Theme.of(context).colorScheme.error
        : selected
        ? _categoryGreen
        : Colors.black26;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: submitted ? null : onPressed,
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
  const _FeedbackCard({
    required this.correct,
    required this.answer,
    required this.pronunciation,
  });

  final bool correct;
  final String answer;
  final String? pronunciation;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: correct
          ? const Color(0xFFE8F4EC)
          : Theme.of(context).colorScheme.errorContainer,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              correct ? 'Correct!' : 'Not quite',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: correct
                    ? _categoryGreen
                    : Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text('Correct answer'),
            const SizedBox(height: 4),
            Text(
              answer,
              key: const Key('category-correct-answer'),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (pronunciation != null) ...[
              const SizedBox(height: 4),
              Text('Pronunciation: $pronunciation'),
            ],
          ],
        ),
      ),
    );
  }
}

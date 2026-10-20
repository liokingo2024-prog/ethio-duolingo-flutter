import 'dart:async';

import 'package:flutter/material.dart';

import 'category_data.dart';

const _categoryGreen = Color(0xFF16834B);
const _categoryDarkGreen = Color(0xFF0E5B39);
const _categoryBackground = Color(0xFFF6F8F4);
const _categoryGold = Color(0xFFF3B43F);

enum _LessonPhase { teach, test }

class CategoryLessonPage extends StatefulWidget {
  const CategoryLessonPage({super.key, required this.definition});

  final CategoryDefinition definition;

  @override
  State<CategoryLessonPage> createState() => _CategoryLessonPageState();
}

class _CategoryLessonPageState extends State<CategoryLessonPage> {
  int _exerciseIndex = 0;
  int _score = 0;
  int _hearts = 5;
  int? _selectedOption;
  final List<String> _selectedTiles = <String>[];
  final TextEditingController _writingController = TextEditingController();
  bool _submitted = false;
  bool _wasCorrect = false;
  bool _completed = false;
  bool _showHint = false;
  bool _isPlaying = false;
  bool _pronunciationReady = false;
  bool _reverseTiles = false;
  _LessonPhase _phase = _LessonPhase.teach;
  bool _levelPassed = false;
  bool _levelFailed = false;
  Timer? _playTimer;

  CategoryExercise get _exercise => widget.definition.exercises[_exerciseIndex];

  Color get _accentColor => _categoryColor(widget.definition.category);

  @override
  void dispose() {
    _playTimer?.cancel();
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
        return _pronunciationReady;
      case ExerciseKind.writing:
        return _writingController.text.trim().isNotEmpty;
    }
  }

  String get _correctAnswerLabel => _exercise.kind == ExerciseKind.wordBuilding
      ? _exercise.targetTiles.join(' ')
      : _exercise.correctAnswer;

  String get _teachingWord =>
      _exercise.amharicPrompt ?? _exercise.correctAnswer;

  String get _levelTitle {
    switch (_exercise.kind) {
      case ExerciseKind.choice:
        return 'Recognize the word';
      case ExerciseKind.wordBuilding:
        return 'Build the phrase';
      case ExerciseKind.pronunciation:
        return 'Say it with confidence';
      case ExerciseKind.writing:
        return 'Write the word';
    }
  }

  String get _levelDescription {
    switch (_exercise.kind) {
      case ExerciseKind.choice:
        return 'Learn the spelling and meaning before you choose the answer.';
      case ExerciseKind.wordBuilding:
        return 'Learn the order of the words before you build the phrase.';
      case ExerciseKind.pronunciation:
        return 'Listen, repeat, and mark your confidence before the test.';
      case ExerciseKind.writing:
        return 'Look closely at the word, then write it from memory.';
    }
  }

  String get _teachTip {
    if (_exercise.pronunciation != null) {
      return '$_teachingWord is pronounced ${_exercise.pronunciation}.';
    }
    return 'Focus on the shape of the Amharic letters and connect them to the English meaning.';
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
      if (!correct && _hearts > 0) _hearts--;
    });
  }

  void _continue() {
    if (!_submitted) return;

    if (!_wasCorrect) {
      setState(() => _levelFailed = true);
      return;
    }

    setState(() {
      if (_exerciseIndex == widget.definition.exercises.length - 1) {
        _completed = true;
      } else {
        _levelPassed = true;
      }
    });
  }

  void _startTest() {
    setState(() => _phase = _LessonPhase.test);
  }

  void _nextLevel() {
    setState(() {
      _exerciseIndex++;
      _phase = _LessonPhase.teach;
      _levelPassed = false;
      _resetExerciseState();
    });
  }

  void _reviewLevel() {
    setState(() {
      _levelFailed = false;
      _phase = _LessonPhase.teach;
      _resetExerciseState();
    });
  }

  void _resetExerciseState() {
    _selectedOption = null;
    _selectedTiles.clear();
    _writingController.clear();
    _submitted = false;
    _wasCorrect = false;
    _showHint = false;
    _pronunciationReady = false;
    _isPlaying = false;
  }

  void _playPronunciation() {
    _playTimer?.cancel();
    setState(() => _isPlaying = true);
    _playTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _isPlaying = false);
    });
  }

  void _addTile(String tile) {
    if (_submitted || _selectedTiles.contains(tile)) return;
    setState(() => _selectedTiles.add(tile));
  }

  void _removeTile(String tile) {
    if (_submitted) return;
    setState(() => _selectedTiles.remove(tile));
  }

  void _clearTiles() {
    if (_submitted) return;
    setState(() => _selectedTiles.clear());
  }

  @override
  Widget build(BuildContext context) {
    if (_completed) return _buildCompletion(context);
    if (_levelPassed) return _buildLevelPassed(context);
    if (_levelFailed) return _buildLevelFailed(context);
    if (_phase == _LessonPhase.teach) return _buildTeach(context);

    return _buildTest(context);
  }

  Widget _buildTest(BuildContext context) {
    final progress = (_exerciseIndex + 1) / widget.definition.exercises.length;

    return Scaffold(
      backgroundColor: _categoryBackground,
      resizeToAvoidBottomInset: false,
      appBar: _buildAppBar(context, progress),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth >= 720 ? 32.0 : 20.0;
          final availableWidth = constraints.maxWidth - horizontalPadding * 2;
          final contentWidth = availableWidth > 720 ? 720.0 : availableWidth;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              20,
              horizontalPadding,
              32,
            ),
            child: Center(
              child: SizedBox(
                width: contentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ExerciseMeta(
                      definition: widget.definition,
                      exerciseIndex: _exerciseIndex,
                      total: widget.definition.exercises.length,
                      accentColor: _accentColor,
                    ),
                    const SizedBox(height: 18),
                    _PromptCard(exercise: _exercise, accentColor: _accentColor),
                    const SizedBox(height: 18),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      alignment: Alignment.topCenter,
                      child: _buildExercise(context),
                    ),
                    if (_submitted) ...[
                      const SizedBox(height: 18),
                      _FeedbackCard(
                        correct: _wasCorrect,
                        answer: _correctAnswerLabel,
                        pronunciation: _exercise.pronunciation,
                        accentColor: _accentColor,
                        heartsRemaining: _hearts,
                      ),
                    ],
                    if (!_submitted && _exercise.hint != null) ...[
                      const SizedBox(height: 14),
                      _HintButton(
                        visible: _showHint,
                        onPressed: () => setState(() => _showHint = !_showHint),
                        hint: _exercise.hint!,
                        accentColor: _accentColor,
                      ),
                    ],
                    const SizedBox(height: 24),
                    _buildBottomAction(context),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTeach(BuildContext context) {
    final progress =
        (_exerciseIndex + 0.35) / widget.definition.exercises.length;

    return Scaffold(
      backgroundColor: _categoryBackground,
      resizeToAvoidBottomInset: false,
      appBar: _buildAppBar(context, progress),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth >= 720 ? 32.0 : 20.0;
          final availableWidth = constraints.maxWidth - horizontalPadding * 2;
          final contentWidth = availableWidth > 720 ? 720.0 : availableWidth;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              20,
              horizontalPadding,
              32,
            ),
            child: Center(
              child: SizedBox(
                width: contentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TeachMeta(
                      level: _exerciseIndex + 1,
                      total: widget.definition.exercises.length,
                      accentColor: _accentColor,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_categoryDarkGreen, _categoryGreen],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'LEARN FIRST',
                            style: TextStyle(
                              color: Color(0xFFB9E6C9),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _levelTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _levelDescription,
                            style: const TextStyle(color: Color(0xFFD6F1DE)),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _teachingWord,
                                  key: const Key('teaching-word'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (_exercise.pronunciation != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    '/ ${_exercise.pronunciation} /',
                                    style: const TextStyle(
                                      color: Color(0xFFD6F1DE),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _TeachTip(
                      icon: Icons.lightbulb_rounded,
                      title: 'Remember this',
                      text: _teachTip,
                      accentColor: _accentColor,
                    ),
                    const SizedBox(height: 12),
                    _TeachTip(
                      icon: Icons.flag_rounded,
                      title: 'Then pass the test',
                      text: 'Answer one focused challenge to unlock the next level.',
                      accentColor: _categoryGold,
                    ),
                    const SizedBox(height: 24),
                    _buildTeachAction(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTeachAction() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: const Key('start-test-button'),
        onPressed: _startTest,
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          backgroundColor: _accentColor,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text(
          'Start level test',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildLevelPassed(BuildContext context) {
    return Scaffold(
      backgroundColor: _categoryBackground,
      appBar: _buildAppBar(
        context,
        (_exerciseIndex + 1) / widget.definition.exercises.length,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                const _CelebrationBadge(key: Key('level-celebration-badge')),
                const SizedBox(height: 18),
                Text(
                  'Level passed!',
                  key: const Key('level-passed-title'),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  'You mastered ${_levelTitle.toLowerCase()}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 20),
                _AchievementStrip(
                  accentColor: _accentColor,
                  label: 'Level ${_exerciseIndex + 1}',
                  value: '+10 XP',
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('next-level-button'),
                    onPressed: _nextLevel,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text(
                      'Next level',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLevelFailed(BuildContext context) {
    return Scaffold(
      backgroundColor: _categoryBackground,
      appBar: _buildAppBar(
        context,
        (_exerciseIndex + 1) / widget.definition.exercises.length,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 42,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Review and try again',
                  key: const Key('level-retry-title'),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const Text(
                  'That level is not lost. Review the teaching card and take the test again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('review-level-button'),
                    onPressed: _reviewLevel,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 56),
                    ),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text(
                      'Review level',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, double progress) {
    return AppBar(
      backgroundColor: _categoryBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        key: const Key('category-close-button'),
        tooltip: 'Exit lesson',
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.close_rounded),
      ),
      title: Text(
        widget.definition.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      actions: [
        _StatusPill(
          key: const Key('heart-count'),
          icon: Icons.favorite_rounded,
          value: '$_hearts',
          color: Colors.redAccent,
        ),
        const SizedBox(width: 8),
        const _StatusPill(
          icon: Icons.bolt_rounded,
          value: '10 XP',
          color: _categoryGold,
        ),
        const SizedBox(width: 16),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 450),
              builder: (context, value, child) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: _accentColor.withValues(alpha: 0.14),
                color: _accentColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: ValueKey(
                _submitted
                    ? 'category-continue-button'
                    : 'category-submit-button',
              ),
              onPressed: _canSubmit ? (_submitted ? _continue : _submit) : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: _submitted
                    ? (_wasCorrect ? _categoryGreen : _categoryDarkGreen)
                    : _accentColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              icon: Icon(
                _submitted
                    ? Icons.arrow_forward_rounded
                    : _exercise.kind == ExerciseKind.pronunciation
                    ? Icons.check_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: Text(
                _submitted
                    ? 'Continue'
                    : _exercise.kind == ExerciseKind.pronunciation
                    ? 'I practiced it'
                    : 'Check answer',
                style: const TextStyle(fontWeight: FontWeight.w800),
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
        return _buildChoiceExercise(context);
      case ExerciseKind.wordBuilding:
        return _buildWordBuilding(context);
      case ExerciseKind.pronunciation:
        return _buildPronunciation(context);
      case ExerciseKind.writing:
        return _buildWriting(context);
    }
  }

  Widget _buildChoiceExercise(BuildContext context) {
    return Column(
      children: List.generate(_exercise.options.length, (index) {
        final option = _exercise.options[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _CategoryAnswerButton(
            key: ValueKey('category-answer-$index'),
            index: index,
            label: option,
            selected: _selectedOption == index,
            submitted: _submitted,
            correct: option == _exercise.correctAnswer,
            accentColor: _accentColor,
            onPressed: () => setState(() => _selectedOption = index),
          ),
        );
      }),
    );
  }

  Widget _buildWordBuilding(BuildContext context) {
    final tiles = _reverseTiles
        ? _exercise.tiles.reversed.toList()
        : _exercise.tiles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose the words in the correct order',
          style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: tiles.asMap().entries.map((entry) {
            final tile = entry.value;
            final used = _selectedTiles.contains(tile);
            return _DraggableWordTile(
              tileKey: ValueKey('word-tile-${_exercise.tiles.indexOf(tile)}'),
              tile: tile,
              used: used,
              submitted: _submitted,
              accentColor: _accentColor,
              onTap: () => _addTile(tile),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _WordTray(
          selectedTiles: _selectedTiles,
          submitted: _submitted,
          accentColor: _accentColor,
          onRemove: _removeTile,
          onAccept: _addTile,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              '${_selectedTiles.length}/${_exercise.targetTiles.length} words placed',
              style: const TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              key: const Key('shuffle-tiles-button'),
              onPressed: _submitted
                  ? null
                  : () => setState(() => _reverseTiles = !_reverseTiles),
              icon: const Icon(Icons.shuffle_rounded, size: 18),
              label: const Text('Shuffle'),
            ),
            TextButton(
              key: const Key('clear-tiles-button'),
              onPressed: _selectedTiles.isEmpty || _submitted
                  ? null
                  : _clearTiles,
              child: const Text('Clear'),
            ),
          ],
        ),
        const Text(
          'Tap a tile or drag its handle into the answer tray.',
          style: TextStyle(color: Colors.black45, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPronunciation(BuildContext context) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: BoxDecoration(
            color: _isPlaying
                ? _accentColor.withValues(alpha: 0.13)
                : Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: _isPlaying
                  ? _accentColor
                  : Colors.black.withValues(alpha: 0.07),
              width: _isPlaying ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  _isPlaying ? '•••' : _exercise.amharicPrompt ?? '',
                  key: ValueKey(_isPlaying),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: _categoryDarkGreen,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '/ ${_exercise.pronunciation} /',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.black54,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              _SoundWave(isPlaying: _isPlaying, color: _accentColor),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('pronunciation-play-button'),
                onPressed: _playPronunciation,
                icon: Icon(
                  _isPlaying ? Icons.graphic_eq : Icons.volume_up_rounded,
                ),
                label: Text(_isPlaying ? 'Playing example' : 'Hear example'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          key: const Key('pronunciation-confidence'),
          segments: const [
            ButtonSegment<bool>(
              value: false,
              icon: Icon(Icons.replay_rounded),
              label: Text('Needs practice'),
            ),
            ButtonSegment<bool>(
              value: true,
              icon: Icon(Icons.thumb_up_alt_outlined),
              label: Text('I can say it'),
            ),
          ],
          selected: {_pronunciationReady},
          onSelectionChanged: (selection) {
            setState(() => _pronunciationReady = selection.first);
          },
          emptySelectionAllowed: true,
          multiSelectionEnabled: false,
        ),
      ],
    );
  }

  Widget _buildWriting(BuildContext context) {
    final hasText = _writingController.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.black.withValues(alpha: 0.07)),
          ),
          child: TextField(
            key: const Key('writing-input'),
            controller: _writingController,
            enabled: !_submitted,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.done,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: 'Type in Amharic',
              hintText: 'Start writing here…',
              prefixIcon: Icon(Icons.edit_rounded, color: _accentColor),
              suffixIcon: hasText
                  ? IconButton(
                      key: const Key('clear-writing-button'),
                      onPressed: _submitted
                          ? null
                          : () => setState(_writingController.clear),
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              Icons.lightbulb_outline_rounded,
              size: 17,
              color: _categoryGold,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _exercise.hint ?? 'Use your Amharic keyboard.',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            Text(
              '${_writingController.text.characters.length}/20',
              style: const TextStyle(color: Colors.black45, fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompletion(BuildContext context) {
    final total = widget.definition.exercises.length;
    final scoreProgress = total == 0 ? 0.0 : _score / total;

    return Scaffold(
      backgroundColor: _categoryBackground,
      appBar: AppBar(
        backgroundColor: _categoryBackground,
        surfaceTintColor: Colors.transparent,
        title: Text('${widget.definition.title} complete'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                const _CelebrationBadge(key: Key('celebration-badge')),
                const SizedBox(height: 22),
                Text(
                  'Skill complete!',
                  key: const Key('category-completion-title'),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  'You finished ${widget.definition.title.toLowerCase()}.',
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                _CompletionScore(
                  score: _score,
                  total: total,
                  progress: scoreProgress,
                  accentColor: _accentColor,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _CompletionStat(
                        icon: Icons.bolt_rounded,
                        label: 'XP earned',
                        value: '${_score * 10}',
                        color: _categoryGold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CompletionStat(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Accuracy',
                        value: '${(scoreProgress * 100).round()}%',
                        color: _accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('category-back-button'),
                    onPressed: () => Navigator.of(context).pop(true),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back to skills'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _TeachMeta extends StatelessWidget {
  const _TeachMeta({
    required this.level,
    required this.total,
    required this.accentColor,
  });

  final int level;
  final int total;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.menu_book_rounded, color: accentColor, size: 20),
        const SizedBox(width: 8),
        Text(
          'Level $level of $total',
          style: TextStyle(color: accentColor, fontWeight: FontWeight.w900),
        ),
        const Spacer(),
        const Text(
          'TEACH',
          style: TextStyle(
            color: Colors.black45,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class _TeachTip extends StatelessWidget {
  const _TeachTip({
    required this.icon,
    required this.title,
    required this.text,
    required this.accentColor,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(text, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationBadge extends StatelessWidget {
  const _CelebrationBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 8,
            left: 22,
            child: _Spark(color: _categoryGold, size: 18),
          ),
          Positioned(
            top: 24,
            right: 18,
            child: _Spark(color: _categoryGreen, size: 14),
          ),
          Positioned(
            bottom: 18,
            left: 10,
            child: _Spark(color: Colors.deepOrange, size: 13),
          ),
          Positioned(
            bottom: 12,
            right: 20,
            child: _Spark(color: const Color(0xFF9B57C7), size: 18),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.65, end: 1),
            duration: const Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4EC),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _categoryGreen.withValues(alpha: 0.22),
                  width: 5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _categoryGreen.withValues(alpha: 0.18),
                    blurRadius: 22,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: _categoryGreen,
                size: 50,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Spark extends StatelessWidget {
  const _Spark({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.auto_awesome_rounded, color: color, size: size);
  }
}

class _AchievementStrip extends StatelessWidget {
  const _AchievementStrip({
    required this.accentColor,
    required this.label,
    required this.value,
  });

  final Color accentColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: accentColor, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Text(
            value,
            style: TextStyle(color: accentColor, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _ExerciseMeta extends StatelessWidget {
  const _ExerciseMeta({
    required this.definition,
    required this.exerciseIndex,
    required this.total,
    required this.accentColor,
  });

  final CategoryDefinition definition;
  final int exerciseIndex;
  final int total;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            definition.title.toUpperCase(),
            style: TextStyle(
              color: accentColor,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
        const Spacer(),
        Text(
          '${exerciseIndex + 1} / $total',
          key: const Key('category-progress'),
          style: const TextStyle(
            color: Colors.black54,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.exercise, required this.accentColor});

  final CategoryExercise exercise;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_exerciseIcon(exercise.kind), color: accentColor, size: 24),
          const SizedBox(height: 12),
          Text(
            exercise.prompt,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900, height: 1.12),
          ),
          if (exercise.amharicPrompt != null) ...[
            const SizedBox(height: 16),
            Center(
              child: Text(
                exercise.amharicPrompt!,
                key: const Key('amharic-prompt'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: const Color(0xFF17211B),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryAnswerButton extends StatelessWidget {
  const _CategoryAnswerButton({
    super.key,
    required this.index,
    required this.label,
    required this.selected,
    required this.submitted,
    required this.correct,
    required this.accentColor,
    required this.onPressed,
  });

  final int index;
  final String label;
  final bool selected;
  final bool submitted;
  final bool correct;
  final Color accentColor;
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
        ? accentColor
        : Colors.black.withValues(alpha: 0.10);
    final backgroundColor = showCorrect
        ? const Color(0xFFE8F4EC)
        : showWrong
        ? Theme.of(context).colorScheme.errorContainer
        : selected
        ? accentColor.withValues(alpha: 0.10)
        : Colors.white;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: submitted ? null : onPressed,
        borderRadius: BorderRadius.circular(19),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: borderColor, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected || showCorrect || showWrong
                      ? borderColor
                      : Colors.black.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    showCorrect
                        ? Icons.check_rounded
                        : showWrong
                        ? Icons.close_rounded
                        : selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    key: ValueKey('$showCorrect-$showWrong-$selected'),
                    color: selected || showCorrect || showWrong
                        ? Colors.white
                        : Colors.black45,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                String.fromCharCode(65 + index),
                style: TextStyle(
                  color: borderColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordTray extends StatelessWidget {
  const _WordTray({
    required this.selectedTiles,
    required this.submitted,
    required this.accentColor,
    required this.onRemove,
    required this.onAccept,
  });

  final List<String> selectedTiles;
  final bool submitted;
  final Color accentColor;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onAccept;

  @override
  Widget build(BuildContext context) {
    return DragTarget<String>(
      onAcceptWithDetails: submitted
          ? null
          : (details) => onAccept(details.data),
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 86),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: highlighted
                ? accentColor.withValues(alpha: 0.12)
                : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: highlighted
                  ? accentColor
                  : Colors.black.withValues(alpha: 0.08),
              width: highlighted ? 2 : 1,
            ),
          ),
          child: selectedTiles.isEmpty
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.touch_app_rounded, color: accentColor, size: 28),
                    const SizedBox(height: 8),
                    const Text(
                      'Build your answer here',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Tap or drag words below',
                      style: TextStyle(color: Colors.black45, fontSize: 12),
                    ),
                  ],
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: selectedTiles.map((tile) {
                    return InputChip(
                      key: ValueKey('selected-tile-$tile'),
                      label: Text(tile, style: const TextStyle(fontSize: 16)),
                      backgroundColor: accentColor.withValues(alpha: 0.13),
                      deleteIcon: const Icon(Icons.close_rounded, size: 17),
                      onDeleted: submitted ? null : () => onRemove(tile),
                    );
                  }).toList(),
                ),
        );
      },
    );
  }
}

class _DraggableWordTile extends StatelessWidget {
  const _DraggableWordTile({
    required this.tileKey,
    required this.tile,
    required this.used,
    required this.submitted,
    required this.accentColor,
    required this.onTap,
  });

  final Key tileKey;
  final String tile;
  final bool used;
  final bool submitted;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tileSurface = Material(
      color: Colors.transparent,
      child: InkWell(
        key: tileKey,
        onTap: used || submitted ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          child: Text(
            tile,
            style: TextStyle(
              color: used ? Colors.black26 : Colors.black87,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );

    final dragHandle = Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Icon(
        Icons.drag_indicator_rounded,
        color: used ? Colors.black26 : accentColor,
        size: 20,
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: used ? Colors.black.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: used ? Colors.black.withValues(alpha: 0.06) : accentColor,
        ),
        boxShadow: used
            ? const []
            : [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tileSurface,
          LongPressDraggable<String>(
            data: tile,
            maxSimultaneousDrags: used || submitted ? 0 : 1,
            feedback: Material(
              color: Colors.transparent,
              child: Transform.scale(
                scale: 1.06,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accentColor, width: 2),
                  ),
                  child: Text(
                    tile,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            childWhenDragging: Opacity(opacity: 0.35, child: dragHandle),
            child: dragHandle,
          ),
        ],
      ),
    );
  }
}

class _SoundWave extends StatelessWidget {
  const _SoundWave({required this.isPlaying, required this.color});

  final bool isPlaying;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(18, (index) {
          final height = isPlaying
              ? 12.0 + ((index * 7) % 17)
              : 6.0 + (index % 3) * 3;
          return AnimatedContainer(
            duration: Duration(milliseconds: 150 + index * 12),
            width: 4,
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isPlaying ? 0.9 : 0.35),
              borderRadius: BorderRadius.circular(6),
            ),
          );
        }),
      ),
    );
  }
}

class _HintButton extends StatelessWidget {
  const _HintButton({
    required this.visible,
    required this.onPressed,
    required this.hint,
    required this.accentColor,
  });

  final bool visible;
  final VoidCallback onPressed;
  final String hint;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 180),
      crossFadeState: visible
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      firstChild: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('show-hint-button'),
          onPressed: onPressed,
          icon: Icon(Icons.lightbulb_outline_rounded, color: accentColor),
          label: const Text('Need a hint?'),
        ),
      ),
      secondChild: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5D8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lightbulb_rounded, color: _categoryGold, size: 20),
            const SizedBox(width: 9),
            Expanded(child: Text(hint)),
            IconButton(
              key: const Key('hide-hint-button'),
              visualDensity: VisualDensity.compact,
              onPressed: onPressed,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.correct,
    required this.answer,
    required this.pronunciation,
    required this.accentColor,
    required this.heartsRemaining,
  });

  final bool correct;
  final String answer;
  final String? pronunciation;
  final Color accentColor;
  final int heartsRemaining;

  @override
  Widget build(BuildContext context) {
    final color = correct
        ? _categoryGreen
        : Theme.of(context).colorScheme.error;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: correct
            ? const Color(0xFFE8F4EC)
            : Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            correct ? Icons.check_circle_rounded : Icons.info_rounded,
            color: color,
            size: 25,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  correct ? 'Nice work!' : 'Keep going',
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Correct answer',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 3),
                Text(
                  answer,
                  key: const Key('category-correct-answer'),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (pronunciation != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Pronunciation: $pronunciation',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
                if (!correct) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        color: Colors.redAccent,
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'One heart used · $heartsRemaining left',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (correct)
            Text(
              '+10 XP',
              style: TextStyle(color: accentColor, fontWeight: FontWeight.w900),
            ),
        ],
      ),
    );
  }
}

class _CompletionScore extends StatelessWidget {
  const _CompletionScore({
    required this.score,
    required this.total,
    required this.progress,
    required this.accentColor,
  });

  final int score;
  final int total;
  final double progress;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            height: 82,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: accentColor.withValues(alpha: 0.12),
                  color: accentColor,
                ),
                Text(
                  '$score/$total',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your result', style: TextStyle(color: Colors.black54)),
                SizedBox(height: 4),
                Text(
                  'Every practice makes you stronger.',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionStat extends StatelessWidget {
  const _CompletionStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

IconData _exerciseIcon(ExerciseKind kind) {
  switch (kind) {
    case ExerciseKind.choice:
      return Icons.spellcheck_rounded;
    case ExerciseKind.wordBuilding:
      return Icons.view_module_rounded;
    case ExerciseKind.pronunciation:
      return Icons.record_voice_over_rounded;
    case ExerciseKind.writing:
      return Icons.edit_rounded;
  }
}

Color _categoryColor(LearningCategory category) {
  switch (category) {
    case LearningCategory.spelling:
      return const Color(0xFF3C70D6);
    case LearningCategory.wordBuilding:
      return const Color(0xFF9B57C7);
    case LearningCategory.pronunciation:
      return const Color(0xFFE17A32);
    case LearningCategory.writing:
      return _categoryGreen;
  }
}

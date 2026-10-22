import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'confetti.dart';
import 'curriculum.dart';
import 'letter_trace.dart';
import 'sound_effects.dart';
import 'sound_toggle.dart';
import 'speech_service.dart';

const _green = Color(0xFF16834B);
const _darkGreen = Color(0xFF0E5B39);
const _gold = Color(0xFFF3B43F);
const _background = Color(0xFFF6F8F4);
const _ink = Color(0xFF17211B);

/// A single level: a short explanation of the new word, then a five-to-eight
/// question round, then the level summary. The learner cannot pick a format;
/// the path decides it.
class LevelLessonPage extends StatefulWidget {
  const LevelLessonPage({super.key, required this.level, this.speech});

  final LevelSpec level;

  /// Injected in tests; the platform implementation is used when null.
  final SpeechService? speech;

  @override
  State<LevelLessonPage> createState() => _LevelLessonPageState();
}

class _LevelLessonPageState extends State<LevelLessonPage>
    with TickerProviderStateMixin {
  late List<LessonQuestion> _round;
  final List<LessonQuestion> _retryQueue = <LessonQuestion>[];
  final TextEditingController _writingController = TextEditingController();
  final List<String> _placedTiles = <String>[];

  int _index = 0;
  int _answered = 0;
  int _planned = 0;
  int _correct = 0;
  int _hearts = 5;
  int? _selectedOption;
  bool _showLearn = true;
  bool _submitted = false;
  bool _wasCorrect = false;
  bool _pronunciationReady = false;
  bool _isSpeaking = false;
  bool _audioUnavailable = false;
  bool _complete = false;
  bool _outOfHearts = false;

  late final SpeechService _speech;
  late final bool _ownsSpeech;
  bool _isListening = false;
  bool _speechSupported = true;
  bool _speechSkipped = false;
  bool _speechMatched = false;
  String? _spokenWords;
  String? _speechError;
  double _traceProgress = 0;

  static const double _traceThreshold = 0.6;
  late final AnimationController _pulse;
  late final AnimationController _bars;
  late final AnimationController _celebrate;
  double _soundLevel = 0.6;

  LessonQuestion get _question => _round[_index];

  double get _progress =>
      _planned == 0 ? 0 : (_answered / _planned).clamp(0.0, 1.0);

  bool get _canSubmit {
    switch (_question.kind) {
      case LessonQuestionKind.recognize:
      case LessonQuestionKind.meaning:
        return _selectedOption != null;
      case LessonQuestionKind.build:
        return _placedTiles.isNotEmpty;
      case LessonQuestionKind.write:
        return _writingController.text.trim().isNotEmpty;
      case LessonQuestionKind.speak:
        return _pronunciationReady;
      case LessonQuestionKind.trace:
        return _traceProgress >= _traceThreshold;
    }
  }

  bool get _isCorrect {
    switch (_question.kind) {
      case LessonQuestionKind.recognize:
      case LessonQuestionKind.meaning:
        return _question.options[_selectedOption!] == _question.answer;
      case LessonQuestionKind.build:
        return _placedTiles.length == _question.targetTiles.length &&
            _placedTiles.asMap().entries.every(
              (entry) => entry.value == _question.targetTiles[entry.key],
            );
      case LessonQuestionKind.write:
        return _writingController.text.trim() == _question.answer;
      case LessonQuestionKind.speak:
        return _speechMatched;
      case LessonQuestionKind.trace:
        return _traceProgress >= _traceThreshold;
    }
  }

  @override
  void initState() {
    super.initState();
    _round = List<LessonQuestion>.of(widget.level.questions);
    _planned = _round.length;
    _ownsSpeech = widget.speech == null;
    _speech = widget.speech ?? DeviceSpeechService();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _bars = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _celebrate = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _bars.dispose();
    _celebrate.dispose();
    _speech.stopListening();
    if (_ownsSpeech) _speech.dispose();
    _writingController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit || _submitted || _isListening) return;
    if (_question.kind == LessonQuestionKind.speak) {
      _speech.stopListening();
      setState(() => _isListening = false);
    }
    final correct = _isCorrect;
    soundEffects.play(correct ? GameSound.correct : GameSound.wrong);
    setState(() {
      _submitted = true;
      _wasCorrect = correct;
      if (correct) _correct++;
      if (!correct && _hearts > 0) _hearts--;
    });
  }

  void _continue() {
    if (!_submitted) return;
    soundEffects.play(GameSound.tap);

    if (!_wasCorrect) {
      // Wrong answers are explained, then asked again at the end of the round.
      _retryQueue.add(_question);
      if (_hearts == 0) {
        setState(() {
          _submitted = false;
          _outOfHearts = true;
        });
        return;
      }
    }

    setState(() {
      _answered++;
      if (!_wasCorrect) _planned++;
      if (_index + 1 < _round.length) {
        _index++;
      } else if (_retryQueue.isNotEmpty) {
        _round = List<LessonQuestion>.of(_retryQueue);
        _retryQueue.clear();
        _index = 0;
      } else {
        _complete = true;
      }
      _resetAnswer();
    });
    if (_complete) {
      _celebrate.forward(from: 0);
      soundEffects.play(GameSound.complete);
    }
  }

  void _resetAnswer() {
    _selectedOption = null;
    _placedTiles.clear();
    _writingController.clear();
    _submitted = false;
    _wasCorrect = false;
    _pronunciationReady = false;
    _isSpeaking = false;
    _isListening = false;
    _speechSkipped = false;
    _speechMatched = false;
    _spokenWords = null;
    _speechError = null;
    _traceProgress = 0;
  }

  void _reviewLevel() {
    setState(() {
      _outOfHearts = false;
      _hearts = 5;
      _index = 0;
      _answered = 0;
      _planned = widget.level.questions.length;
      _correct = 0;
      _round = List<LessonQuestion>.of(widget.level.questions);
      _retryQueue.clear();
      _showLearn = true;
      _resetAnswer();
    });
  }

  /// Plays the real audio for [word] and keeps the button busy while it runs.
  Future<void> _speakWord(CurriculumWord word) =>
      _playAudio(word.amharic, word.pronunciation);

  /// Plays any Amharic text, using the recorded clip when one exists.
  Future<void> _playAudio(String amharic, String phonetic) async {
    if (_isSpeaking) return;
    setState(() {
      _isSpeaking = true;
      _audioUnavailable = false;
    });
    _bars.repeat();
    // Hold the animation for at least a moment even if playback fails.
    final results = await Future.wait<Object?>([
      _speech.speak(amharic: amharic, phonetic: phonetic),
      Future<void>.delayed(const Duration(milliseconds: 450)),
    ]);
    if (!mounted) return;
    if (!_isListening) _bars.stop();
    setState(() {
      _isSpeaking = false;
      _audioUnavailable = results.first != true;
    });
  }

  Future<void> _toggleListening() async {
    if (_submitted) return;
    if (_isListening) {
      await _speech.stopListening();
      return;
    }
    setState(() {
      _isListening = true;
      _spokenWords = null;
      _speechError = null;
      _speechSkipped = false;
      _pronunciationReady = false;
      _speechMatched = false;
      _soundLevel = 0.6;
    });
    _pulse.repeat();
    _bars.repeat();
    final started = await _speech.listen(
      onLevel: (level) {
        if (!mounted || !_isListening) return;
        setState(() => _soundLevel = level);
      },
      onError: (message) {
        if (!mounted) return;
        setState(() {
          _speechError = message;
          _isListening = false;
        });
      },
      onWords: (words) {
        if (!mounted || words.trim().isEmpty) return;
        // A recogniser may report a final transcript after the session status
        // has already flipped to idle, so readiness is set here as well.
        final matched = _matchesSpeech(words);
        setState(() {
          _spokenWords = words;
          _pronunciationReady = true;
          _speechMatched = matched;
          _speechError = null;
        });
      },
      onDone: () {
        if (!mounted) return;
        final wasListening = _isListening;
        _pulse.stop();
        if (!_isSpeaking) _bars.stop();
        if (wasListening) soundEffects.play(GameSound.listenStop);
        final words = _spokenWords;
        setState(() {
          _isListening = false;
          if (words != null && words.trim().isNotEmpty) {
            _pronunciationReady = true;
            _speechMatched = _matchesSpeech(words);
          } else {
            _speechError ??=
                'I did not catch that. Tap the microphone and speak up.';
          }
        });
      },
    );
    if (!mounted) return;
    if (started && _isListening) {
      soundEffects.play(GameSound.listenStart);
    }
    if (!started) {
      _pulse.stop();
      if (!_isSpeaking) _bars.stop();
      setState(() {
        _isListening = false;
        // A blocked or missing microphone can be fixed by the learner, so keep
        // the button rather than replacing it with a dead end.
        _speechSupported = _speechError == null;
        _speechError ??= 'The microphone is not available here.';
      });
    }
  }

  /// Lenient check: an Amharic recogniser returns the word itself, while an
  /// English one returns something close to the pronunciation guide.
  bool _matchesSpeech(String heard) {
    final spoken = _lettersOnly(heard);
    if (spoken.isEmpty) return false;
    final answer = _lettersOnly(_question.answer);
    final phonetic = _lettersOnly(_question.word.pronunciation);
    if (spoken == answer ||
        spoken.contains(answer) ||
        answer.contains(spoken)) {
      return true;
    }
    // A phrase is long, so one recogniser slip should not fail it: half of the
    // words, or a close phonetic reading, is enough.
    if (_question.word.isPhrase) {
      final tokens = _question.answer
          .split(RegExp(r'\s+'))
          .map(_lettersOnly)
          .where((String token) => token.isNotEmpty)
          .toList();
      final hits = tokens.where(spoken.contains).length;
      if (hits >= math.max(2, (tokens.length / 2).ceil())) return true;
      if (_similarity(spoken, phonetic) >= 0.45) return true;
    }
    if (_similarity(spoken, phonetic) >= 0.55) return true;
    return answer.length > 4 && _similarity(spoken, answer) >= 0.6;
  }

  static String _lettersOnly(String value) => value.toLowerCase().replaceAll(
    RegExp(r'[^\p{L}\p{N}]', unicode: true),
    '',
  );

  static double _similarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) return 0;
    return 1 - _distance(a, b) / math.max(a.length, b.length);
  }

  static int _distance(String a, String b) {
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 0; i < a.length; i++) {
      final current = <int>[i + 1];
      for (var j = 0; j < b.length; j++) {
        final insert = current[j] + 1;
        final delete = previous[j + 1] + 1;
        final swap = previous[j] + (a[i] == b[j] ? 0 : 1);
        current.add(math.min(insert, math.min(delete, swap)));
      }
      previous = current;
    }
    return previous.last;
  }

  void _skipSpeaking() {
    setState(() {
      _speechSkipped = true;
      _speechError = null;
      _pronunciationReady = true;
      _speechMatched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_complete) return _buildComplete(context);
    if (_outOfHearts) return _buildOutOfHearts(context);
    if (_showLearn) return _buildLearn(context);
    return _buildQuestion(context);
  }

  // ---------------------------------------------------------------- learn card

  Widget _buildLearn(BuildContext context) {
    final word = widget.level.focus;
    return Scaffold(
      backgroundColor: _background,
      appBar: _buildAppBar(
        context,
        progress: 0,
        leading: IconButton(
          key: const Key('lesson-close-button'),
          tooltip: 'Leave lesson',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final padding = constraints.maxWidth >= 720 ? 32.0 : 20.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padding, 20, padding, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Pill(label: 'LEVEL ${widget.level.number}', color: _green),
                    const SizedBox(height: 12),
                    Text(
                      widget.level.unitTitle,
                      style: const TextStyle(
                        color: Colors.black45,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.level.goal,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      key: const Key('lesson-learn-card'),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: <Color>[_darkGreen, _green],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: _green.withValues(alpha: 0.28),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.level.letters.isNotEmpty
                                ? 'THE NEW LETTER'
                                : widget.level.track == LessonTrack.sentences
                                ? 'THE NEW SENTENCE'
                                : 'THE NEW WORD',
                            style: const TextStyle(
                              color: Color(0xFFB9E6C9),
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            word.amharic,
                            key: const Key('lesson-word'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: widget.level.letters.isNotEmpty
                                  ? 64
                                  : word.isPhrase
                                  ? 30
                                  : 40,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            word.english,
                            key: const Key('lesson-translation'),
                            style: const TextStyle(
                              color: Color(0xFFD6F1DE),
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.center,
                            children: <Widget>[
                              if (widget.level.letters.isEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '/ ${word.pronunciation} /',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              TextButton.icon(
                                key: const Key('lesson-learn-hear'),
                                onPressed: () => _speakWord(word),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                ),
                                icon: _isSpeaking
                                    ? _Equalizer(
                                        key: const Key('lesson-learn-bars'),
                                        animation: _bars,
                                        color: Colors.white,
                                        height: 14,
                                        bars: 4,
                                        level: 0.7,
                                      )
                                    : const Icon(
                                        Icons.volume_up_rounded,
                                        size: 18,
                                      ),
                                label: Text(
                                  _isSpeaking ? 'Playing…' : 'Hear it',
                                ),
                              ),
                            ],
                          ),
                          if (widget.level.letters.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 18),
                            _LetterForms(
                              letter: widget.level.letters.first,
                              onTap: (String form, String sound) =>
                                  _playAudio(form, sound),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (word.tip != null) ...[
                      const SizedBox(height: 16),
                      _TipCard(text: word.tip!),
                    ],
                    if (widget.level.review.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Quick review',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.level.review
                            .map(
                              (word) => Chip(
                                label: Text(
                                  '${word.amharic} · ${word.english}',
                                ),
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.black.withValues(alpha: 0.06),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('lesson-start-button'),
                        onPressed: () {
                          soundEffects.play(GameSound.tap);
                          setState(() => _showLearn = false);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          minimumSize: const Size(double.infinity, 58),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text(
                          'Start the level',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        '${widget.level.questionCount} questions · '
                        '+${widget.level.xp} XP',
                        style: const TextStyle(color: Colors.black45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------------- round

  Widget _buildQuestion(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: _buildAppBar(
        context,
        progress: _progress,
        leading: IconButton(
          key: const Key('lesson-close-button'),
          tooltip: 'Leave lesson',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final padding = constraints.maxWidth >= 720 ? 32.0 : 20.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padding, 16, padding, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Pill(label: _kindLabel(_question), color: _green),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            'Question ${_answered + 1} of $_planned',
                            key: const Key('lesson-question-progress'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.04, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Column(
                        key: ValueKey<int>(_index + _round.length * 7),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _question.prompt,
                            key: const Key('lesson-prompt'),
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildAnswerArea(context),
                        ],
                      ),
                    ),
                    if (_submitted) ...[
                      const SizedBox(height: 16),
                      _FeedbackCard(
                        correct: _wasCorrect,
                        answer: _question.answer,
                        pronunciation: _question.word.pronunciation,
                        heartsRemaining: _hearts,
                      ),
                    ],
                    const SizedBox(height: 22),
                    _buildAction(context),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnswerArea(BuildContext context) {
    switch (_question.kind) {
      case LessonQuestionKind.recognize:
      case LessonQuestionKind.meaning:
        return Column(
          children: List<Widget>.generate(_question.options.length, (index) {
            final option = _question.options[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionButton(
                key: ValueKey<String>('answer-option-$index'),
                label: option,
                selected: _selectedOption == index,
                submitted: _submitted,
                correct: option == _question.answer,
                onPressed: () {
                  soundEffects.play(GameSound.tap);
                  setState(() => _selectedOption = index);
                },
              ),
            );
          }),
        );
      case LessonQuestionKind.build:
        return _buildTiles(context);
      case LessonQuestionKind.write:
        return _buildWriting(context);
      case LessonQuestionKind.speak:
        return _buildSpeaking(context);
      case LessonQuestionKind.trace:
        return _buildTrace(context);
    }
  }

  Widget _buildTiles(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _question.tileHint ?? 'Tap the words in the right order',
          style: const TextStyle(
            color: Colors.black54,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _question.tiles.map((tile) {
            final used = _placedTiles.contains(tile);
            return _Tile(
              key: ValueKey<String>('tile-$tile'),
              label: tile,
              used: used,
              onTap: _submitted
                  ? null
                  : () {
                      if (used) return;
                      soundEffects.play(GameSound.tap);
                      setState(() => _placedTiles.add(tile));
                    },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _placedTiles.isEmpty
                ? const <Widget>[
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(
                        'Your answer appears here',
                        style: TextStyle(color: Colors.black38),
                      ),
                    ),
                  ]
                : _placedTiles
                      .map(
                        (tile) => _Tile(
                          key: ValueKey<String>('placed-$tile'),
                          label: tile,
                          used: false,
                          filled: true,
                          onTap: _submitted
                              ? null
                              : () {
                                  soundEffects.play(GameSound.tap);
                                  setState(() => _placedTiles.remove(tile));
                                },
                        ),
                      )
                      .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '${_placedTiles.length}/${_question.targetTiles.length} placed',
              style: const TextStyle(color: Colors.black45, fontSize: 12),
            ),
            const Spacer(),
            TextButton(
              key: const Key('lesson-clear-tiles'),
              onPressed: _placedTiles.isEmpty || _submitted
                  ? null
                  : () {
                      soundEffects.play(GameSound.tap);
                      setState(_placedTiles.clear);
                    },
              child: const Text('Clear'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWriting(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
          child: TextField(
            key: const Key('lesson-writing-input'),
            controller: _writingController,
            enabled: !_submitted,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Type in Amharic…',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _question.hint ?? 'Answer in Amharic.',
          style: const TextStyle(color: Colors.black45, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSpeaking(BuildContext context) {
    final word = _question.word;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _isSpeaking ? _green.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isSpeaking
                  ? _green
                  : Colors.black.withValues(alpha: 0.07),
              width: _isSpeaking ? 2 : 1,
            ),
          ),
          child: Column(
            children: <Widget>[
              AnimatedScale(
                scale: _isSpeaking ? 1.05 : 1,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: Text(
                  word.amharic,
                  style: const TextStyle(
                    color: _darkGreen,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '/ ${word.pronunciation} /',
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('lesson-hear-button'),
                onPressed: _submitted ? null : () => _speakWord(word),
                icon: _isSpeaking
                    ? _Equalizer(
                        key: const Key('lesson-playing-bars'),
                        animation: _bars,
                        color: _green,
                        height: 16,
                        bars: 4,
                      )
                    : const Icon(Icons.volume_up_rounded),
                label: Text(_isSpeaking ? 'Playing…' : 'Hear it'),
              ),
              if (_audioUnavailable) ...<Widget>[
                const SizedBox(height: 8),
                const Text(
                  'This browser has no audio voice available.',
                  key: Key('lesson-audio-unavailable'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black45, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (!_speechSupported)
          _speechUnavailable()
        else ...<Widget>[
          Center(child: _micButton()),
          if (_isListening) ...<Widget>[
            _Equalizer(
              key: const Key('lesson-listening-bars'),
              animation: _bars,
              color: _green,
              level: _soundLevel,
              height: 26,
            ),
            const SizedBox(height: 8),
          ] else
            const SizedBox(height: 10),
          Text(
            _isListening
                ? 'Listening… say it now'
                : _speechSkipped
                ? 'Skipped — that counts.'
                : _spokenWords != null
                ? 'Heard “$_spokenWords”'
                : _speechError != null
                ? 'Tap the microphone to try again'
                : _question.word.isPhrase
                ? 'Tap the microphone and say the phrase'
                : 'Tap the microphone and say the word',
            key: const Key('lesson-speech-status'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _isListening ? _green : Colors.black54,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_speechError != null && !_isListening) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _speechError!,
              key: const Key('lesson-speech-error'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
          if (!_isListening && _spokenWords != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              _speechMatched
                  ? 'That sounds right.'
                  : 'Not quite — try again, or skip.',
              key: const Key('lesson-speech-verdict'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _speechMatched ? _green : Colors.redAccent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          TextButton(
            key: const Key('lesson-speech-skip'),
            onPressed: _submitted ? null : _skipSpeaking,
            child: const Text("Can't use the mic? Skip"),
          ),
        ],
      ],
    );
  }

  Widget _micButton() {
    final color = _isListening ? Colors.redAccent : _green;
    return GestureDetector(
      key: const Key('lesson-mic-button'),
      onTap: _submitted ? null : _toggleListening,
      child: SizedBox(
        width: 150,
        height: 150,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (BuildContext context, Widget? child) {
            final t = _pulse.value;
            return Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (_isListening)
                  for (var ring = 0; ring < 3; ring++)
                    _haloRing(color, (t + ring / 3) % 1),
                child!,
              ],
            );
          },
          child: AnimatedScale(
            scale: _isListening ? 1.04 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: _isListening ? 0.18 : 0.10),
                border: Border.all(color: color, width: 3),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: color.withValues(alpha: _isListening ? 0.30 : 0.16),
                    blurRadius: _isListening ? 28 : 14,
                  ),
                ],
              ),
              child: Icon(
                _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                color: color,
                size: 38,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _haloRing(Color color, double progress) {
    return Opacity(
      opacity: (1 - progress) * 0.45,
      child: Container(
        width: 96 + 54 * progress,
        height: 96 + 54 * progress,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }

  Widget _speechUnavailable() {
    return Column(
      children: <Widget>[
        const Icon(Icons.mic_off_rounded, color: Colors.black38, size: 32),
        const SizedBox(height: 6),
        const Text(
          'The microphone is not available here.',
          key: Key('lesson-speech-unavailable'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
        TextButton(
          key: const Key('lesson-speech-skip'),
          onPressed: _submitted ? null : _skipSpeaking,
          child: const Text('Skip speaking'),
        ),
      ],
    );
  }

  Widget _buildTrace(BuildContext context) {
    final String form = _question.traceForm ?? _question.answer;
    final int percent = (_traceProgress * 100).round();
    final bool passed = _traceProgress >= _traceThreshold;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          key: const Key('lesson-trace-card'),
          height: 300,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.black.withValues(alpha: 0.07)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: _green.withValues(alpha: 0.10),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: LetterTrace(
            key: ValueKey<String>('lesson-trace-$form'),
            letter: form,
            enabled: !_submitted,
            onProgress: (double value) {
              if (!mounted || _submitted) return;
              setState(() => _traceProgress = value);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _traceProgress,
                  minHeight: 10,
                  backgroundColor: _green.withValues(alpha: 0.12),
                  color: _green,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$percent%',
              key: const Key('lesson-trace-progress'),
              style: TextStyle(
                color: passed ? _green : Colors.black54,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _submitted
              ? 'Traced.'
              : passed
              ? 'Looks covered — check it.'
              : 'Fill the faint letter with your finger. 60% is enough.',
          style: const TextStyle(color: Colors.black45, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildAction(BuildContext context) {
    final isSpeak = _question.kind == LessonQuestionKind.speak;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        key: ValueKey<String>(
          _submitted ? 'lesson-continue-button' : 'lesson-check-button',
        ),
        onPressed: _submitted
            ? _continue
            : _canSubmit
            ? _submit
            : null,
        style: FilledButton.styleFrom(
          backgroundColor: _submitted
              ? (_wasCorrect ? _green : _darkGreen)
              : _green,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        icon: Icon(
          _submitted
              ? Icons.arrow_forward_rounded
              : isSpeak
              ? Icons.check_rounded
              : Icons.check_circle_outline_rounded,
        ),
        label: Text(
          _submitted
              ? 'Continue'
              : isSpeak
              ? 'Check'
              : 'Check answer',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- complete

  Widget _buildComplete(BuildContext context) {
    final accuracy = _answered == 0 ? 0 : (_correct / _answered * 100).round();
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  key: const Key('lesson-confetti'),
                  animation: _celebrate,
                  builder: (BuildContext context, Widget? child) {
                    return CustomPaint(
                      painter: ConfettiPainter(progress: _celebrate.value),
                      size: Size.infinite,
                    );
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: AnimatedBuilder(
                    animation: _celebrate,
                    builder: (BuildContext context, Widget? child) {
                      final t = _celebrate.value;
                      return Column(
                        children: <Widget>[
                          _buildCelebrationBadge(t),
                          const SizedBox(height: 6),
                          _reveal(
                            t,
                            0.12,
                            0.42,
                            Text(
                              '${widget.level.trackSpec.title} '
                              '${widget.level.trackLevel} complete',
                              key: const Key('lesson-complete-title'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _reveal(
                            t,
                            0.18,
                            0.5,
                            Text(
                              widget.level.letters.isNotEmpty
                                  ? 'You now know ${widget.level.focus.amharic}.'
                                  : 'You can now say ${widget.level.focus.english}.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _reveal(t, 0.24, 0.56, _completeWordChip()),
                          const SizedBox(height: 22),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _reveal(
                                  t,
                                  0.32,
                                  0.72,
                                  _Stat(
                                    icon: Icons.bolt_rounded,
                                    label: 'XP earned',
                                    value:
                                        '+${(widget.level.xp * _tick(t, 0.32, 0.9)).round()}',
                                    color: _gold,
                                  ),
                                  dx: -26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _reveal(
                                  t,
                                  0.38,
                                  0.78,
                                  _Stat(
                                    icon: Icons.check_circle_outline_rounded,
                                    label: 'Accuracy',
                                    value:
                                        '${(accuracy * _tick(t, 0.38, 0.95)).round()}%',
                                    color: _green,
                                  ),
                                  dx: 26,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          _reveal(
                            t,
                            0.46,
                            0.82,
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                key: const Key('lesson-back-button'),
                                onPressed: () {
                                  soundEffects.play(GameSound.tap);
                                  Navigator.of(context).pop(true);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: _green,
                                  minimumSize: const Size(double.infinity, 56),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: const Text(
                                  'Continue',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 0 before [start], 1 after [end], eased in between.
  double _tick(double t, double start, double end) {
    if (end <= start) return t >= end ? 1 : 0;
    return Curves.easeOutCubic.transform(
      ((t - start) / (end - start)).clamp(0.0, 1.0),
    );
  }

  /// Fades and slides [child] in between [start] and [end].
  Widget _reveal(
    double t,
    double start,
    double end,
    Widget child, {
    double dy = 18,
    double dx = 0,
  }) {
    final eased = _tick(t, start, end);
    return Opacity(
      opacity: eased,
      child: Transform.translate(
        offset: Offset(dx * (1 - eased), dy * (1 - eased)),
        child: child,
      ),
    );
  }

  Widget _buildCelebrationBadge(double t) {
    final pop = Curves.elasticOut.transform(_tick(t, 0, 0.5));
    final wobble =
        math.sin(t * math.pi * 8) * (1 - _tick(t, 0.35, 0.75)) * 0.10;
    final shine = _tick(t, 0.28, 0.78);
    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          // Soft glow that blooms and fades.
          Opacity(
            opacity: 0.55 * (1 - _tick(t, 0.2, 1)),
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    _gold.withValues(alpha: 0.35),
                    _gold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          for (var ring = 0; ring < 2; ring++)
            _badgeRing(t, 0.10 + ring * 0.16),
          Transform.rotate(
            angle: wobble,
            child: Transform.scale(
              scale: pop,
              child: Container(
                key: const Key('lesson-complete-badge'),
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: <Color>[_gold, Color(0xFFF7D67A)],
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: _gold.withValues(alpha: 0.45),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.emoji_events_rounded,
                      size: 56,
                      color: Colors.white,
                    ),
                    Positioned.fill(
                      child: ClipOval(
                        child: Stack(
                          children: <Widget>[
                            Positioned(
                              left: -50 + 190 * shine,
                              top: -20,
                              child: Transform.rotate(
                                angle: 0.45,
                                child: Container(
                                  width: 34,
                                  height: 160,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: <Color>[
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(alpha: 0.65),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeRing(double t, double start) {
    final window = ((t - start) / 0.55).clamp(0.0, 1.0);
    if (window <= 0 || window >= 1) return const SizedBox.shrink();
    final size = 116 + 120 * window;
    return Opacity(
      opacity: (1 - window) * 0.45,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _gold, width: 1 + 2 * (1 - window)),
        ),
      ),
    );
  }

  Widget _completeWordChip() {
    final word = widget.level.focus;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: _green.withValues(alpha: 0.25),
      child: InkWell(
        key: const Key('lesson-complete-word'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => _speakWord(word),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                word.amharic,
                style: const TextStyle(
                  color: _darkGreen,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 10),
              if (_isSpeaking)
                _Equalizer(
                  key: const Key('lesson-complete-bars'),
                  animation: _bars,
                  color: _green,
                  height: 20,
                  bars: 4,
                )
              else
                const Icon(Icons.volume_up_rounded, color: _green),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutOfHearts(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.favorite_border_rounded,
                      size: 44,
                      color: Colors.redAccent,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Out of hearts',
                    key: Key('lesson-out-of-hearts'),
                    style: TextStyle(
                      color: _ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No problem — the word is still yours. Review the level '
                    'and the hearts refill.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('lesson-review-button'),
                      onPressed: _reviewLevel,
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        minimumSize: const Size(double.infinity, 56),
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text(
                        'Review the level',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context, {
    required double progress,
    required Widget leading,
  }) {
    return AppBar(
      backgroundColor: _background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: leading,
      title: Text(
        '${widget.level.trackSpec.title} '
        '${widget.level.trackLevel}/${widget.level.trackLevelCount}',
        key: const Key('lesson-track-title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
      ),
      actions: <Widget>[
        _StatusPill(
          key: const Key('lesson-hearts'),
          icon: Icons.favorite_rounded,
          value: '$_hearts',
          color: Colors.redAccent,
        ),
        const SizedBox(width: 8),
        _StatusPill(
          icon: Icons.bolt_rounded,
          value: '${widget.level.xp} XP',
          color: _gold,
        ),
        const SizedBox(width: 2),
        const SoundToggle(key: Key('lesson-sound-toggle'), color: _ink),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: _green.withValues(alpha: 0.14),
                color: _green,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _kindLabel(LessonQuestion question) {
  switch (question.kind) {
    case LessonQuestionKind.recognize:
      return 'RECOGNIZE';
    case LessonQuestionKind.meaning:
      return 'MEANING';
    case LessonQuestionKind.build:
      return (question.tileHint ?? '').contains('letters')
          ? 'SPELLING'
          : 'WORD ORDER';
    case LessonQuestionKind.write:
      return 'WRITING';
    case LessonQuestionKind.speak:
      return 'SPEAKING';
    case LessonQuestionKind.trace:
      return 'TRACING';
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w900,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              value,
              key: ValueKey<String>(value),
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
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
    Color border = Colors.black.withValues(alpha: 0.08);
    Color background = Colors.white;
    Color foreground = _ink;
    if (submitted) {
      if (correct) {
        border = _green;
        background = const Color(0xFFE8F4EC);
        foreground = _darkGreen;
      } else if (selected) {
        border = Colors.redAccent;
        background = const Color(0xFFFDECEC);
        foreground = Colors.red.shade700;
      }
    } else if (selected) {
      border = _green;
      background = _green.withValues(alpha: 0.08);
      foreground = _darkGreen;
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 140),
      scale: selected && !submitted ? 1.01 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: submitted ? null : onPressed,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: selected ? 2 : 1),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (submitted && correct)
                  const Icon(Icons.check_circle_rounded, color: _green),
                if (submitted && !correct && selected)
                  const Icon(Icons.cancel_rounded, color: Colors.redAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.used,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final bool used;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _green.withValues(alpha: 0.12) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: used ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: used ? 0.28 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: filled
                    ? _green.withValues(alpha: 0.4)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: filled ? _darkGreen : _ink,
              ),
            ),
          ),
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
    required this.heartsRemaining,
  });

  final bool correct;
  final String answer;
  final String pronunciation;
  final int heartsRemaining;

  @override
  Widget build(BuildContext context) {
    final color = correct ? _green : Colors.redAccent;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        key: const Key('lesson-feedback'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: correct ? const Color(0xFFE8F4EC) : const Color(0xFFFDECEC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              correct ? 'Correct!' : 'Not quite',
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              answer,
              key: const Key('lesson-correct-answer'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              '/ $pronunciation /',
              style: const TextStyle(color: Colors.black54),
            ),
            if (!correct) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                'One heart used · $heartsRemaining left. '
                'This one comes back at the end.',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.lightbulb_rounded, color: _gold, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.black54, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black45),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

/// The seven vowel orders of a letter, tappable to hear each one.
class _LetterForms extends StatelessWidget {
  const _LetterForms({required this.letter, required this.onTap});

  final AmharicLetter letter;
  final void Function(String form, String sound) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'THE SEVEN ORDERS',
          style: TextStyle(
            color: Color(0xFFB9E6C9),
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (var index = 0; index < letter.forms.length; index++)
              InkWell(
                key: ValueKey<String>('learn-form-${letter.forms[index]}'),
                onTap: () => onTap(letter.forms[index], letter.sounds[index]),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        letter.forms[index],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        letter.sounds[index],
                        style: const TextStyle(
                          color: Color(0xFFD6F1DE),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A small live spectrum used while audio plays or the mic listens. Heights
/// follow [level] when the platform reports sound levels, and always animate.
class _Equalizer extends StatelessWidget {
  const _Equalizer({
    super.key,
    required this.animation,
    required this.color,
    this.level = 0.6,
    this.bars = 5,
    this.height = 22,
  });

  final Animation<double> animation;
  final Color color;
  final double level;
  final int bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(bars, (int index) {
            final phase = (animation.value + index / bars) * 2 * math.pi;
            final wave = 0.5 + 0.5 * math.sin(phase);
            final amplitude = (0.25 + 0.75 * wave) * (0.45 + 0.55 * level);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 3.5,
              height: height * (0.3 + 0.7 * amplitude),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.55 + 0.45 * wave),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

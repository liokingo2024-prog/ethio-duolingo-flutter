import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_app/confetti.dart';
import 'package:flutter_app/curriculum.dart';
import 'package:flutter_app/letter_trace.dart';
import 'package:flutter_app/lesson_page.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_app/sound_effects.dart';
import 'package:flutter_app/speech_service.dart';
import 'package:flutter_app/word_audio.dart';

/// Records what the app says and replays a transcript instead of using a mic.
class FakeSpeechService implements SpeechService {
  String? transcript;
  String? spoken;
  String? errorToSend;
  bool available = true;
  bool manual = false;
  int listens = 0;
  ValueChanged<String>? _onWords;
  VoidCallback? _onDone;

  @override
  Future<bool> speak({
    required String amharic,
    required String phonetic,
  }) async {
    spoken = amharic;
    return true;
  }

  @override
  Future<bool> listen({
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    ValueChanged<double>? onLevel,
    ValueChanged<String>? onError,
  }) async {
    if (!available) {
      onError?.call('This browser has no speech recognition.');
      return false;
    }
    listens += 1;
    onLevel?.call(0.78);
    final error = errorToSend;
    if (error != null) {
      onError?.call(error);
      onDone();
      return true;
    }
    if (manual) {
      _onWords = onWords;
      _onDone = onDone;
      return true;
    }
    final text = transcript;
    if (text != null) onWords(text);
    onDone();
    return true;
  }

  /// Ends a [manual] session the way the recogniser would.
  void finish(String words) {
    _onWords?.call(words);
    _onDone?.call();
  }

  @override
  Future<void> stopListening() async {}

  @override
  void dispose() {}
}

/// Records effects instead of opening an audio engine.
class FakeSoundEffects implements SoundEffects {
  final List<GameSound> played = <GameSound>[];

  @override
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  @override
  Future<void> preload() async {}

  @override
  Future<void> play(GameSound sound) async {
    if (enabled.value) played.add(sound);
  }

  @override
  void dispose() {}
}

late FakeSpeechService speech;
late FakeSoundEffects sounds;

void main() {
  setUp(() {
    speech = FakeSpeechService();
    sounds = FakeSoundEffects();
    soundEffects = sounds;
    // Progress starts empty in every test unless a test seeds it.
    SharedPreferences.setMockInitialValues(<String, Object>{});
    // Tracing uses one ink dot at the centre, so a short stroke covers it.
    letterMaskBuilder = (String letter, Size size) async => <Offset>[
      Offset(size.width / 2, size.height / 2),
    ];
  });

  group('curriculum', () {
    test('is one path of 100 levels across five ordered tracks', () {
      expect(curriculum, hasLength(100));
      expect(tracks.map((TrackSpec spec) => spec.track), <LessonTrack>[
        LessonTrack.alphabet,
        LessonTrack.trace,
        LessonTrack.words,
        LessonTrack.sentences,
        LessonTrack.speaking,
      ]);

      for (var index = 0; index < tracks.length; index++) {
        final TrackSpec spec = tracks[index];
        expect(
          spec.firstLevel,
          index == 0 ? 1 : tracks[index - 1].lastLevel + 1,
        );
        final levels = curriculum
            .where((LevelSpec level) => level.track == spec.track)
            .toList();
        expect(levels, hasLength(spec.levelCount));
        expect(levels.first.trackLevel, 1);
        expect(levels.last.trackLevel, spec.levelCount);
        expect(levels.every((LevelSpec l) => l.trackSpec == spec), isTrue);
      }
      expect(curriculum.last.track, LessonTrack.speaking);
      expect(curriculum.last.trackLevel, 20);
    });

    test('finishing a track unlocks the next one', () {
      expect(nextTrackLevel(LessonTrack.alphabet), 21);
      expect(nextTrackLevel(LessonTrack.trace), 31);
      expect(nextTrackLevel(LessonTrack.words), 56);
      expect(nextTrackLevel(LessonTrack.sentences), 81);
      expect(nextTrackLevel(LessonTrack.speaking), isNull);
      expect(trackOfLevel(20).track, LessonTrack.alphabet);
      expect(trackOfLevel(21).track, LessonTrack.trace);
      expect(trackOfLevel(80).track, LessonTrack.sentences);
      expect(trackOfLevel(81).track, LessonTrack.speaking);
    });

    test('starts with the alphabet and its seven vowel orders', () {
      final LevelSpec first = curriculum.first;
      expect(first.track, LessonTrack.alphabet);
      expect(first.letters, hasLength(1));
      expect(first.letters.first.forms, hasLength(7));
      expect(first.letters.first.base, 'ሀ');
      expect(first.questions, hasLength(5));
      expect(
        first.questions.map((LessonQuestion q) => q.kind).toSet(),
        <LessonQuestionKind>{
          LessonQuestionKind.recognize,
          LessonQuestionKind.meaning,
        },
      );
    });

    test('the alphabet track covers every family before tracing', () {
      final List<LevelSpec> alphabet = curriculum
          .where((LevelSpec level) => level.track == LessonTrack.alphabet)
          .toList();
      final Set<String> bases = <String>{
        for (final LevelSpec level in alphabet)
          for (final AmharicLetter letter in level.letters) letter.base,
      };
      expect(bases, hasLength(amharicLetters.length));
      expect(bases, amharicLetters.map((AmharicLetter l) => l.base).toSet());
      expect(alphabet.last.letters, hasLength(2));
    });

    test('trace levels draw the letters and carry a glyph to trace', () {
      final List<LevelSpec> trace = curriculum
          .where((LevelSpec level) => level.track == LessonTrack.trace)
          .toList();
      expect(trace, hasLength(10));
      for (final LevelSpec level in trace) {
        final traces = level.questions
            .where((LessonQuestion q) => q.kind == LessonQuestionKind.trace)
            .toList();
        expect(traces, hasLength(2));
        for (final LessonQuestion question in traces) {
          expect(question.traceForm, isNotEmpty);
          expect(question.answer, question.traceForm);
          expect(level.letters, isNotEmpty);
        }
      }
    });

    test('each later track uses its own exercise shapes', () {
      final LevelSpec words = curriculum.firstWhere(
        (LevelSpec level) => level.track == LessonTrack.words,
      );
      expect(
        words.questions.any(
          (LessonQuestion q) => q.tileHint?.contains('letters') ?? false,
        ),
        isTrue,
      );

      final LevelSpec sentence = curriculum.firstWhere(
        (LevelSpec level) => level.track == LessonTrack.sentences,
      );
      expect(
        sentence.questions.map((LessonQuestion q) => q.kind),
        containsAll(<LessonQuestionKind>[
          LessonQuestionKind.build,
          LessonQuestionKind.speak,
        ]),
      );

      final LevelSpec speaking = curriculum.firstWhere(
        (LevelSpec level) => level.track == LessonTrack.speaking,
      );
      expect(
        speaking.questions
            .where((LessonQuestion q) => q.kind == LessonQuestionKind.speak)
            .length,
        greaterThanOrEqualTo(2),
      );
    });

    test('difficulty rises with the track', () {
      expect(curriculum.first.difficulty, 'Beginner');
      expect(curriculum[30].difficulty, 'Elementary');
      expect(curriculum[55].difficulty, 'Intermediate');
      expect(curriculum.last.difficulty, 'Advanced');
      expect(curriculum.last.xp, greaterThan(curriculum.first.xp));
    });

    test('early alphabet levels only ask tap questions', () {
      final LevelSpec first = curriculum.first;
      expect(
        first.questions.map((LessonQuestion q) => q.kind),
        isNot(contains(LessonQuestionKind.write)),
      );
      expect(
        first.questions.map((LessonQuestion q) => q.kind),
        isNot(contains(LessonQuestionKind.build)),
      );
    });

    test('every focus and every letter form has a bundled recording', () {
      for (final LevelSpec level in curriculum) {
        expect(
          wordAudio.containsKey(level.focus.amharic),
          isTrue,
          reason: 'level ${level.number}: ${level.focus.amharic}',
        );
        for (final AmharicLetter letter in level.letters) {
          for (final String form in letter.forms) {
            expect(
              wordAudio.containsKey(form),
              isTrue,
              reason: 'level ${level.number}: $form',
            );
          }
        }
      }
    });

    test('every question has an answer inside its options', () {
      for (final LevelSpec level in curriculum) {
        for (final LessonQuestion question in level.questions) {
          if (question.isTapAnswer) {
            expect(
              question.options,
              contains(question.answer),
              reason: 'level ${level.number}: ${question.prompt}',
            );
            expect(
              question.options.toSet(),
              hasLength(question.options.length),
              reason: 'duplicate options in ${question.prompt}',
            );
          }
        }
      }
    });
  });

  group('confetti', () {
    test('has fully left the screen when the celebration ends', () {
      const size = Size(400, 800);
      final pieces = confettiPieces(1, size);
      expect(pieces, isNotEmpty);
      for (final piece in pieces) {
        expect(piece.opacity, 0);
        expect(piece.center.dy, greaterThanOrEqualTo(size.height));
      }
    });

    test('is on screen in the middle of the fall', () {
      const size = Size(400, 800);
      final visible = confettiPieces(0.5, size).where(
        (piece) =>
            piece.visible &&
            piece.center.dy > 0 &&
            piece.center.dy < size.height,
      );
      expect(visible.length, greaterThan(8));
    });
  });

  testWidgets('home shows level 1 of 100 and starts the path', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    expect(find.text('Level 1 of 100'), findsOneWidget);
    expect(find.text('BEGINNER'), findsOneWidget);
    expect(find.byKey(const Key('continue-lesson-button')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('path-node-1')), findsOneWidget);
  });

  testWidgets('saved progress restores the path after a restart', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'completed_levels': 3,
      'total_xp': 42,
    });
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Level 4 of 100'), findsOneWidget);
    expect(find.text('3 levels cleared · 97 to go'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('home-xp')),
        matching: find.text('42'),
      ),
      findsWidgets,
    );
    expect(find.text('Alphabet · lesson 4 of 20'), findsOneWidget);
  });

  testWidgets('a level explains the word before testing it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);

    expect(find.byKey(const Key('lesson-learn-card')), findsOneWidget);
    expect(find.text('ሀ'), findsWidgets);
    expect(find.text('he'), findsWidgets);

    await _tapAndSettle(tester, const Key('lesson-start-button'));

    expect(find.byKey(const Key('lesson-prompt')), findsOneWidget);
    expect(find.text('Question 1 of 5'), findsOneWidget);
  });

  testWidgets('completing a round advances the path to level 2', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    for (final question in curriculum.first.questions) {
      await _answer(tester, question);
    }

    expect(find.byKey(const Key('lesson-complete-title')), findsOneWidget);
    expect(find.text('Alphabet 1 complete'), findsOneWidget);
    expect(sounds.played, contains(GameSound.correct));
    expect(sounds.played, contains(GameSound.complete));

    await _tapVisible(tester, const Key('lesson-back-button'));
    await _settleNavigation(tester);
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Level 2 of 100'), findsOneWidget);
    expect(find.text('1 level cleared · 99 to go'), findsOneWidget);
    expect(sounds.played, contains(GameSound.step));

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('completed_levels'), 1);
    expect(prefs.getInt('total_xp'), curriculum.first.xp);
  });

  testWidgets('a wrong answer is asked again before the level passes', (
    WidgetTester tester,
  ) async {
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    final first = level.questions.first;
    final wrong =
        (first.options.indexOf(first.answer) + 1) % first.options.length;
    await _tapAndSettle(tester, ValueKey<String>('answer-option-$wrong'));
    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Not quite'), findsOneWidget);
    expect(find.text('Correct!'), findsNothing);
    expect(sounds.played, contains(GameSound.wrong));
    await _tapAndSettle(
      tester,
      const ValueKey<String>('lesson-continue-button'),
    );

    for (final question in level.questions.skip(1)) {
      await _answer(tester, question);
    }

    expect(find.byKey(const Key('lesson-complete-title')), findsNothing);
    expect(find.text(first.prompt), findsOneWidget);
  });

  testWidgets('home and lesson fit a phone screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);
    expect(tester.takeException(), isNull);

    await _tapAndSettle(tester, const Key('lesson-start-button'));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('lesson-prompt')), findsOneWidget);
  });

  testWidgets('the climber climbs one step when a level is cleared', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    final startTop = _climberTop(tester);
    expect(startTop, isNotNull);

    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);
    await _tapAndSettle(tester, const Key('lesson-start-button'));
    for (final question in curriculum.first.questions) {
      await _answer(tester, question);
    }
    await _tapVisible(tester, const Key('lesson-back-button'));
    await _settleNavigation(tester);
    await tester.pump(const Duration(milliseconds: 1200));

    final endTop = _climberTop(tester);
    expect(endTop, isNotNull);
    // One step up the staircase is 88 logical pixels.
    expect(startTop! - endTop!, closeTo(88, 0.5));
  });

  testWidgets('the climber stands on the tread, not behind it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    final tread = tester.getRect(
      find.byKey(const ValueKey<String>('path-tread-1')),
    );
    final climber = tester.getRect(find.byKey(const Key('home-climber')));

    // The painter draws the feet 74 px into its 80 px box; they must land on
    // the tread's lit top surface, 18 px below its edge.
    final feet = climber.top + 74;
    expect(feet - tread.top, closeTo(18, 0.5));
  });

  testWidgets('the climber cycles through on-the-spot actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    Future<void> expectAction(String name) async {
      expect(
        find.byKey(ValueKey<String>('climber-action-$name')),
        findsOneWidget,
        reason: 'expected the $name action',
      );
    }

    await tester.pump(const Duration(milliseconds: 300));
    await expectAction('wave');
    await tester.pump(const Duration(milliseconds: 2000));
    await expectAction('jacks');
    await tester.pump(const Duration(milliseconds: 3000));
    await expectAction('squat');
    await tester.pump(const Duration(milliseconds: 2000));
    await expectAction('star');
    await tester.pump(const Duration(milliseconds: 2000));
    await expectAction('stretch');
    await tester.pump(const Duration(milliseconds: 2000));
    await expectAction('rest');
  });

  testWidgets('locked levels cannot be opened', (WidgetTester tester) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey<String>('path-node-3')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Pass level 1 first.'), findsOneWidget);
    expect(find.byKey(const Key('lesson-learn-card')), findsNothing);
  });

  testWidgets('the learn card plays real audio for the word', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);

    await tester.tap(find.byKey(const Key('lesson-learn-hear')));
    await tester.pump();
    expect(speech.spoken, curriculum.first.focus.amharic);
    expect(find.byKey(const Key('lesson-learn-bars')), findsOneWidget);
    // Let the clip's busy state time out.
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const Key('lesson-learn-bars')), findsNothing);
  });

  testWidgets('the speaking question listens and accepts the word', (
    WidgetTester tester,
  ) async {
    final level = _speakLevel();
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    late LessonQuestion speakQuestion;
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) {
        speakQuestion = question;
        break;
      }
      await _answer(tester, question);
    }

    speech.transcript = speakQuestion.word.pronunciation;
    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(speech.listens, 1);
    expect(find.textContaining('Heard'), findsOneWidget);
    expect(find.text('That sounds right.'), findsOneWidget);

    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('a misheard word does not pass the speaking question', (
    WidgetTester tester,
  ) async {
    final level = _speakLevel();
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    speech.transcript = 'banana split';
    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Not quite — try again, or skip.'), findsOneWidget);

    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Not quite'), findsOneWidget);
  });

  testWidgets('a missing microphone leaves a way to continue', (
    WidgetTester tester,
  ) async {
    speech.available = false;
    final level = _speakLevel();
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(const Key('lesson-speech-unavailable')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-speech-skip')));
    await tester.pump();
    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('a blocked microphone explains what to do', (
    WidgetTester tester,
  ) async {
    speech.errorToSend = 'Microphone access is blocked. Allow the microphone for this page and try again.';
    final level = _speakLevel();
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byKey(const Key('lesson-speech-error')), findsOneWidget);
    expect(find.textContaining('Microphone access is blocked'), findsOneWidget);
    // The learner can grant permission and tap again.
    expect(find.byKey(const Key('lesson-mic-button')), findsOneWidget);
    expect(find.byKey(const Key('lesson-speech-unavailable')), findsNothing);
  });

  testWidgets('silence is explained and the next attempt clears it', (
    WidgetTester tester,
  ) async {
    final level = _speakLevel();
    final speakQuestion = level.questions.firstWhere(
      (question) => question.kind == LessonQuestionKind.speak,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('I did not catch that'), findsOneWidget);

    speech.transcript = speakQuestion.word.pronunciation;
    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('lesson-speech-error')), findsNothing);
    expect(find.textContaining('Heard'), findsOneWidget);
  });

  testWidgets('the microphone pulses and shows the sound while listening', (
    WidgetTester tester,
  ) async {
    speech.manual = true;
    final level = _speakLevel();
    final speakQuestion = level.questions.firstWhere(
      (question) => question.kind == LessonQuestionKind.speak,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    await tester.ensureVisible(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Listening… say it now'), findsOneWidget);
    expect(find.byKey(const Key('lesson-listening-bars')), findsOneWidget);

    speech.finish(speakQuestion.word.pronunciation);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('lesson-listening-bars')), findsNothing);
    expect(find.textContaining('Heard'), findsOneWidget);
    expect(find.text('That sounds right.'), findsOneWidget);

    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('the speaker button animates while the clip plays', (
    WidgetTester tester,
  ) async {
    final level = _speakLevel();
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    final hear = find.byKey(const Key('lesson-hear-button'));
    await tester.ensureVisible(hear);
    await tester.pump();
    await tester.tap(hear);
    await tester.pump();

    expect(find.byKey(const Key('lesson-playing-bars')), findsOneWidget);
    expect(find.text('Playing…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const Key('lesson-playing-bars')), findsNothing);
    expect(find.byKey(const Key('lesson-hear-button')), findsOneWidget);
  });

  testWidgets('the completion screen celebrates with motion', (
    WidgetTester tester,
  ) async {
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    for (final question in level.questions.take(level.questions.length - 1)) {
      await _answer(tester, question);
    }
    await _answer(tester, level.questions.last, settle: false);

    expect(find.byKey(const Key('lesson-complete-title')), findsOneWidget);
    expect(find.byKey(const Key('lesson-confetti')), findsOneWidget);
    expect(find.byKey(const Key('lesson-complete-badge')), findsOneWidget);
    expect(find.byKey(const Key('lesson-complete-word')), findsOneWidget);

    // The XP number is still counting up before the sequence finishes.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+${level.xp}'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('+${level.xp}'), findsOneWidget);
    expect(find.text('Alphabet 1 complete'), findsOneWidget);

    final chip = find.byKey(const Key('lesson-complete-word'));
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();

    expect(speech.spoken, level.focus.amharic);
    expect(find.byKey(const Key('lesson-complete-bars')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const Key('lesson-complete-bars')), findsNothing);
  });

  testWidgets('the sound toggle mutes effects', (WidgetTester tester) async {
    Finder iconIn(Key key, IconData icon) =>
        find.descendant(of: find.byKey(key), matching: find.byIcon(icon));

    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    expect(
      iconIn(const Key('home-sound-toggle'), Icons.volume_up_rounded),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('home-sound-toggle')));
    await tester.pump();
    expect(sounds.enabled.value, isFalse);
    expect(
      iconIn(const Key('home-sound-toggle'), Icons.volume_off_rounded),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);
    expect(find.byKey(const Key('lesson-start-button')), findsOneWidget);
    expect(sounds.played, isNot(contains(GameSound.tap)));

    await tester.tap(find.byKey(const Key('lesson-sound-toggle')));
    await tester.pump();
    expect(
      iconIn(const Key('lesson-sound-toggle'), Icons.volume_up_rounded),
      findsOneWidget,
    );
  });

  testWidgets('the path leads with the alphabet track', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    expect(find.byKey(const Key('track-alphabet')), findsOneWidget);
    expect(find.byKey(const Key('track-trace')), findsOneWidget);
    expect(find.byKey(const Key('track-speaking')), findsOneWidget);
    expect(find.text('Alphabet · lesson 1 of 20'), findsOneWidget);
    expect(find.textContaining('Continue · Alphabet 1'), findsOneWidget);
  });

  testWidgets('the alphabet learn card teaches the seven orders', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();
    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);

    expect(find.text('THE SEVEN ORDERS'), findsOneWidget);
    final AmharicLetter letter = curriculum.first.letters.first;
    for (final String form in letter.forms) {
      expect(find.byKey(ValueKey<String>('learn-form-$form')), findsOneWidget);
    }

    final chip = find.byKey(ValueKey<String>('learn-form-${letter.forms[1]}'));
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();
    expect(speech.spoken, letter.forms[1]);
    await tester.pump(const Duration(milliseconds: 800));
  });

  testWidgets('tracing fills the bar and passes the question', (
    WidgetTester tester,
  ) async {
    final level = curriculum.firstWhere(
      (LevelSpec level) => level.track == LessonTrack.trace,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await _tapAndSettle(tester, const Key('lesson-start-button'));

    expect(find.byKey(const Key('lesson-trace-card')), findsOneWidget);
    expect(find.byKey(const Key('lesson-trace-progress')), findsOneWidget);

    FilledButton check() => tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('lesson-check-button')),
    );
    expect(check().onPressed, isNull);

    await _trace(tester);
    expect(find.text('100%'), findsOneWidget);
    expect(check().onPressed, isNotNull);

    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Correct!'), findsOneWidget);
  });

  testWidgets('wide screens keep the app at phone width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    final scaffold = tester.getRect(find.byType(Scaffold).first);
    expect(scaffold.width, 520);
    expect(scaffold.center.dx, closeTo(700, 1));
    expect(find.byKey(const Key('continue-lesson-button')), findsOneWidget);
  });
}

double? _climberTop(WidgetTester tester) {
  final positioned = find
      .ancestor(
        of: find.byKey(const Key('home-climber')),
        matching: find.byType(Positioned),
      )
      .first;
  return tester.widget<Positioned>(positioned).top;
}

LevelSpec _speakLevel() => curriculum.firstWhere(
  (LevelSpec level) => level.track == LessonTrack.speaking,
);

Future<void> _settleNavigation(WidgetTester tester) async {
  // The path pulses forever, so pumpAndSettle would never return.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _tapVisible(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _tapAndSettle(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _answer(
  WidgetTester tester,
  LessonQuestion question, {
  bool settle = true,
}) async {
  switch (question.kind) {
    case LessonQuestionKind.recognize:
    case LessonQuestionKind.meaning:
      final index = question.options.indexOf(question.answer);
      await _tapAndSettle(tester, ValueKey<String>('answer-option-$index'));
    case LessonQuestionKind.build:
      for (final tile in question.targetTiles) {
        await _tapAndSettle(tester, ValueKey<String>('tile-$tile'));
      }
    case LessonQuestionKind.write:
      await tester.enterText(
        find.byKey(const Key('lesson-writing-input')),
        question.answer,
      );
      await tester.pump();
    case LessonQuestionKind.speak:
      speech.transcript = question.word.pronunciation;
      final mic = find.byKey(const Key('lesson-mic-button'));
      await tester.ensureVisible(mic);
      await tester.pump();
      await tester.tap(mic);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    case LessonQuestionKind.trace:
      await _trace(tester);
  }

  await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
  if (settle) {
    await _tapAndSettle(
      tester,
      const ValueKey<String>('lesson-continue-button'),
    );
  } else {
    final button = find.byKey(const ValueKey<String>('lesson-continue-button'));
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }
}

/// Draws a short stroke through the centre of the trace card.
Future<void> _trace(WidgetTester tester) async {
  final card = find.byKey(const Key('lesson-trace-card'));
  await tester.ensureVisible(card);
  await tester.pump();
  final Offset centre = tester.getCenter(card);
  final gesture = await tester.startGesture(centre - const Offset(24, 0));
  await gesture.moveBy(const Offset(12, 0));
  await gesture.moveBy(const Offset(12, 0));
  await gesture.moveBy(const Offset(12, 0));
  await gesture.moveBy(const Offset(12, 0));
  await gesture.up();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
}

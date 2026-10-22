import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/confetti.dart';
import 'package:flutter_app/curriculum.dart';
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
  });

  group('curriculum', () {
    test('is a single path of 100 levels with rising difficulty', () {
      expect(curriculum, hasLength(100));
      expect(curriculum.first.number, 1);
      expect(curriculum.last.number, 100);
      expect(curriculum.first.difficulty, 'Beginner');
      expect(curriculum[99].difficulty, 'Expert');

      final counts = curriculum.map((level) => level.questionCount).toSet();
      expect(counts, <int>{5, 6, 7, 8});
      expect(curriculum.first.questionCount, 5);
      expect(curriculum.last.questionCount, 8);
      expect(curriculum.last.xp, greaterThan(curriculum.first.xp));
    });

    test('early levels only ask tap questions', () {
      final first = curriculum.first;
      expect(first.questions, hasLength(5));
      expect(
        first.questions.map((q) => q.kind),
        isNot(contains(LessonQuestionKind.write)),
      );
      expect(
        first.questions.map((q) => q.kind),
        isNot(contains(LessonQuestionKind.build)),
      );
    });

    test('expert levels include writing', () {
      final expert = curriculum.last;
      expect(
        expert.questions.map((q) => q.kind),
        contains(LessonQuestionKind.write),
      );
    });

    test('every course word has a bundled Amharic recording', () {
      for (final level in curriculum) {
        expect(
          wordAudio.containsKey(level.focus.amharic),
          isTrue,
          reason: 'level ${level.number}: ${level.focus.amharic}',
        );
      }
    });

    test('every question has an answer inside its options', () {
      for (final level in curriculum) {
        for (final question in level.questions) {
          if (question.isTapAnswer) {
            expect(
              question.options,
              contains(question.answer),
              reason: 'level ${level.number}: ${question.prompt}',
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

  testWidgets('a level explains the word before testing it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(FlutterApp(speech: speech));
    await tester.pump();

    await tester.tap(find.byKey(const Key('continue-lesson-button')));
    await _settleNavigation(tester);

    expect(find.byKey(const Key('lesson-learn-card')), findsOneWidget);
    expect(find.text('ሰላም'), findsOneWidget);
    expect(find.text('Hello'), findsWidgets);

    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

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
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

    for (final question in curriculum.first.questions) {
      await _answer(tester, question);
    }

    expect(find.byKey(const Key('lesson-complete-title')), findsOneWidget);
    expect(find.text('Level 1 complete'), findsOneWidget);
    expect(sounds.played, contains(GameSound.correct));
    expect(sounds.played, contains(GameSound.complete));

    await tester.tap(find.byKey(const Key('lesson-back-button')));
    await _settleNavigation(tester);
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Level 2 of 100'), findsOneWidget);
    expect(find.text('1 level cleared · 99 to go'), findsOneWidget);
    expect(sounds.played, contains(GameSound.step));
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
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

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

    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
    for (final question in curriculum.first.questions) {
      await _answer(tester, question);
    }
    await tester.tap(find.byKey(const Key('lesson-back-button')));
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
    expect(speech.spoken, 'ሰላም');
    expect(find.byKey(const Key('lesson-learn-bars')), findsOneWidget);
    // Let the clip's busy state time out.
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const Key('lesson-learn-bars')), findsNothing);
  });

  testWidgets('the speaking question listens and accepts the word', (
    WidgetTester tester,
  ) async {
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

    late LessonQuestion speakQuestion;
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) {
        speakQuestion = question;
        break;
      }
      await _answer(tester, question);
    }

    speech.transcript = speakQuestion.word.pronunciation;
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
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    speech.transcript = 'banana split';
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
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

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
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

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
    final level = curriculum.first;
    final speakQuestion = level.questions.firstWhere(
      (question) => question.kind == LessonQuestionKind.speak,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

    await tester.tap(find.byKey(const Key('lesson-mic-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('I did not catch that'), findsOneWidget);

    speech.transcript = speakQuestion.word.pronunciation;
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
    final level = curriculum.first;
    final speakQuestion = level.questions.firstWhere(
      (question) => question.kind == LessonQuestionKind.speak,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
    for (final question in level.questions) {
      if (question.kind == LessonQuestionKind.speak) break;
      await _answer(tester, question);
    }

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
    final level = curriculum.first;
    await tester.pumpWidget(
      MaterialApp(
        home: LevelLessonPage(level: level, speech: speech),
      ),
    );
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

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
    expect(find.text('Level 1 complete'), findsOneWidget);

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

Future<void> _settleNavigation(WidgetTester tester) async {
  // The path pulses forever, so pumpAndSettle would never return.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 200));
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

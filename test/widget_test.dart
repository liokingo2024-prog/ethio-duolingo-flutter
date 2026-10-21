import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/curriculum.dart';
import 'package:flutter_app/lesson_page.dart';
import 'package:flutter_app/main.dart';

void main() {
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

  testWidgets('home shows level 1 of 100 and starts the path', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());
    await tester.pump();

    expect(find.text('Level 1 of 100'), findsOneWidget);
    expect(find.text('BEGINNER'), findsOneWidget);
    expect(find.byKey(const Key('continue-lesson-button')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('path-node-1')), findsOneWidget);
  });

  testWidgets('a level explains the word before testing it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());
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
    await tester.pumpWidget(const FlutterApp());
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

    await tester.tap(find.byKey(const Key('lesson-back-button')));
    await _settleNavigation(tester);

    expect(find.text('Level 2 of 100'), findsOneWidget);
    expect(find.text('1 level cleared · 99 to go'), findsOneWidget);
  });

  testWidgets('a wrong answer is asked again before the level passes', (
    WidgetTester tester,
  ) async {
    final level = curriculum.first;
    await tester.pumpWidget(MaterialApp(home: LevelLessonPage(level: level)));
    await tester.tap(find.byKey(const Key('lesson-start-button')));
    await tester.pumpAndSettle();

    final first = level.questions.first;
    final wrong =
        (first.options.indexOf(first.answer) + 1) % first.options.length;
    await _tapAndSettle(tester, ValueKey<String>('answer-option-$wrong'));
    await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
    expect(find.text('Not quite'), findsOneWidget);
    expect(find.text('Correct!'), findsNothing);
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

    await tester.pumpWidget(const FlutterApp());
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
    await tester.pumpWidget(const FlutterApp());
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
    await tester.pumpWidget(const FlutterApp());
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
    await tester.pumpWidget(const FlutterApp());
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
    await tester.pumpWidget(const FlutterApp());
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey<String>('path-node-3')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Pass level 1 first.'), findsOneWidget);
    expect(find.byKey(const Key('lesson-learn-card')), findsNothing);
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

Future<void> _answer(WidgetTester tester, LessonQuestion question) async {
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
      await tester.tap(find.text('I can say it'));
      await tester.pump();
  }

  await _tapAndSettle(tester, const ValueKey<String>('lesson-check-button'));
  await _tapAndSettle(tester, const ValueKey<String>('lesson-continue-button'));
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/category_data.dart';
import 'package:flutter_app/category_lesson.dart';
import 'package:flutter_app/lesson_data.dart';
import 'package:flutter_app/main.dart';

void main() {
  testWidgets('English home screen starts an Amharic lesson', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());

    expect(find.text('Good morning, learner'), findsOneWidget);
    expect(find.text('Selam! ሰላም'), findsOneWidget);

    await tester.tap(find.byKey(const Key('start-lesson-button')));
    await tester.pumpAndSettle();

    expect(find.text('How do you say “Hello”?'), findsOneWidget);
    expect(find.text('Lesson 1 of 5'), findsOneWidget);
    expect(find.text('ሰላም'), findsOneWidget);
  });

  testWidgets('home screen exposes the four practice skills', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Spelling'), findsOneWidget);
    expect(find.text('Word building'), findsOneWidget);
    expect(find.text('Pronouncing'), findsOneWidget);
    expect(find.text('Writing'), findsOneWidget);
  });

  testWidgets('learner can complete the Foundations lesson', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());
    await tester.tap(find.byKey(const Key('start-lesson-button')));
    await tester.pumpAndSettle();

    for (final question in greetingLesson) {
      final answerIndex = question.options.indexOf(question.correctAnswer);

      final answerButton = find.byKey(ValueKey('answer-$answerIndex'));
      await tester.ensureVisible(answerButton);
      await tester.pumpAndSettle();
      await tester.tap(answerButton);
      await tester.pump();

      final checkButton = find.byKey(const Key('check-answer-button'));
      await tester.ensureVisible(checkButton);
      await tester.pumpAndSettle();
      await tester.tap(checkButton);
      await tester.pump();
      expect(find.text('Correct answer'), findsOneWidget);

      final continueButton = find.byKey(const Key('continue-button'));
      await tester.ensureVisible(continueButton);
      await tester.pumpAndSettle();
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const Key('completion-title')), findsOneWidget);
    expect(find.text('5/5 correct'), findsOneWidget);

    await tester.tap(find.byKey(const Key('back-to-path-button')));
    await tester.pumpAndSettle();

    expect(find.text('Complete'), findsOneWidget);
    expect(find.text('10 XP'), findsOneWidget);
    expect(find.text('Practice again'), findsOneWidget);
  });

  testWidgets('wrong answers show immediate correction feedback', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());
    await tester.tap(find.byKey(const Key('start-lesson-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('answer-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('check-answer-button')));
    await tester.pump();

    expect(find.text('Not quite'), findsOneWidget);
    expect(find.text('Correct answer'), findsOneWidget);
    expect(find.byKey(const Key('correct-answer-value')), findsOneWidget);
  });

  testWidgets('spelling skill gives rich selection feedback', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.spelling)),
    );
    await tester.pumpAndSettle();

    await _startLevelTest(tester);
    await tester.tap(find.byKey(const Key('category-answer-0')));
    await tester.pump();
    expect(find.text('A'), findsOneWidget);

    final spellingSubmit = find.byKey(const Key('category-submit-button'));
    await tester.scrollUntilVisible(spellingSubmit, 120);
    await tester.pumpAndSettle();
    expect(tester.getRect(spellingSubmit).width, greaterThan(650));
    await tester.tap(spellingSubmit);
    await tester.pump();

    expect(find.text('Nice work!'), findsOneWidget);
    expect(find.text('+10 XP'), findsOneWidget);
    expect(find.byKey(const Key('category-correct-answer')), findsOneWidget);
  });

  testWidgets('wrong skill answers consume one heart', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.spelling)),
    );
    await tester.pumpAndSettle();

    await _startLevelTest(tester);
    await tester.tap(find.byKey(const Key('category-answer-1')));
    await tester.pump();

    final submit = find.byKey(const Key('category-submit-button'));
    await tester.scrollUntilVisible(submit, 120);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(find.text('One heart used · 4 left'), findsOneWidget);
  });

  testWidgets('writing skill accepts an Amharic answer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.writing)),
    );
    await tester.pumpAndSettle();

    await _startLevelTest(tester);
    await tester.enterText(find.byKey(const Key('writing-input')), 'ሰላም');
    await tester.pump();
    await tester.tap(find.byKey(const Key('category-submit-button')));
    await tester.pump();

    expect(find.text('Nice work!'), findsOneWidget);
    expect(find.byKey(const Key('category-correct-answer')), findsOneWidget);
  });

  testWidgets('word building accepts ordered Amharic tiles', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.wordBuilding)),
    );
    await tester.pumpAndSettle();
    await _startLevelTest(tester);
    final firstTile = find.byKey(const Key('word-tile-1'));
    final secondTile = find.byKey(const Key('word-tile-0'));
    await tester.dragFrom(const Offset(400, 300), const Offset(0, -180));
    await tester.pumpAndSettle();

    await tester.tap(firstTile);
    await tester.pump();
    await tester.tap(secondTile);
    await tester.pump();
    await tester.tap(find.byKey(const Key('category-submit-button')));
    await tester.pump();

    expect(find.text('Nice work!'), findsOneWidget);
    expect(find.text('ደህና ነኝ'), findsOneWidget);
  });

  testWidgets('pronunciation skill has listen and confidence controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.pronunciation)),
    );
    await tester.pumpAndSettle();
    await _startLevelTest(tester);

    final playButton = find.byKey(const Key('pronunciation-play-button'));
    await tester.tap(playButton);
    await tester.pump();
    expect(find.text('Playing example'), findsOneWidget);

    await tester.tap(find.text('I can say it'));
    await tester.pump();
    expect(find.byKey(const Key('category-submit-button')), findsOneWidget);
  });

  testWidgets('passing a level unlocks the next level and final celebration', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _categoryHarness(categoryDefinitionFor(LearningCategory.spelling)),
    );
    await tester.pumpAndSettle();

    for (final answerIndex in <int>[0, 1]) {
      await _startLevelTest(tester);
      await tester.tap(find.byKey(ValueKey('category-answer-$answerIndex')));
      await tester.pump();
      await _tapCategoryAction(tester, 'category-submit-button');
      await _tapCategoryAction(tester, 'category-continue-button');
      expect(find.byKey(const Key('level-passed-title')), findsOneWidget);
      await _tapCategoryAction(tester, 'next-level-button');
      expect(
        find.textContaining('Level ${answerIndex + 2} of 3'),
        findsOneWidget,
      );
    }

    await _startLevelTest(tester);
    await tester.tap(find.byKey(const Key('category-answer-1')));
    await tester.pump();
    await _tapCategoryAction(tester, 'category-submit-button');
    await _tapCategoryAction(tester, 'category-continue-button');

    expect(find.byKey(const Key('category-completion-title')), findsOneWidget);
    expect(find.byKey(const Key('celebration-badge')), findsOneWidget);
  });
}

Widget _categoryHarness(CategoryDefinition definition) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true),
    builder: (context, child) {
      return Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (_) => CategoryLessonPage(definition: definition),
          ),
        ],
      );
    },
  );
}

Future<void> _startLevelTest(WidgetTester tester) async {
  final startButton = find.byKey(const Key('start-test-button'));
  await tester.scrollUntilVisible(startButton, 120);
  await tester.pumpAndSettle();
  await tester.tap(startButton);
  await tester.pumpAndSettle();
}

Future<void> _tapCategoryAction(WidgetTester tester, String key) async {
  final action = find.byKey(Key(key));
  await tester.scrollUntilVisible(action, 120);
  await tester.pumpAndSettle();
  await tester.tap(action);
  await tester.pumpAndSettle();
}

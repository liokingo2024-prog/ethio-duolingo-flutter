import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/lesson_data.dart';
import 'package:flutter_app/main.dart';

void main() {
  testWidgets('English home screen starts an Amharic lesson', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterApp());

    expect(find.text('Learn Amharic'), findsOneWidget);
    expect(find.text('English interface · Amharic lessons'), findsOneWidget);

    await tester.tap(find.byKey(const Key('start-lesson-button')));
    await tester.pumpAndSettle();

    expect(find.text('How do you say “Hello”?'), findsOneWidget);
    expect(find.text('Lesson 1 of 5'), findsOneWidget);
    expect(find.text('ሰላም'), findsOneWidget);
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

    expect(
      find.text('Daily goal complete · 1 lesson finished'),
      findsOneWidget,
    );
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
}

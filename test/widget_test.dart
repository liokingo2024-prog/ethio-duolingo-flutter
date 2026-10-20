import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/main.dart';

void main() {
  testWidgets('counter increments from zero', (WidgetTester tester) async {
    await tester.pumpWidget(const FlutterApp());

    expect(find.byKey(const Key('counter-value')), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('increment-button')));
    await tester.pump();

    expect(find.text('1'), findsOneWidget);
  });
}

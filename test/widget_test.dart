import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smarttask/main.dart';

void main() {
  testWidgets('shows the SmartTask daily dashboard', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());

    expect(find.text('SmartTask'), findsOneWidget);
    expect(find.text('Good morning, Alex'), findsOneWidget);
    expect(find.text('Today’s tasks'), findsOneWidget);
    expect(find.text('1 of 4 tasks done'), findsOneWidget);
  });

  testWidgets('completing a task updates daily progress', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());

    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();

    expect(find.text('2 of 4 tasks done'), findsOneWidget);
  });

  testWidgets('creates a task from the add task sheet', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());

    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Book a study room',
    );
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();

    expect(find.text('Your tasks'), findsOneWidget);
    expect(find.text('Book a study room'), findsOneWidget);
  });
}

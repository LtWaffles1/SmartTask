import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smarttask/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('starts with an empty SmartTask dashboard', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);

    expect(find.text('SmartTask'), findsOneWidget);
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);
    expect(find.text('Today’s tasks'), findsOneWidget);
    expect(find.text('0 of 0 tasks done'), findsOneWidget);
    expect(find.text('You’re all caught up!'), findsOneWidget);
  });

  testWidgets('shows task stats and points balance', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);

    await tester.tap(find.byKey(const ValueKey('nav-progress')));
    await tester.pumpAndSettle();

    expect(find.text('Total tasks'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('0 points'), findsOneWidget);
  });

  testWidgets('completing a task earns points and unlocks a theme', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    await _addTask(tester, 'Finish assignment');

    await tester.tap(find.byKey(const ValueKey('nav-today')));
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 tasks done'), findsOneWidget);
    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-progress')));
    await tester.pumpAndSettle();
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('10 points'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-store')));
    await tester.pumpAndSettle();
    expect(find.text('SmartTask store'), findsOneWidget);
    expect(find.text('10 points'), findsOneWidget);
    expect(find.text('Unlock · 10 pts'), findsOneWidget);
    final oceanButton = find.byKey(const ValueKey('store-action-Ocean'));
    await tester.ensureVisible(oceanButton);
    await tester.pumpAndSettle();
    await tester.tap(oceanButton);
    await tester.pumpAndSettle();

    expect(find.text('Unlock · 10 pts'), findsNothing);
    expect(find.text('Equipped'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('0 points'), findsOneWidget);
    expect(find.text('Equipped'), findsOneWidget);
  });

  testWidgets('does not award points again when a task is redone', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    await _addTask(tester, 'One-time reward');

    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark incomplete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-progress')));
    await tester.pumpAndSettle();
    expect(find.text('10 points'), findsOneWidget);
  });

  testWidgets('creates a task from the add task sheet', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    await _addTask(tester, 'Book a study room');

    expect(find.text('Your tasks'), findsOneWidget);
    expect(find.text('Book a study room'), findsOneWidget);
  });

  testWidgets('persists the local profile and supports sign out', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const SmartTaskApp());
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to SmartTask'), findsOneWidget);
  });
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const ValueKey('profile-name')),
    'Taylor Swift',
  );
  await tester.enterText(
    find.byKey(const ValueKey('profile-email')),
    'taylor@example.com',
  );
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

Future<void> _addTask(WidgetTester tester, String title) async {
  await tester.tap(find.text('New task'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).first, title);
  await tester.tap(find.text('Add task'));
  await tester.pumpAndSettle();
}

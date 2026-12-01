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

  testWidgets('persists the local profile and supports account switching', (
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
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to SmartTask'), findsOneWidget);
    final savedAccount = find.byKey(
      const ValueKey('saved-account-taylor@example.com'),
    );
    expect(savedAccount, findsOneWidget);
    await tester.tap(savedAccount);
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);
  });

  testWidgets('migrates an existing saved profile into account choices', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'smarttask.profile.name': 'Taylor Swift',
      'smarttask.profile.email': 'taylor@example.com',
    });

    await tester.pumpWidget(const SmartTaskApp());
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('saved-account-taylor@example.com')),
      findsOneWidget,
    );
  });

  testWidgets('lets me add and choose between saved accounts', (tester) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('saved-account-taylor@example.com')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Jordan Lee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-email')),
      'jordan@example.com',
    );
    final addAccountButton = find.text('Add account');
    await tester.ensureVisible(addAccountButton);
    await tester.pumpAndSettle();
    await tester.tap(addAccountButton);
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Jordan Lee'), findsOneWidget);

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
    final taylorAccount = find.byKey(
      const ValueKey('saved-account-taylor@example.com'),
    );
    await tester.ensureVisible(taylorAccount);
    await tester.pumpAndSettle();
    await tester.tap(taylorAccount);
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);
  });

  testWidgets('persists tasks, points, and purchased themes per profile', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    final homeScaffold = find.byKey(const ValueKey('home-scaffold'));
    final sageBackground = Theme.of(tester.element(homeScaffold))
        .scaffoldBackgroundColor;

    await _addTask(tester, 'Persisted task');
    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-store')));
    await tester.pumpAndSettle();
    final oceanButton = find.byKey(const ValueKey('store-action-Ocean'));
    await tester.ensureVisible(oceanButton);
    await tester.pumpAndSettle();
    await tester.tap(oceanButton);
    await tester.pumpAndSettle();

    final oceanBackground = Theme.of(tester.element(homeScaffold))
        .scaffoldBackgroundColor;
    expect(oceanBackground, isNot(sageBackground));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const SmartTaskApp());
    await tester.pumpAndSettle();

    expect(find.text('Good morning, Taylor Swift'), findsOneWidget);
    expect(find.text('Persisted task'), findsOneWidget);
    expect(
      Theme.of(tester.element(homeScaffold)).scaffoldBackgroundColor,
      oceanBackground,
    );

    await tester.tap(find.byKey(const ValueKey('nav-progress')));
    await tester.pumpAndSettle();
    expect(find.text('0 points'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-store')));
    await tester.pumpAndSettle();
    expect(find.text('Equipped'), findsOneWidget);
    expect(find.text('Unlock · 10 pts'), findsNothing);
  });

  testWidgets('toggles dark and light mode and restores the saved setting', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartTaskApp());
    await _signIn(tester);
    await _addTask(tester, 'Earn theme points');
    await tester.tap(find.byTooltip('Mark complete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-store')));
    await tester.pumpAndSettle();
    final oceanButton = find.byKey(const ValueKey('store-action-Ocean'));
    await tester.ensureVisible(oceanButton);
    await tester.pumpAndSettle();
    await tester.tap(oceanButton);
    await tester.pumpAndSettle();

    final homeScaffold = find.byKey(const ValueKey('home-scaffold'));
    expect(Theme.of(tester.element(homeScaffold)).brightness, Brightness.light);
    final lightBackground = Theme.of(tester.element(homeScaffold))
        .scaffoldBackgroundColor;

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use dark mode'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(homeScaffold)).brightness, Brightness.dark);
    expect(
      Theme.of(tester.element(homeScaffold)).scaffoldBackgroundColor,
      isNot(lightBackground),
    );
    final darkOceanBackground = Theme.of(tester.element(homeScaffold))
        .scaffoldBackgroundColor;

    final sageButton = find.byKey(const ValueKey('store-action-Sage'));
    await tester.ensureVisible(sageButton);
    await tester.pumpAndSettle();
    await tester.tap(sageButton);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(homeScaffold)).scaffoldBackgroundColor,
      isNot(darkOceanBackground),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const SmartTaskApp());
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(homeScaffold)).brightness, Brightness.dark);
    expect(
      Theme.of(tester.element(homeScaffold)).scaffoldBackgroundColor,
      isNot(darkOceanBackground),
    );

    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use light mode'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(homeScaffold)).brightness, Brightness.light);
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

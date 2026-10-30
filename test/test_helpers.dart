import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fearless_falcons/data/local_json_database.dart';
import 'package:fearless_falcons/main.dart';

late LocalJsonDatabase testDatabase;

void createTestDatabase() {
  testDatabase = LocalJsonDatabase.inMemory();
}

Future<void> pumpAppThroughSplash(WidgetTester tester) async {
  await tester.pumpWidget(FearlessFalconsApp(localDatabase: testDatabase));
  await pumpUntilSplashIsDismissed(tester);
}

Future<void> pumpUntilSplashIsDismissed(WidgetTester tester) async {
  for (var frame = 0;
      frame < 50 &&
          find
              .byKey(const ValueKey('startup-splash-artwork'))
              .evaluate()
              .isNotEmpty;
      frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Future<void> tapClubSection(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Open club menu'));
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(
          of: find.byType(Drawer),
          matching: find.text(label),
        )
        .last,
  );
  await tester.pumpAndSettle();
}

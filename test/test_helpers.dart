import 'package:flutter_test/flutter_test.dart';

import 'package:fearless_falcons/data/local_json_database.dart';
import 'package:fearless_falcons/main.dart';

late LocalJsonDatabase testDatabase;

void createTestDatabase() {
  testDatabase = LocalJsonDatabase.inMemory();
}

Future<void> pumpAppThroughSplash(WidgetTester tester) async {
  await tester.pumpWidget(FearlessFalconsApp(localDatabase: testDatabase));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

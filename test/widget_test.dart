import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fearless_falcons/club_data.dart';
import 'package:fearless_falcons/core/team_configuration.dart';
import 'test_helpers.dart';

void main() {
  setUp(() async {
    createTestDatabase();
    SharedPreferences.setMockInitialValues({
      'app_team_configuration': jsonEncode(
        TeamConfiguration.fromClubTeam(clubTeams.first).toStorageJson(),
      ),
    });
  });

  testWidgets('app loads the club dashboard', (tester) async {
    await pumpAppThroughSplash(tester);

    expect(find.text('FEARLESS FALCONS'), findsOneWidget);
    expect(find.text('The season so far'), findsOneWidget);
    expect(find.text('RIVERSIDE\nRANGERS'), findsOneWidget);
  });
}

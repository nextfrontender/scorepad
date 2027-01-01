import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fearless_falcons/club_data.dart';
import 'package:fearless_falcons/core/team_configuration.dart';
import 'package:fearless_falcons/screens/scoring_screen.dart';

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

  testWidgets('app opens directly to live scoring without club navigation', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    expect(find.text('Fearless Falcons Scorepad'), findsOneWidget);
    expect(find.byType(ScoringScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byTooltip('Open club menu'), findsNothing);
    expect(find.text('1 / 4'), findsOneWidget);
  });

  testWidgets('first launch goes straight to match setup', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await pumpAppThroughSplash(tester);

    expect(find.text('Set up your team'), findsNothing);
    expect(find.byType(ScoringScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('scoring-host-team')), findsOneWidget);
    expect(find.text('Match scoring'), findsOneWidget);
  });
}

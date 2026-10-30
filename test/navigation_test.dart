import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fearless_falcons/club_data.dart';
import 'package:fearless_falcons/core/team_configuration.dart';
import 'package:fearless_falcons/screens/scoring_screen.dart';
import 'package:fearless_falcons/screens/squad_screen.dart';
import 'package:fearless_falcons/screens/stats_screen.dart';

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

  testWidgets('club menu navigates sections without a bottom bar', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(SquadScreen), findsNothing);
    expect(find.byType(StatsScreen), findsNothing);

    await tapClubSection(tester, 'Teams');
    expect(find.byType(SquadScreen), findsOneWidget);

    await tapClubSection(tester, 'Stats');
    expect(find.byType(StatsScreen), findsOneWidget);

    await tapClubSection(tester, 'Score');
    expect(find.byType(ScoringScreen), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);
  });

  testWidgets('saved score tab migrates to the new navigation position', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_team_configuration': jsonEncode(
        TeamConfiguration.fromClubTeam(clubTeams.first).toStorageJson(),
      ),
      'selected_tab_index': 3,
      'selected_tab_layout_version': 2,
    });

    await pumpAppThroughSplash(tester);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Match scoring'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getInt('selected_tab_index'), 4);
    expect(preferences.getInt('selected_tab_layout_version'), 3);
  });
}

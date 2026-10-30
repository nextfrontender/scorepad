import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fearless_falcons/club_data.dart';
import 'package:fearless_falcons/club_theme.dart';
import 'package:fearless_falcons/core/team_configuration.dart';
import 'package:fearless_falcons/main.dart';
import 'package:fearless_falcons/screens/match_result_screen.dart';
import 'package:fearless_falcons/screens/scoring_screen.dart';
import 'package:fearless_falcons/widgets/club_widgets.dart';
import 'test_helpers.dart';

final _configuredTestTeam = jsonEncode(
  TeamConfiguration.fromClubTeam(clubTeams.first).toStorageJson(),
);

void main() {
  setUp(() async {
    createTestDatabase();
    SharedPreferences.setMockInitialValues({
      'app_team_configuration': _configuredTestTeam,
    });
  });

  testWidgets('home dashboard presents the next match and club overview', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    expect(find.text('FEARLESS FALCONS'), findsOneWidget);
    expect(find.text('The season so far'), findsOneWidget);
    expect(find.text('RIVERSIDE\nRANGERS'), findsOneWidget);
    expect(find.text('80.0%'), findsOneWidget);

    await tester.ensureVisible(find.text('Recent Matches'));
    expect(find.text('RESULT').first, findsOneWidget);
    expect(find.text('Fearless Falcons'), findsWidgets);
    expect(find.text('Westfield Warriors'), findsOneWidget);
    expect(find.text('162/7'), findsOneWidget);
    expect(find.text('148/9'), findsOneWidget);
    expect(find.text('Autumn League · Round 5'), findsOneWidget);
    expect(find.text('Falcon Ground · SAT, 03 OCT'), findsOneWidget);
    expect(find.text('Won by 14 runs'), findsOneWidget);

    await tester.tap(
        find.byKey(const ValueKey('recent-match-card-Westfield Warriors')));
    await tester.pumpAndSettle();
    expect(find.text('MATCH SCORECARD'), findsOneWidget);
    expect(find.text('INNINGS SCORES'), findsOneWidget);
    expect(find.text('MATCH DETAILS'), findsOneWidget);
    expect(find.text('SAT, 03 OCT · 10:30 AM'), findsOneWidget);
    expect(find.text('Falcon Ground'), findsOneWidget);
    expect(find.text('Autumn League · Round 5'), findsWidgets);
    expect(find.text('Won by 14 runs'), findsWidgets);
  });

  testWidgets('home app bar shows the team registered at startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_team_configuration': jsonEncode(
        TeamConfiguration(
          id: 'harbor-hawks',
          name: 'Harbor Hawks',
          shortName: 'HH',
          players: const [],
        ).toStorageJson(),
      ),
    });

    await pumpAppThroughSplash(tester);

    expect(find.text('Harbor Hawks'), findsOneWidget);
    final teamIcon = tester.widget<ClubTeamLogo>(
      find.byKey(const ValueKey('home-team-icon')),
    );
    expect(teamIcon.name, 'Harbor Hawks');
    expect(find.text('HH'), findsOneWidget);
  });

  testWidgets('match result shows both innings and match information', (
    tester,
  ) async {
    final fixture = ClubFixture(
      opponent: 'Riverside Rangers',
      venue: 'City Oval',
      date: 'SAT, 11 OCT',
      time: '10:30 AM',
      competition: 'Autumn League · Final',
      isHome: true,
      homeTeamName: 'Harbor Hawks',
      result: 'Won by 5 runs',
      falconsScore: '160/6',
      opponentScore: '155/9',
      manOfTheMatch: 'Mira Khan',
      inningsScorecards: const [
        MatchInningsScorecard(
          battingTeam: 'Harbor Hawks',
          bowlingTeam: 'Riverside Rangers',
          runs: 160,
          wickets: 6,
          balls: 120,
          oversLimit: 20,
          extras: 4,
          batters: [
            MatchBatterScore(
              name: 'Ayaan Rahman',
              runs: 62,
              balls: 40,
              fours: 7,
              sixes: 2,
              strikeRate: 155,
              status: 'not out',
            ),
          ],
          bowlers: [
            MatchBowlerScore(
              name: 'Imran Khan',
              balls: 24,
              runs: 31,
              wickets: 2,
            ),
          ],
        ),
        MatchInningsScorecard(
          battingTeam: 'Riverside Rangers',
          bowlingTeam: 'Harbor Hawks',
          runs: 155,
          wickets: 9,
          balls: 120,
          oversLimit: 20,
          extras: 5,
          batters: [
            MatchBatterScore(
              name: 'Zain Malik',
              runs: 48,
              balls: 36,
              fours: 4,
              sixes: 1,
              strikeRate: 133.3,
              status: 'caught',
            ),
          ],
          bowlers: [],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: MatchResultScreen(fixture: fixture)),
    );
    await tester.pumpAndSettle();

    expect(find.text('MATCH SCORECARD'), findsOneWidget);
    expect(find.text('INNINGS SCORES'), findsOneWidget);
    expect(find.text('Harbor Hawks · 1st innings'), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('Riverside Rangers · 2nd innings'), findsOneWidget);
    expect(find.text('Ayaan Rahman · not out'), findsOneWidget);
    expect(find.text('Zain Malik · caught'), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('PLAYER OF THE MATCH'), findsOneWidget);
    expect(find.text('Mira Khan'), findsOneWidget);
    expect(find.text('MATCH DETAILS'), findsOneWidget);
    expect(find.text('City Oval'), findsOneWidget);
    expect(find.text('Autumn League · Final'), findsOneWidget);
  });

  testWidgets('home quick match opens the first setup step', (tester) async {
    await pumpAppThroughSplash(tester);

    await tester.tap(find.text('Start quick match'));
    await tester.pumpAndSettle();

    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(find.text('Match setup'), findsOneWidget);
    expect(find.text('Continue to players'), findsOneWidget);
  });

  testWidgets('search and quick actions only appear on the home screen', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('Quick actions'), findsOneWidget);

    await tester.tap(find.text('Start quick match'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Search'), findsNothing);
    expect(find.byTooltip('Quick actions'), findsNothing);

    await tester.tap(find.byTooltip('Back to Home'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(find.byTooltip('Quick actions'), findsOneWidget);
  });

  testWidgets('live scorepad supports 3, 4, and 6 columns on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    LiveMatchSummary? updatedMatch;
    List<Widget> appBarActions = [];
    ScoringScreen buildScoringScreen(
      LiveMatchSummary? liveMatch,
      ValueChanged<List<Widget>> onAppBarActionsChanged,
    ) =>
        ScoringScreen(
          hostTeamId: selectedTeamId,
          liveMatch: liveMatch,
          onProgressChanged: (match) => updatedMatch = match,
          onMatchCompleted: (_) {},
          onViewAllMatches: () {},
          onVisitorTeamChanged: () {},
          onHostTeamConfigured: (_) async {},
          onAppBarActionsChanged: onAppBarActionsChanged,
        );

    Widget buildScoringHost(LiveMatchSummary? liveMatch) => MaterialApp(
          home: StatefulBuilder(
            builder: (context, updateHost) => Scaffold(
              appBar: AppBar(
                title: const Text('Score'),
                actions: appBarActions,
              ),
              body: buildScoringScreen(
                liveMatch,
                (actions) => updateHost(
                  () => appBarActions = actions,
                ),
              ),
            ),
          ),
        );

    await tester.pumpWidget(
      buildScoringHost(
        const LiveMatchSummary(
          title: 'Friendly Match',
          opponent: 'Riverside Rangers',
          homeTeam: 'Fearless Falcons',
          battingTeam: 'Fearless Falcons',
          bowlingTeam: 'Riverside Rangers',
          runs: 10,
          wickets: 1,
          balls: 12,
          overs: 20,
          venue: 'Falcon Ground',
          date: 'Today',
          time: '10:30 AM',
          competition: 'Friendly',
          isHome: true,
          scoringState: {'scorepadColumns': 4},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Friendly Match'), findsNothing);
    final scorecardAppBarAction = find.byKey(
      const ValueKey('live-scorecard-appbar-action'),
    );
    final matchOptions = find.byKey(const ValueKey('live-match-options'));
    expect(scorecardAppBarAction, findsOneWidget);
    expect(matchOptions, findsOneWidget);
    expect(tester.getTopLeft(scorecardAppBarAction).dy, lessThan(80));
    expect(tester.getTopLeft(matchOptions).dy, lessThan(80));

    final selector = find.byKey(const ValueKey('scorepad-column-selector'));
    await tester.ensureVisible(selector);
    final grid = find.byKey(const ValueKey('live-scorepad-grid'));
    for (final columns in [3, 4, 6]) {
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.text('$columns columns'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<PopupMenuButton<int>>(selector).tooltip,
        'Scoring layout: $columns columns',
      );
      expect(
        (tester.widget<GridView>(grid).gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        columns,
      );
      expect(updatedMatch?.scoringState?['scorepadColumns'], columns);
      final exception = tester.takeException();
      expect(exception, isNull, reason: '$exception');
    }

    await tester.pumpWidget(buildScoringHost(updatedMatch));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PopupMenuButton<int>>(selector).tooltip,
      'Scoring layout: 6 columns',
    );
  });

  testWidgets('home settings update and persist appearance preferences', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    await tester.tap(find.byKey(const ValueKey('home-settings-button')));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Color theme'), findsOneWidget);
    expect(find.text('Theme mode'), findsOneWidget);
    expect(find.text('Font style'), findsOneWidget);

    await tester.tap(find.text('Forest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('font-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Serif').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -480));
    await tester.pumpAndSettle();
    expect(find.text('Text size'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -480));
    await tester.pumpAndSettle();
    expect(find.text('App icon & splash screen'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    final appearance = jsonDecode(
      preferences.getString('app_appearance')!,
    ) as Map<String, dynamic>;
    expect(appearance['themeVariant'], 'forest');
    expect(appearance['themeMode'], 'dark');
    expect(appearance['font'], 'serif');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-settings-button')), findsOneWidget);
  });

  testWidgets('first launch shows splash then the team setup wizard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(FearlessFalconsApp(localDatabase: testDatabase));
    expect(
      find.byKey(const ValueKey('startup-splash-artwork')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('startup-progress-bar')), findsOneWidget);
    expect(find.textContaining('Developed by AR-Rony'), findsOneWidget);
    await tester.pumpAndSettle();

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Set up your team'), findsOneWidget);
    expect(find.text('STEP 1 OF 2'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('setup-choose-team-logo')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('home-settings-button')), findsNothing);
  });

  testWidgets('skipping setup opens scoring and saves the host team', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await pumpAppThroughSplash(tester);
    await tester.tap(find.byKey(const ValueKey('skip-team-setup')));
    await tester.pumpAndSettle();

    expect(find.text('Match scoring'), findsOneWidget);
    expect(find.byKey(const ValueKey('scoring-host-team')), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('app_team_setup_skipped'), isTrue);
    await tester.enterText(
      find.byKey(const ValueKey('scoring-host-team')),
      'Harbor Hawks',
    );
    await tester.ensureVisible(find.text('Choose opponent team'));
    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).last,
      'Riverside Rangers',
    );
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();

    final savedTeam = jsonDecode(
      preferences.getString('app_team_configuration')!,
    ) as Map<String, dynamic>;
    expect(savedTeam['team']['name'], 'Harbor Hawks');
    expect(savedTeam['team']['players'], isEmpty);
    expect(preferences.getBool('app_team_setup_skipped'), isNull);
    expect(find.text('Add players'), findsOneWidget);
  });

  testWidgets('team setup saves configuration and skips wizard on next launch',
      (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await pumpAppThroughSplash(tester);
    expect(
      find.byKey(const ValueKey('setup-choose-team-logo')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('setup-team-name')),
      'Harbor Hawks',
    );
    await tester.tap(find.text('Continue to squad'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('setup-player-name-0')),
      'Ayaan Rahman',
    );
    await tester.tap(find.text('Add player (1/18)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('setup-player-name-1')),
      'Mira Khan',
    );
    await tester.tap(find.text('Finish setup'));
    await tester.pumpAndSettle();

    final settingsButton = find.byKey(
      const ValueKey('home-settings-button'),
      skipOffstage: false,
    );
    expect(tester.widget<IconButton>(settingsButton).onPressed, isNotNull);
    expect(tester.getRect(settingsButton).isEmpty, isFalse);
    await tester.tap(settingsButton);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Set up your team'), findsNothing);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('app_team_configuration'), isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpAppThroughSplash(tester);
    final restoredSettingsButton = find.byKey(
      const ValueKey('home-settings-button'),
      skipOffstage: false,
    );
    expect(
      tester.widget<IconButton>(restoredSettingsButton).onPressed,
      isNotNull,
    );
    expect(tester.getRect(restoredSettingsButton).isEmpty, isFalse);
    expect(find.text('Set up your team'), findsNothing);
    expect(activeClubTeam.name, 'Harbor Hawks');
    expect(
      activeClubTeam.members.map((player) => player.name),
      containsAll(['Ayaan Rahman', 'Mira Khan']),
    );
  });

  test('team configuration preserves its selected logo', () {
    const logoData = 'data:image/jpeg;base64,dGVzdA==';
    final team = TeamConfiguration(
      id: 'logo-team',
      name: 'Logo Team',
      shortName: 'LT',
      logoUrl: logoData,
      players: const [],
    );

    final restored = TeamConfiguration.fromStorageJson(
      team.toStorageJson(),
    );

    expect(restored.logoUrl, logoData);
    expect(restored.toClubTeam().logoUrl, logoData);
  });

  testWidgets('app reload restores the selected page with a live match', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    final statsNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Stats',
    );
    await tester.tap(statsNav);
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    expect(preferences.getInt('selected_tab_index'), 3);
    await preferences.setString(
      'live_match_summary',
      jsonEncode(
        const LiveMatchSummary(
          title: 'Restart match',
          opponent: 'Riverside Rangers',
          homeTeam: 'Fearless Falcons',
          battingTeam: 'Fearless Falcons',
          bowlingTeam: 'Riverside Rangers',
          runs: 12,
          wickets: 1,
          balls: 8,
          overs: 20,
          venue: 'Falcon Ground',
          date: 'Today',
          time: '10:30 AM',
          competition: 'Friendly',
          isHome: true,
        ).toJson(),
      ),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpAppThroughSplash(tester);

    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3);
    expect(find.text('Run makers'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3);
  });

  testWidgets('over display counts six legal balls before rolling over', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    final previousSelectedTeamId = selectedTeamId;
    addTearDown(() {
      clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id));
      selectedTeamId = previousSelectedTeamId;
    });

    await pumpAppThroughSplash(tester);
    await tester.tap(find.text('Start quick match'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Practice Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();

    for (var playerNumber = 1; playerNumber <= 2; playerNumber++) {
      await tester.ensureVisible(find.text('Add player').last);
      await tester.tap(find.text('Add player').last);
      await tester.pumpAndSettle();
      final playerField = find
          .byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.labelText == 'Player $playerNumber name',
          )
          .last;
      await tester.ensureVisible(playerField);
      await tester.enterText(
        playerField,
        playerNumber == 1 ? 'Player List Bowler' : 'Second Player Bowler',
      );
      await tester.tap(find.byTooltip('Bowler').last);
      await tester.pumpAndSettle();
    }

    for (final step in ['Continue to toss', 'Continue to openers']) {
      await tester.ensureVisible(find.text(step));
      await tester.tap(find.text(step));
      await tester.pumpAndSettle();
    }

    final openingBowler = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening bowler name',
    );
    if (openingBowler.evaluate().isNotEmpty) {
      await tester.ensureVisible(openingBowler);
      await tester.enterText(openingBowler, 'Opponent Bowler');
    } else {
      final openingBowlerDropdown =
          find.byType(DropdownButtonFormField<String>).last;
      await tester.ensureVisible(openingBowlerDropdown);
      await tester.tap(openingBowlerDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Player List Bowler').last);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Start scoring'));
    await tester.tap(find.text('Start scoring'));
    await tester.pumpAndSettle();

    final firstBallMarker = tester.widget<Container>(
      find.byKey(const ValueKey('this-over-ball-0')),
    );
    expect(
      (firstBallMarker.decoration! as BoxDecoration).shape,
      BoxShape.circle,
    );
    expect(
      (firstBallMarker.decoration! as BoxDecoration).color,
      Colors.transparent,
    );

    for (var ballNumber = 1; ballNumber <= 6; ballNumber++) {
      final runs = ballNumber == 1
          ? '6'
          : ballNumber == 2
              ? '4'
              : '0';
      final runButton = find.text(runs).last;
      await tester.ensureVisible(runButton);
      await tester.tap(runButton);
      await tester.pumpAndSettle();
      if (ballNumber == 1 || ballNumber == 2) {
        final marker = tester.widget<Container>(
          find.byKey(ValueKey('this-over-ball-${ballNumber - 1}')),
        );
        expect(
          (marker.decoration! as BoxDecoration).color,
          ballNumber == 1
              ? ClubColors.green.withValues(alpha: 0.16)
              : ClubColors.gold.withValues(alpha: 0.22),
        );
      }
      if (ballNumber < 6) {
        expect(find.text('OVR 0.$ballNumber / 20'), findsOneWidget);
      }
    }

    expect(find.text('OVR 0.6 / 20'), findsOneWidget);
    expect(find.text('Player: Second Player Bowler'), findsOneWidget);
    await tester.tap(find.text('Player: Second Player Bowler'));
    await tester.pumpAndSettle();
    expect(
      find.text('Player List Bowler · 0.6 overs · just bowled'),
      findsOneWidget,
    );
    expect(find.text('Add new bowler...'), findsOneWidget);
    await tester.tap(find.text('Player: Second Player Bowler').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start next over'));
    await tester.pumpAndSettle();

    for (var ballNumber = 1; ballNumber <= 6; ballNumber++) {
      final zeroRunButton = find.text('0').last;
      await tester.ensureVisible(zeroRunButton);
      await tester.tap(zeroRunButton);
      await tester.pumpAndSettle();
    }
    expect(find.text('OVR 1.6 / 20'), findsOneWidget);
    expect(find.text('Player List Bowler · 0.6 overs'), findsOneWidget);
    await tester.tap(find.text('Player List Bowler · 0.6 overs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add new bowler...'));
    await tester.pumpAndSettle();
    final newNextBowler = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'New bowler name',
    );
    await tester.enterText(newNextBowler, 'Third Player Bowler');
    await tester.tap(find.text('Start next over'));
    await tester.pumpAndSettle();

    for (var ballNumber = 1; ballNumber <= 6; ballNumber++) {
      final zeroRunButton = find.text('0').last;
      await tester.ensureVisible(zeroRunButton);
      await tester.tap(zeroRunButton);
      await tester.pumpAndSettle();
    }
    expect(find.text('OVR 2.6 / 20'), findsOneWidget);
    expect(find.text('Player List Bowler · 0.6 overs'), findsOneWidget);
    await tester.tap(find.text('Start next over'));
    await tester.pumpAndSettle();

    final zeroRunButton = find.text('0').last;
    await tester.ensureVisible(zeroRunButton);
    await tester.tap(zeroRunButton);
    await tester.pumpAndSettle();
    expect(find.text('OVR 3.1 / 20'), findsOneWidget);
  });

  testWidgets('wicket button opens details and runs are run-out only', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    final previousSelectedTeamId = selectedTeamId;
    addTearDown(() {
      clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id));
      selectedTeamId = previousSelectedTeamId;
    });

    await pumpAppThroughSplash(tester);

    await tester.tap(find.text('Start quick match'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Practice Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to toss'));
    await tester.tap(find.text('Continue to toss'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to openers'));
    await tester.tap(find.text('Continue to openers'));
    await tester.pumpAndSettle();

    final openingBowler = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening bowler name',
    );
    await tester.ensureVisible(openingBowler);
    await tester.enterText(openingBowler, 'Opponent Bowler');
    await tester.ensureVisible(find.text('Start scoring'));
    await tester.tap(find.text('Start scoring'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('W').last);
    await tester.tap(find.text('W').last);
    await tester.pumpAndSettle();

    expect(find.text('Wicket details'), findsOneWidget);
    expect(find.text('0/0'), findsOneWidget);

    Finder runsCompletedField() => find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Runs completed (optional)',
        );

    expect(runsCompletedField(), findsNothing);
    await tester.tap(find.text('Run out'));
    await tester.pumpAndSettle();
    expect(runsCompletedField(), findsOneWidget);

    await tester.tap(find.text('Bowled'));
    await tester.pumpAndSettle();
    expect(runsCompletedField(), findsNothing);
    await tester.tap(find.text('Save wicket'));
    await tester.pumpAndSettle();
    expect(find.text('0/1'), findsOneWidget);
    final wicketMarker = tester.widget<Container>(
      find.byKey(const ValueKey('this-over-ball-0')),
    );
    expect(
      (wicketMarker.decoration! as BoxDecoration).color,
      ClubColors.red.withValues(alpha: 0.14),
    );
  });

  testWidgets('score screen all-matches button opens matches', (tester) async {
    await pumpAppThroughSplash(tester);

    final scoreNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Score',
    );
    await tester.tap(scoreNav);
    await tester.pumpAndSettle();

    final viewAllMatches = find.byTooltip('View all matches');
    expect(viewAllMatches, findsOneWidget);
    await tester.tap(viewAllMatches);
    await tester.pumpAndSettle();

    expect(find.text('Matches'), findsOneWidget);
  });

  testWidgets('score setup supports custom cricket series lengths', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    final scoreNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Score',
    );
    await tester.tap(scoreNav);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Series'));
    await tester.pumpAndSettle();

    expect(find.text('Tournament'), findsNothing);
    expect(find.text('3 matches'), findsOneWidget);
    expect(find.text('5 matches'), findsOneWidget);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    final customLengthField =
        find.widgetWithText(TextField, 'Number of matches');
    expect(customLengthField, findsOneWidget);
    await tester.enterText(customLengthField, '7');
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('matches series setup opens a host and visitor match setup', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    final previousSelectedTeamId = selectedTeamId;
    addTearDown(
      () {
        clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id));
        selectedTeamId = previousSelectedTeamId;
      },
    );

    await pumpAppThroughSplash(tester);

    final fixturesNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Matches',
    );
    await tester.tap(fixturesNav);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add series'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Series name'),
      'City Cup',
    );
    await tester.tap(find.text('Create series'));
    await tester.pumpAndSettle();

    expect(find.text('City Cup'), findsWidgets);
    await tester.ensureVisible(find.text('Set up'));
    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();

    expect(find.text('City Cup'), findsWidgets);
    expect(find.text('Match 1 of 3'), findsOneWidget);
    expect(find.text('Host team · Your club'), findsOneWidget);
    expect(find.text('Fearless Falcons'), findsWidgets);
    expect(find.text('Visitor team'), findsOneWidget);
    expect(find.text('Team 1'), findsNothing);

    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'City Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();
    expect(find.text('City Lions'), findsWidgets);

    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('City Lions · 0 players'));
    await tester.tap(find.text('Add player').last);
    await tester.pumpAndSettle();
    final visitorPlayerField = find
        .byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Player 1 name',
        )
        .last;
    await tester.ensureVisible(visitorPlayerField);
    await tester.enterText(visitorPlayerField, 'Lions Batter');
    await tester.ensureVisible(find.text('Continue to toss'));
    await tester.tap(find.text('Continue to toss'));
    await tester.pumpAndSettle();
    expect(
      clubTeams
          .singleWhere((team) => team.name == 'City Lions')
          .members
          .map((player) => player.name),
      contains('Lions Batter'),
    );

    final teamsNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Teams',
    );
    await tester.tap(teamsNav);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('City Lions').first);
    await tester.tap(find.text('City Lions').first);
    await tester.pumpAndSettle();
    expect(find.text('City Lions'), findsWidgets);
    expect(find.text('Lions Batter'), findsOneWidget);
  });

  testWidgets('series advances to the next match after a result', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);

    final fixturesNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Matches',
    );
    await tester.tap(fixturesNav);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riverside Rangers').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start scoring from fixture'));
    await tester.tap(find.text('Start scoring from fixture'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Series'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Number of matches'),
      '2',
    );
    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to toss'));
    await tester.tap(find.text('Continue to toss'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to openers'));
    await tester.tap(find.text('Continue to openers'));
    await tester.pumpAndSettle();

    final openingBowler = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening bowler name',
    );
    await tester.ensureVisible(openingBowler);
    await tester.enterText(openingBowler, 'Opponent Bowler');
    await tester.ensureVisible(find.text('Start scoring'));
    await tester.tap(find.text('Start scoring'));
    await tester.pumpAndSettle();
    expect(find.text('Cricket Series - Match 1'), findsOneWidget);

    final matchOptions = find.byTooltip('Match options');
    await tester.ensureVisible(matchOptions);
    await tester.tap(matchOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('End innings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End innings'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Opening batter',
      ),
      'Chase Batter One',
    );
    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Non-striker',
      ),
      'Chase Batter Two',
    );
    await tester.ensureVisible(find.text('Start second innings'));
    await tester.tap(find.text('Start second innings'));
    await tester.pumpAndSettle();

    final oneRunButton = find.text('1').last;
    await tester.ensureVisible(oneRunButton);
    await tester.tap(oneRunButton);
    await tester.pumpAndSettle();
    expect(find.textContaining('Congratulations,'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Man of the match'), findsOneWidget);
    await tester.tap(find.text('Save award'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('latest-result-card')));
    await tester.pumpAndSettle();
    expect(find.text('INNINGS SCORES'), findsOneWidget);
    expect(find.textContaining('1st innings'), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('2nd innings'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-score')));
    await tester.pumpAndSettle();

    expect(find.text('Series match complete'), findsOneWidget);
    expect(find.text('Series match 1 of 2 complete'), findsOneWidget);
    expect(find.text('MAN OF THE MATCH'), findsOneWidget);

    await tester.tap(find.text('Set up match 2 of 2'));
    await tester.pumpAndSettle();
    expect(find.text('Series match 2 of 2'), findsOneWidget);
    expect(find.text('Fearless Falcons'), findsWidgets);
    expect(find.text('Riverside Rangers'), findsWidgets);
    expect(find.text('Tournament'), findsNothing);
  });

  testWidgets('squad can be searched and player profiles opened', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    final teamsNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Teams',
    );
    await tester.tap(teamsNav);
    await tester.pumpAndSettle();
    expect(find.text('Teams').first, findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Zain');
    await tester.pumpAndSettle();
    expect(find.text('Zain Malik'), findsOneWidget);
    expect(find.text('Arjun Rahman'), findsNothing);

    await tester.tap(find.text('Zain Malik'));
    await tester.pumpAndSettle();
    expect(find.textContaining('top-order batter'), findsOneWidget);
  });

  testWidgets('fixtures and stats controls switch their selected content', (
    tester,
  ) async {
    await pumpAppThroughSplash(tester);

    final fixturesNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Matches',
    );
    await tester.tap(fixturesNav);
    await tester.pumpAndSettle();
    expect(find.text('Riverside Rangers'), findsOneWidget);
    await tester.tap(find.text('Results'));
    await tester.pumpAndSettle();
    expect(find.text('Westfield Warriors'), findsOneWidget);

    final statsNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Stats',
    );
    await tester.tap(statsNav);
    await tester.pumpAndSettle();
    expect(find.text('Run makers'), findsOneWidget);
    await tester.tap(find.text('Bowling'));
    await tester.pumpAndSettle();
    expect(find.text('Wicket takers'), findsOneWidget);
    expect(find.text('17 wkts'), findsOneWidget);
    expect(find.text('4 WINS  ·  5 MATCHES'), findsOneWidget);

    await tester.ensureVisible(find.text('Imran Khan'));
    await tester.tap(find.text('Imran Khan'));
    await tester.pumpAndSettle();
    expect(find.text('STRIKE RATE'), findsOneWidget);
    expect(find.textContaining('skilful new-ball bowler'), findsOneWidget);
  });

  testWidgets('player role icons replace the role dropdown', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);

    final scoreNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Score',
    );
    await tester.tap(scoreNav);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Practice Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    expect(find.text('Add players'), findsOneWidget);

    await tester.ensureVisible(find.text('Add players'));

    expect(find.byTooltip('Batter'), findsWidgets);
    expect(find.byTooltip('Bowler'), findsWidgets);
    expect(find.byTooltip('Wicket-keeper'), findsWidgets);
    expect(find.byTooltip('All-rounder'), findsWidgets);
    expect(find.text('Role'), findsNothing);
  });

  testWidgets('friendly setup can add a team from the team picker', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);
    final scoreNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Score',
    );
    await tester.tap(scoreNav);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Practice Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();

    expect(find.text('Practice Lions'), findsOneWidget);
    expect(find.text('Host team · Your club'), findsOneWidget);
    expect(find.text('Visitor team'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a player adds the next field after one second', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);
    await tester.tap(find.text('Start quick match'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add visitor team'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Practice Lions');
    await tester.tap(find.text('Add team').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Practice Lions · 0 players'));
    await tester.tap(find.text('Add player').last);
    await tester.pumpAndSettle();

    final playerOneField = find
        .byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Player 1 name',
        )
        .last;
    await tester.ensureVisible(playerOneField);
    await tester.enterText(playerOneField, 'Practice Batter');
    await tester.pump(const Duration(milliseconds: 999));
    expect(find.text('Practice Lions · 1 players'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Practice Lions · 2 players'), findsOneWidget);
    expect(
      find
          .byWidgetPredicate(
            (widget) =>
                widget is TextField &&
                widget.decoration?.labelText == 'Player 2 name',
          )
          .evaluate(),
      hasLength(2),
    );
  });

  testWidgets('continue scoring preserves the active batter and bowler', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);

    final fixturesNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Matches',
    );
    await tester.tap(fixturesNav);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riverside Rangers').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start scoring from fixture'));
    await tester.tap(find.text('Start scoring from fixture'));
    await tester.pumpAndSettle();

    for (final step in [
      'Continue to players',
      'Continue to toss',
      'Continue to openers',
    ]) {
      await tester.ensureVisible(find.text(step));
      await tester.tap(find.text(step));
      await tester.pumpAndSettle();
    }

    const openingBowlerName = 'Resume Bowler';
    final openingBowlerField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening bowler name',
    );
    if (openingBowlerField.evaluate().isNotEmpty) {
      await tester.ensureVisible(openingBowlerField);
      await tester.enterText(openingBowlerField, openingBowlerName);
    } else {
      await tester.ensureVisible(find.text('Opening bowler'));
      final openingBowlerDropdown =
          find.byType(DropdownButtonFormField<String>).last;
      await tester.tap(openingBowlerDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opponent Bowler').last);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Start scoring'));
    await tester.tap(find.text('Start scoring'));
    await tester.pumpAndSettle();

    final oneRunButton = find.text('1').last;
    await tester.ensureVisible(oneRunButton);
    await tester.tap(oneRunButton);
    await tester.pumpAndSettle();
    final activeBatter =
        tester.widget<Text>(find.textContaining('*').first).data!;

    final homeNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Home',
    );
    await tester.tap(homeNav);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue scoring'));
    await tester.pumpAndSettle();

    expect(find.text('Live scoring'), findsOneWidget);
    expect(find.text(activeBatter), findsOneWidget);
    expect(find.text(openingBowlerName), findsOneWidget);
    expect(find.text('1/0'), findsOneWidget);
    expect(find.text('OVR 0.1 / 20'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('live_match_summary'), isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpAppThroughSplash(tester);
    await tester.tap(find.text('Continue scoring'));
    await tester.pumpAndSettle();

    expect(find.text('Live scoring'), findsOneWidget);
    expect(find.text(activeBatter), findsOneWidget);
    expect(find.text(openingBowlerName), findsOneWidget);
    expect(find.text('1/0'), findsOneWidget);
    expect(find.text('OVR 0.1 / 20'), findsOneWidget);

    final matchOptions = find.byKey(const ValueKey('live-match-options'));
    await tester.ensureVisible(matchOptions);
    await tester.tap(matchOptions);
    await tester.pumpAndSettle();
    expect(find.text('Pause match'), findsOneWidget);
    expect(find.text('End match'), findsOneWidget);
    expect(find.text('Abandon match'), findsOneWidget);
    await tester.tap(find.text('Pause match'));
    await tester.pumpAndSettle();
    expect(find.text('MATCH PAUSED'), findsOneWidget);
    expect(
      tester
          .widget<AbsorbPointer>(
            find.byKey(const ValueKey('live-scorepad-inputs')),
          )
          .absorbing,
      isTrue,
    );

    await tester.ensureVisible(matchOptions);
    await tester.tap(matchOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume match'));
    await tester.pumpAndSettle();
    expect(find.text('MATCH PAUSED'), findsNothing);
    expect(
      tester
          .widget<AbsorbPointer>(
            find.byKey(const ValueKey('live-scorepad-inputs')),
          )
          .absorbing,
      isFalse,
    );

    await tester.ensureVisible(matchOptions);
    await tester.tap(matchOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandon match'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abandon match').last);
    await tester.pumpAndSettle();
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    await preferences.reload();
    expect(preferences.getString('live_match_summary'), isNull);
  });

  testWidgets('fixture scoring appears live on home when a match is started', (
    tester,
  ) async {
    final existingTeamIds = clubTeams.map((team) => team.id).toSet();
    addTearDown(
      () => clubTeams.removeWhere((team) => !existingTeamIds.contains(team.id)),
    );

    await pumpAppThroughSplash(tester);

    final fixturesNav2 = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Matches',
    );
    await tester.tap(fixturesNav2);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riverside Rangers').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start scoring from fixture'));
    await tester.tap(find.text('Start scoring from fixture'));
    await tester.pumpAndSettle();

    expect(find.text('Fearless Falcons'), findsWidgets);
    expect(find.text('Riverside Rangers'), findsWidgets);
    expect(find.text('Opponent team'), findsNothing);
    expect(find.text('Your team name'), findsNothing);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(find.text('Match setup'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue to players'));
    await tester.tap(find.text('Continue to players'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    expect(find.text('Add players'), findsOneWidget);
    expect(find.text('Select captain'), findsWidgets);

    await tester.ensureVisible(find.text('Continue to toss'));
    await tester.tap(find.text('Continue to toss'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    expect(find.text('Go for toss'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue to openers'));
    await tester.tap(find.text('Continue to openers'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    expect(find.text('Add batter and bowler'), findsOneWidget);
    final openingBowlerField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening bowler name',
    );
    if (openingBowlerField.evaluate().isNotEmpty) {
      await tester.ensureVisible(openingBowlerField);
      await tester.enterText(openingBowlerField, 'Opponent Bowler');
    } else {
      await tester.ensureVisible(find.text('Opening bowler'));
      await tester.tap(find.text('Opening bowler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opponent Bowler').last);
      await tester.pumpAndSettle();
    }
    expect(find.text('Add a player name'), findsNothing);
    await tester.ensureVisible(find.text('Start scoring'));
    await tester.tap(find.text('Start scoring'));
    await tester.pumpAndSettle();

    final homeNav = find.byWidgetPredicate(
      (widget) => widget is NavigationDestination && widget.label == 'Home',
    );
    await tester.tap(homeNav);
    await tester.pumpAndSettle();
    expect(find.text('LIVE NOW'), findsOneWidget);
    expect(find.text('Continue scoring'), findsOneWidget);
    expect(find.text('Start quick match'), findsNothing);

    await tester.tap(find.text('Continue scoring'));
    await tester.pumpAndSettle();
    expect(find.text('Quick scoring'), findsOneWidget);
    expect(find.text('Friendly Match'), findsNothing);
    expect(find.byTooltip('View full scorecard'), findsOneWidget);
    expect(find.byTooltip('Match options'), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    await tester.ensureVisible(find.text('WD'));
    await tester.tap(find.text('WD'));
    await tester.pumpAndSettle();
    expect(find.textContaining('selected · tap a run value'), findsNothing);
    expect(find.text('Add wide runs'), findsNothing);
    await tester.tap(find.text('2').last);
    await tester.pumpAndSettle();
    expect(find.text('Quick scoring'), findsOneWidget);
    expect(find.text('3/0'), findsOneWidget);
    expect(find.text('2WD'), findsOneWidget);

    Future<void> scoreExtra(String type, String runs) async {
      await tester.tap(find.text(type).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(runs).last);
      await tester.pumpAndSettle();
    }

    await scoreExtra('Bye', '1');
    expect(find.text('4/0'), findsOneWidget);
    expect(find.text('1B'), findsOneWidget);
    await scoreExtra('LB', '1');
    expect(find.text('5/0'), findsOneWidget);
    expect(find.text('1LB'), findsOneWidget);
    await scoreExtra('NB', '0');
    expect(find.text('6/0'), findsOneWidget);
    expect(find.text('0NB'), findsOneWidget);
    await scoreExtra('WD', '0');
    expect(find.text('7/0'), findsOneWidget);
    expect(find.text('0WD'), findsOneWidget);
    expect(find.text('OVR 0.2 / 20'), findsOneWidget);

    final scorecardButton = find.byTooltip('View full scorecard');
    await tester.ensureVisible(scorecardButton);
    await tester.tap(scorecardButton);
    await tester.pumpAndSettle();
    expect(find.text('FULL SCORECARD'), findsOneWidget);
    expect(find.text('Fearless Falcons · 1st innings'), findsOneWidget);
    expect(find.text('Batting'), findsOneWidget);
    expect(find.text('Bowling · Riverside Rangers'), findsOneWidget);
    expect(find.text('Extras'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    await tester.tap(find.byTooltip('Close scorecard'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Out'));
    await tester.tap(find.text('Out'));
    await tester.pumpAndSettle();
    final newBatterField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Next batter',
    );
    expect(newBatterField, findsNothing);
    final replacementSelector = find
        .byWidgetPredicate(
          (widget) =>
              widget is DropdownButtonFormField<String> &&
              widget.decoration.labelText == 'Select from squad',
        )
        .last;
    final replacement = tester
        .widget<DropdownButtonFormField<String>>(replacementSelector)
        .initialValue!;
    await tester.tap(find.text('Save wicket'));
    await tester.pumpAndSettle();

    expect(find.text('7/1'), findsOneWidget);
    expect(find.text(replacement), findsOneWidget);

    final matchOptions = find.byTooltip('Match options');
    await tester.ensureVisible(matchOptions);
    await tester.tap(matchOptions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('End innings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End innings'));
    await tester.pumpAndSettle();

    final chaseBatterOne = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Opening batter',
    );
    final chaseBatterTwo = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Non-striker',
    );
    await tester.enterText(chaseBatterOne, 'Chase Batter One');
    await tester.enterText(chaseBatterTwo, 'Chase Batter Two');
    await tester.ensureVisible(find.text('Start second innings'));
    await tester.tap(find.text('Start second innings'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter two different batters and an opening bowler.'),
      findsNothing,
    );
    expect(find.text('SECOND INNINGS'), findsOneWidget);

    await tester.ensureVisible(scorecardButton);
    await tester.tap(scorecardButton);
    await tester.pumpAndSettle();
    expect(find.text('FULL SCORECARD'), findsOneWidget);
    expect(find.text('Fearless Falcons · 1st innings'), findsOneWidget);
    final inningsList = find.byType(ListView).last;
    await tester.scrollUntilVisible(
      find.textContaining('2nd innings'),
      250,
      scrollable: find
          .descendant(
            of: inningsList,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('2nd innings'), findsOneWidget);
    expect(find.text('7/1'), findsOneWidget);
    expect(find.text('Chase Batter One'), findsOneWidget);
    await tester.tap(find.byTooltip('Close scorecard'));
    expect(tester.takeException(), isNull);
  });
}

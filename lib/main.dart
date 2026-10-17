import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'club_data.dart';
import 'club_theme.dart';
import 'core/app_config.dart';
import 'screens/fixtures_screen.dart';
import 'screens/home_screen.dart';
import 'screens/scoring_screen.dart';
import 'screens/squad_screen.dart';
import 'screens/stats_screen.dart';

enum AppEnvironment { development, staging, production }

class AppRuntimeConfig {
  const AppRuntimeConfig._();

  static AppEnvironment environment = AppEnvironment.production;

  static bool get isProduction => environment == AppEnvironment.production;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.initializeSupabase();
  runApp(const FearlessFalconsApp());
}

class FearlessFalconsApp extends StatelessWidget {
  const FearlessFalconsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fearless Falcons',
      debugShowCheckedModeBanner: false,
      theme: buildClubTheme(),
      home: const ClubShell(),
    );
  }
}

class ClubShell extends StatefulWidget {
  const ClubShell({super.key});

  @override
  State<ClubShell> createState() => _ClubShellState();
}

class _ClubShellState extends State<ClubShell> with WidgetsBindingObserver {
  static const String _liveMatchStorageKey = 'live_match_summary';
  static const String _selectedTabStorageKey = 'selected_tab_index';

  int _selectedIndex = 0;
  LiveMatchSummary? _liveMatch;
  final List<ClubFixture> _addedFixtures = <ClubFixture>[];
  final List<ClubFixture> _matchResults = <ClubFixture>[];
  final Set<String> _completedFixtureKeys = <String>{};
  final List<ClubSeries> _series = <ClubSeries>[];
  ClubFixture? _fixtureToScore;
  ClubSeries? _seriesToSetup;
  ClubFixture? _latestResult;
  int _quickMatchRequest = 0;
  int _seriesSetupRequest = 0;
  int _teamRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreLiveMatch(restoreSelectedTab: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restoreLiveMatch();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _restoreLiveMatch({bool restoreSelectedTab = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final rawValue = prefs.getString(_liveMatchStorageKey);
    if (!mounted) return;

    LiveMatchSummary? restoredMatch;
    var invalidMatch = false;
    if (rawValue != null && rawValue.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawValue);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Invalid live match payload');
        }
        restoredMatch = LiveMatchSummary.fromJson(decoded);
      } catch (_) {
        invalidMatch = true;
      }
    }

    if (invalidMatch) await prefs.remove(_liveMatchStorageKey);
    if (!mounted) return;
    setState(() {
      _liveMatch = restoredMatch;
      if (restoreSelectedTab) {
        final savedTab = prefs.getInt(_selectedTabStorageKey);
        if (savedTab != null && savedTab >= 0 && savedTab < 5) {
          _selectedIndex = savedTab;
        }
      }
    });
  }

  Future<void> _persistLiveMatch() async {
    final prefs = await SharedPreferences.getInstance();
    if (_liveMatch == null) {
      await prefs.remove(_liveMatchStorageKey);
      return;
    }
    await prefs.setString(
      _liveMatchStorageKey,
      jsonEncode(_liveMatch!.toJson()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onNavigate: _selectTab,
              onContinueScoring: _continueScoring,
              onStartScoring: _startScoringFromFixture,
              onStartQuickMatch: _startQuickMatch,
              nextFixture: _nextFixture,
              liveMatch: _liveMatch,
              latestResult: _latestResult,
              recentMatches: [..._matchResults, ...recentFixtures],
            ),
            SquadScreen(
              key: ValueKey(_teamRevision),
              onTeamSelected: (_) => _refreshTeams(),
            ),
            FixturesScreen(
              upcoming: [
                ..._addedFixtures,
                ...upcomingFixtures.where(
                  (fixture) => !_completedFixtureKeys.contains(
                    _fixtureKey(fixture),
                  ),
                ),
              ],
              results: [..._matchResults, ...recentFixtures],
              liveMatch: _liveMatch,
              onCreateFixture: _addFixture,
              series: _series,
              onCreateSeries: _addSeries,
              onSelectSeries: _selectSeries,
              onStartScoring: _startScoringFromFixture,
            ),
            const StatsScreen(),
            ScoringScreen(
              fixtureToScore: _fixtureToScore,
              seriesToSetup: _seriesToSetup,
              seriesSetupRequest: _seriesSetupRequest,
              liveMatch: _liveMatch,
              quickMatchRequest: _quickMatchRequest,
              onProgressChanged: _updateLiveMatch,
              onMatchCompleted: _completeMatch,
              onViewAllMatches: () => _selectTab(2),
              onVisitorTeamChanged: _refreshTeams,
              hostTeamId: selectedTeamId,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            key: ValueKey('nav-home'),
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            key: ValueKey('nav-squad'),
            icon: Icon(Icons.groups_2_outlined),
            selectedIcon: Icon(Icons.groups_2_rounded),
            label: 'Teams',
          ),
          NavigationDestination(
            key: ValueKey('nav-fixtures'),
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Fixtures',
          ),
          NavigationDestination(
            key: ValueKey('nav-stats'),
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Stats',
          ),
          NavigationDestination(
            key: ValueKey('nav-score'),
            icon: Icon(Icons.sports_cricket_rounded),
            selectedIcon: Icon(Icons.sports_cricket_rounded),
            label: 'Score',
          ),
        ],
      ),
    );
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
    _persistSelectedTab(index);
  }

  Future<void> _persistSelectedTab(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_selectedTabStorageKey, index);
  }

  void _continueScoring() {
    setState(() {
      _selectedIndex = 4;
    });
    _persistSelectedTab(4);
  }

  void _startQuickMatch() {
    if (_liveMatch != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Finish the current live match before starting another.',
            ),
          ),
        );
      return;
    }

    setState(() {
      _fixtureToScore = null;
      _seriesToSetup = null;
      _quickMatchRequest++;
      _selectedIndex = 4;
    });
    _persistSelectedTab(4);
  }

  void _updateLiveMatch(LiveMatchSummary? match) {
    setState(() => _liveMatch = match);
    _persistLiveMatch();
  }

  void _addFixture(ClubFixture fixture) {
    setState(() => _addedFixtures.insert(0, fixture));
  }

  void _addSeries(ClubSeries series) {
    setState(() => _series.insert(0, series));
  }

  void _refreshTeams() {
    setState(() => _teamRevision++);
  }

  void _selectSeries(ClubSeries series) {
    if (_liveMatch != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content:
                Text('Finish the current live match before starting a series.'),
          ),
        );
      return;
    }
    setState(() {
      _seriesToSetup = series;
      _seriesSetupRequest++;
      _fixtureToScore = null;
      _selectedIndex = 4;
    });
    _persistSelectedTab(4);
  }

  void _startScoringFromFixture(ClubFixture fixture) {
    if (_liveMatch != null) {
      if (_fixtureKey(fixture) !=
          '${_liveMatch!.opponent}|${_liveMatch!.date}|${_liveMatch!.time}') {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                  'Finish the current live match before starting another.'),
            ),
          );
        return;
      }
      _selectTab(4);
      return;
    }
    final visitorName = fixture.opponent.trim();
    if (!clubTeams.any(
      (team) => team.name.trim().toLowerCase() == visitorName.toLowerCase(),
    )) {
      clubTeams.add(
        ClubTeam(
          id: 'visitor-${DateTime.now().microsecondsSinceEpoch}',
          name: visitorName,
        ),
      );
    }
    setState(() {
      _teamRevision++;
      _fixtureToScore = fixture;
      _seriesToSetup = null;
      _selectedIndex = 4;
    });
    _persistSelectedTab(4);
  }

  void _completeMatch(ClubFixture fixture) {
    setState(() {
      if (_fixtureToScore != null) {
        _completedFixtureKeys.add(_fixtureKey(_fixtureToScore!));
        _addedFixtures.remove(_fixtureToScore);
      }
      _matchResults.insert(0, fixture);
      _latestResult = fixture;
      _fixtureToScore = null;
      _liveMatch = null;
    });
    _persistLiveMatch();
  }

  ClubFixture get _nextFixture => _addedFixtures.isNotEmpty
      ? _addedFixtures.first
      : upcomingFixtures.firstWhere(
          (fixture) => !_completedFixtureKeys.contains(_fixtureKey(fixture)),
          orElse: () => upcomingFixtures.last,
        );

  String _fixtureKey(ClubFixture fixture) =>
      '${fixture.opponent}|${fixture.date}|${fixture.time}';
}

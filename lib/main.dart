import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'club_data.dart';
import 'club_theme.dart';
import 'core/app_appearance.dart';
import 'core/app_config.dart';
import 'core/team_configuration.dart';
import 'data/local_json_database.dart';
import 'screens/club_actions_screen.dart';
import 'screens/fixtures_screen.dart';
import 'screens/home_screen.dart';
import 'screens/match_result_screen.dart';
import 'screens/scoring_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/squad_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/team_setup_wizard.dart';
import 'widgets/club_widgets.dart';

enum AppEnvironment { development, staging, production }

class AppRuntimeConfig {
  const AppRuntimeConfig._();

  static AppEnvironment environment = AppEnvironment.production;

  static bool get isProduction => environment == AppEnvironment.production;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FearlessFalconsApp());
}

class FearlessFalconsApp extends StatefulWidget {
  const FearlessFalconsApp({
    super.key,
    this.localDatabase,
  });

  final LocalJsonDatabase? localDatabase;

  @override
  State<FearlessFalconsApp> createState() => _FearlessFalconsAppState();
}

class _FearlessFalconsAppState extends State<FearlessFalconsApp> {
  static const _appearanceStorageKey = 'app_appearance';
  static const _teamConfigurationStorageKey = 'app_team_configuration';
  static const _teamSetupSkippedStorageKey = 'app_team_setup_skipped';
  AppAppearance _appearance = const AppAppearance();
  TeamConfiguration? _teamConfiguration;
  bool _teamSetupSkipped = false;
  String _startupStatus = 'Waking up the clubhouse...';
  String? _startupError;
  bool _startupComplete = false;
  LocalJsonDatabase? _localDatabase;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      _setStartupStatus('Loading your saved preferences...');
      final preferences = await SharedPreferences.getInstance();

      final rawAppearance = preferences.getString(_appearanceStorageKey);
      if (rawAppearance != null && rawAppearance.isNotEmpty) {
        final decodedAppearance = jsonDecode(rawAppearance);
        if (decodedAppearance is! Map<String, dynamic>) {
          throw const FormatException('Invalid appearance preferences');
        }
        _appearance = AppAppearance.fromJson(decodedAppearance);
      }

      _setStartupStatus('Restoring your team...');
      _teamSetupSkipped =
          preferences.getBool(_teamSetupSkippedStorageKey) ?? false;
      final rawConfiguration =
          preferences.getString(_teamConfigurationStorageKey);
      if (rawConfiguration != null && rawConfiguration.isNotEmpty) {
        final decodedConfiguration = jsonDecode(rawConfiguration);
        if (decodedConfiguration is! Map<String, dynamic>) {
          throw const FormatException('Invalid saved team configuration');
        }
        _teamConfiguration =
            TeamConfiguration.fromStorageJson(decodedConfiguration);
        clubTeams
          ..clear()
          ..add(_teamConfiguration!.toClubTeam());
        selectedTeamId = _teamConfiguration!.id;
      } else if (_teamSetupSkipped) {
        _preparePendingTeam();
      }

      _setStartupStatus('Preparing match-day tools...');
      final databaseFuture = widget.localDatabase == null
          ? LocalJsonDatabase.open()
          : Future<LocalJsonDatabase>.value(widget.localDatabase);
      await Future.wait<void>([
        databaseFuture.then<void>((_) {}),
        AppConfig.initializeSupabase(),
      ]);
      _localDatabase = await databaseFuture;

      _setStartupStatus('Your clubhouse is ready');
      if (mounted) setState(() => _startupComplete = true);
    } catch (error) {
      if (mounted) {
        setState(() => _startupError = error.toString());
      }
    }
  }

  void _setStartupStatus(String status) {
    if (!mounted) return;
    setState(() => _startupStatus = status);
  }

  Future<void> _updateAppearance(AppAppearance appearance) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _appearanceStorageKey,
      jsonEncode(appearance.toJson()),
    );
    if (mounted) setState(() => _appearance = appearance);
  }

  Future<void> _finishTeamSetup(TeamConfiguration configuration) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _teamConfigurationStorageKey,
      jsonEncode(configuration.toStorageJson()),
    );
    await preferences.remove(_teamSetupSkippedStorageKey);
    clubTeams
      ..clear()
      ..add(configuration.toClubTeam());
    selectedTeamId = configuration.id;
    if (mounted) {
      setState(() => _teamConfiguration = configuration);
    }
  }

  Future<void> _skipTeamSetup() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_teamSetupSkippedStorageKey, true);
    await preferences.setInt('selected_tab_index', 4);
    await preferences.setInt('selected_tab_layout_version', 3);
    _preparePendingTeam();
    if (mounted) setState(() => _teamSetupSkipped = true);
  }

  void _preparePendingTeam() {
    const pendingTeamId = 'pending-team-setup';
    clubTeams
      ..clear()
      ..add(
        ClubTeam(
          id: pendingTeamId,
          name: '',
          members: const [],
        ),
      );
    selectedTeamId = pendingTeamId;
  }

  Future<void> _completeTeamSetupFromScoring(String teamName) async {
    final team = activeClubTeam;
    final normalizedName = teamName.trim();
    if (team.name != normalizedName || team.shortName.isEmpty) {
      team.shortName = ClubPlayer.initialsFromName(normalizedName);
    }
    team.name = normalizedName;
    final configuration = TeamConfiguration.fromClubTeam(team);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _teamConfigurationStorageKey,
      jsonEncode(configuration.toStorageJson()),
    );
    await preferences.remove(_teamSetupSkippedStorageKey);
    if (mounted) {
      setState(() {
        _teamConfiguration = configuration;
        _teamSetupSkipped = false;
      });
    }
  }

  Future<void> _updateTeamConfiguration(ClubTeam team) async {
    if (_teamConfiguration?.id != team.id) return;
    final configuration = TeamConfiguration.fromClubTeam(team);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _teamConfigurationStorageKey,
      jsonEncode(configuration.toStorageJson()),
    );
    if (mounted) setState(() => _teamConfiguration = configuration);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fearless Falcons',
      debugShowCheckedModeBanner: false,
      locale: const Locale('en', 'US'),
      supportedLocales: const [Locale('en', 'US')],
      theme: buildClubTheme(
        variant: _appearance.themeVariant,
        font: _appearance.font,
      ),
      darkTheme: buildClubTheme(
        variant: _appearance.themeVariant,
        brightness: Brightness.dark,
        font: _appearance.font,
      ),
      themeMode: _appearance.themeMode,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(_appearance.textScale),
          ),
          child: child!,
        );
      },
      home: !_startupComplete
          ? SplashScreen(
              status: _startupStatus,
              error: _startupError,
              onRetry: _startupError == null
                  ? null
                  : () {
                      setState(() {
                        _startupError = null;
                        _startupStatus = 'Trying again...';
                      });
                      _initializeApp();
                    },
            )
          : _teamConfiguration == null && !_teamSetupSkipped
              ? TeamSetupWizard(
                  onComplete: _finishTeamSetup,
                  onSkip: _skipTeamSetup,
                )
              : ClubShell(
                  appearance: _appearance,
                  database: _localDatabase!,
                  onAppearanceChanged: _updateAppearance,
                  onHostTeamConfigured: _completeTeamSetupFromScoring,
                  onTeamUpdated: _updateTeamConfiguration,
                  startAtScoring:
                      _teamConfiguration == null && _teamSetupSkipped,
                ),
    );
  }
}

class ClubShell extends StatefulWidget {
  const ClubShell({
    super.key,
    required this.appearance,
    required this.database,
    required this.onAppearanceChanged,
    required this.onHostTeamConfigured,
    required this.onTeamUpdated,
    this.startAtScoring = false,
  });

  final AppAppearance appearance;
  final LocalJsonDatabase database;
  final Future<void> Function(AppAppearance) onAppearanceChanged;
  final Future<void> Function(String teamName) onHostTeamConfigured;
  final Future<void> Function(ClubTeam team) onTeamUpdated;
  final bool startAtScoring;

  @override
  State<ClubShell> createState() => _ClubShellState();
}

class _ClubShellState extends State<ClubShell> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  static const String _liveMatchStorageKey = 'live_match_summary';
  static const String _selectedTabStorageKey = 'selected_tab_index';
  static const String _selectedTabLayoutVersionKey =
      'selected_tab_layout_version';
  static const int _selectedTabLayoutVersion = 3;

  int _selectedIndex = 0;
  final Set<int> _visitedTabs = {0};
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
  List<Widget> _scoringAppBarActions = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.startAtScoring) {
      _selectedIndex = 4;
      _visitedTabs.add(4);
    }
    _restoreLiveMatch(restoreSelectedTab: !widget.startAtScoring);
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
    final storedRecord = await widget.database.read('matches', 'active');
    final storedResults = await widget.database.readAll('fixtures');
    final storedData = storedRecord?['data'];
    final rawValue = storedData is Map<String, dynamic>
        ? jsonEncode(storedData)
        : prefs.getString(_liveMatchStorageKey);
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

    if (invalidMatch) {
      await prefs.remove(_liveMatchStorageKey);
      await widget.database.delete('matches', 'active', queueSync: false);
    } else if (storedData == null && restoredMatch != null) {
      await widget.database.put(
        'matches',
        'active',
        restoredMatch.toJson(),
        queueSync: false,
      );
    }
    int? restoredTab;
    if (restoreSelectedTab) {
      final savedTab = prefs.getInt(_selectedTabStorageKey);
      if (savedTab != null) {
        final layoutVersion = prefs.getInt(_selectedTabLayoutVersionKey) ?? 1;
        restoredTab = switch (layoutVersion) {
          < 2 => switch (savedTab) {
              3 => 1,
              4 => 3,
              _ => savedTab,
            },
          2 => savedTab == 3 ? 4 : savedTab,
          _ => savedTab,
        };
        if (restoredTab < 0 || restoredTab >= 5) restoredTab = null;
        if (layoutVersion < _selectedTabLayoutVersion) {
          await prefs.setInt(_selectedTabStorageKey, restoredTab ?? 0);
          await prefs.setInt(
            _selectedTabLayoutVersionKey,
            _selectedTabLayoutVersion,
          );
        }
      }
    }
    final resultRecords = storedResults.toList()
      ..sort((left, right) {
        final leftDate = left['createdAt'] as String? ?? '';
        final rightDate = right['createdAt'] as String? ?? '';
        return rightDate.compareTo(leftDate);
      });
    final restoredResults = resultRecords.map((record) {
      final data = record['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Invalid saved match result');
      }
      return ClubFixture.fromJson(data);
    }).toList(growable: false);
    if (!mounted) return;
    setState(() {
      _liveMatch = restoredMatch;
      _matchResults
        ..clear()
        ..addAll(restoredResults);
      _latestResult = _matchResults.firstOrNull;
      if (restoredTab != null) {
        _selectedIndex = restoredTab;
        _visitedTabs.add(restoredTab);
      }
    });
  }

  Future<void> _persistLiveMatch() async {
    final prefs = await SharedPreferences.getInstance();
    if (_liveMatch == null) {
      await prefs.remove(_liveMatchStorageKey);
      await widget.database.delete('matches', 'active');
      return;
    }
    await widget.database.put(
      'matches',
      'active',
      _liveMatch!.toJson(),
    );
    await prefs.setString(
      _liveMatchStorageKey,
      jsonEncode(_liveMatch!.toJson()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (label: 'Home', icon: Icons.space_dashboard_rounded),
      (label: 'Teams', icon: Icons.groups_2_rounded),
      (label: 'Matches', icon: Icons.calendar_month_rounded),
      (label: 'Stats', icon: Icons.query_stats_rounded),
      (label: 'Score', icon: Icons.sports_cricket_rounded),
    ];
    return PopScope<Object?>(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != 0) _selectTab(0);
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: 60,
          leading: IconButton(
            tooltip: 'Open club menu',
            onPressed: () {
              final scaffold = _scaffoldKey.currentState;
              if (scaffold == null) return;
              if (scaffold.isDrawerOpen) {
                scaffold.closeDrawer();
              } else {
                scaffold.openDrawer();
              }
            },
            icon: _selectedIndex == 0
                ? ClubTeamLogo(
                    key: const ValueKey('home-team-icon'),
                    name: activeClubTeam.name,
                    logoUrl: activeClubTeam.logoUrl,
                    size: 36,
                  )
                : const Icon(Icons.menu_rounded),
          ),
          title: Text(
            _selectedIndex == 0
                ? activeClubTeam.name
                : const [
                    'Home',
                    'Teams',
                    'Matches',
                    'Stats',
                    'Score'
                  ][_selectedIndex],
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          actions: _selectedIndex == 0
              ? [
                  IconButton(
                    tooltip: 'Search',
                    onPressed: _openSearch,
                    icon: const Icon(Icons.search_rounded),
                  ),
                  PopupMenuButton<_QuickAction>(
                    tooltip: 'Quick actions',
                    onSelected: _handleQuickAction,
                    offset: const Offset(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    color: ClubColors.surface,
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: _QuickAction.match,
                        child: _QuickActionMenuRow(
                          icon: Icons.sports_cricket_rounded,
                          label: 'Start a match',
                        ),
                      ),
                      PopupMenuItem(
                        value: _QuickAction.team,
                        child: _QuickActionMenuRow(
                          icon: Icons.groups_rounded,
                          label: 'Add a team',
                        ),
                      ),
                      PopupMenuItem(
                        value: _QuickAction.tournament,
                        child: _QuickActionMenuRow(
                          icon: Icons.emoji_events_rounded,
                          label: 'Add a tournament',
                        ),
                      ),
                      PopupMenuItem(
                        value: _QuickAction.series,
                        child: _QuickActionMenuRow(
                          icon: Icons.compare_arrows_rounded,
                          label: 'Add a series',
                        ),
                      ),
                    ],
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ]
              : _selectedIndex == 4
                  ? _scoringAppBarActions
                  : const [],
        ),
        drawer: Drawer(
          width: 320,
          elevation: 0,
          backgroundColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
          ),
          child: SafeArea(
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(28)),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: ClubColors.ink.withValues(alpha: 0.88),
                    border: Border(
                      right: BorderSide(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                  ),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.18),
                              Colors.white.withValues(alpha: 0.07),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () =>
                                  _scaffoldKey.currentState?.closeDrawer(),
                              child: ClubTeamLogo(
                                key: const ValueKey('drawer-team-icon'),
                                name: activeClubTeam.name,
                                logoUrl: activeClubTeam.logoUrl,
                                size: 48,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeClubTeam.name.toUpperCase(),
                                    style: TextStyle(
                                      color: ClubColors.gold,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Clubhouse',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                        child: Text(
                          'CLUB',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      for (var index = 0; index < destinations.length; index++)
                        if (index != 3)
                          _buildDrawerItem(
                            icon: destinations[index].icon,
                            label: destinations[index].label,
                            selected: _selectedIndex == index,
                            onTap: () {
                              Navigator.of(context).pop();
                              _selectTab(index);
                            },
                          ),
                      _buildDrawerItem(
                        icon: Icons.insights_rounded,
                        label: 'Stats',
                        selected: _selectedIndex == 3,
                        onTap: () {
                          Navigator.of(context).pop();
                          _openStats();
                        },
                      ),
                      _buildDrawerItem(
                        icon: Icons.emoji_events_rounded,
                        label: 'Start a tournament',
                        onTap: () {
                          Navigator.of(context).pop();
                          _openScheduleWizard(isTournament: true);
                        },
                      ),
                      _buildDrawerItem(
                        icon: Icons.compare_arrows_rounded,
                        label: 'Add a series',
                        onTap: () {
                          Navigator.of(context).pop();
                          _openScheduleWizard(isTournament: false);
                        },
                      ),
                      _buildDrawerItem(
                        icon: Icons.sports_cricket_rounded,
                        label: 'Start a match',
                        selected: _selectedIndex == 4,
                        onTap: () {
                          Navigator.of(context).pop();
                          _startQuickMatch();
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                        child: Text(
                          'PREFERENCES',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      _buildDrawerItem(
                        icon: Icons.settings_rounded,
                        label: 'Settings',
                        onTap: () {
                          Navigator.of(context).pop();
                          _openSettings();
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              if (_visitedTabs.contains(0))
                HomeScreen(
                  onNavigate: _selectTab,
                  onOpenStats: _openStats,
                  onContinueScoring: _continueScoring,
                  onStartScoring: _startScoringFromFixture,
                  onStartQuickMatch: _startQuickMatch,
                  onViewResult: _openResultDetails,
                  nextFixture: _nextFixture,
                  liveMatch: _liveMatch,
                  latestResult: _latestResult,
                  recentMatches: [..._matchResults, ...recentFixtures],
                )
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(1))
                SquadScreen(
                  key: ValueKey(_teamRevision),
                  onTeamSelected: (_) => _refreshTeams(),
                  onOpenStats: _openStats,
                  onTeamUpdated: widget.onTeamUpdated,
                )
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(2))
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
                  onViewResult: _openResultDetails,
                )
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(3))
                const StatsScreen()
              else
                const SizedBox.shrink(),
              if (_visitedTabs.contains(4))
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
                  teamSetupPending: widget.startAtScoring,
                  onHostTeamConfigured: widget.onHostTeamConfigured,
                  onAppBarActionsChanged: _updateScoringAppBarActions,
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }

  void _updateScoringAppBarActions(List<Widget> actions) {
    if (!mounted) return;
    setState(() => _scoringAppBarActions = actions);
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: ListTile(
          selected: selected,
          selectedColor: ClubColors.gold,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          leading: Icon(icon, color: selected ? ClubColors.gold : Colors.white),
          title: Text(
            label,
            style: TextStyle(
              color: selected ? ClubColors.gold : Colors.white,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 14,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  Future<void> _openSearch() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClubSearchScreen(
          teams: List<ClubTeam>.unmodifiable(clubTeams),
          fixtures: _searchFixtures,
          series: List<ClubSeries>.unmodifiable(_series),
          onSelectTeam: (team) {
            selectedTeamId = team.id;
            _refreshTeams();
            _selectTab(1);
            Navigator.of(context).pop();
          },
          onSelectFixture: (fixture) {
            Navigator.of(context).pop();
            if (fixture.isUpcoming) {
              _startScoringFromFixture(fixture);
            } else {
              _openResultDetails(fixture);
            }
          },
          onSelectSeries: (series) {
            Navigator.of(context).pop();
            _selectSeries(series);
          },
        ),
      ),
    );
  }

  Future<void> _handleQuickAction(_QuickAction action) async {
    switch (action) {
      case _QuickAction.match:
        _startQuickMatch();
        break;
      case _QuickAction.team:
        await _openTeamWizard();
        break;
      case _QuickAction.tournament:
        await _openScheduleWizard(isTournament: true);
        break;
      case _QuickAction.series:
        await _openScheduleWizard(isTournament: false);
        break;
    }
  }

  Future<void> _openTeamWizard() async {
    final team = await Navigator.of(context).push<ClubTeam>(
      MaterialPageRoute<ClubTeam>(
        builder: (_) => const AddTeamWizard(),
      ),
    );
    if (team == null || !mounted) return;
    clubTeams.add(team);
    selectedTeamId = team.id;
    setState(() {
      _teamRevision++;
      _selectedIndex = 1;
      _visitedTabs.add(1);
    });
    _persistSelectedTab(1);
  }

  Future<void> _openScheduleWizard({required bool isTournament}) async {
    final series = await Navigator.of(context).push<ClubSeries>(
      MaterialPageRoute<ClubSeries>(
        builder: (_) => ScheduleWizard(
          isTournament: isTournament,
          teams: List<ClubTeam>.unmodifiable(clubTeams),
        ),
      ),
    );
    if (series == null || !mounted) return;
    setState(() {
      _series.insert(0, series);
      _selectedIndex = 2;
      _visitedTabs.add(2);
    });
    _persistSelectedTab(2);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AppSettingsScreen(
          appearance: widget.appearance,
          onAppearanceChanged: widget.onAppearanceChanged,
        ),
      ),
    );
  }

  Future<void> _openStats() async {
    _selectTab(3);
  }

  Future<void> _openResultDetails(ClubFixture fixture) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MatchResultScreen(fixture: fixture),
      ),
    );
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
    _persistSelectedTab(index);
  }

  Future<void> _persistSelectedTab(int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_selectedTabStorageKey, index);
    await prefs.setInt(
      _selectedTabLayoutVersionKey,
      _selectedTabLayoutVersion,
    );
  }

  void _continueScoring() {
    setState(() {
      _selectedIndex = 4;
      _visitedTabs.add(4);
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
      _visitedTabs.add(4);
    });
    _persistSelectedTab(4);
  }

  void _updateLiveMatch(LiveMatchSummary? match) {
    setState(() => _liveMatch = match);
    _persistLiveMatch().catchError((Object error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Local save failed: $error')));
    });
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
      _visitedTabs.add(4);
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
      _visitedTabs.add(4);
    });
    _persistSelectedTab(4);
  }

  Future<void> _completeMatch(ClubFixture fixture) async {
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
    await widget.database.put(
      'fixtures',
      'result-${DateTime.now().microsecondsSinceEpoch}',
      fixture.toJson(),
    );
    await _persistLiveMatch();
  }

  ClubFixture get _nextFixture => _addedFixtures.isNotEmpty
      ? _addedFixtures.first
      : upcomingFixtures.firstWhere(
          (fixture) => !_completedFixtureKeys.contains(_fixtureKey(fixture)),
          orElse: () => upcomingFixtures.last,
        );

  List<ClubFixture> get _searchFixtures {
    final fixtures = [
      ..._addedFixtures,
      ..._matchResults,
      ...recentFixtures,
      ...upcomingFixtures,
    ];
    return {
      for (final fixture in fixtures) _fixtureKey(fixture): fixture,
    }.values.toList();
  }

  String _fixtureKey(ClubFixture fixture) =>
      '${fixture.opponent}|${fixture.date}|${fixture.time}';
}

enum _QuickAction { match, team, tournament, series }

class _QuickActionMenuRow extends StatelessWidget {
  const _QuickActionMenuRow({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Row(
          children: [
            Icon(icon, color: ClubColors.goldDark, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: ClubColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

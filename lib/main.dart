import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'club_data.dart';
import 'club_theme.dart';
import 'core/app_appearance.dart';
import 'core/app_config.dart';
import 'core/team_configuration.dart';
import 'data/local_json_database.dart';
import 'screens/match_history_screen.dart';
import 'screens/match_result_screen.dart';
import 'screens/scoring_screen.dart';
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
  AppAppearance _appearance = const AppAppearance();
  TeamConfiguration? _teamConfiguration;
  late LocalJsonDatabase _localDataSource;

  @override
  void initState() {
    super.initState();
    _localDataSource = widget.localDatabase ?? LocalJsonDatabase.inMemory();
    _initializeAppBackground();
  }

  Future<void> _initializeAppBackground() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final rawAppearance = preferences.getString(_appearanceStorageKey);
      if (rawAppearance != null && rawAppearance.isNotEmpty) {
        final decodedAppearance = jsonDecode(rawAppearance);
        if (decodedAppearance is Map<String, dynamic> && mounted) {
          setState(() {
            _appearance = AppAppearance.fromJson(decodedAppearance);
          });
        }
      }
      final rawConfiguration =
          preferences.getString(_teamConfigurationStorageKey);
      if (rawConfiguration != null && rawConfiguration.isNotEmpty) {
        final decodedConfiguration = jsonDecode(rawConfiguration);
        if (decodedConfiguration is Map<String, dynamic>) {
          _teamConfiguration =
              TeamConfiguration.fromStorageJson(decodedConfiguration);
          clubTeams
            ..clear()
            ..add(_teamConfiguration!.toClubTeam());
          selectedTeamId = _teamConfiguration!.id;
          if (mounted) setState(() {});
        }
      } else {
        _preparePendingTeam();
      }

      final diskDb = widget.localDatabase ?? await LocalJsonDatabase.open();
      if (mounted) {
        setState(() {
          _localDataSource = diskDb;
        });
      }
      await AppConfig.initializeSupabase();
    } catch (_) {}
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

  Future<void> _saveHostTeam(String teamName) async {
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
    if (mounted) setState(() => _teamConfiguration = configuration);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fearless Falcons Scorepad',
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
      home: LiveScoringShell(
        database: _localDataSource,
        onHostTeamConfigured: _saveHostTeam,
        teamSetupPending: _teamConfiguration == null,
      ),
    );
  }
}

class LiveScoringShell extends StatefulWidget {
  const LiveScoringShell({
    super.key,
    required this.database,
    required this.onHostTeamConfigured,
    required this.teamSetupPending,
  });

  final LocalJsonDatabase database;
  final Future<void> Function(String teamName) onHostTeamConfigured;
  final bool teamSetupPending;

  @override
  State<LiveScoringShell> createState() => _LiveScoringShellState();
}

class _LiveScoringShellState extends State<LiveScoringShell>
    with WidgetsBindingObserver {
  static const String _liveMatchStorageKey = 'live_match_summary';
  LiveMatchSummary? _liveMatch;
  List<Widget> _scoringAppBarActions = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreLiveMatch();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _restoreLiveMatch();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _restoreLiveMatch() async {
    final preferences = await SharedPreferences.getInstance();
    final storedRecord = await widget.database.read('matches', 'active');
    final storedData = storedRecord?['data'];
    final rawValue = storedData is Map<String, dynamic>
        ? jsonEncode(storedData)
        : preferences.getString(_liveMatchStorageKey);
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
      await preferences.remove(_liveMatchStorageKey);
      await widget.database.delete('matches', 'active', queueSync: false);
    } else if (storedData == null && restoredMatch != null) {
      await widget.database.put(
        'matches',
        'active',
        restoredMatch.toJson(),
        queueSync: false,
      );
    }
    if (!mounted) return;
    setState(() => _liveMatch = restoredMatch);
  }

  Future<void> _persistLiveMatch() async {
    final preferences = await SharedPreferences.getInstance();
    if (_liveMatch == null) {
      await preferences.remove(_liveMatchStorageKey);
      await widget.database.delete('matches', 'active');
      return;
    }
    await widget.database.put('matches', 'active', _liveMatch!.toJson());
    await preferences.setString(
      _liveMatchStorageKey,
      jsonEncode(_liveMatch!.toJson()),
    );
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

  Future<void> _completeMatch(ClubFixture fixture) async {
    setState(() => _liveMatch = null);
    await widget.database.put(
      'fixtures',
      'result-${DateTime.now().microsecondsSinceEpoch}',
      fixture.toJson(),
    );
    await _persistLiveMatch();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MatchResultScreen(fixture: fixture),
      ),
    );
  }

  void _updateScoringAppBarActions(List<Widget> actions) {
    if (!mounted) return;
    setState(() => _scoringAppBarActions = actions);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fearless Falcons Scorepad'),
        leading: const Padding(
          padding: EdgeInsets.all(8),
          child: ClubMark(size: 32),
        ),
        actions: [
          ..._scoringAppBarActions,
          IconButton(
            tooltip: 'Match History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => MatchHistoryScreen(
                    database: widget.database,
                    liveMatch: _liveMatch,
                    onResumeMatch: () {},
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ScoringScreen(
        liveMatch: _liveMatch,
        onProgressChanged: _updateLiveMatch,
        onMatchCompleted: _completeMatch,
        onVisitorTeamChanged: () {},
        hostTeamId: selectedTeamId,
        teamSetupPending: widget.teamSetupPending,
        onHostTeamConfigured: widget.onHostTeamConfigured,
        onAppBarActionsChanged: _updateScoringAppBarActions,
      ),
    );
  }
}

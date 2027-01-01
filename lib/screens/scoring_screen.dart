// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';

enum MatchFormat { t20, odi, test, custom }

enum TossDecision { bat, bowl }

enum _MatchSetupType { friendly, series }

enum _ScorepadTheme { classic, light, dark }

enum _ScorepadOption { penaltyRuns, modifyOvers, powerplay, theme }

enum _LiveMatchAction { pause, resume, endInnings, endMatch, abandon }

enum _PendingExtra {
  bye('B', 'Bye'),
  legBye('LB', 'Leg bye'),
  noBall('NB', 'No ball'),
  wide('WD', 'Wide'),
  penalty('P', 'Penalty');

  const _PendingExtra(this.marker, this.label);

  final String marker;
  final String label;
}

class _SquadMember {
  _SquadMember(String name, {this.role = 'All-rounder'})
      : nameController = TextEditingController(text: name);

  final TextEditingController nameController;
  String role;

  String get name => nameController.text.trim();

  void dispose() => nameController.dispose();
}

class ScoringScreen extends StatefulWidget {
  const ScoringScreen({
    super.key,
    required this.onProgressChanged,
    required this.onMatchCompleted,
    required this.onVisitorTeamChanged,
    required this.onHostTeamConfigured,
    required this.onAppBarActionsChanged,
    required this.hostTeamId,
    this.teamSetupPending = false,
    this.fixtureToScore,
    this.seriesToSetup,
    this.seriesSetupRequest = 0,
    this.liveMatch,
    this.quickMatchRequest = 0,
  });

  final ValueChanged<LiveMatchSummary?> onProgressChanged;
  final ValueChanged<ClubFixture> onMatchCompleted;
  final VoidCallback onVisitorTeamChanged;
  final Future<void> Function(String teamName) onHostTeamConfigured;
  final ValueChanged<List<Widget>> onAppBarActionsChanged;
  final String hostTeamId;
  final bool teamSetupPending;
  final ClubFixture? fixtureToScore;
  final ClubSeries? seriesToSetup;
  final int seriesSetupRequest;
  final LiveMatchSummary? liveMatch;
  final int quickMatchRequest;

  @override
  State<ScoringScreen> createState() => _ScoringScreenState();
}

class _ScoringScreenState extends State<ScoringScreen> {
  bool _publishedToolbarVisibility = false;
  bool _matchStarted = false;
  bool _matchPaused = false;
  bool _matchCompleted = false;
  bool _isFinishingMatch = false;
  _MatchSetupType? _setupType = _MatchSetupType.friendly;
  bool _isSecondInnings = false;
  bool _usesDlsTarget = false;
  bool _useCustomSeriesLength = false;
  bool _addPlayersDuringMatch = false;
  int _setupStep = 0;
  int _setupStepDirection = 1;
  int _seriesMatchesPlayed = 0;
  int _seriesTotalMatches = 3;
  int? _firstInningsRuns;
  int? _targetRuns;

  final TextEditingController _opponentController = TextEditingController();
  final TextEditingController _matchTitleController =
      TextEditingController(text: 'Friendly Match');
  final TextEditingController _seriesNameController =
      TextEditingController(text: 'Cricket Series');
  final TextEditingController _customSeriesLengthController =
      TextEditingController(text: '3');
  final TextEditingController _homeTeamController = TextEditingController();
  final TextEditingController _oversController =
      TextEditingController(text: '20');

  String? _selectedHomeTeamId = selectedTeamId;
  String? _selectedOpponentTeamId;
  String? _homeCaptain;
  String? _opponentCaptain;
  bool _homeSuperSubEnabled = false;
  bool _opponentSuperSubEnabled = false;
  String? _homeSuperSub;
  String? _opponentSuperSub;
  ClubSeries? _activeSeries;

  _MatchSetupType get _activeSetupType =>
      _setupType ?? _MatchSetupType.friendly;

  bool get _needsTeamSelection =>
      widget.fixtureToScore == null &&
      !(_activeSetupType == _MatchSetupType.series && _seriesMatchesPlayed > 0);

  List<String> get _teamPlayers =>
      activeTeamPlayers.map((player) => player.name).toList(growable: false);

  late final List<_SquadMember> _homeSquad;
  late final List<_SquadMember> _opponentSquad;
  String? _openingBatterOne;
  String? _openingBatterTwo;
  String? _openingBowler;

  @override
  void initState() {
    super.initState();
    _homeTeamController.text = activeClubTeam.name;
    _homeSquad =
        _teamPlayers.map((name) => _SquadMember(name, role: 'Batter')).toList();
    _opponentSquad = <_SquadMember>[];
    _homeCaptain = _homeSquad.firstOrNull?.name;
    _opponentCaptain = _opponentSquad.firstOrNull?.name;
    _refreshSelections();
    _loadFixture(widget.fixtureToScore);
    if (widget.seriesToSetup != null) _loadSeries(widget.seriesToSetup!);
    if (widget.quickMatchRequest > 0) _prepareQuickMatch();
  }

  @override
  void didUpdateWidget(covariant ScoringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hostTeamId != oldWidget.hostTeamId && !_matchStarted) {
      final team = _teamById(widget.hostTeamId) ?? activeClubTeam;
      _homeTeamController.text = team.name;
      _selectedHomeTeamId = team.id;
      _replaceSquadWithTeam(_homeSquad, team);
      _homeCaptain = _homeSquad.firstOrNull?.name;
      _tossWinner = team.name;
      _refreshSelections();
      if (_activeSeries != null) _activeSeries!.hostTeamId = team.id;
    }
    if (widget.quickMatchRequest != oldWidget.quickMatchRequest) {
      _prepareQuickMatch();
      return;
    }
    final fixtureChanged = widget.fixtureToScore != oldWidget.fixtureToScore;
    final seriesChanged =
        widget.seriesToSetup?.id != oldWidget.seriesToSetup?.id;
    final seriesRequested =
        widget.seriesSetupRequest != oldWidget.seriesSetupRequest;
    final liveMatchRestored = oldWidget.liveMatch == null &&
        widget.liveMatch != null &&
        !_matchStarted;
    if ((seriesChanged || seriesRequested) && widget.seriesToSetup != null) {
      _loadSeries(widget.seriesToSetup!);
    } else if (fixtureChanged || liveMatchRestored) {
      _loadFixture(widget.fixtureToScore);
    }
  }

  void _prepareQuickMatch() {
    final team = activeClubTeam;
    _homeTeamController.text = team.name;
    _opponentController.clear();
    _replaceSquadWithTeam(_homeSquad, team);
    for (final member in _opponentSquad) {
      member.dispose();
    }
    _opponentSquad.clear();
    _selectedHomeTeamId = team.id;
    _selectedOpponentTeamId = null;
    _setupType = _MatchSetupType.friendly;
    _activeSeries = null;
    _matchTitleController.text = 'Friendly Match';
    _seriesNameController.text = 'Cricket Series';
    _customSeriesLengthController.text = '3';
    _useCustomSeriesLength = false;
    _seriesMatchesPlayed = 0;
    _seriesTotalMatches = 3;
    _oversController.text = '20';
    _matchFormat = MatchFormat.t20;
    _ballType = 'Tape Tennis';
    _tossWinner = team.name;
    _tossDecision = TossDecision.bat;
    _homeCaptain = _homeSquad.firstOrNull?.name;
    _opponentCaptain = _opponentSquad.firstOrNull?.name;
    _homeSuperSubEnabled = false;
    _opponentSuperSubEnabled = false;
    _homeSuperSub = null;
    _opponentSuperSub = null;
    _matchStarted = false;
    _matchPaused = false;
    _matchCompleted = false;
    _isSecondInnings = false;
    _firstInningsScorecard = null;
    _batterDismissals.clear();
    _batterFours.clear();
    _batterSixes.clear();
    _completedFixture = null;
    _setupStep = 0;
    _refreshSelections();
    setState(() {});
  }

  void _loadFixture(ClubFixture? fixture) {
    if (fixture == null) {
      if (widget.liveMatch != null) {
        _matchTitleController.text = widget.liveMatch!.title;
        _opponentController.text = widget.liveMatch!.opponent;
        _homeTeamController.text = widget.liveMatch!.homeTeam;
        _battingTeam = widget.liveMatch!.battingTeam;
        _bowlingTeam = widget.liveMatch!.bowlingTeam;
        _runs = widget.liveMatch!.runs;
        _wickets = widget.liveMatch!.wickets;
        _balls = widget.liveMatch!.balls;
        _overs = widget.liveMatch!.overs;
        _powerplayOvers = _overs < 6 ? _overs : 6;
        _isSecondInnings = widget.liveMatch!.isSecondInnings;
        _firstInningsRuns = widget.liveMatch!.firstInningsRuns;
        _targetRuns = widget.liveMatch!.targetRuns;
        _usesDlsTarget = widget.liveMatch!.usesDlsTarget;
        final scoringState = widget.liveMatch!.scoringState;
        if (scoringState == null) {
          _striker =
              _battingPlayers.isNotEmpty ? _battingPlayers.first : _striker;
          _nonStriker =
              _battingPlayers.length > 1 ? _battingPlayers[1] : _nonStriker;
        } else {
          _restoreLiveScoringState(scoringState);
        }
        _matchStarted = true;
        _matchCompleted = false;
      }
      return;
    }
    _seriesMatchesPlayed = 0;
    _seriesTotalMatches = 3;
    _useCustomSeriesLength = false;
    _customSeriesLengthController.text = '3';
    _selectedHomeTeamId = null;
    _selectedOpponentTeamId = null;
    _setupType = _MatchSetupType.friendly;
    _activeSeries = null;
    _opponentController.text = fixture.opponent;
    _homeTeamController.text = activeClubTeam.name;
    _matchTitleController.text = fixture.competition;
    _matchStarted = false;
    _matchCompleted = false;
    _completedFixture = null;
    _tossWinner = _homeTeamController.text;
    _selectedHomeTeamId = activeClubTeam.id;
    _replaceSquadWithTeam(_homeSquad, activeClubTeam);
    for (final member in _opponentSquad) {
      member.dispose();
    }
    _opponentSquad.clear();
    final fixtureOpponentTeam = _findOrCreateVisitorTeam(fixture.opponent);
    _selectedOpponentTeamId = fixtureOpponentTeam.id;
    _replaceSquadWithTeam(_opponentSquad, fixtureOpponentTeam);
    _homeCaptain = _homeSquad.firstOrNull?.name;
    _opponentCaptain = _opponentSquad.firstOrNull?.name;
    _refreshSelections();
  }

  Map<String, int> _intMapFromSnapshot(Object? value) {
    final result = <String, int>{};
    if (value is! Map) return result;
    for (final entry in value.entries) {
      if (entry.value is num) {
        result[entry.key.toString()] = (entry.value as num).toInt();
      }
    }
    return result;
  }

  Map<String, String> _stringMapFromSnapshot(Object? value) {
    final result = <String, String>{};
    if (value is! Map) return result;
    for (final entry in value.entries) {
      if (entry.value is String) {
        result[entry.key.toString()] = entry.value as String;
      }
    }
    return result;
  }

  List<String> _stringListFromSnapshot(Object? value) =>
      value is List ? value.whereType<String>().toList() : <String>[];

  void _restoreSquadFromSnapshot(
    List<_SquadMember> squad,
    Object? value,
  ) {
    if (value is! List) return;
    for (final member in squad) {
      member.dispose();
    }
    squad.clear();
    for (final entry in value.whereType<Map>()) {
      final name = entry['name'];
      if (name is! String || name.trim().isEmpty) continue;
      final role = entry['role'];
      squad.add(
        _SquadMember(name, role: role is String ? role : 'All-rounder'),
      );
    }
  }

  void _restoreLiveScoringState(Map<String, dynamic> state) {
    String? stringValue(String key) =>
        state[key] is String ? state[key] as String : null;
    int? intValue(String key) =>
        state[key] is num ? (state[key] as num).toInt() : null;

    _striker = stringValue('striker') ?? _striker;
    _nonStriker = stringValue('nonStriker') ?? _nonStriker;
    _currentBowler = stringValue('currentBowler') ?? _currentBowler;
    _nextBatterIndex = intValue('nextBatterIndex') ?? _nextBatterIndex;
    if (state['battingPlayers'] is List) {
      _battingPlayers = _stringListFromSnapshot(state['battingPlayers']);
    }
    if (intValue('extras') != null) _extras = intValue('extras')!;
    if (intValue('partnershipRuns') != null) {
      _partnershipRuns = intValue('partnershipRuns')!;
    }
    if (intValue('partnershipBalls') != null) {
      _partnershipBalls = intValue('partnershipBalls')!;
    }
    if (intValue('powerplayOvers') != null) {
      _powerplayOvers = intValue('powerplayOvers');
    }
    _homeCaptain = stringValue('homeCaptain') ?? _homeCaptain;
    _opponentCaptain = stringValue('opponentCaptain') ?? _opponentCaptain;
    _tossWinner = stringValue('tossWinner') ?? _tossWinner;
    _ballType = stringValue('ballType') ?? _ballType;
    _homeSuperSub = stringValue('homeSuperSub') ?? _homeSuperSub;
    _opponentSuperSub = stringValue('opponentSuperSub') ?? _opponentSuperSub;
    _openingBatterOne = stringValue('openingBatterOne');
    _openingBatterTwo = stringValue('openingBatterTwo');
    _openingBowler = stringValue('openingBowler');
    _homeSuperSubEnabled = state['homeSuperSubEnabled'] as bool? ?? false;
    _opponentSuperSubEnabled =
        state['opponentSuperSubEnabled'] as bool? ?? false;
    _matchPaused = state['matchPaused'] as bool? ?? false;

    final matchFormatName = stringValue('matchFormat');
    _matchFormat = MatchFormat.values
            .where((format) => format.name == matchFormatName)
            .firstOrNull ??
        _matchFormat;
    final scorepadThemeName = stringValue('scorepadTheme');
    _scorepadTheme = _ScorepadTheme.values
            .where((theme) => theme.name == scorepadThemeName)
            .firstOrNull ??
        _scorepadTheme;
    final scorepadColumns = intValue('scorepadColumns');
    if (scorepadColumns != null && const [3, 4, 6].contains(scorepadColumns)) {
      _scorepadColumns = scorepadColumns;
    }
    final tossDecisionName = stringValue('tossDecision');
    _tossDecision = TossDecision.values
            .where((decision) => decision.name == tossDecisionName)
            .firstOrNull ??
        _tossDecision;

    _replaceStringIntMap(_batterRuns, state['batterRuns']);
    _replaceStringIntMap(_batterBalls, state['batterBalls']);
    _replaceStringIntMap(_batterFours, state['batterFours']);
    _replaceStringIntMap(_batterSixes, state['batterSixes']);
    _replaceStringIntMap(_bowlerRuns, state['bowlerRuns']);
    _replaceStringIntMap(_bowlerBalls, state['bowlerBalls']);
    _replaceStringIntMap(_bowlerWickets, state['bowlerWickets']);
    _batterDismissals
      ..clear()
      ..addAll(_stringMapFromSnapshot(state['batterDismissals']));
    _currentOverBalls
      ..clear()
      ..addAll(_stringListFromSnapshot(state['currentOverBalls']));
    _eventLog
      ..clear()
      ..addAll(_stringListFromSnapshot(state['eventLog']));

    _extrasByType.clear();
    final extrasByType = state['extrasByType'];
    if (extrasByType is Map) {
      for (final entry in extrasByType.entries) {
        final extra = _PendingExtra.values
            .where((value) => value.name == entry.key)
            .firstOrNull;
        if (extra != null && entry.value is num) {
          _extrasByType[extra] = (entry.value as num).toInt();
        }
      }
    }
    final pendingExtraName = stringValue('pendingExtra');
    _pendingExtra = _PendingExtra.values
        .where((extra) => extra.name == pendingExtraName)
        .firstOrNull;
    _activeQuickAction = stringValue('activeQuickAction');
    _restoreSquadFromSnapshot(_homeSquad, state['homeSquad']);
    _restoreSquadFromSnapshot(_opponentSquad, state['opponentSquad']);
  }

  void _replaceStringIntMap(Map<String, int> target, Object? value) {
    target
      ..clear()
      ..addAll(_intMapFromSnapshot(value));
  }

  void _loadSeries(ClubSeries series) {
    final isNewSeries = _activeSeries?.id != series.id;
    _activeSeries = series;
    _setupType = _MatchSetupType.series;
    _seriesNameController.text = series.name;
    _seriesMatchesPlayed = series.matchesPlayed;
    _seriesTotalMatches = series.totalMatches;
    _useCustomSeriesLength =
        series.totalMatches != 3 && series.totalMatches != 5;
    _customSeriesLengthController.text = '${series.totalMatches}';
    _homeTeamController.text = activeClubTeam.name;
    _selectedHomeTeamId = activeClubTeam.id;
    _replaceSquadWithTeam(_homeSquad, activeClubTeam);
    _homeCaptain = _homeSquad.firstOrNull?.name;
    series.hostTeamId = activeClubTeam.id;
    if (isNewSeries && series.matchesPlayed == 0) {
      _selectedOpponentTeamId = null;
      _opponentController.clear();
      for (final member in _opponentSquad) {
        member.dispose();
      }
      _opponentSquad.clear();
    } else if (series.opponentTeamId != null) {
      final visitorTeam = _teamById(series.opponentTeamId);
      if (visitorTeam != null) {
        _selectedOpponentTeamId = visitorTeam.id;
        _opponentController.text = visitorTeam.name;
        _replaceSquadWithTeam(_opponentSquad, visitorTeam);
        _opponentCaptain = _opponentSquad.firstOrNull?.name;
      }
    }
    _setupStep = 0;
    _matchStarted = false;
    _matchCompleted = false;
    _completedFixture = null;
    _setupStep = 0;
  }

  MatchFormat _matchFormat = MatchFormat.t20;
  String _ballType = 'Tape Tennis';
  int _overs = 20;
  int? _powerplayOvers = 6;
  int _scorepadColumns = 4;
  _ScorepadTheme? _scorepadTheme = _ScorepadTheme.classic;
  String _tossWinner = '';
  TossDecision _tossDecision = TossDecision.bat;
  bool _superSubAvailable = true;

  String _battingTeam = '';
  String _bowlingTeam = '';
  String _striker = '';
  String _nonStriker = '';
  String _currentBowler = '';
  int _nextBatterIndex = 0;
  List<String> _battingPlayers = <String>[];

  int _runs = 0;
  int _wickets = 0;
  int _balls = 0;
  int _extras = 0;
  int _partnershipRuns = 0;
  int _partnershipBalls = 0;
  final Map<_PendingExtra, int> _extrasByType = <_PendingExtra, int>{};
  _ScorecardInnings? _firstInningsScorecard;
  ClubFixture? _completedFixture;
  _PendingExtra? _pendingExtra;

  final List<String> _currentOverBalls = <String>[];
  final List<String> _eventLog = <String>[];
  final List<_ScoringSnapshot> _scoreHistory = <_ScoringSnapshot>[];
  final List<ClubFixture> _archivedMatches = <ClubFixture>[];
  final Map<String, int> _batterRuns = <String, int>{};
  final Map<String, int> _batterBalls = <String, int>{};
  final Map<String, int> _bowlerRuns = <String, int>{};
  final Map<String, int> _bowlerBalls = <String, int>{};
  final Map<String, int> _bowlerWickets = <String, int>{};
  final Map<String, String> _batterDismissals = <String, String>{};
  final Map<String, int> _batterFours = <String, int>{};
  final Map<String, int> _batterSixes = <String, int>{};
  final Set<_SquadMember> _autoAddEligibleMembers = <_SquadMember>{};
  final Map<_SquadMember, Timer> _playerFieldTimers = <_SquadMember, Timer>{};
  String? _activeQuickAction;

  @override
  void dispose() {
    for (final timer in _playerFieldTimers.values) {
      timer.cancel();
    }
    _playerFieldTimers.clear();
    _opponentController.dispose();
    _matchTitleController.dispose();
    _seriesNameController.dispose();
    _customSeriesLengthController.dispose();
    _homeTeamController.dispose();
    _oversController.dispose();
    for (final member in [..._homeSquad, ..._opponentSquad]) {
      member.dispose();
    }
    super.dispose();
  }

  String _normalizedRole(String playerRole) {
    final role = playerRole.toLowerCase();
    if (role.contains('all-rounder')) return 'All-rounder';
    if (role.contains('wicket')) return 'Wicket-keeper';
    if (role.contains('bowler')) return 'Bowler';
    return 'Batter';
  }

  String get _oversText {
    return _formatOvers(_balls);
  }

  String get _scoreLabel => '$_runs/$_wickets';

  int get _activePowerplayOvers => _powerplayOvers ?? (_overs < 6 ? _overs : 6);

  _ScorepadTheme get _activeScorepadTheme =>
      _scorepadTheme ?? _ScorepadTheme.classic;

  int get _runsRequired =>
      (_targetRuns ?? 0) > _runs ? (_targetRuns ?? 0) - _runs : 0;

  int get _ballsRemaining => _overs * 6 > _balls ? _overs * 6 - _balls : 0;

  double get _currentRunRate => _balls == 0 ? 0 : _runs * 6 / _balls;

  String get _matchFormatLabel => _matchFormat == MatchFormat.custom
      ? 'CUSTOM'
      : _matchFormat.name.toUpperCase();

  String get _homeTeam => _homeTeamController.text.trim().isEmpty
      ? activeClubTeam.name
      : _homeTeamController.text.trim();

  int? get _selectedSeriesLength {
    if (!_useCustomSeriesLength) return _seriesTotalMatches;
    final length = int.tryParse(_customSeriesLengthController.text.trim());
    return length != null && length > 0 ? length : null;
  }

  String get _currentMatchTitle {
    if (_activeSetupType == _MatchSetupType.series) {
      final seriesName = _seriesNameController.text.trim();
      return '${seriesName.isEmpty ? 'Cricket Series' : seriesName} - '
          'Match ${_seriesMatchesPlayed + 1}';
    }
    return _matchTitleController.text.trim().isEmpty
        ? 'Live match'
        : _matchTitleController.text.trim();
  }

  String _teamLogoUrl(String name) {
    final normalizedName = name.trim().toLowerCase();
    for (final team in clubTeams) {
      if (team.name.trim().toLowerCase() == normalizedName ||
          team.displayName.trim().toLowerCase() == normalizedName) {
        return team.logoUrl;
      }
    }
    return '';
  }

  bool get _setupHomeTeamBatting {
    final tossWinnerIsHome = _tossWinner == _homeTeam;
    return _tossDecision == TossDecision.bat
        ? tossWinnerIsHome
        : !tossWinnerIsHome;
  }

  List<_SquadMember> get _setupBattingSquad =>
      _setupHomeTeamBatting ? _homeSquad : _opponentSquad;

  List<_SquadMember> get _setupBowlingSquad =>
      _setupHomeTeamBatting ? _opponentSquad : _homeSquad;

  List<String> _eligibleBatters(List<_SquadMember> squad) => squad
      .take(11)
      .where(
        (member) =>
            member.name.isNotEmpty &&
            (member.role == 'Batter' ||
                member.role == 'All-rounder' ||
                member.role == 'Wicket-keeper'),
      )
      .map((member) => member.name)
      .toList();

  List<String> _eligibleBowlers(List<_SquadMember> squad) => squad
      .take(11)
      .where(
        (member) =>
            member.name.isNotEmpty &&
            (member.role == 'Bowler' || member.role == 'All-rounder'),
      )
      .map((member) => member.name)
      .toList();

  List<String> _startingEleven(List<_SquadMember> squad) => squad
      .take(11)
      .map((member) => member.name)
      .where((name) => name.isNotEmpty)
      .toList();

  ClubTeam? _teamById(String? id) {
    if (id == null) return null;
    for (final team in clubTeams) {
      if (team.id == id) return team;
    }
    return null;
  }

  ClubTeam? _teamByName(String name) => clubTeams
      .where(
          (team) => team.name.trim().toLowerCase() == name.trim().toLowerCase())
      .firstOrNull;

  ClubTeam _findOrCreateVisitorTeam(String name) {
    final existingTeam = _teamByName(name);
    if (existingTeam != null) return existingTeam;
    final team = ClubTeam(
      id: 'visitor-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
    );
    clubTeams.add(team);
    return team;
  }

  void _replaceSquadWithTeam(List<_SquadMember> squad, ClubTeam team) {
    for (final member in squad) {
      member.dispose();
    }
    squad
      ..clear()
      ..addAll(
        team.members.map(
          (player) => _SquadMember(
            player.name,
            role: _normalizedRole(player.role),
          ),
        ),
      );
  }

  void _selectVisitorTeam(String? teamId) {
    if (teamId == null) return;
    final team = _teamById(teamId);
    if (team == null) return;
    setState(() {
      _selectedOpponentTeamId = teamId;
      if (_activeSetupType == _MatchSetupType.series) {
        _activeSeries?.opponentTeamId = teamId;
      }
      _opponentController.text = team.name;
      _replaceSquadWithTeam(_opponentSquad, team);
      _opponentCaptain = _opponentSquad.firstOrNull?.name;
      _tossWinner = _homeTeam;
      _refreshSelections();
    });
  }

  Future<void> _addVisitorTeam() async {
    var enteredName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add team'),
        content: TextFormField(
          initialValue: enteredName,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Team name',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) => enteredName = value,
          onFieldSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.of(dialogContext).pop(value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (enteredName.trim().isNotEmpty) {
                Navigator.of(dialogContext).pop(enteredName.trim());
              }
            },
            child: const Text('Add team'),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    final existingTeam = _teamByName(name);
    if (existingTeam != null) {
      _selectVisitorTeam(existingTeam.id);
      return;
    }
    final team = _findOrCreateVisitorTeam(name);
    widget.onVisitorTeamChanged();
    _selectVisitorTeam(team.id);
  }

  Widget _visitorTeamPicker() {
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _teamById(_selectedOpponentTeamId) == null
                ? null
                : _selectedOpponentTeamId,
            decoration: const InputDecoration(
              labelText: 'OPPONENT TEAM',
              prefixIcon: Icon(Icons.groups_outlined),
              border: OutlineInputBorder(),
            ),
            hint: const Text('Choose opponent team'),
            items: clubTeams
                .map(
                  (team) => DropdownMenuItem(
                    value: team.id,
                    child: Row(
                      children: [
                        ClubTeamLogo(
                          name: team.name,
                          logoUrl: team.logoUrl,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            team.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: _selectVisitorTeam,
          ),
        ),
        IconButton(
          onPressed: _addVisitorTeam,
          tooltip: 'Add visitor team',
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }

  void _saveVisitorSquad() {
    final team = _teamById(_selectedOpponentTeamId);
    if (team == null) return;
    final existingPlayers = {
      for (final player in team.members) player.name.toLowerCase(): player,
    };
    final players = <ClubPlayer>[];
    for (final entry in _opponentSquad.asMap().entries) {
      final member = entry.value;
      if (member.name.isEmpty) continue;
      final existing = existingPlayers[member.name.toLowerCase()];
      players.add(
        ClubPlayer(
          name: member.name,
          initials: ClubPlayer.initialsFromName(member.name),
          number: players.length + 1,
          role: member.role,
          runs: existing?.runs ?? 0,
          wickets: existing?.wickets ?? 0,
          average: existing?.average ?? 0,
          strikeRate: existing?.strikeRate ?? 0,
          bio: existing?.bio ?? '${member.role} for ${team.name}.',
          photoUrl: existing?.photoUrl ?? '',
          fullBio: existing?.fullBio ?? '',
          teamId: team.id,
        ),
      );
    }
    team.members
      ..clear()
      ..addAll(players);
    widget.onVisitorTeamChanged();
  }

  Widget _buildCaptainAndSuperSub({required bool home}) {
    final squad = home ? _homeSquad : _opponentSquad;
    final captain = home ? _homeCaptain : _opponentCaptain;
    final superSubEnabled =
        home ? _homeSuperSubEnabled : _opponentSuperSubEnabled;
    final superSub = home ? _homeSuperSub : _opponentSuperSub;
    final playingEleven = _startingEleven(squad).take(11).toList();
    final substitutes = squad
        .skip(11)
        .map((member) => member.name)
        .where((name) => name.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: playingEleven.contains(captain) ? captain : null,
          decoration: const InputDecoration(
            labelText: 'Select captain',
            prefixIcon: Icon(Icons.military_tech_outlined),
            border: OutlineInputBorder(),
          ),
          items: playingEleven
              .map((name) => DropdownMenuItem(value: name, child: Text(name)))
              .toList(),
          onChanged: (value) => setState(() {
            if (home) {
              _homeCaptain = value;
            } else {
              _opponentCaptain = value;
            }
          }),
        ),
        Material(
          color: ClubColors.surface,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Select a Super Sub'),
            subtitle: const Text(
              'Enable to nominate a player outside the XI.',
            ),
            value: superSubEnabled,
            onChanged: (enabled) => setState(() {
              if (home) {
                _homeSuperSubEnabled = enabled;
                if (!enabled) _homeSuperSub = null;
              } else {
                _opponentSuperSubEnabled = enabled;
                if (!enabled) _opponentSuperSub = null;
              }
            }),
          ),
        ),
        if (superSubEnabled)
          if (substitutes.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Add a substitute player after the first 11 players.',
                style: TextStyle(color: ClubColors.muted, fontSize: 12),
              ),
            )
          else
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: substitutes.contains(superSub) ? superSub : null,
              decoration: const InputDecoration(
                labelText: 'Super Sub',
                prefixIcon: Icon(Icons.swap_horiz_rounded),
                border: OutlineInputBorder(),
              ),
              items: substitutes
                  .map((name) =>
                      DropdownMenuItem(value: name, child: Text(name)))
                  .toList(),
              onChanged: (value) => setState(() {
                if (home) {
                  _homeSuperSub = value;
                } else {
                  _opponentSuperSub = value;
                }
              }),
            ),
      ],
    );
  }

  void _refreshSelections() {
    final batters = _eligibleBatters(_setupBattingSquad);
    final bowlers = _eligibleBowlers(_setupBowlingSquad);
    _openingBatterOne = batters.contains(_openingBatterOne)
        ? _openingBatterOne
        : batters.isEmpty
            ? null
            : batters.first;
    _openingBatterTwo = batters.contains(_openingBatterTwo) &&
            _openingBatterTwo != _openingBatterOne
        ? _openingBatterTwo
        : batters.where((name) => name != _openingBatterOne).isEmpty
            ? null
            : batters.firstWhere((name) => name != _openingBatterOne);
    _openingBowler = bowlers.contains(_openingBowler)
        ? _openingBowler
        : bowlers.isEmpty
            ? null
            : bowlers.first;
  }

  void _addSquadMember(List<_SquadMember> squad) {
    if (squad.lastOrNull?.name.isEmpty ?? false) return;
    setState(() {
      final member = _SquadMember('', role: 'Batter');
      squad.add(member);
      _autoAddEligibleMembers.add(member);
      _refreshSelections();
    });
  }

  void _removeSquadMember(List<_SquadMember> squad, _SquadMember member) {
    _playerFieldTimers.remove(member)?.cancel();
    _autoAddEligibleMembers.remove(member);
    setState(() {
      squad.remove(member);
      member.dispose();
      _refreshSelections();
    });
  }

  void _scheduleNextPlayerField(
    List<_SquadMember> squad,
    _SquadMember member,
    String value,
  ) {
    _playerFieldTimers.remove(member)?.cancel();
    if (!_autoAddEligibleMembers.contains(member) ||
        squad.lastOrNull != member ||
        value.trim().isEmpty) {
      return;
    }

    _playerFieldTimers[member] = Timer(const Duration(seconds: 1), () {
      _playerFieldTimers.remove(member);
      if (!mounted ||
          !squad.contains(member) ||
          squad.lastOrNull != member ||
          member.name.isEmpty) {
        return;
      }
      setState(() {
        final nextMember = _SquadMember('', role: 'Batter');
        squad.add(nextMember);
        _autoAddEligibleMembers.add(nextMember);
        _refreshSelections();
      });
    });
  }

  Widget _buildSquadEditor({
    required String teamName,
    required List<_SquadMember> squad,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    teamName,
                    style: const TextStyle(
                      color: ClubColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${squad.length} players in squad',
                    style: const TextStyle(
                      color: ClubColors.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => _addSquadMember(squad),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add player'),
              style: TextButton.styleFrom(
                foregroundColor: ClubColors.ink,
                backgroundColor: ClubColors.gold.withValues(alpha: 0.18),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        ...squad.asMap().entries.map((entry) {
          final index = entry.key;
          final member = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
              decoration: BoxDecoration(
                color: ClubColors.paper,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ClubColors.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ClubColors.ink,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: ClubColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: member.nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'Enter player name',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        hintStyle: TextStyle(
                          color: ClubColors.muted.withValues(alpha: 0.85),
                          fontSize: 14,
                        ),
                      ),
                      style: const TextStyle(
                        color: ClubColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      onChanged: (value) {
                        setState(_refreshSelections);
                        _scheduleNextPlayerField(squad, member, value);
                      },
                    ),
                  ),
                  IconButton(
                    onPressed: () => _removeSquadMember(squad, member),
                    tooltip: member.name.isEmpty
                        ? 'Remove player'
                        : 'Remove ${member.name}',
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      foregroundColor: ClubColors.muted,
                      backgroundColor: ClubColors.surface,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlayerSelector({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    if (options.isEmpty) {
      return TextFormField(
        initialValue: value ?? '',
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: '$label name',
          prefixIcon: Icon(
            label == 'Opening bowler'
                ? Icons.sports_cricket_rounded
                : Icons.person_outline_rounded,
          ),
          border: const OutlineInputBorder(),
        ),
        onChanged: onChanged,
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: options.contains(value) ? value : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          label == 'Opening bowler'
              ? Icons.sports_cricket_rounded
              : Icons.person_outline_rounded,
        ),
        border: const OutlineInputBorder(),
      ),
      items: options
          .map(
            (player) => DropdownMenuItem(value: player, child: Text(player)),
          )
          .toList(),
      onChanged: onChanged,
      hint: Text(label),
    );
  }

  Map<String, dynamic> _captureLiveScoringState() {
    List<Map<String, dynamic>> squadSnapshot(List<_SquadMember> squad) => squad
        .map(
          (member) => <String, dynamic>{
            'name': member.name,
            'role': member.role,
          },
        )
        .toList();

    return <String, dynamic>{
      'striker': _striker,
      'nonStriker': _nonStriker,
      'currentBowler': _currentBowler,
      'nextBatterIndex': _nextBatterIndex,
      'battingPlayers': _battingPlayers,
      'currentOverBalls': _currentOverBalls,
      'eventLog': _eventLog,
      'partnershipRuns': _partnershipRuns,
      'partnershipBalls': _partnershipBalls,
      'extras': _extras,
      'extrasByType': {
        for (final entry in _extrasByType.entries) entry.key.name: entry.value,
      },
      'batterRuns': _batterRuns,
      'batterBalls': _batterBalls,
      'batterFours': _batterFours,
      'batterSixes': _batterSixes,
      'batterDismissals': _batterDismissals,
      'bowlerRuns': _bowlerRuns,
      'bowlerBalls': _bowlerBalls,
      'bowlerWickets': _bowlerWickets,
      'homeSquad': squadSnapshot(_homeSquad),
      'opponentSquad': squadSnapshot(_opponentSquad),
      'homeCaptain': _homeCaptain,
      'opponentCaptain': _opponentCaptain,
      'homeSuperSubEnabled': _homeSuperSubEnabled,
      'opponentSuperSubEnabled': _opponentSuperSubEnabled,
      'homeSuperSub': _homeSuperSub,
      'opponentSuperSub': _opponentSuperSub,
      'tossWinner': _tossWinner,
      'tossDecision': _tossDecision.name,
      'openingBatterOne': _openingBatterOne,
      'openingBatterTwo': _openingBatterTwo,
      'openingBowler': _openingBowler,
      'ballType': _ballType,
      'matchFormat': _matchFormat.name,
      'powerplayOvers': _powerplayOvers,
      'scorepadTheme': _scorepadTheme?.name,
      'scorepadColumns': _scorepadColumns,
      'pendingExtra': _pendingExtra?.name,
      'activeQuickAction': _activeQuickAction,
      'matchPaused': _matchPaused,
    };
  }

  LiveMatchSummary _currentSummary() {
    final fixture = _activeSetupType == _MatchSetupType.series
        ? null
        : widget.fixtureToScore;
    return LiveMatchSummary(
      title: _currentMatchTitle,
      opponent: _opponentController.text.trim(),
      homeTeam: _homeTeam,
      battingTeam: _battingTeam,
      bowlingTeam: _bowlingTeam,
      runs: _runs,
      wickets: _wickets,
      balls: _balls,
      overs: _overs,
      venue: fixture?.venue ?? 'Venue to be confirmed',
      date: fixture?.date ?? 'Today',
      time: fixture?.time ?? 'TBC',
      competition: fixture?.competition ?? _currentMatchTitle,
      isHome: fixture?.isHome ?? true,
      isSecondInnings: _isSecondInnings,
      firstInningsRuns: _firstInningsRuns,
      targetRuns: _targetRuns,
      usesDlsTarget: _usesDlsTarget,
      scoringState: _captureLiveScoringState(),
    );
  }

  void _notifyProgress() {
    widget.onProgressChanged(_currentSummary());
  }

  void _ensureSetupPlayer(
    List<_SquadMember> squad,
    String? player,
    String role,
  ) {
    final name = player?.trim() ?? '';
    if (name.isEmpty ||
        squad
            .any((member) => member.name.toLowerCase() == name.toLowerCase())) {
      return;
    }
    squad.add(_SquadMember(name, role: role));
  }

  Future<void> _finishMatch() async {
    if (!_matchStarted || _isFinishingMatch) return;
    _isFinishingMatch = true;
    final summary = _currentSummary();
    String? winner;
    if (_isSecondInnings && _firstInningsRuns != null) {
      if (_runs > _firstInningsRuns!) {
        winner = _battingTeam;
      } else if (_runs < _firstInningsRuns!) {
        winner = _bowlingTeam;
      }
    }
    final wicketsRemaining = (10 - _wickets).clamp(0, 10);
    final winMargin = winner == _battingTeam
        ? 'by $wicketsRemaining wickets'
        : winner == _bowlingTeam && _firstInningsRuns != null
            ? 'by ${_firstInningsRuns! - _runs} runs'
            : '';
    final result = winner == null
        ? _isSecondInnings
            ? 'Match tied'
            : 'Match ended without a winner'
        : winner == summary.homeTeam
            ? 'Won $winMargin'
            : 'Lost $winMargin';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          winner == null ? 'Match complete' : 'Congratulations, $winner!',
        ),
        content: Text(
          winner == null ? result : '$winner won $winMargin.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted) {
      _isFinishingMatch = false;
      return;
    }

    final manOfTheMatch = await _showManOfTheMatchDialog();
    if (!mounted) {
      _isFinishingMatch = false;
      return;
    }

    final firstInningsTeam =
        _battingTeam == _homeTeam ? _opponentController.text.trim() : _homeTeam;
    final firstScore = _firstInningsRuns;
    final finalScore = _isSecondInnings && firstScore != null
        ? '$firstInningsTeam $firstScore, ${summary.battingTeam} ${summary.score} (${summary.oversText} overs)'
        : '${summary.battingTeam} ${summary.score} (${summary.oversText} overs)';
    final completedFixture = ClubFixture(
      opponent: summary.opponent,
      venue: summary.venue,
      date: summary.date,
      time: summary.time,
      competition: summary.competition,
      isHome: summary.isHome,
      homeTeamName: summary.homeTeam,
      result: result,
      falconsScore: _resultScoreForTeam(summary.homeTeam, summary),
      opponentScore: _resultScoreForTeam(summary.opponent, summary),
      manOfTheMatch: manOfTheMatch,
      inningsScorecards: [
        if (_firstInningsScorecard != null)
          _toMatchInningsScorecard(_firstInningsScorecard!),
        _toMatchInningsScorecard(_captureCurrentScorecard()),
      ],
    );

    setState(() {
      _isFinishingMatch = false;
      _matchStarted = false;
      _matchPaused = false;
      _matchCompleted = true;
      _completedFixture = completedFixture;
      if (_activeSetupType == _MatchSetupType.series) {
        _seriesMatchesPlayed++;
        if (_activeSeries != null) {
          _activeSeries!.matchesPlayed = _seriesMatchesPlayed;
        }
      }
      _archivedMatches.removeWhere(
        (fixture) =>
            fixture.opponent == completedFixture.opponent &&
            fixture.date == completedFixture.date &&
            fixture.time == completedFixture.time,
      );
      _archivedMatches.insert(0, completedFixture);
      if (_archivedMatches.length > 10) {
        _archivedMatches.removeRange(10, _archivedMatches.length);
      }
      _eventLog.insert(0, 'Match ended: $finalScore');
    });
    widget.onProgressChanged(null);
    widget.onMatchCompleted(completedFixture);
  }

  String _resultScoreForTeam(String team, LiveMatchSummary summary) {
    if (_firstInningsScorecard != null) {
      final firstInnings = _firstInningsScorecard!;
      if (firstInnings.battingTeam == team) {
        return '${firstInnings.runs}/${firstInnings.wickets}';
      }
      if (summary.battingTeam == team) return summary.score;
      return '—';
    }
    return summary.battingTeam == team ? summary.score : '—';
  }

  String _calculateBestPerformer() {
    final performanceScores = <String, double>{};

    void addScore(String player, double points) {
      final name = player.trim();
      if (name.isEmpty) return;
      performanceScores[name] = (performanceScores[name] ?? 0.0) + points;
    }

    final scorecards = [
      if (_firstInningsScorecard != null)
        _toMatchInningsScorecard(_firstInningsScorecard!),
      _toMatchInningsScorecard(_captureCurrentScorecard()),
    ];

    for (final scorecard in scorecards) {
      for (final batter in scorecard.batters) {
        double pts = batter.runs.toDouble();
        pts += batter.fours * 1.0;
        pts += batter.sixes * 2.0;
        if (batter.runs >= 50) pts += 25.0;
        if (batter.runs >= 100) pts += 50.0;
        addScore(batter.name, pts);
      }
      for (final bowler in scorecard.bowlers) {
        double pts = bowler.wickets * 25.0;
        if (bowler.balls > 0) {
          final econ = bowler.runs * 6 / bowler.balls;
          if (econ < 6.0) {
            pts += 15.0;
          } else if (econ < 8.0) {
            pts += 8.0;
          }
        }
        addScore(bowler.name, pts);
      }
    }

    if (performanceScores.isEmpty) {
      return _striker.isNotEmpty ? _striker : 'Match MVP';
    }

    final sorted = performanceScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  Future<String?> _showManOfTheMatchDialog() async {
    final players = <String>{
      ..._homeSquad.map((member) => member.name),
      ..._opponentSquad.map((member) => member.name),
      ..._battingPlayers,
    }.where((player) => player.trim().isNotEmpty).toList();

    final bestPerformer = _calculateBestPerformer();
    var selectedPlayer = players.contains(bestPerformer)
        ? bestPerformer
        : (players.contains(_striker) ? _striker : players.firstOrNull);
    var enteredPlayer = '';
    String? errorText;

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Man of the match'),
          content: players.isEmpty
              ? TextField(
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Player name',
                    errorText: errorText,
                  ),
                  onChanged: (value) => enteredPlayer = value,
                )
              : DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedPlayer,
                  decoration: const InputDecoration(
                    labelText: 'Select player',
                    border: OutlineInputBorder(),
                  ),
                  items: players
                      .map(
                        (player) => DropdownMenuItem(
                          value: player,
                          child: Text(player),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => selectedPlayer = value),
                ),
          actions: [
            FilledButton(
              onPressed: () {
                final player =
                    players.isEmpty ? enteredPlayer.trim() : selectedPlayer;
                if (player == null || player.trim().isEmpty) {
                  setDialogState(() => errorText = 'Enter a player name.');
                  return;
                }
                Navigator.of(dialogContext).pop(player.trim());
              },
              child: const Text('Save award'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _completeCurrentInnings() async {
    if (!_matchStarted) return;
    if (_isSecondInnings) {
      await _finishMatch();
      return;
    }

    final firstInningsRuns = _runs;
    final chasingSquad =
        _battingTeam == _homeTeam ? _opponentSquad : _homeSquad;
    final bowlingSquad =
        _battingTeam == _homeTeam ? _homeSquad : _opponentSquad;
    final batters = _eligibleBatters(chasingSquad);
    final bowlers = _eligibleBowlers(bowlingSquad);

    var revisedTargetInput = '${firstInningsRuns + 1}';
    var revisedOversInput = '$_overs';
    String? selectedBatterOne = batters.firstOrNull;
    String? selectedBatterTwo =
        batters.where((player) => player != selectedBatterOne).firstOrNull;
    String? selectedBowler = bowlers.firstOrNull;
    var enteredBatterOne = '';
    var enteredBatterTwo = '';
    var enteredBowler = '';
    String? validationError;
    var useDlsTarget = false;
    final setup = await showDialog<_SecondInningsSetup>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('First innings complete'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_battingTeam scored $firstInningsRuns. '
                    '$_bowlingTeam need ${firstInningsRuns + 1} to win.',
                  ),
                  const SizedBox(height: 12),
                  if (batters.isNotEmpty)
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedBatterOne,
                      decoration: const InputDecoration(
                        labelText: 'Opening batter',
                        border: OutlineInputBorder(),
                      ),
                      items: batters
                          .map((name) =>
                              DropdownMenuItem(value: name, child: Text(name)))
                          .toList(),
                      onChanged: (value) => setDialogState(() {
                        if (value == null) return;
                        selectedBatterOne = value;
                        if (selectedBatterTwo == value) {
                          selectedBatterTwo = batters
                              .where((player) => player != value)
                              .firstOrNull;
                        }
                      }),
                    ),
                  if (batters.isEmpty)
                    TextField(
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Opening batter',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => enteredBatterOne = value,
                    ),
                  const SizedBox(height: 10),
                  if (batters.length > 1)
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedBatterTwo,
                      decoration: const InputDecoration(
                        labelText: 'Non-striker',
                        border: OutlineInputBorder(),
                      ),
                      items: batters
                          .where((name) => name != selectedBatterOne)
                          .map((name) =>
                              DropdownMenuItem(value: name, child: Text(name)))
                          .toList(),
                      onChanged: (value) => setDialogState(() {
                        if (value != null) selectedBatterTwo = value;
                      }),
                    ),
                  if (batters
                      .where((name) => name != selectedBatterOne)
                      .isEmpty)
                    TextField(
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Non-striker',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => enteredBatterTwo = value,
                    ),
                  const SizedBox(height: 10),
                  if (bowlers.isNotEmpty)
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedBowler,
                      decoration: const InputDecoration(
                        labelText: 'Opening bowler',
                        border: OutlineInputBorder(),
                      ),
                      items: bowlers
                          .map((name) =>
                              DropdownMenuItem(value: name, child: Text(name)))
                          .toList(),
                      onChanged: (value) => setDialogState(() {
                        if (value != null) selectedBowler = value;
                      }),
                    ),
                  if (bowlers.isEmpty)
                    TextField(
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Opening bowler',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => enteredBowler = value,
                    ),
                  if (validationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: const TextStyle(color: ClubColors.red),
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use DLS revised target'),
                    value: useDlsTarget,
                    onChanged: (value) =>
                        setDialogState(() => useDlsTarget = value),
                  ),
                  if (useDlsTarget)
                    TextFormField(
                      initialValue: revisedTargetInput,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Official DLS target',
                        helperText:
                            'Enter the revised target from the match officials.',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => revisedTargetInput = value,
                    ),
                  if (useDlsTarget) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      initialValue: revisedOversInput,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'DLS overs for chase',
                        helperText:
                            'Enter the revised innings overs from the match officials.',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => revisedOversInput = value,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('End match'),
            ),
            FilledButton(
              onPressed: () {
                final target = useDlsTarget
                    ? int.tryParse(revisedTargetInput.trim())
                    : firstInningsRuns + 1;
                final revisedOvers = useDlsTarget
                    ? int.tryParse(revisedOversInput.trim())
                    : _overs;
                if (target == null ||
                    target < 1 ||
                    revisedOvers == null ||
                    revisedOvers < 1 ||
                    revisedOvers > _overs) {
                  return;
                }
                final batterOne = enteredBatterOne.trim().isNotEmpty
                    ? enteredBatterOne.trim()
                    : selectedBatterOne;
                final batterTwo = enteredBatterTwo.trim().isNotEmpty
                    ? enteredBatterTwo.trim()
                    : selectedBatterTwo;
                final bowler = enteredBowler.trim().isNotEmpty
                    ? enteredBowler.trim()
                    : selectedBowler;
                if (batterOne == null ||
                    batterTwo == null ||
                    bowler == null ||
                    batterOne.toLowerCase() == batterTwo.toLowerCase()) {
                  setDialogState(() {
                    validationError =
                        'Enter two different batters and an opening bowler.';
                  });
                  return;
                }
                Navigator.of(dialogContext).pop(
                  _SecondInningsSetup(
                    batterOne: batterOne,
                    batterTwo: batterTwo,
                    bowler: bowler,
                    target: target,
                    overs: revisedOvers,
                    usesDlsTarget: useDlsTarget,
                  ),
                );
              },
              child: const Text('Start second innings'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (setup == null) {
      await _finishMatch();
      return;
    }

    setState(() {
      _firstInningsScorecard = _captureCurrentScorecard();
      _firstInningsRuns = firstInningsRuns;
      _targetRuns = setup.target;
      _usesDlsTarget = setup.usesDlsTarget;
      _overs = setup.overs;
      if (_activePowerplayOvers > setup.overs) {
        _powerplayOvers = setup.overs;
      }
      _isSecondInnings = true;
      _matchPaused = false;
      _battingTeam = _bowlingTeam;
      _bowlingTeam = _battingTeam == _homeTeam
          ? _opponentController.text.trim()
          : _homeTeam;
      _runs = 0;
      _wickets = 0;
      _balls = 0;
      _extras = 0;
      _partnershipRuns = 0;
      _partnershipBalls = 0;
      _extrasByType.clear();
      _currentOverBalls.clear();
      _scoreHistory.clear();
      _striker = setup.batterOne;
      _nonStriker = setup.batterTwo;
      final battingSquad =
          _battingTeam == _homeTeam ? _homeSquad : _opponentSquad;
      for (final player in [setup.batterOne, setup.batterTwo]) {
        if (!battingSquad.any(
          (member) => member.name.toLowerCase() == player.toLowerCase(),
        )) {
          battingSquad.add(_SquadMember(player, role: 'Batter'));
        }
      }
      _battingPlayers = [
        setup.batterOne,
        setup.batterTwo,
        ..._startingEleven(battingSquad).where(
          (player) => player != setup.batterOne && player != setup.batterTwo,
        ),
      ];
      _resetBattingStats();
      _resetBowlingStats();
      _batterDismissals.clear();
      _batterFours.clear();
      _batterSixes.clear();
      _registerOrAddBowler(setup.bowler);
      _nextBatterIndex = 2;
      _eventLog.insert(
        0,
        'Second innings: $_battingTeam need ${setup.target} to win'
        '${setup.usesDlsTarget ? ' (DLS target)' : ''}.',
      );
    });
    _notifyProgress();
  }

  Future<void> _confirmEndInnings() async {
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this innings?'),
        content: const Text(
          'The current innings score will be saved before the chase.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep scoring'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('End innings'),
          ),
        ],
      ),
    );
    if (shouldEnd == true && mounted) await _completeCurrentInnings();
  }

  Future<void> _confirmEndMatch() async {
    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this match?'),
        content: const Text('The current score will be saved as the result.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep scoring'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('End match'),
          ),
        ],
      ),
    );
    if (shouldEnd == true && mounted) await _finishMatch();
  }

  Future<void> _handleLiveMatchAction(_LiveMatchAction action) async {
    switch (action) {
      case _LiveMatchAction.pause:
        if (!_matchPaused) {
          setState(() {
            _matchPaused = true;
            _eventLog.insert(0, 'Match paused.');
          });
          _notifyProgress();
        }
        break;
      case _LiveMatchAction.resume:
        if (_matchPaused) {
          setState(() {
            _matchPaused = false;
            _eventLog.insert(0, 'Match resumed.');
          });
          _notifyProgress();
        }
        break;
      case _LiveMatchAction.endInnings:
        await _confirmEndInnings();
        break;
      case _LiveMatchAction.endMatch:
        await _confirmEndMatch();
        break;
      case _LiveMatchAction.abandon:
        await _confirmAbandonMatch();
        break;
    }
  }

  Future<void> _confirmAbandonMatch() async {
    final shouldAbandon = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abandon this match?'),
        content: const Text('The live score will be discarded.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep match'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Abandon match'),
          ),
        ],
      ),
    );
    if (shouldAbandon != true || !mounted) return;
    setState(() {
      _matchStarted = false;
      _matchPaused = false;
      _matchCompleted = false;
      _completedFixture = null;
      _setupStep = 0;
      _pendingExtra = null;
      _activeQuickAction = null;
      _scoreHistory.clear();
    });
    widget.onProgressChanged(null);
  }

  void _startMatch() {
    final homeTeam = activeClubTeam.name;
    _homeTeamController.text = homeTeam;
    _selectedHomeTeamId = activeClubTeam.id;
    final opponent = _opponentController.text.trim();
    final enteredOvers = int.tryParse(_oversController.text.trim());
    final seriesLength = _selectedSeriesLength;
    _ensureSetupPlayer(_setupBattingSquad, _openingBatterOne, 'Batter');
    _ensureSetupPlayer(_setupBattingSquad, _openingBatterTwo, 'Batter');
    _ensureSetupPlayer(_setupBowlingSquad, _openingBowler, 'Bowler');
    final homePlayers = _startingEleven(_homeSquad);
    final opponentPlayers = _startingEleven(_opponentSquad);
    if (_needsTeamSelection &&
        (_selectedHomeTeamId == null || _selectedOpponentTeamId == null)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Select both teams to start.')),
        );
      return;
    }
    if (_activeSetupType == _MatchSetupType.series &&
        (_seriesMatchesPlayed == 0
            ? seriesLength == null
            : _seriesTotalMatches <= 0)) {
      _showSetupMessage('Enter a valid series length of at least 1 match.');
      return;
    }
    if (homeTeam.isEmpty || opponent.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Add both team names to start.')),
        );
      return;
    }
    if (homeTeam.toLowerCase() == opponent.toLowerCase()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Team names must be different.')),
        );
      return;
    }
    if (!_addPlayersDuringMatch &&
        (homePlayers.length < 11 || homePlayers.toSet().length < 11)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Enter 11 players for your team.')),
        );
      return;
    }
    if (opponentPlayers.toSet().length != opponentPlayers.length) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Remove duplicate names from the opponent squad.'),
          ),
        );
      return;
    }
    if (!_addPlayersDuringMatch &&
        (_homeCaptain == null ||
            !homePlayers.take(11).contains(_homeCaptain))) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Select a captain for your team.')),
        );
      return;
    }
    if (_opponentCaptain != null &&
        !opponentPlayers.take(11).contains(_opponentCaptain)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Select a captain in the opponent squad.'),
          ),
        );
      return;
    }
    if (!_addPlayersDuringMatch &&
        _homeSuperSubEnabled &&
        _homeSuperSub == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Choose your Super Sub or turn off that option.'),
          ),
        );
      return;
    }
    if (enteredOvers == null || enteredOvers < 1 || enteredOvers > 50) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Enter between 1 and 50 overs.')),
        );
      return;
    }
    final tossWinner = _tossWinner == homeTeam ? homeTeam : opponent;
    final battingFirst = _tossDecision == TossDecision.bat
        ? tossWinner
        : (tossWinner == homeTeam ? opponent : homeTeam);
    final battingPlayers =
        (battingFirst == homeTeam ? homePlayers : opponentPlayers)
            .take(11)
            .toList();
    final openingBatters = _eligibleBatters(
      battingFirst == homeTeam ? _homeSquad : _opponentSquad,
    );
    final openingBowlers = _eligibleBowlers(
      battingFirst == homeTeam ? _opponentSquad : _homeSquad,
    );
    if (_openingBatterOne == null ||
        _openingBatterTwo == null ||
        _openingBatterOne == _openingBatterTwo ||
        _openingBowler == null ||
        !openingBatters.contains(_openingBatterOne) ||
        !openingBatters.contains(_openingBatterTwo) ||
        !openingBowlers.contains(_openingBowler)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Select two different opening batters and an eligible opening bowler.',
            ),
          ),
        );
      return;
    }
    if (_activeSetupType == _MatchSetupType.series && _activeSeries != null) {
      _activeSeries!.hostTeamId = activeClubTeam.id;
      _activeSeries!.opponentTeamId = _selectedOpponentTeamId;
    }
    _saveVisitorSquad();
    final orderedBattingPlayers = [
      _openingBatterOne!,
      _openingBatterTwo!,
      ...battingPlayers.where(
        (player) => player != _openingBatterOne && player != _openingBatterTwo,
      ),
    ];

    setState(() {
      if (_activeSetupType == _MatchSetupType.series &&
          _seriesMatchesPlayed == 0) {
        _seriesTotalMatches = seriesLength!;
      }
      _matchStarted = true;
      _matchPaused = false;
      _matchCompleted = false;
      _completedFixture = null;
      _overs = enteredOvers;
      _powerplayOvers = enteredOvers < 6 ? enteredOvers : 6;
      _battingTeam = battingFirst;
      _bowlingTeam = battingFirst == homeTeam ? opponent : homeTeam;
      _battingPlayers = orderedBattingPlayers;
      _resetBattingStats();
      _resetBowlingStats();
      _batterDismissals.clear();
      _batterFours.clear();
      _batterSixes.clear();
      _striker = _openingBatterOne!;
      _nonStriker = _openingBatterTwo!;
      _nextBatterIndex = 2;
      _registerOrAddBowler(_openingBowler!);
      if (_currentBowler.isEmpty) {
        _currentBowler = '$_bowlingTeam bowler';
      }
      _eventLog.clear();
      _currentOverBalls.clear();
      _eventLog.add(
        'Match started: $_battingTeam vs $_bowlingTeam • $_matchFormatLabel • $_overs overs',
      );
      _eventLog.add(
        'Toss: $tossWinner elected to ${_tossDecision == TossDecision.bat ? 'bat' : 'bowl'}.',
      );
      _eventLog.add(
        'Captains: $_homeCaptain ($homeTeam), '
        '${_opponentCaptain ?? 'not provided'} ($opponent).',
      );
      if (_homeSuperSubEnabled) {
        _eventLog.add('Super Sub for $homeTeam: $_homeSuperSub.');
      }
      if (_opponentSuperSubEnabled && _opponentSuperSub != null) {
        _eventLog.add('Super Sub for $opponent: $_opponentSuperSub.');
      }
      _runs = 0;
      _wickets = 0;
      _balls = 0;
      _extras = 0;
      _partnershipRuns = 0;
      _partnershipBalls = 0;
      _extrasByType.clear();
      _isSecondInnings = false;
      _firstInningsScorecard = null;
      _usesDlsTarget = false;
      _firstInningsRuns = null;
      _targetRuns = null;
      _pendingExtra = null;
    });
    _notifyProgress();
  }

  Future<void> _continueSetupStep() async {
    if (_setupStep == 0) {
      if (_needsTeamSelection &&
          (_selectedHomeTeamId == null || _selectedOpponentTeamId == null)) {
        _showSetupMessage('Select both teams to continue.');
        return;
      }
      if (_activeSetupType == _MatchSetupType.series &&
          _seriesMatchesPlayed == 0 &&
          _selectedSeriesLength == null) {
        _showSetupMessage('Enter a valid series length of at least 1 match.');
        return;
      }
      final homeTeam = _homeTeamController.text.trim();
      final opponent = _opponentController.text.trim();
      if (homeTeam.isEmpty) {
        _showSetupMessage('Enter your team name.');
        return;
      }
      if (opponent.isEmpty ||
          homeTeam.toLowerCase() == opponent.toLowerCase()) {
        _showSetupMessage('Enter two different team names.');
        return;
      }
      final enteredOvers = int.tryParse(_oversController.text.trim());
      if (enteredOvers == null || enteredOvers < 1 || enteredOvers > 50) {
        _showSetupMessage('Enter between 1 and 50 overs.');
        return;
      }
      try {
        await widget.onHostTeamConfigured(homeTeam);
      } catch (error) {
        _showSetupMessage('Could not save your team: $error');
        return;
      }
      if (!mounted) return;
    } else if (_setupStep == 1) {
      if (!_addPlayersDuringMatch) {
        final homePlayers = _startingEleven(_homeSquad);
        if (homePlayers.length < 11 || homePlayers.toSet().length < 11) {
          _showSetupMessage('Enter 11 different players for your team.');
          return;
        }
        if (_homeCaptain == null ||
            !homePlayers.take(11).contains(_homeCaptain)) {
          _showSetupMessage('Select a captain for your team.');
          return;
        }
        if (_homeSuperSubEnabled && _homeSuperSub == null) {
          _showSetupMessage('Choose your Super Sub or turn off that option.');
          return;
        }
      }
      _saveVisitorSquad();
    }
    setState(() {
      _setupStepDirection = 1;
      _setupStep = (_setupStep + 1).clamp(0, 3);
    });
  }

  void _showSetupMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildSetupProgress() {
    const steps = ['Teams', 'Rules', 'Squad', 'Toss & Openers'];
    const icons = [
      Icons.groups_rounded,
      Icons.tune_rounded,
      Icons.badge_rounded,
      Icons.emoji_events_rounded,
    ];
    return ClubSurfaceCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'YOUR MATCH SETUP',
                style: const TextStyle(
                  color: ClubColors.goldDark,
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${_setupStep + 1} / ${steps.length}',
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              child: LinearProgressIndicator(
                value: (_setupStep + 1) / steps.length,
                minHeight: 5,
                backgroundColor: ClubColors.line,
                color: ClubColors.goldDark,
              ),
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              for (var index = 0; index < steps.length; index++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: index < _setupStep
                                ? ClubColors.green
                                : index == _setupStep
                                    ? ClubColors.ink
                                    : ClubColors.paper,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            index < _setupStep
                                ? Icons.check_rounded
                                : icons[index],
                            size: 15,
                            color: index <= _setupStep
                                ? ClubColors.gold
                                : ClubColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          steps[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: index == _setupStep
                                ? ClubColors.ink
                                : ClubColors.muted,
                            fontSize: 9,
                            fontWeight: index == _setupStep
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSetupStepIntro() {
    const titles = [
      'Teams & Ball Type',
      'Match Rules & Settings',
      'Squad & Playing XI',
      'Toss & Openers',
    ];
    const descriptions = [
      'Choose host and visitor teams, competition, and ball type.',
      'Configure overs per innings, powerplay limit, max wickets, and super sub.',
      'Add your playing XI and specify captains and wicket-keepers.',
      'Record the toss decision and select opening batters & bowler.',
    ];
    const icons = [
      Icons.stadium_rounded,
      Icons.tune_rounded,
      Icons.groups_rounded,
      Icons.sports_cricket_rounded,
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ClubColors.ink, Color(0xFF263B51)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: ClubColors.gold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ClubColors.gold.withValues(alpha: 0.32),
              ),
            ),
            child: Icon(icons[_setupStep], color: ClubColors.gold, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_setupStep],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descriptions[_setupStep],
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.76),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _setupFooterLabel {
    return switch (_setupStep) {
      0 => 'Next: Match Rules',
      1 => 'Next: Squad & Playing XI',
      2 => 'Next: Toss & Openers',
      _ => 'START MATCH NOW',
    };
  }

  Widget _buildSetupFooter({
    required String label,
    required VoidCallback onPressed,
  }) {
    return Row(
      children: [
        if (_setupStep > 0)
          TextButton.icon(
            onPressed: () => setState(() {
              _setupStepDirection = -1;
              _setupStep--;
            }),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
        if (_setupStep > 0) const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(
              _setupStep == 3
                  ? Icons.play_arrow_rounded
                  : Icons.arrow_forward_rounded,
            ),
            label: Text(label),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: ClubColors.ink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _undoLastAction() async {
    if (!_matchStarted || _matchPaused || _scoreHistory.isEmpty) return;
    final previous = _scoreHistory.removeLast();
    setState(() {
      _runs = previous.runs;
      _wickets = previous.wickets;
      _balls = previous.balls;
      _extras = previous.extras;
      _partnershipRuns = previous.partnershipRuns;
      _partnershipBalls = previous.partnershipBalls;
      _extrasByType
        ..clear()
        ..addAll(previous.extrasByType);
      _striker = previous.striker;
      _nonStriker = previous.nonStriker;
      _currentBowler = previous.currentBowler;
      _nextBatterIndex = previous.nextBatterIndex;
      _currentOverBalls
        ..clear()
        ..addAll(previous.currentOverBalls);
      _eventLog
        ..clear()
        ..addAll(previous.eventLog);
      _activeQuickAction = null;
      _batterRuns
        ..clear()
        ..addAll(previous.batterRuns);
      _batterBalls
        ..clear()
        ..addAll(previous.batterBalls);
      _batterDismissals
        ..clear()
        ..addAll(previous.batterDismissals);
      _batterFours
        ..clear()
        ..addAll(previous.batterFours);
      _batterSixes
        ..clear()
        ..addAll(previous.batterSixes);
      _bowlerRuns
        ..clear()
        ..addAll(previous.bowlerRuns);
      _bowlerBalls
        ..clear()
        ..addAll(previous.bowlerBalls);
      _bowlerWickets
        ..clear()
        ..addAll(previous.bowlerWickets);
      _battingPlayers = List<String>.from(previous.battingPlayers);
    });
    if (mounted) _notifyProgress();
  }

  _ScoringSnapshot _captureScoringSnapshot() {
    return _ScoringSnapshot(
      runs: _runs,
      wickets: _wickets,
      balls: _balls,
      extras: _extras,
      partnershipRuns: _partnershipRuns,
      partnershipBalls: _partnershipBalls,
      extrasByType: Map<_PendingExtra, int>.from(_extrasByType),
      striker: _striker,
      nonStriker: _nonStriker,
      currentBowler: _currentBowler,
      nextBatterIndex: _nextBatterIndex,
      currentOverBalls: List<String>.from(_currentOverBalls),
      eventLog: List<String>.from(_eventLog),
      battingPlayers: List<String>.from(_battingPlayers),
      batterRuns: Map<String, int>.from(_batterRuns),
      batterBalls: Map<String, int>.from(_batterBalls),
      batterDismissals: Map<String, String>.from(_batterDismissals),
      batterFours: Map<String, int>.from(_batterFours),
      batterSixes: Map<String, int>.from(_batterSixes),
      bowlerRuns: Map<String, int>.from(_bowlerRuns),
      bowlerBalls: Map<String, int>.from(_bowlerBalls),
      bowlerWickets: Map<String, int>.from(_bowlerWickets),
    );
  }

  void _recordUndoPoint() {
    _scoreHistory.add(_captureScoringSnapshot());
  }

  String _wicketLabel(_WicketType wicketType) {
    switch (wicketType) {
      case _WicketType.bowled:
        return 'Bowled';
      case _WicketType.caught:
        return 'Caught';
      case _WicketType.lbw:
        return 'LBW';
      case _WicketType.runOut:
        return 'Run out';
      case _WicketType.stumped:
        return 'Stumped';
      case _WicketType.hitWicket:
        return 'Hit wicket';
    }
  }

  Future<void> _handleWicketTap() async {
    if (!_matchStarted || _matchPaused) return;
    if (_pendingExtra != null) {
      setState(() {
        _pendingExtra = null;
        _activeQuickAction = null;
      });
    }
    final runOutRunsController = TextEditingController();
    final wicketData = await showDialog<_WicketDialogResult?>(
      context: context,
      builder: (dialogContext) {
        _WicketType selectedType = _WicketType.caught;
        String? selectedPlayer;
        var enteredFielder = '';
        String? selectedReplacement;
        var enteredBatter = '';
        String? replacementError;
        final fielders = _fieldingPlayers();
        final eligibleReplacements = _battingPlayers
            .skip(_nextBatterIndex)
            .where((player) => player.isNotEmpty)
            .toList();
        selectedReplacement = eligibleReplacements.firstOrNull;

        return StatefulBuilder(
          builder: (context, setState) {
            final requiresFielder = selectedType == _WicketType.caught ||
                selectedType == _WicketType.runOut;

            return AlertDialog(
              scrollable: true,
              title: const Text('Wicket details'),
              content: SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('How was he dismissed?'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _WicketType.values.map((type) {
                        final label = _wicketLabel(type);
                        final selected = selectedType == type;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          onSelected: (_) => setState(() {
                            selectedType = type;
                            if (selectedType != _WicketType.caught &&
                                selectedType != _WicketType.runOut) {
                              selectedPlayer = null;
                            }
                          }),
                        );
                      }).toList(),
                    ),
                    if (requiresFielder) ...[
                      const SizedBox(height: 16),
                      Text(
                        selectedType == _WicketType.caught
                            ? 'Caught by'
                            : 'Run out by',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (fielders.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue: selectedPlayer ?? fielders.first,
                          decoration: const InputDecoration(
                            labelText: 'Select from squad',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          items: fielders
                              .map(
                                (player) => DropdownMenuItem(
                                  value: player,
                                  child: Text(player),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() {
                            selectedPlayer = value;
                          }),
                        ),
                      if (fielders.isEmpty)
                        TextField(
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Fielder name',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) => enteredFielder = value,
                        ),
                    ],
                    if (selectedType == _WicketType.runOut) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: runOutRunsController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Runs completed (optional)',
                          hintText: 'Leave blank for no runs',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Next batter',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    if (eligibleReplacements.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: selectedReplacement,
                        decoration: const InputDecoration(
                          labelText: 'Select from squad',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        items: eligibleReplacements
                            .map(
                              (player) => DropdownMenuItem(
                                value: player,
                                child: Text(player),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() {
                          selectedReplacement = value;
                        }),
                      ),
                    if (eligibleReplacements.isEmpty)
                      TextField(
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Next batter',
                          errorText: replacementError,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          enteredBatter = value;
                          if (replacementError != null) {
                            setState(() => replacementError = null);
                          }
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final replacement = enteredBatter.trim().isNotEmpty
                        ? enteredBatter.trim()
                        : selectedReplacement;
                    if (_wickets < 9 && replacement == null) {
                      setState(() {
                        replacementError = 'Add the next batter to continue.';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(_WicketDialogResult(
                      type: selectedType,
                      runs: selectedType == _WicketType.runOut
                          ? int.tryParse(runOutRunsController.text) ?? 0
                          : 0,
                      fielder: enteredFielder.trim().isNotEmpty
                          ? enteredFielder.trim()
                          : selectedPlayer,
                      replacementBatter: replacement,
                    ));
                  },
                  child: const Text('Save wicket'),
                ),
              ],
            );
          },
        );
      },
    );
    runOutRunsController.dispose();

    if (wicketData == null) return;
    if (wicketData.fielder != null &&
        wicketData.fielder!.trim().isNotEmpty &&
        (wicketData.type == _WicketType.caught ||
            wicketData.type == _WicketType.runOut)) {
      final fieldingSquad =
          _battingTeam == _homeTeam ? _opponentSquad : _homeSquad;
      final fielder = wicketData.fielder!.trim();
      if (!fieldingSquad.any(
        (member) => member.name.toLowerCase() == fielder.toLowerCase(),
      )) {
        fieldingSquad.add(_SquadMember(fielder, role: 'All-rounder'));
      }
    }
    if (wicketData.replacementBatter != null &&
        wicketData.replacementBatter!.isNotEmpty) {
      final enteredReplacement = wicketData.replacementBatter!.trim();
      final existingReplacement = _battingPlayers
          .where(
            (player) =>
                player.toLowerCase() == enteredReplacement.toLowerCase(),
          )
          .firstOrNull;
      final replacement = existingReplacement ?? enteredReplacement;
      final isUpcomingBatter = _battingPlayers
          .skip(_nextBatterIndex)
          .any((player) => player.toLowerCase() == replacement.toLowerCase());
      if (existingReplacement != null && !isUpcomingBatter) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('That player has already entered this innings.'),
            ),
          );
        return;
      }
      final battingSquad =
          _battingTeam == _homeTeam ? _homeSquad : _opponentSquad;
      if (!battingSquad.any(
        (member) => member.name.toLowerCase() == replacement.toLowerCase(),
      )) {
        battingSquad.add(_SquadMember(replacement, role: 'Batter'));
      }
      await _applyOutcome(
        runs: wicketData.runs,
        wicket: true,
        wicketType: wicketData.type,
        wicketContributor: wicketData.fielder,
        replacementBatter: replacement,
      );
      return;
    }

    await _applyOutcome(
      runs: wicketData.runs,
      wicket: true,
      wicketType: wicketData.type,
      wicketContributor: wicketData.fielder,
    );
  }

  void _resetBattingStats() {
    _batterRuns.clear();
    _batterBalls.clear();
    _batterFours.clear();
    _batterSixes.clear();
    for (final player in _battingPlayers) {
      if (player.trim().isEmpty) continue;
      _batterRuns[player] = 0;
      _batterBalls[player] = 0;
      _batterFours[player] = 0;
      _batterSixes[player] = 0;
    }
  }

  void _registerBatterStats(String player) {
    if (player.trim().isEmpty) return;
    _batterRuns.putIfAbsent(player, () => 0);
    _batterBalls.putIfAbsent(player, () => 0);
    _batterFours.putIfAbsent(player, () => 0);
    _batterSixes.putIfAbsent(player, () => 0);
  }

  void _recordBatterBoundaries(String player, int runs) {
    if (runs == 4) {
      _batterFours[player] = (_batterFours[player] ?? 0) + 1;
    } else if (runs == 6) {
      _batterSixes[player] = (_batterSixes[player] ?? 0) + 1;
    }
  }

  String _strikeRateText(String player) {
    final runs = _batterRuns[player] ?? 0;
    final balls = _batterBalls[player] ?? 0;
    if (balls == 0) return '0.00';
    return ((runs / balls) * 100).toStringAsFixed(2);
  }

  Widget _liveStatsHeader(
    String title,
    List<String> columns, {
    Widget? nameAction,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ClubColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (nameAction != null) nameAction,
            ],
          ),
        ),
        for (final column in columns)
          Expanded(
            child: Text(
              column,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ClubColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget _liveStatsRow(
    String name,
    List<String> values, {
    bool highlighted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: highlighted ? ClubColors.goldDark : ClubColors.ink,
                fontSize: 14,
                fontWeight: highlighted ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
          for (final value in values)
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ClubColors.ink,
                  fontSize: 12,
                  fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _resetBowlingStats() {
    _bowlerRuns.clear();
    _bowlerBalls.clear();
    _bowlerWickets.clear();
    for (final player in _eligibleBowlers(_setupBowlingSquad)) {
      if (player.trim().isEmpty) continue;
      _bowlerRuns[player] = 0;
      _bowlerBalls[player] = 0;
      _bowlerWickets[player] = 0;
    }
  }

  void _registerBowlerStats(String player) {
    if (player.trim().isEmpty) return;
    _bowlerRuns.putIfAbsent(player, () => 0);
    _bowlerBalls.putIfAbsent(player, () => 0);
    _bowlerWickets.putIfAbsent(player, () => 0);
  }

  String _formatOvers(int balls) {
    return '${balls ~/ 6}.${balls % 6}';
  }

  String _bowlerEconomyText(String player) {
    final runs = _bowlerRuns[player] ?? 0;
    final balls = _bowlerBalls[player] ?? 0;
    if (balls == 0) return '0.00';
    return (runs * 6 / balls).toStringAsFixed(2);
  }

  List<String> _fieldingPlayers() {
    final players = _setupBowlingSquad.map((member) => member.name).toList();
    return players.where((player) => player.isNotEmpty).toList();
  }

  void _selectPendingExtra(_PendingExtra extra) {
    if (!_matchStarted || _matchPaused) return;
    setState(() {
      _pendingExtra = _pendingExtra == extra ? null : extra;
      _activeQuickAction = _pendingExtra?.marker;
    });
  }

  Future<void> _handleNumericTap(int runs) async {
    if (!_matchStarted || _matchPaused) return;
    final extra = _pendingExtra;
    if (extra == null) {
      await _applyOutcome(runs: runs);
      return;
    }

    setState(() => _pendingExtra = null);
    await _applyOutcome(runs: runs, extra: extra);
  }

  Future<void> _handleRetireTap() async {
    if (!_matchStarted ||
        _matchPaused ||
        _balls >= _overs * 6 ||
        _wickets >= 10) {
      return;
    }
    final activeBatters = [_striker, _nonStriker];
    final upcomingBatters = _battingPlayers
        .skip(_nextBatterIndex)
        .where((player) => player.trim().isNotEmpty)
        .toList();
    final replacementController = TextEditingController(
      text: upcomingBatters.firstOrNull ?? '',
    );
    String selectedRetiringBatter = _striker;
    String? errorText;
    final result = await showDialog<MapEntry<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Retire batter'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedRetiringBatter,
                decoration: const InputDecoration(labelText: 'Batter'),
                items: activeBatters
                    .map(
                      (player) => DropdownMenuItem(
                        value: player,
                        child: Text(player),
                      ),
                    )
                    .toList(),
                onChanged: (player) {
                  if (player != null) {
                    setDialogState(() => selectedRetiringBatter = player);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: replacementController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Replacement batter',
                  hintText: 'Enter a name if not in the squad',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final replacement = replacementController.text.trim();
                if (replacement.isEmpty ||
                    activeBatters.any(
                      (player) =>
                          player.toLowerCase() == replacement.toLowerCase(),
                    )) {
                  setDialogState(
                    () => errorText = 'Choose a different replacement batter.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  MapEntry(selectedRetiringBatter, replacement),
                );
              },
              child: const Text('Retire batter'),
            ),
          ],
        ),
      ),
    );
    replacementController.dispose();
    if (result == null) return;

    final retiringBatter = result.key;
    final replacement = result.value;
    final existingIndex = _battingPlayers.indexWhere(
      (player) => player.toLowerCase() == replacement.toLowerCase(),
    );
    if (existingIndex >= 0 && existingIndex < _nextBatterIndex) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That batter has already entered.')),
      );
      return;
    }

    final replacementName =
        existingIndex >= 0 ? _battingPlayers[existingIndex] : replacement;
    _recordUndoPoint();
    setState(() {
      if (existingIndex == _nextBatterIndex) {
        _nextBatterIndex += 1;
      } else if (existingIndex > _nextBatterIndex) {
        final nextBatter = _battingPlayers[_nextBatterIndex];
        _battingPlayers[_nextBatterIndex] = replacementName;
        _battingPlayers[existingIndex] = nextBatter;
        _nextBatterIndex += 1;
      } else {
        _battingPlayers.insert(_nextBatterIndex, replacementName);
        _nextBatterIndex += 1;
      }
      _registerBatterStats(replacementName);
      _batterDismissals[retiringBatter] = 'retired hurt';
      if (retiringBatter == _striker) {
        _striker = replacementName;
      } else {
        _nonStriker = replacementName;
      }
      _partnershipRuns = 0;
      _partnershipBalls = 0;
      _eventLog.insert(
        0,
        '$retiringBatter retired hurt; $replacementName came in',
      );
      _activeQuickAction = 'RETIRE';
    });
    _notifyProgress();
  }

  Future<void> _showPartnershipDetails() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Current partnership'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$_striker & $_nonStriker'),
            const SizedBox(height: 12),
            Text('Runs: $_partnershipRuns'),
            Text('Balls: $_partnershipBalls'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showExtrasBreakdown() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Extras'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total extras: $_extras'),
            const Divider(),
            for (final extra in _PendingExtra.values)
              Text('${extra.label}: ${_extrasByType[extra] ?? 0}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showScorepadOptions() async {
    final option = await showModalBottomSheet<_ScorepadOption>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_card_outlined),
              title: const Text('Penalty runs'),
              subtitle: const Text('Add penalty runs to the innings total'),
              onTap: () =>
                  Navigator.pop(sheetContext, _ScorepadOption.penaltyRuns),
            ),
            ListTile(
              leading: const Icon(Icons.timelapse_rounded),
              title: const Text('Modify overs'),
              subtitle: Text('Current limit: $_overs overs'),
              onTap: () =>
                  Navigator.pop(sheetContext, _ScorepadOption.modifyOvers),
            ),
            ListTile(
              leading: const Icon(Icons.sports_cricket_rounded),
              title: const Text('Powerplay'),
              subtitle: Text('First $_activePowerplayOvers overs'),
              onTap: () =>
                  Navigator.pop(sheetContext, _ScorepadOption.powerplay),
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Scorepad theme'),
              subtitle: Text(_activeScorepadTheme.label),
              onTap: () => Navigator.pop(sheetContext, _ScorepadOption.theme),
            ),
          ],
        ),
      ),
    );
    if (!mounted || option == null) return;

    switch (option) {
      case _ScorepadOption.penaltyRuns:
        await _showPenaltyRunsDialog();
        break;
      case _ScorepadOption.modifyOvers:
        await _showModifyOversDialog();
        break;
      case _ScorepadOption.powerplay:
        await _showPowerplayDialog();
        break;
      case _ScorepadOption.theme:
        await _showScorepadThemeDialog();
        break;
    }
  }

  Future<void> _showPenaltyRunsDialog() async {
    if (!_matchStarted) return;
    final controller = TextEditingController();
    final runs = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Penalty runs'),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Runs to add',
                hintText: 'For example, 5',
                errorText: errorText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);
                  if (value == null || value < 1) {
                    setDialogState(
                      () => errorText = 'Enter at least 1 penalty run.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Add runs'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (runs == null || !_matchStarted) return;

    _recordUndoPoint();
    setState(() {
      _runs += runs;
      _extras += runs;
      _extrasByType[_PendingExtra.penalty] =
          (_extrasByType[_PendingExtra.penalty] ?? 0) + runs;
      _eventLog.insert(0, '$runs penalty runs added');
      _activeQuickAction = 'PENALTY';
    });
    _notifyProgress();
    if (_isSecondInnings && _runs >= (_targetRuns ?? 0)) {
      await _finishMatch();
    }
  }

  Future<void> _showModifyOversDialog() async {
    if (!_matchStarted) return;
    final completedOvers = (_balls + 5) ~/ 6;
    final minimumOvers = completedOvers < 1 ? 1 : completedOvers;
    final controller = TextEditingController(text: '$_overs');
    final newOvers = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Modify overs'),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Innings over limit',
                helperText: 'At least $minimumOvers for balls already played',
                errorText: errorText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);
                  if (value == null ||
                      value < minimumOvers ||
                      value < 1 ||
                      value > 999) {
                    setDialogState(
                      () => errorText =
                          'Enter an over limit from $minimumOvers to 999.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Update overs'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (newOvers == null || !mounted) return;

    setState(() {
      _overs = newOvers;
      if (_activePowerplayOvers > _overs) _powerplayOvers = _overs;
      _eventLog.insert(0, 'Innings limit changed to $_overs overs');
    });
    _notifyProgress();
    if (_balls >= _overs * 6) await _completeCurrentInnings();
  }

  Future<void> _showPowerplayDialog() async {
    if (!_matchStarted) return;
    final controller = TextEditingController(text: '$_activePowerplayOvers');
    final powerplayOvers = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Set powerplay'),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Powerplay overs',
                helperText: 'Choose 0 to $_overs overs',
                errorText: errorText,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);
                  if (value == null || value < 0 || value > _overs) {
                    setDialogState(
                      () => errorText = 'Enter a value from 0 to $_overs.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Set powerplay'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (powerplayOvers == null || !mounted) return;

    setState(() {
      _powerplayOvers = powerplayOvers;
      _eventLog.insert(
        0,
        powerplayOvers == 0
            ? 'Powerplay disabled'
            : 'Powerplay set for first $powerplayOvers overs',
      );
    });
    _notifyProgress();
  }

  Future<void> _showScorepadThemeDialog() async {
    final theme = await showDialog<_ScorepadTheme>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Scorepad theme'),
        children: [
          for (final option in _ScorepadTheme.values)
            RadioListTile<_ScorepadTheme>(
              value: option,
              groupValue: _activeScorepadTheme,
              title: Text(option.label),
              secondary: Icon(Icons.circle, color: option.accent),
              onChanged: (value) {
                if (value != null) Navigator.pop(dialogContext, value);
              },
            ),
        ],
      ),
    );
    if (theme == null || !mounted) return;
    setState(() => _scorepadTheme = theme);
  }

  Future<void> _handleUndoQuickAction() async {
    if (!_matchStarted || _matchPaused) return;
    if (_pendingExtra != null) {
      setState(() {
        _pendingExtra = null;
        _activeQuickAction = null;
      });
      return;
    }
    if (_scoreHistory.isEmpty) return;
    setState(() => _activeQuickAction = 'UNDO');
    await _undoLastAction();
  }

  Future<void> _applyOutcome({
    required int runs,
    bool wicket = false,
    _PendingExtra? extra,
    _WicketType? wicketType,
    String? wicketContributor,
    String? replacementBatter,
  }) async {
    if (_matchPaused || _balls >= _overs * 6 || _wickets >= 10) return;

    _recordUndoPoint();

    var overCompleted = false;
    var currentBallMarker = '0';
    final totalRuns =
        extra == _PendingExtra.wide || extra == _PendingExtra.noBall
            ? runs + 1
            : runs;
    final batterRuns = extra == _PendingExtra.noBall ? runs : 0;
    final legalDelivery = extra == null ||
        extra == _PendingExtra.bye ||
        extra == _PendingExtra.legBye;
    final runsForStrikeChange = runs;
    setState(() {
      _partnershipRuns += totalRuns;
      if (extra != _PendingExtra.wide) _partnershipBalls += 1;
      if (extra != null) {
        _runs += totalRuns;
        final extraRuns = extra == _PendingExtra.noBall
            ? 1
            : extra == _PendingExtra.wide
                ? totalRuns
                : runs;
        _extras += extraRuns;
        _extrasByType[extra] = (_extrasByType[extra] ?? 0) + extraRuns;
        if (extra == _PendingExtra.wide || extra == _PendingExtra.noBall) {
          _registerBowlerStats(_currentBowler);
          _bowlerRuns[_currentBowler] =
              (_bowlerRuns[_currentBowler] ?? 0) + totalRuns;
        }
        if (extra == _PendingExtra.noBall) {
          _registerBatterStats(_striker);
          _batterRuns[_striker] = (_batterRuns[_striker] ?? 0) + batterRuns;
          _batterBalls[_striker] = (_batterBalls[_striker] ?? 0) + 1;
          _recordBatterBoundaries(_striker, batterRuns);
        } else if (extra == _PendingExtra.bye ||
            extra == _PendingExtra.legBye) {
          _registerBatterStats(_striker);
          _batterBalls[_striker] = (_batterBalls[_striker] ?? 0) + 1;
        }
        if (legalDelivery) {
          _registerBowlerStats(_currentBowler);
          _bowlerBalls[_currentBowler] =
              (_bowlerBalls[_currentBowler] ?? 0) + 1;
        }
        currentBallMarker = '$runs${extra.marker}';
        _eventLog.insert(
          0,
          '${extra.label}: +$totalRuns${extra == _PendingExtra.noBall && runs > 0 ? ' ($runs off bat)' : ''}',
        );
        _activeQuickAction = null;
      } else if (wicket) {
        _wickets += 1;
        currentBallMarker = runs == 0 ? 'W' : '${runs}W';
        final wicketText = wicketType == null
            ? 'Wicket: $_striker out'
            : wicketContributor != null &&
                    (wicketType == _WicketType.caught ||
                        wicketType == _WicketType.runOut)
                ? 'Wicket: $_striker out (${_wicketLabel(wicketType)} by $wicketContributor)'
                : 'Wicket: $_striker out (${_wicketLabel(wicketType)})';
        final wicketEvent = runs == 0
            ? wicketText
            : '$wicketText; $runs ${runs == 1 ? 'run' : 'runs'}';
        _eventLog.insert(0, wicketEvent);
        _registerBatterStats(_striker);
        _batterRuns[_striker] = (_batterRuns[_striker] ?? 0) + runs;
        _batterBalls[_striker] = (_batterBalls[_striker] ?? 0) + 1;
        _recordBatterBoundaries(_striker, runs);
        _batterDismissals[_striker] = wicketType == null
            ? 'out'
            : wicketContributor == null
                ? _wicketLabel(wicketType)
                : '${_wicketLabel(wicketType)} · $wicketContributor';
        _registerBowlerStats(_currentBowler);
        _bowlerRuns[_currentBowler] = (_bowlerRuns[_currentBowler] ?? 0) + runs;
        _bowlerBalls[_currentBowler] = (_bowlerBalls[_currentBowler] ?? 0) + 1;
        if (wicketType != _WicketType.runOut) {
          _bowlerWickets[_currentBowler] =
              (_bowlerWickets[_currentBowler] ?? 0) + 1;
        }
        if (replacementBatter != null && replacementBatter.trim().isNotEmpty) {
          final replacementIndex = _battingPlayers.indexOf(replacementBatter);
          if (replacementIndex < 0) {
            _battingPlayers.insert(_nextBatterIndex, replacementBatter);
          } else if (replacementIndex > _nextBatterIndex &&
              replacementIndex < _battingPlayers.length) {
            final nextPlayer = _battingPlayers[_nextBatterIndex];
            _battingPlayers[_nextBatterIndex] = replacementBatter;
            _battingPlayers[replacementIndex] = nextPlayer;
          }
          _striker = replacementBatter;
          _registerBatterStats(replacementBatter);
          _nextBatterIndex++;
        } else if (_battingPlayers.length > _nextBatterIndex) {
          _striker = _battingPlayers[_nextBatterIndex];
          _nextBatterIndex += 1;
        }
        _partnershipRuns = 0;
        _partnershipBalls = 0;
      } else {
        currentBallMarker = runs.toString();
        _eventLog.insert(0, '$runs run${runs == 1 ? '' : 's'} recorded');
        _registerBatterStats(_striker);
        _batterRuns[_striker] = (_batterRuns[_striker] ?? 0) + runs;
        _batterBalls[_striker] = (_batterBalls[_striker] ?? 0) + 1;
        _recordBatterBoundaries(_striker, runs);
        _registerBowlerStats(_currentBowler);
        _bowlerRuns[_currentBowler] = (_bowlerRuns[_currentBowler] ?? 0) + runs;
        _bowlerBalls[_currentBowler] = (_bowlerBalls[_currentBowler] ?? 0) + 1;
      }

      if (extra == null) {
        _runs += runs;
      }
      if (extra == null || legalDelivery) _balls += 1;
      _currentOverBalls.add(currentBallMarker);
      overCompleted = legalDelivery && _balls > 0 && _balls % 6 == 0;
      if (runsForStrikeChange.isOdd) {
        final previousStriker = _striker;
        _striker = _nonStriker;
        _nonStriker = previousStriker;
      }
      if (overCompleted) {
        final previousStriker = _striker;
        _striker = _nonStriker;
        _nonStriker = previousStriker;
      }
      if (extra == null) _activeQuickAction = wicket ? 'W' : runs.toString();
    });
    if (mounted) _notifyProgress();
    if (_isSecondInnings && _runs >= (_targetRuns ?? 0)) {
      await _finishMatch();
      return;
    }
    if (_balls >= _overs * 6 || _wickets >= 10) {
      await _completeCurrentInnings();
      return;
    }
    if (overCompleted && _balls < _overs * 6 && _wickets < 10) {
      _currentOverBalls.clear();
      _activeQuickAction = null;
      await _selectNextBowler();
      if (mounted) _notifyProgress();
    }
  }

  Future<void> _swapStrikerAndNonStriker() async {
    if (!_matchStarted ||
        _matchPaused ||
        _balls >= _overs * 6 ||
        _wickets >= 10) {
      return;
    }
    _recordUndoPoint();
    setState(() {
      final previousStriker = _striker;
      _striker = _nonStriker;
      _nonStriker = previousStriker;
      _eventLog.insert(0, 'Swap: batters changed ends');
      _activeQuickAction = 'SWAP';
    });
    if (mounted) _notifyProgress();
  }

  Future<void> _selectNextBowler() async {
    final bowlingSquad =
        _battingTeam == _homeTeam ? _opponentSquad : _homeSquad;
    const addNewBowlerOption = '__ADD_NEW_BOWLER__';
    final bowledBowlers =
        _bowlerBalls.entries.where((entry) => entry.value > 0).toList();
    final bowledPlayerNames = bowledBowlers.map((entry) => entry.key).toSet();
    final playerOptions = bowlingSquad
        .map((member) => member.name)
        .where((player) =>
            player.isNotEmpty && !bowledPlayerNames.contains(player))
        .toList();
    final optionLabels = <String, String>{
      for (final bowler in bowledBowlers)
        'bowled|${bowler.key}':
            '${bowler.key} · ${_formatOvers(bowler.value)} overs'
                '${bowler.key == _currentBowler ? ' · just bowled' : ''}',
      for (final player in playerOptions) 'player|$player': 'Player: $player',
      addNewBowlerOption: 'Add new bowler...',
    };
    final previousOptions =
        bowledBowlers.where((bowler) => bowler.key != _currentBowler).toList();
    var selectedOption = previousOptions.isNotEmpty
        ? 'bowled|${previousOptions.first.key}'
        : playerOptions.isNotEmpty
            ? 'player|${playerOptions.first}'
            : addNewBowlerOption;
    var enteredBowler = '';
    String? bowlerError;
    final selectedBowler = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Over complete'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedOption,
                decoration: const InputDecoration(
                  labelText: 'Select next bowler',
                  prefixIcon: Icon(Icons.sports_cricket_rounded),
                ),
                items: optionLabels.entries
                    .map(
                      (option) => DropdownMenuItem<String>(
                        enabled: !option.key.startsWith('bowled|') ||
                            option.key.substring('bowled|'.length) !=
                                _currentBowler,
                        value: option.key,
                        child: Text(option.value),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setDialogState(() {
                  selectedOption = value ?? addNewBowlerOption;
                  bowlerError = null;
                }),
              ),
              if (selectedOption == addNewBowlerOption) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('new-next-bowler-field'),
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'New bowler name',
                    prefixIcon: Icon(Icons.person_add_alt_1_rounded),
                  ),
                  onChanged: (value) => setDialogState(() {
                    enteredBowler = value;
                    bowlerError = null;
                  }),
                ),
                if (bowlerError != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        bowlerError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                final bowler = selectedOption == addNewBowlerOption
                    ? enteredBowler.trim()
                    : selectedOption
                        .substring(selectedOption.indexOf('|') + 1)
                        .trim();
                if (bowler.isEmpty) {
                  setDialogState(() => bowlerError = 'Enter a bowler name.');
                  return;
                }
                if (bowler.toLowerCase() == _currentBowler.toLowerCase()) {
                  setDialogState(() {
                    bowlerError =
                        'Choose someone other than the current bowler.';
                  });
                  return;
                }
                Navigator.of(dialogContext).pop(bowler);
              },
              child: const Text('Start next over'),
            ),
          ],
        ),
      ),
    );

    if (selectedBowler != null && mounted) {
      setState(() {
        _registerOrAddBowler(selectedBowler);
        _eventLog.insert(0, 'Next over: $_currentBowler to bowl');
      });
    }
  }

  void _registerOrAddBowler(String name) {
    final bowler = name.trim();
    if (bowler.isEmpty) return;

    final bowlingSquad =
        _battingTeam == _homeTeam ? _opponentSquad : _homeSquad;
    if (!bowlingSquad.any((member) => member.name == bowler)) {
      bowlingSquad.add(_SquadMember(bowler, role: 'Bowler'));
    }
    _registerBowlerStats(bowler);
    _currentBowler = bowler;
  }

  Future<void> _changeBowler() async {
    if (!_matchStarted || _matchPaused) return;
    final bowlingSquad =
        _battingTeam == _homeTeam ? _opponentSquad : _homeSquad;
    final options = _eligibleBowlers(bowlingSquad)
        .where((player) => player != _currentBowler)
        .toList();
    var selectedBowler = options.firstOrNull;
    var enteredBowler = '';
    var changeReason = 'Injured';

    final result = await showDialog<_BowlerChangeResult>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change bowler'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: changeReason,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  prefixIcon: Icon(Icons.info_outline_rounded),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Injured',
                    child: Text('Current bowler injured'),
                  ),
                  DropdownMenuItem(
                    value: 'Umpire penalty',
                    child: Text('Umpire penalty'),
                  ),
                  DropdownMenuItem(
                    value: 'Other',
                    child: Text('Other'),
                  ),
                ],
                onChanged: (value) =>
                    setDialogState(() => changeReason = value ?? 'Other'),
              ),
              if (options.isNotEmpty)
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedBowler,
                  decoration: const InputDecoration(
                    labelText: 'Select replacement',
                    prefixIcon: Icon(Icons.sports_cricket_rounded),
                  ),
                  items: options
                      .map(
                        (player) => DropdownMenuItem(
                          value: player,
                          child: Text(player),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => selectedBowler = value),
                )
              else
                TextFormField(
                  initialValue: enteredBowler,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'New bowler name',
                    prefixIcon: Icon(Icons.person_add_alt_1_rounded),
                  ),
                  onChanged: (value) => enteredBowler = value,
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final bowler = enteredBowler.trim().isNotEmpty
                    ? enteredBowler.trim()
                    : selectedBowler;
                if (bowler != null && bowler.isNotEmpty) {
                  Navigator.of(dialogContext).pop(
                    _BowlerChangeResult(bowler: bowler, reason: changeReason),
                  );
                }
              },
              child: const Text('Change bowler'),
            ),
          ],
        ),
      ),
    );

    if (result == null || !mounted) return;
    setState(() {
      _registerOrAddBowler(result.bowler);
      _eventLog.insert(
        0,
        'Bowler changed to $_currentBowler (${result.reason}).',
      );
    });
    _notifyProgress();
  }

  _ScorecardInnings _captureCurrentScorecard() {
    final batters = <_ScorecardBatter>[];
    final battingOrder = <String>{
      ..._battingPlayers,
      ..._batterRuns.keys,
    };
    for (final player in battingOrder) {
      if (player.trim().isEmpty) continue;
      final balls = _batterBalls[player] ?? 0;
      final runs = _batterRuns[player] ?? 0;
      final dismissal = _batterDismissals[player];
      batters.add(
        _ScorecardBatter(
          name: player,
          runs: runs,
          balls: balls,
          fours: _batterFours[player] ?? 0,
          sixes: _batterSixes[player] ?? 0,
          strikeRate: balls == 0 ? 0.0 : runs * 100 / balls,
          status: dismissal ??
              (player == _striker || player == _nonStriker
                  ? 'not out'
                  : balls == 0
                      ? 'did not bat'
                      : 'not out'),
        ),
      );
    }

    final bowlers = _bowlerBalls.keys
        .map(
          (player) => _ScorecardBowler(
            name: player,
            balls: _bowlerBalls[player] ?? 0,
            runs: _bowlerRuns[player] ?? 0,
            wickets: _bowlerWickets[player] ?? 0,
          ),
        )
        .toList(growable: false);
    return _ScorecardInnings(
      battingTeam: _battingTeam,
      bowlingTeam: _bowlingTeam,
      runs: _runs,
      wickets: _wickets,
      balls: _balls,
      oversLimit: _overs,
      extras: _extras,
      batters: batters,
      bowlers: bowlers,
    );
  }

  MatchInningsScorecard _toMatchInningsScorecard(
    _ScorecardInnings innings,
  ) {
    return MatchInningsScorecard(
      battingTeam: innings.battingTeam,
      bowlingTeam: innings.bowlingTeam,
      runs: innings.runs,
      wickets: innings.wickets,
      balls: innings.balls,
      oversLimit: innings.oversLimit,
      extras: innings.extras,
      batters: innings.batters
          .map(
            (batter) => MatchBatterScore(
              name: batter.name,
              runs: batter.runs,
              balls: batter.balls,
              fours: batter.fours,
              sixes: batter.sixes,
              strikeRate: batter.strikeRate,
              status: batter.status,
            ),
          )
          .toList(growable: false),
      bowlers: innings.bowlers
          .map(
            (bowler) => MatchBowlerScore(
              name: bowler.name,
              balls: bowler.balls,
              runs: bowler.runs,
              wickets: bowler.wickets,
            ),
          )
          .toList(growable: false),
    );
  }

  Future<void> _showFullScorecard() async {
    final summary = _currentSummary();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FullScorecardSheet(
        matchTitle: summary.title,
        venue: summary.venue,
        date: summary.date,
        competition: summary.competition,
        innings: [
          if (_firstInningsScorecard != null) _firstInningsScorecard!,
          if (_matchStarted) _captureCurrentScorecard(),
        ],
        isSecondInnings: _isSecondInnings,
        target: _targetRuns,
        usesDlsTarget: _usesDlsTarget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_publishedToolbarVisibility != _matchStarted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _publishedToolbarVisibility == _matchStarted) return;
        _publishedToolbarVisibility = _matchStarted;
        widget.onAppBarActionsChanged(
          _matchStarted ? _buildMatchToolbarActions() : const [],
        );
      });
    }
    return Scaffold(
      backgroundColor: ClubColors.paper,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            _matchStarted ? 8 : 20,
            12,
            _matchStarted ? 12 : 28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: _matchStarted
                  ? _buildLiveScoring()
                  : _matchCompleted
                      ? _buildCompletedMatch()
                      : _buildSetupWizard(),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMatchToolbarActions() => [
        IconButton(
          key: const ValueKey('live-scorecard-appbar-action'),
          onPressed: _showFullScorecard,
          tooltip: 'View full scorecard',
          icon: const Icon(Icons.table_chart_outlined),
        ),
        PopupMenuButton<_LiveMatchAction>(
          key: const ValueKey('live-match-options'),
          tooltip: 'Match options',
          onSelected: _handleLiveMatchAction,
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _matchPaused
                  ? _LiveMatchAction.resume
                  : _LiveMatchAction.pause,
              child: Row(
                children: [
                  Icon(
                    _matchPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(_matchPaused ? 'Resume match' : 'Pause match'),
                ],
              ),
            ),
            if (!_isSecondInnings)
              const PopupMenuItem(
                value: _LiveMatchAction.endInnings,
                child: Row(
                  children: [
                    Icon(Icons.sports_cricket_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('End innings'),
                  ],
                ),
              ),
            const PopupMenuItem(
              value: _LiveMatchAction.endMatch,
              child: Row(
                children: [
                  Icon(Icons.stop_circle_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('End match'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: _LiveMatchAction.abandon,
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Abandon match'),
                ],
              ),
            ),
          ],
          icon: const Icon(Icons.flag_outlined),
        ),
      ];

  Widget _buildSetupWizard() {
    final homeTeam = _homeTeamController.text.trim().isEmpty
        ? 'Fearless Falcons'
        : _homeTeamController.text.trim();
    final opponentTeam = _opponentController.text.trim().isEmpty
        ? 'Opponent'
        : _opponentController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClubPageHeading(
          title: 'Match scoring',
          subtitle: 'Build a live match in under a minute.',
        ),
        const SizedBox(height: 14),
        _buildSetupProgress(),
        const SizedBox(height: 12),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            reverseDuration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final direction = _setupStepDirection.toDouble();
              final slide = Tween<Offset>(
                begin: Offset(direction * 0.06, 0),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: SingleChildScrollView(
              key: ValueKey(_setupStep),
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSetupStepIntro(),
                  if (_setupStep == 0) ...[
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: ClubColors.ink,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: ClubColors.ink.withValues(alpha: 0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ClubMark(size: 38),
                              const SizedBox(width: 10),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TEAMS & MATCHUP',
                                    style: TextStyle(
                                      color: ClubColors.gold,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  Text(
                                    'CricHeroes Live Match Setup',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      ClubColors.gold.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'STEP 1/4',
                                  style: TextStyle(
                                    color: ClubColors.gold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Divider(color: Colors.white12, height: 1),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              children: [
                                ClubTeamLogo(
                                  name: homeTeam,
                                  logoUrl: _teamLogoUrl(homeTeam),
                                  size: 40,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    key: const ValueKey('scoring-host-team'),
                                    controller: _homeTeamController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    decoration: const InputDecoration(
                                      labelText: 'TEAM 1 (HOST)',
                                      labelStyle:
                                          TextStyle(color: ClubColors.gold),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Center(
                              child: CircleAvatar(
                                radius: 16,
                                backgroundColor: ClubColors.gold,
                                child: Text(
                                  'VS',
                                  style: TextStyle(
                                    color: ClubColors.ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _visitorTeamPicker(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClubSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Ball Type',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              'Tape Tennis',
                              'Leather Ball',
                              'Heavy Tennis',
                              'Other'
                            ]
                                .map(
                                  (type) => ChoiceChip(
                                    label: Text(type),
                                    selected: _ballType == type,
                                    onSelected: (_) =>
                                        setState(() => _ballType = type),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _matchTitleController,
                            decoration: const InputDecoration(
                              labelText: 'Match / Competition Name',
                              prefixIcon: Icon(Icons.emoji_events_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_setupStep == 1) ...[
                    ClubSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Match Rules & Settings',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Set innings overs, powerplay limit, max wickets, and super sub.',
                            style: TextStyle(
                              color: ClubColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Innings Overs',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [5, 8, 10, 15, 20, 50].map((o) {
                              final sel = _oversController.text == '$o';
                              return ChoiceChip(
                                label: Text('$o Overs'),
                                selected: sel,
                                onSelected: (_) {
                                  setState(() {
                                    _oversController.text = '$o';
                                    final val = int.tryParse('$o');
                                    if (val != null) _overs = val;
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _oversController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Custom Innings Overs',
                              prefixIcon: Icon(Icons.sports_cricket_rounded),
                            ),
                            onChanged: (val) {
                              final parsed = int.tryParse(val.trim());
                              if (parsed != null && parsed > 0) {
                                setState(() => _overs = parsed);
                              }
                            },
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Powerplay Overs',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [2, 3, 4, 6].map((p) {
                              final sel = _activePowerplayOvers == p;
                              return ChoiceChip(
                                label: Text('$p Overs'),
                                selected: sel,
                                onSelected: (_) =>
                                    setState(() => _powerplayOvers = p),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: ClubColors.paper,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: ClubColors.line),
                            ),
                            child: SwitchListTile(
                              title: const Text(
                                'Super Sub Available',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: const Text(
                                'Allow tactical player substitution',
                              ),
                              value: _superSubAvailable,
                              onChanged: (val) =>
                                  setState(() => _superSubAvailable = val),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_setupStep == 2) ...[
                    ClubSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Add players',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _addPlayersDuringMatch
                                ? 'Add your opening batters and bowler now. You can add the rest of the players while scoring.'
                                : 'Add your team’s playing XI. Opponent names can be added as they bat or bowl.',
                            style: const TextStyle(
                              color: ClubColors.muted,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Material(
                            color: _addPlayersDuringMatch
                                ? ClubColors.gold.withValues(alpha: 0.13)
                                : ClubColors.paper,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: _addPlayersDuringMatch
                                    ? ClubColors.goldDark
                                        .withValues(alpha: 0.45)
                                    : ClubColors.line,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: CheckboxListTile(
                              value: _addPlayersDuringMatch,
                              onChanged: (value) => setState(
                                () => _addPlayersDuringMatch = value ?? false,
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 2,
                              ),
                              title: const Text(
                                'Add players during match',
                                style: TextStyle(
                                  color: ClubColors.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: const Text(
                                'Skip entering the full XI now',
                                style: TextStyle(
                                  color: ClubColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                              activeColor: ClubColors.green,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildSquadEditor(
                              teamName: homeTeam, squad: _homeSquad),
                          const SizedBox(height: 8),
                          if (!_addPlayersDuringMatch)
                            _buildCaptainAndSuperSub(home: true),
                          const Divider(height: 24),
                          _buildSquadEditor(
                            teamName: opponentTeam,
                            squad: _opponentSquad,
                          ),
                          const SizedBox(height: 8),
                          if (_startingEleven(_opponentSquad).length < 11)
                            const Text(
                              'You do not need the full opponent XI now. Add each batter at a wicket and each bowler when they come on.',
                              style: TextStyle(
                                color: ClubColors.muted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            )
                          else if (!_addPlayersDuringMatch)
                            _buildCaptainAndSuperSub(home: false),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_setupStep == 3) ...[
                    ClubSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Toss & Opening Players',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _tossWinner == homeTeam ||
                                    _tossWinner == opponentTeam
                                ? _tossWinner
                                : homeTeam,
                            decoration: const InputDecoration(
                              labelText: 'Toss winner',
                              prefixIcon: Icon(Icons.emoji_events_outlined),
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              DropdownMenuItem(
                                  value: homeTeam, child: Text(homeTeam)),
                              if (opponentTeam != homeTeam)
                                DropdownMenuItem(
                                  value: opponentTeam,
                                  child: Text(opponentTeam),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _tossWinner = value ?? homeTeam;
                              _refreshSelections();
                            }),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Toss decision',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<TossDecision>(
                            segments: const [
                              ButtonSegment(
                                value: TossDecision.bat,
                                icon: Icon(Icons.sports_cricket_rounded),
                                label: Text('Bat first'),
                              ),
                              ButtonSegment(
                                value: TossDecision.bowl,
                                icon: Icon(Icons.sports_baseball_rounded),
                                label: Text('Bowl first'),
                              ),
                            ],
                            selected: {_tossDecision},
                            onSelectionChanged: (selection) {
                              setState(() {
                                _tossDecision = selection.first;
                                _refreshSelections();
                              });
                            },
                          ),
                          const Divider(height: 24),
                          const Text(
                            'Opening Batters & Bowler',
                            style: TextStyle(
                              color: ClubColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildPlayerSelector(
                            label: 'Opening batter (Striker)',
                            value: _openingBatterOne,
                            options: _eligibleBatters(_setupBattingSquad),
                            onChanged: (value) {
                              setState(() {
                                _openingBatterOne = value;
                                if (_openingBatterTwo == value) {
                                  _openingBatterTwo = null;
                                }
                                _refreshSelections();
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          _buildPlayerSelector(
                            label: 'Non-striker',
                            value: _openingBatterTwo,
                            options: _eligibleBatters(_setupBattingSquad)
                                .where((name) => name != _openingBatterOne)
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _openingBatterTwo = value),
                          ),
                          const SizedBox(height: 10),
                          _buildPlayerSelector(
                            label: 'Opening bowler',
                            value: _openingBowler,
                            options: _eligibleBowlers(_setupBowlingSquad),
                            onChanged: (value) =>
                                setState(() => _openingBowler = value),
                          ),
                        ],
                      ),
                    ),
                    if (_archivedMatches.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Archive',
                        style: TextStyle(
                          color: ClubColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._archivedMatches.take(3).map(
                            (fixture) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ClubColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: ClubColors.line),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          fixture.competition,
                                          style: const TextStyle(
                                            color: ClubColors.ink,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'vs ${fixture.opponent} · ${fixture.result ?? 'Completed'}',
                                          style: const TextStyle(
                                            color: ClubColors.muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.archive_rounded,
                                      color: ClubColors.goldDark),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildSetupFooter(
          label: _setupFooterLabel,
          onPressed: _setupStep == 3 ? _startMatch : _continueSetupStep,
        ),
      ],
    );
  }

  Widget _buildCompletedMatch() {
    final fixture = _completedFixture;
    final isSeries = _activeSetupType == _MatchSetupType.series;
    final seriesComplete =
        isSeries && _seriesMatchesPlayed >= _seriesTotalMatches;
    return Center(
      child: SingleChildScrollView(
        child: ClubSurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: ClubColors.green,
                size: 34,
              ),
              const SizedBox(height: 14),
              Text(
                seriesComplete
                    ? 'Series complete'
                    : isSeries
                        ? 'Series match complete'
                        : 'Match complete',
                style: TextStyle(
                  color: ClubColors.ink,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (isSeries) ...[
                const SizedBox(height: 6),
                Text(
                  seriesComplete
                      ? 'Series complete: $_seriesMatchesPlayed of '
                          '$_seriesTotalMatches matches played'
                      : 'Series match $_seriesMatchesPlayed of '
                          '$_seriesTotalMatches complete',
                  style: const TextStyle(
                    color: ClubColors.goldDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                fixture?.result ?? 'The match has ended.',
                style: const TextStyle(
                  color: ClubColors.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              if (fixture != null) ...[
                const SizedBox(height: 18),
                Text(
                  '${fixture.falconsScore}  ·  ${fixture.opponentScore}',
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (fixture.manOfTheMatch != null) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'MAN OF THE MATCH',
                    style: TextStyle(
                      color: ClubColors.goldDark,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fixture.manOfTheMatch!,
                    style: const TextStyle(
                      color: ClubColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _matchCompleted = false;
                      _completedFixture = null;
                      _setupStep = 0;
                      if (seriesComplete) {
                        _setupType = _MatchSetupType.friendly;
                        _activeSeries = null;
                        _seriesMatchesPlayed = 0;
                        _seriesTotalMatches = 3;
                        _useCustomSeriesLength = false;
                        _matchTitleController.text = 'Friendly Match';
                      }
                    });
                  },
                  icon: Icon(
                    isSeries && !seriesComplete
                        ? Icons.arrow_forward_rounded
                        : Icons.add_rounded,
                  ),
                  label: Text(
                    isSeries && !seriesComplete
                        ? 'Set up match ${_seriesMatchesPlayed + 1} of '
                            '$_seriesTotalMatches'
                        : 'Set up another match',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickScoringControls({required bool compact}) {
    Widget runButton(
      String label,
      VoidCallback onTap, {
      bool selected = false,
      bool highlighted = false,
    }) {
      return _QuickRunButton(
        label: label,
        isSelected: selected,
        colored: highlighted,
        theme: _activeScorepadTheme,
        onTap: onTap,
      );
    }

    return Container(
      padding: EdgeInsets.all(compact ? 4 : 6),
      decoration: BoxDecoration(
        color: _activeQuickAction == null
            ? Colors.transparent
            : ClubColors.surface,
        border: Border.all(
          color:
              _activeQuickAction == null ? Colors.transparent : ClubColors.line,
          width: 1.2,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 5.0;
          final cellWidth =
              (constraints.maxWidth - spacing * (_scorepadColumns - 1)) /
                  _scorepadColumns;
          final cellHeight = compact ? 42.0 : 50.0;
          return GridView.count(
            key: const ValueKey('live-scorepad-grid'),
            shrinkWrap: true,
            crossAxisCount: _scorepadColumns,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: cellWidth / cellHeight,
            children: [
              for (final runs in [0, 1, 2, 3, 4, 5, 6])
                runButton(
                  '$runs',
                  () => _handleNumericTap(runs),
                  selected: _activeQuickAction == '$runs',
                ),
              runButton(
                'B',
                () => _selectPendingExtra(_PendingExtra.bye),
                selected: _activeQuickAction == _PendingExtra.bye.marker,
              ),
              runButton(
                'LB',
                () => _selectPendingExtra(_PendingExtra.legBye),
                selected: _activeQuickAction == _PendingExtra.legBye.marker,
              ),
              runButton(
                'NB',
                () => _selectPendingExtra(_PendingExtra.noBall),
                selected: _activeQuickAction == _PendingExtra.noBall.marker,
              ),
              runButton(
                'WD',
                () => _selectPendingExtra(_PendingExtra.wide),
                selected: _activeQuickAction == _PendingExtra.wide.marker,
              ),
              runButton(
                'W',
                _handleWicketTap,
                highlighted: true,
              ),
              runButton('Retire', _handleRetireTap),
              runButton('Swap', _swapStrikerAndNonStriker),
              runButton(
                'Undo',
                _handleUndoQuickAction,
                selected: _activeQuickAction == 'UNDO',
              ),
              runButton('Partners', _showPartnershipDetails),
              runButton('Extras', _showExtrasBreakdown),
              runButton('...', _showScorepadOptions),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLiveScoring() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxHeight < 760 || constraints.maxWidth < 380;

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_matchPaused) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: ClubColors.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'MATCH PAUSED',
                      style: TextStyle(
                        color: ClubColors.goldDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
                SizedBox(height: compact ? 8 : 14),
                Container(
                  padding: EdgeInsets.all(compact ? 8 : 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [ClubColors.inkSoft, ClubColors.ink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.sports_cricket_rounded,
                            color: ClubColors.gold,
                            size: compact ? 16 : 18,
                          ),
                          Text(
                            '$_overs overs',
                            style: const TextStyle(
                              color: ClubColors.gold,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: compact ? 4 : 8),
                      Center(
                        child: Text(
                          _isSecondInnings ? 'SECOND INNINGS' : 'FIRST INNINGS',
                          style: const TextStyle(
                            color: ClubColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 8),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                ClubTeamLogo(
                                  name: _battingTeam,
                                  logoUrl: _teamLogoUrl(_battingTeam),
                                  size: compact ? 26 : 34,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _battingTeam,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 13 : 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text(
                            'vs',
                            style: TextStyle(
                              color: ClubColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(width: compact ? 4 : 8),
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _bowlingTeam,
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 13 : 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ClubTeamLogo(
                                  name: _bowlingTeam,
                                  logoUrl: _teamLogoUrl(_bowlingTeam),
                                  size: compact ? 26 : 34,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: compact ? 6 : 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _scoreLabel,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: compact ? 24 : 28,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'OVR $_oversText / $_overs',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_activePowerplayOvers > 0 &&
                                    _balls ~/ 6 < _activePowerplayOvers) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'POWERPLAY · ${_activePowerplayOvers - _balls ~/ 6} OVERS LEFT',
                                    style: const TextStyle(
                                      color: ClubColors.gold,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(width: compact ? 8 : 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'CURRENT RUN RATE',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 9,
                                  letterSpacing: 0.7,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _currentRunRate.toStringAsFixed(2),
                                style: const TextStyle(
                                  color: ClubColors.gold,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (_isSecondInnings) ...[
                        SizedBox(height: compact ? 8 : 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'NEED $_runsRequired RUNS FROM $_ballsRemaining BALLS',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              if (_usesDlsTarget)
                                Text(
                                  'DLS TARGET ${_targetRuns ?? 0}',
                                  style: const TextStyle(
                                    color: ClubColors.gold,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: compact ? 4 : 8),
                ClubSurfaceCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 8 : 12,
                    vertical: compact ? 3 : 6,
                  ),
                  child: Column(
                    children: [
                      _liveStatsHeader(
                        'Batter',
                        const ['R', 'B', '4s', '6s', 'SR'],
                      ),
                      Divider(height: compact ? 8 : 12),
                      _liveStatsRow(
                        '$_striker*',
                        [
                          '${_batterRuns[_striker] ?? 0}',
                          '${_batterBalls[_striker] ?? 0}',
                          '${_batterFours[_striker] ?? 0}',
                          '${_batterSixes[_striker] ?? 0}',
                          _strikeRateText(_striker),
                        ],
                        highlighted: true,
                      ),
                      _liveStatsRow(
                        _nonStriker,
                        [
                          '${_batterRuns[_nonStriker] ?? 0}',
                          '${_batterBalls[_nonStriker] ?? 0}',
                          '${_batterFours[_nonStriker] ?? 0}',
                          '${_batterSixes[_nonStriker] ?? 0}',
                          _strikeRateText(_nonStriker),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 4 : 8),
                ClubSurfaceCard(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 8 : 12,
                    vertical: compact ? 3 : 6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _liveStatsHeader(
                        'Bowler',
                        const ['O', 'M', 'R', 'W', 'ER'],
                        nameAction: IconButton(
                          onPressed: _changeBowler,
                          tooltip: 'Change bowler',
                          icon: const Icon(Icons.swap_horiz_rounded),
                          color: ClubColors.ink,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      Divider(height: compact ? 8 : 12),
                      _liveStatsRow(
                        _currentBowler,
                        [
                          _formatOvers(_bowlerBalls[_currentBowler] ?? 0),
                          '—',
                          '${_bowlerRuns[_currentBowler] ?? 0}',
                          '${_bowlerWickets[_currentBowler] ?? 0}',
                          _bowlerEconomyText(_currentBowler),
                        ],
                        highlighted: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 4 : 8),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'This Over',
                        style: TextStyle(
                          color: ClubColors.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 6),
                      SizedBox(
                        height: 30,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(
                              _currentOverBalls.length > 6
                                  ? _currentOverBalls.length
                                  : 6,
                              (index) {
                                final ball = index < _currentOverBalls.length
                                    ? _currentOverBalls[index]
                                    : null;
                                final isFilled = ball != null;
                                final isWicket = ball == 'W' ||
                                    (ball?.endsWith('W') ?? false);
                                final isSix = ball == '6';
                                final isFour = ball == '4';
                                final isExtra = ball != null &&
                                    (ball.endsWith('WD') ||
                                        ball.endsWith('NB') ||
                                        ball.endsWith('B') ||
                                        ball.endsWith('LB'));
                                final markerColor = !isFilled
                                    ? Colors.transparent
                                    : isWicket
                                        ? const Color(0xFFD32F2F)
                                        : isSix
                                            ? const Color(0xFF5E35B1)
                                            : isFour
                                                ? const Color(0xFF2E7D32)
                                                : isExtra
                                                    ? const Color(0xFFEF6C00)
                                                    : ClubColors.ink
                                                        .withValues(alpha: 0.12);
                                final markerBorderColor = !isFilled
                                    ? ClubColors.line
                                    : isWicket
                                        ? const Color(0xFFB71C1C)
                                        : isSix
                                            ? const Color(0xFF4527A0)
                                            : isFour
                                                ? const Color(0xFF1B5E20)
                                                : isExtra
                                                    ? const Color(0xFFE65100)
                                                    : ClubColors.ink;
                                final markerTextColor = !isFilled
                                    ? ClubColors.muted
                                    : isWicket || isSix || isFour || isExtra
                                        ? Colors.white
                                        : ClubColors.ink;

                                return Padding(
                                  padding: EdgeInsets.only(
                                    right: index <
                                            (_currentOverBalls.length > 6
                                                    ? _currentOverBalls.length
                                                    : 6) -
                                                1
                                        ? 6
                                        : 0,
                                  ),
                                  child: Container(
                                    key: ValueKey('this-over-ball-$index'),
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: markerColor,
                                      border: Border.all(
                                        color: markerBorderColor,
                                      ),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        ball ?? '',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: markerTextColor,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 4 : 8),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Live scoring',
                        style: TextStyle(
                          color: ClubColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    PopupMenuButton<int>(
                      key: const ValueKey('scorepad-column-selector'),
                      tooltip: 'Scoring layout: $_scorepadColumns columns',
                      onSelected: (columns) {
                        setState(() => _scorepadColumns = columns);
                        _notifyProgress();
                      },
                      itemBuilder: (context) => [
                        for (final columns in [3, 4, 6])
                          CheckedPopupMenuItem<int>(
                            value: columns,
                            checked: columns == _scorepadColumns,
                            child: Text('$columns columns'),
                          ),
                      ],
                      icon: const Icon(Icons.view_column_rounded),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 4 : 8),
                AbsorbPointer(
                  key: const ValueKey('live-scorepad-inputs'),
                  absorbing: _matchPaused,
                  child: Opacity(
                    opacity: _matchPaused ? 0.55 : 1,
                    child: _buildQuickScoringControls(compact: compact),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _WicketType {
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
}

class _WicketDialogResult {
  const _WicketDialogResult({
    required this.type,
    required this.runs,
    this.fielder,
    this.replacementBatter,
  });

  final _WicketType type;
  final int runs;
  final String? fielder;
  final String? replacementBatter;
}

class _SecondInningsSetup {
  const _SecondInningsSetup({
    required this.batterOne,
    required this.batterTwo,
    required this.bowler,
    required this.target,
    required this.overs,
    required this.usesDlsTarget,
  });

  final String batterOne;
  final String batterTwo;
  final String bowler;
  final int target;
  final int overs;
  final bool usesDlsTarget;
}

class _BowlerChangeResult {
  const _BowlerChangeResult({
    required this.bowler,
    required this.reason,
  });

  final String bowler;
  final String reason;
}

class _ScorecardInnings {
  const _ScorecardInnings({
    required this.battingTeam,
    required this.bowlingTeam,
    required this.runs,
    required this.wickets,
    required this.balls,
    required this.oversLimit,
    required this.extras,
    required this.batters,
    required this.bowlers,
  });

  final String battingTeam;
  final String bowlingTeam;
  final int runs;
  final int wickets;
  final int balls;
  final int oversLimit;
  final int extras;
  final List<_ScorecardBatter> batters;
  final List<_ScorecardBowler> bowlers;
}

class _ScorecardBatter {
  const _ScorecardBatter({
    required this.name,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.strikeRate,
    required this.status,
  });

  final String name;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final double strikeRate;
  final String status;
}

class _ScorecardBowler {
  const _ScorecardBowler({
    required this.name,
    required this.balls,
    required this.runs,
    required this.wickets,
  });

  final String name;
  final int balls;
  final int runs;
  final int wickets;

  String get overs => '${balls ~/ 6}.${balls % 6}';
  String get economy =>
      balls == 0 ? '0.00' : (runs * 6 / balls).toStringAsFixed(2);
}

class _FullScorecardSheet extends StatelessWidget {
  const _FullScorecardSheet({
    required this.matchTitle,
    required this.venue,
    required this.date,
    required this.competition,
    required this.innings,
    required this.isSecondInnings,
    required this.target,
    required this.usesDlsTarget,
  });

  final String matchTitle;
  final String venue;
  final String date;
  final String competition;
  final List<_ScorecardInnings> innings;
  final bool isSecondInnings;
  final int? target;
  final bool usesDlsTarget;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: ClubColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: ClubColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'FULL SCORECARD',
                          style: TextStyle(
                            color: ClubColors.ink,
                            fontSize: 17,
                            letterSpacing: 0.4,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Close scorecard',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$matchTitle · $competition',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ClubColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$venue · $date',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ClubColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: ClubColors.line),
            Expanded(
              child: innings.isEmpty
                  ? const Center(
                      child: Text(
                        'Scorecard information is not available yet.',
                        style: TextStyle(color: ClubColors.muted),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      itemCount: innings.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _ScorecardInningsCard(
                          innings: innings[index],
                          inningsNumber: index + 1,
                          target: index == 1 ? target : null,
                          usesDlsTarget: usesDlsTarget && index == 1,
                          isCurrent: index == innings.length - 1,
                          isSecondInnings: isSecondInnings && index == 1,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScorecardInningsCard extends StatelessWidget {
  const _ScorecardInningsCard({
    required this.innings,
    required this.inningsNumber,
    required this.target,
    required this.usesDlsTarget,
    required this.isCurrent,
    required this.isSecondInnings,
  });

  final _ScorecardInnings innings;
  final int inningsNumber;
  final int? target;
  final bool usesDlsTarget;
  final bool isCurrent;
  final bool isSecondInnings;

  @override
  Widget build(BuildContext context) {
    final runRate = innings.balls == 0
        ? '0.00'
        : (innings.runs * 6 / innings.balls).toStringAsFixed(2);
    return ClubSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${innings.battingTeam} · ${inningsNumber == 1 ? '1st' : '2nd'} innings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${innings.runs}/${innings.wickets}',
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${innings.balls ~/ 6}.${innings.balls % 6} overs'
            '${isCurrent ? ' · CRR $runRate' : ''}'
            '${target == null ? '' : ' · Target $target${usesDlsTarget ? ' (DLS)' : ''}'}',
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          const _ScorecardSectionTitle(title: 'Batting'),
          const SizedBox(height: 7),
          _ScorecardTableHeader(
            labels: const ['Batter', 'R', 'B', '4s', '6s', 'SR'],
            widths: const [0, 38, 38, 32, 32, 58],
          ),
          ...innings.batters.map(
            (batter) => _ScorecardDataRow(
              values: [
                '${batter.name}\n${batter.status}',
                '${batter.runs}',
                '${batter.balls}',
                '${batter.fours}',
                '${batter.sixes}',
                batter.strikeRate.toStringAsFixed(1),
              ],
              widths: const [0, 38, 38, 32, 32, 58],
              emphasize: batter.status == 'not out',
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ClubColors.line)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Extras',
                    style: TextStyle(
                      color: ClubColors.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${innings.extras}',
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: ClubColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${innings.runs}/${innings.wickets} (${innings.balls ~/ 6}.${innings.balls % 6} Ov)',
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _ScorecardSectionTitle(
            title: 'Bowling · ${innings.bowlingTeam}',
          ),
          const SizedBox(height: 7),
          _ScorecardTableHeader(
            labels: const ['Bowler', 'O', 'R', 'W', 'Econ'],
            widths: const [0, 44, 44, 44, 60],
          ),
          if (innings.bowlers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No bowling figures recorded.',
                style: TextStyle(color: ClubColors.muted, fontSize: 10),
              ),
            )
          else
            ...innings.bowlers.map(
              (bowler) => _ScorecardDataRow(
                values: [
                  bowler.name,
                  bowler.overs,
                  '${bowler.runs}',
                  '${bowler.wickets}',
                  bowler.economy,
                ],
                widths: const [0, 44, 44, 44, 60],
              ),
            ),
          if (isSecondInnings && target != null) ...[
            const SizedBox(height: 10),
            Text(
              isCurrent
                  ? 'Target: $target${usesDlsTarget ? ' (DLS revised)' : ''}'
                  : 'Innings target: $target',
              style: const TextStyle(
                color: ClubColors.goldDark,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScorecardSectionTitle extends StatelessWidget {
  const _ScorecardSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: const TextStyle(
          color: ClubColors.ink,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      );
}

class _ScorecardTableHeader extends StatelessWidget {
  const _ScorecardTableHeader({
    required this.labels,
    required this.widths,
  });

  final List<String> labels;
  final List<double> widths;

  @override
  Widget build(BuildContext context) => _ScorecardTableRow(
        values: labels,
        widths: widths,
        header: true,
      );
}

class _ScorecardDataRow extends StatelessWidget {
  const _ScorecardDataRow({
    required this.values,
    required this.widths,
    this.emphasize = false,
  });

  final List<String> values;
  final List<double> widths;
  final bool emphasize;

  @override
  Widget build(BuildContext context) => _ScorecardTableRow(
        values: values,
        widths: widths,
        emphasize: emphasize,
      );
}

class _ScorecardTableRow extends StatelessWidget {
  const _ScorecardTableRow({
    required this.values,
    required this.widths,
    this.header = false,
    this.emphasize = false,
  });

  final List<String> values;
  final List<double> widths;
  final bool header;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final flexValues =
        widths.map((width) => width == 1 ? 1000 : width).toList();
    final tableWidth = values.length > 5 ? 460.0 : 390.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: tableWidth,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: header ? ClubColors.paper : null,
            border: const Border(bottom: BorderSide(color: ClubColors.line)),
          ),
          child: Row(
            children: List.generate(values.length, (index) {
              final last = index == values.length - 1;
              final text = Text(
                values[index],
                textAlign: index == 0 ? TextAlign.left : TextAlign.right,
                maxLines: index == 0 && !header ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: header ? ClubColors.muted : ClubColors.inkSoft,
                  fontSize: header ? 9 : 10,
                  height: 1.2,
                  fontWeight: header || emphasize || last
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              );
              if (index == 0) return Expanded(child: text);
              return SizedBox(
                width: flexValues[index].toDouble(),
                child: text,
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ScoringSnapshot {
  const _ScoringSnapshot({
    required this.runs,
    required this.wickets,
    required this.balls,
    required this.extras,
    required this.partnershipRuns,
    required this.partnershipBalls,
    required this.extrasByType,
    required this.striker,
    required this.nonStriker,
    required this.currentBowler,
    required this.nextBatterIndex,
    required this.currentOverBalls,
    required this.eventLog,
    required this.battingPlayers,
    required this.batterRuns,
    required this.batterBalls,
    required this.batterDismissals,
    required this.batterFours,
    required this.batterSixes,
    required this.bowlerRuns,
    required this.bowlerBalls,
    required this.bowlerWickets,
  });

  final int runs;
  final int wickets;
  final int balls;
  final int extras;
  final int partnershipRuns;
  final int partnershipBalls;
  final Map<_PendingExtra, int> extrasByType;
  final String striker;
  final String nonStriker;
  final String currentBowler;
  final int nextBatterIndex;
  final List<String> currentOverBalls;
  final List<String> eventLog;
  final List<String> battingPlayers;
  final Map<String, int> batterRuns;
  final Map<String, int> batterBalls;
  final Map<String, String> batterDismissals;
  final Map<String, int> batterFours;
  final Map<String, int> batterSixes;
  final Map<String, int> bowlerRuns;
  final Map<String, int> bowlerBalls;
  final Map<String, int> bowlerWickets;
}

extension on _ScorepadTheme {
  String get label => switch (this) {
        _ScorepadTheme.classic => 'Classic navy & gold',
        _ScorepadTheme.light => 'Light',
        _ScorepadTheme.dark => 'Dark navy',
      };

  Color get accent => switch (this) {
        _ScorepadTheme.classic => ClubColors.gold,
        _ScorepadTheme.light => ClubColors.goldDark,
        _ScorepadTheme.dark => ClubColors.gold,
      };

  Color get surface => switch (this) {
        _ScorepadTheme.classic => ClubColors.surface,
        _ScorepadTheme.light => ClubColors.paper,
        _ScorepadTheme.dark => ClubColors.inkSoft,
      };

  Color get border => switch (this) {
        _ScorepadTheme.classic => ClubColors.line,
        _ScorepadTheme.light => ClubColors.muted,
        _ScorepadTheme.dark => ClubColors.goldDark,
      };

  Color get selectedFill => switch (this) {
        _ScorepadTheme.classic => ClubColors.gold.withValues(alpha: 0.16),
        _ScorepadTheme.light => ClubColors.ink.withValues(alpha: 0.08),
        _ScorepadTheme.dark => ClubColors.gold,
      };

  Color get selectedBorder => switch (this) {
        _ScorepadTheme.classic => ClubColors.goldDark,
        _ScorepadTheme.light => ClubColors.ink,
        _ScorepadTheme.dark => ClubColors.gold,
      };

  Color get text =>
      this == _ScorepadTheme.dark ? ClubColors.surface : ClubColors.ink;

  Color get selectedText =>
      this == _ScorepadTheme.dark ? ClubColors.ink : ClubColors.ink;
}

class _QuickRunButton extends StatelessWidget {
  const _QuickRunButton({
    required this.label,
    required this.onTap,
    this.colored = false,
    this.isSelected = false,
    this.theme = _ScorepadTheme.classic,
  });

  final String label;
  final VoidCallback onTap;
  final bool colored;
  final bool isSelected;
  final _ScorepadTheme theme;

  @override
  Widget build(BuildContext context) {
    final activeColor = colored ? ClubColors.gold : theme.selectedBorder;
    final fillColor = isSelected
        ? (colored
            ? ClubColors.gold.withValues(alpha: 0.16)
            : theme.selectedFill)
        : theme.surface;
    final borderColor = isSelected ? activeColor : theme.border;
    final textColor = isSelected
        ? (colored ? ClubColors.goldDark : theme.selectedText)
        : (colored ? ClubColors.goldDark : theme.text);

    final denseFontSize = label.length > 2 ? 12.5 : 18.0;

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.4 : 1,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.18),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: denseFontSize,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';

class ClubSearchScreen extends StatefulWidget {
  const ClubSearchScreen({
    super.key,
    required this.teams,
    required this.fixtures,
    required this.series,
    required this.onSelectTeam,
    required this.onSelectFixture,
    required this.onSelectSeries,
  });

  final List<ClubTeam> teams;
  final List<ClubFixture> fixtures;
  final List<ClubSeries> series;
  final ValueChanged<ClubTeam> onSelectTeam;
  final ValueChanged<ClubFixture> onSelectFixture;
  final ValueChanged<ClubSeries> onSelectSeries;

  @override
  State<ClubSearchScreen> createState() => _ClubSearchScreenState();
}

class _ClubSearchScreenState extends State<ClubSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matches(String value) =>
      _query.isNotEmpty && value.toLowerCase().contains(_query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final teams = widget.teams
        .where((team) => _matches(team.name) || _matches(team.shortName))
        .toList();
    final players = [
      for (final team in widget.teams)
        for (final player in team.members)
          if (_matches(player.name) || _matches(player.role))
            (team: team, player: player),
    ];
    final fixtures = widget.fixtures
        .where(
          (fixture) =>
              _matches(fixture.opponent) ||
              _matches(fixture.competition) ||
              _matches(fixture.venue) ||
              _matches(fixture.date),
        )
        .toList();
    final series = widget.series.where((item) => _matches(item.name)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search teams, players, matches...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: ClubColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: ClubColors.line),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? const Center(
                      child: Text(
                        'Search your club, players, matches, and series.',
                        style: TextStyle(color: ClubColors.muted),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        if (teams.isNotEmpty) ...[
                          _sectionTitle('Teams'),
                          ...teams.map(
                            (team) => _SearchResultTile(
                              icon: Icons.groups_rounded,
                              title: team.name,
                              subtitle:
                                  '${team.members.length} players · ${team.shortName}',
                              onTap: () => widget.onSelectTeam(team),
                            ),
                          ),
                        ],
                        if (players.isNotEmpty) ...[
                          _sectionTitle('Players'),
                          ...players.map(
                            (match) => _SearchResultTile(
                              icon: Icons.person_rounded,
                              title: match.player.name,
                              subtitle:
                                  '${match.player.role} · ${match.team.name}',
                              onTap: () => widget.onSelectTeam(match.team),
                            ),
                          ),
                        ],
                        if (fixtures.isNotEmpty) ...[
                          _sectionTitle('Matches'),
                          ...fixtures.map(
                            (fixture) => _SearchResultTile(
                              icon: fixture.isUpcoming
                                  ? Icons.calendar_month_rounded
                                  : Icons.sports_cricket_rounded,
                              title: 'vs ${fixture.opponent}',
                              subtitle:
                                  '${fixture.competition} · ${fixture.date}',
                              onTap: () => widget.onSelectFixture(fixture),
                            ),
                          ),
                        ],
                        if (series.isNotEmpty) ...[
                          _sectionTitle('Series and tournaments'),
                          ...series.map(
                            (item) => _SearchResultTile(
                              icon: Icons.emoji_events_rounded,
                              title: item.name,
                              subtitle:
                                  '${item.matchesPlayed} of ${item.totalMatches} matches played',
                              onTap: () => widget.onSelectSeries(item),
                            ),
                          ),
                        ],
                        if (teams.isEmpty &&
                            players.isEmpty &&
                            fixtures.isEmpty &&
                            series.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 48),
                            child: Center(
                              child: Text(
                                'No matches found. Try another search.',
                                style: TextStyle(color: ClubColors.muted),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
        child: Text(
          title,
          style: const TextStyle(
            color: ClubColors.goldDark,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      );
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Icon(icon, color: ClubColors.goldDark),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      );
}

class AddTeamWizard extends StatefulWidget {
  const AddTeamWizard({super.key});

  @override
  State<AddTeamWizard> createState() => _AddTeamWizardState();
}

class _AddTeamWizardState extends State<AddTeamWizard> {
  final _nameController = TextEditingController();
  final _shortNameController = TextEditingController();
  final _logoController = TextEditingController();
  final List<TextEditingController> _players = [TextEditingController()];
  int _step = 0;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _shortNameController.dispose();
    _logoController.dispose();
    for (final player in _players) {
      player.dispose();
    }
    super.dispose();
  }

  void _next() {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a team name to continue.');
      return;
    }
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  void _finish() {
    final name = _nameController.text.trim();
    final shortName = _shortNameController.text.trim().isEmpty
        ? name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase()
        : _shortNameController.text.trim().toUpperCase();
    final members = _players
        .map((controller) => controller.text.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .map(
          (playerName) => ClubPlayer(
            name: playerName,
            initials: ClubPlayer.initialsFromName(playerName),
            number: _players.indexWhere(
                    (controller) => controller.text.trim() == playerName) +
                1,
            role: 'All-rounder',
            runs: 0,
            wickets: 0,
            average: 0,
            strikeRate: 0,
            bio: 'Player for $name.',
          ),
        )
        .toList();
    Navigator.of(context).pop(
      ClubTeam(
        id: 'team-${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        shortName: shortName,
        logoUrl: _logoController.text.trim(),
        members: members,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Team details', 'Add players'];
    return _WizardPage(
      title: 'Add a team',
      step: _step,
      steps: titles,
      onBack: _step == 0 ? null : () => setState(() => _step = 0),
      onNext: _step == 0 ? _next : _finish,
      actionLabel: _step == 0 ? 'Continue' : 'Add team',
      error: _error,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _step == 0
            ? Column(
                key: const ValueKey('team-details'),
                children: [
                  _input(_nameController, 'Team name', Icons.groups_rounded),
                  const SizedBox(height: 12),
                  _input(_shortNameController, 'Short name', Icons.tag_rounded),
                  const SizedBox(height: 12),
                  _input(
                    _logoController,
                    'Logo URL (optional)',
                    Icons.image_outlined,
                  ),
                  if (_nameController.text.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    ClubTeamLogo(
                      name: _nameController.text,
                      logoUrl: _logoController.text,
                      size: 72,
                    ),
                  ],
                ],
              )
            : Column(
                key: const ValueKey('team-players'),
                children: [
                  const Text(
                    'Add the players you know now. You can update the squad later.',
                    style: TextStyle(color: ClubColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  ..._players.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: _input(
                                  entry.value,
                                  'Player ${entry.key + 1}',
                                  Icons.person_outline_rounded,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove player',
                                onPressed: _players.length == 1
                                    ? null
                                    : () {
                                        setState(() {
                                          final removed =
                                              _players.removeAt(entry.key);
                                          removed.dispose();
                                        });
                                      },
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                      ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(
                        () => _players.add(TextEditingController()),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add another player'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class ScheduleWizard extends StatefulWidget {
  const ScheduleWizard({
    super.key,
    required this.isTournament,
    required this.teams,
  });

  final bool isTournament;
  final List<ClubTeam> teams;

  @override
  State<ScheduleWizard> createState() => _ScheduleWizardState();
}

class _ScheduleWizardState extends State<ScheduleWizard> {
  final _nameController = TextEditingController();
  final _countController = TextEditingController(text: '3');
  int _step = 0;
  int _count = 3;
  String? _hostId;
  String? _opponentId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hostId = widget.teams.isEmpty ? null : selectedTeamId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _countController.dispose();
    super.dispose();
  }

  void _continue() {
    final count = int.tryParse(_countController.text.trim());
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a name to continue.');
      return;
    }
    if (count == null || count < 1 || count > 100) {
      setState(() => _error = 'Enter a match count from 1 to 100.');
      return;
    }
    setState(() {
      _count = count;
      _error = null;
      _step = 1;
    });
  }

  void _finish() {
    if (_hostId != null && _hostId == _opponentId) {
      setState(() => _error = 'Choose two different teams.');
      return;
    }
    Navigator.of(context).pop(
      ClubSeries(
        id: 'series-${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        totalMatches: _count,
        hostTeamId: _hostId,
        opponentTeamId: _opponentId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heading = widget.isTournament ? 'Create tournament' : 'Add a series';
    return _WizardPage(
      title: heading,
      step: _step,
      steps: const ['Details', 'Teams'],
      onBack: _step == 0 ? null : () => setState(() => _step = 0),
      onNext: _step == 0 ? _continue : _finish,
      actionLabel: _step == 0 ? 'Choose teams' : 'Create',
      error: _error,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _step == 0
            ? Column(
                key: const ValueKey('schedule-details'),
                children: [
                  _input(
                    _nameController,
                    widget.isTournament ? 'Tournament name' : 'Series name',
                    Icons.emoji_events_rounded,
                  ),
                  const SizedBox(height: 14),
                  _input(
                    _countController,
                    'Number of matches',
                    Icons.format_list_numbered_rounded,
                    numeric: true,
                  ),
                ],
              )
            : Column(
                key: const ValueKey('schedule-teams'),
                children: [
                  _teamDropdown(
                    label: 'Host team',
                    value: _hostId,
                    onChanged: (value) => setState(() => _hostId = value),
                  ),
                  const SizedBox(height: 14),
                  _teamDropdown(
                    label: 'Opponent team (optional)',
                    value: _opponentId,
                    onChanged: (value) => setState(() => _opponentId = value),
                    optional: true,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _teamDropdown({
    required String label,
    required String? value,
    required ValueChanged<String?> onChanged,
    bool optional = false,
  }) {
    final items = [
      if (optional)
        const DropdownMenuItem<String>(
          value: null,
          child: Text('Not selected'),
        ),
      ...widget.teams.map(
        (team) => DropdownMenuItem<String>(
          value: team.id,
          child: Text(team.name, overflow: TextOverflow.ellipsis),
        ),
      ),
    ];
    final selected = items.any((item) => item.value == value) ? value : null;
    return DropdownButtonFormField<String>(
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.groups_rounded),
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

class FixtureWizard extends StatefulWidget {
  const FixtureWizard({super.key});

  @override
  State<FixtureWizard> createState() => _FixtureWizardState();
}

class _FixtureWizardState extends State<FixtureWizard> {
  final _opponent = TextEditingController();
  final _competition = TextEditingController(text: 'Friendly');
  final _venue = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController(text: '10:30 AM');
  final _overs = TextEditingController(text: '20');
  final _powerplay = TextEditingController(text: '6');
  final _maxWickets = TextEditingController(text: '10');
  bool _superSubAvailable = true;
  String _ballType = 'Tape Tennis';
  int _step = 0;
  String? _error;

  @override
  void dispose() {
    _opponent.dispose();
    _competition.dispose();
    _venue.dispose();
    _date.dispose();
    _time.dispose();
    _overs.dispose();
    _powerplay.dispose();
    _maxWickets.dispose();
    super.dispose();
  }

  void _continue() {
    if (_step == 0) {
      if (_opponent.text.trim().isEmpty) {
        setState(() => _error = 'Enter the opponent team.');
        return;
      }
    } else if (_step == 1) {
      final oversVal = int.tryParse(_overs.text.trim());
      if (oversVal == null || oversVal < 1) {
        setState(() => _error = 'Enter valid match overs.');
        return;
      }
    }
    setState(() {
      _error = null;
      _step++;
    });
  }

  void _finish() {
    if (_venue.text.trim().isEmpty || _date.text.trim().isEmpty) {
      setState(() => _error = 'Enter the venue and match date.');
      return;
    }
    final oversVal = int.tryParse(_overs.text.trim()) ?? 20;
    final powerplayVal = int.tryParse(_powerplay.text.trim()) ?? 6;
    final wicketsVal = int.tryParse(_maxWickets.text.trim()) ?? 10;
    Navigator.of(context).pop(
      ClubFixture(
        opponent: _opponent.text.trim(),
        venue: _venue.text.trim(),
        date: _date.text.trim(),
        time: _time.text.trim().isEmpty ? 'TBC' : _time.text.trim(),
        competition: _competition.text.trim().isEmpty
            ? 'Friendly'
            : _competition.text.trim(),
        isHome: true,
        overs: oversVal,
        powerplayOvers: powerplayVal,
        maxWickets: wicketsVal,
        superSubAvailable: _superSubAvailable,
        ballType: _ballType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _WizardPage(
        title: 'Setup Match',
        step: _step,
        steps: const ['Teams', 'Rules', 'Venue'],
        onBack: _step == 0 ? null : () => setState(() => _step--),
        onNext: _step == 2 ? _finish : _continue,
        actionLabel: _step == 2 ? 'Start Match' : 'Continue',
        error: _error,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: switch (_step) {
            0 => Column(
                key: const ValueKey('cricheroes-match-teams'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ClubColors.ink,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const ClubMark(size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HOST TEAM',
                                style: TextStyle(
                                  color: ClubColors.gold,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeClubTeam.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _input(_opponent, 'Opponent team name', Icons.shield_rounded),
                  const SizedBox(height: 14),
                  _input(
                    _competition,
                    'Tournament / Series (Optional)',
                    Icons.emoji_events_outlined,
                  ),
                ],
              ),
            1 => Column(
                key: const ValueKey('cricheroes-match-rules'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Ball Type',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: ClubColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Tape Tennis', 'Leather Ball', 'Heavy Tennis', 'Other']
                        .map(
                          (type) => ChoiceChip(
                            label: Text(type),
                            selected: _ballType == type,
                            onSelected: (_) => setState(() => _ballType = type),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  _input(_overs, 'Overs per Innings', Icons.sports_cricket_rounded, numeric: true),
                  const SizedBox(height: 14),
                  _input(_powerplay, 'Powerplay Overs', Icons.bolt_rounded, numeric: true),
                  const SizedBox(height: 14),
                  _input(_maxWickets, 'Max Wickets', Icons.sports_baseball_rounded, numeric: true),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: ClubColors.paper,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ClubColors.line),
                    ),
                    child: SwitchListTile(
                      title: const Text('Super Sub Available', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      subtitle: const Text('Allow tactical player substitution'),
                      value: _superSubAvailable,
                      onChanged: (val) => setState(() => _superSubAvailable = val),
                    ),
                  ),
                ],
              ),
            _ => Column(
                key: const ValueKey('cricheroes-match-venue'),
                children: [
                  _input(_venue, 'Ground / Venue Name', Icons.location_on_outlined),
                  const SizedBox(height: 14),
                  _input(_date, 'Match Date', Icons.calendar_month_rounded),
                  const SizedBox(height: 14),
                  _input(_time, 'Match Time', Icons.schedule_rounded),
                ],
              ),
          },
        ),
      );
}

class _WizardPage extends StatelessWidget {
  const _WizardPage({
    required this.title,
    required this.step,
    required this.steps,
    required this.onNext,
    required this.actionLabel,
    required this.child,
    this.onBack,
    this.error,
  });

  final String title;
  final int step;
  final List<String> steps;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final String actionLabel;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'STEP ${step + 1} OF ${steps.length}',
                          style: const TextStyle(
                            color: ClubColors.goldDark,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          steps[step],
                          style: const TextStyle(
                            color: ClubColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: (step + 1) / steps.length,
                        minHeight: 5,
                        backgroundColor: ClubColors.line,
                        color: ClubColors.goldDark,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: ClubSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              child,
                              if (error != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  error!,
                                  style: const TextStyle(color: ClubColors.red),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (onBack != null) ...[
                          OutlinedButton.icon(
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Back'),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: onNext,
                            icon: Icon(
                              step == steps.length - 1
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                            ),
                            label: Text(actionLabel),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

Widget _input(
  TextEditingController controller,
  String label,
  IconData icon, {
  bool numeric = false,
}) =>
    TextField(
      controller: controller,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      textCapitalization:
          numeric ? TextCapitalization.none : TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );

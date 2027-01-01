import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';
import 'club_actions_screen.dart';

class FixturesScreen extends StatefulWidget {
  const FixturesScreen({
    super.key,
    required this.upcoming,
    required this.results,
    required this.liveMatch,
    required this.onCreateFixture,
    required this.series,
    required this.onCreateSeries,
    required this.onSelectSeries,
    required this.onStartScoring,
    required this.onViewResult,
  });

  final List<ClubFixture> upcoming;
  final List<ClubFixture> results;
  final LiveMatchSummary? liveMatch;
  final ValueChanged<ClubFixture> onCreateFixture;
  final List<ClubSeries> series;
  final ValueChanged<ClubSeries> onCreateSeries;
  final ValueChanged<ClubSeries> onSelectSeries;
  final ValueChanged<ClubFixture> onStartScoring;
  final ValueChanged<ClubFixture> onViewResult;

  @override
  State<FixturesScreen> createState() => _FixturesScreenState();
}

class _FixturesScreenState extends State<FixturesScreen> {
  _MatchTab _selectedTab = _MatchTab.live;

  @override
  Widget build(BuildContext context) {
    final liveVisible = _selectedTab == _MatchTab.live;
    final fixtures = _selectedTab == _MatchTab.upcoming
        ? widget.upcoming
        : _selectedTab == _MatchTab.results
            ? widget.results
            : const <ClubFixture>[];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClubPageHeading(
                title: 'Matches',
                subtitle: 'Every match. Every moment.',
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _addSeries,
                    icon: const Icon(Icons.compare_arrows_rounded, size: 17),
                    label: const Text('Add series'),
                  ),
                  FilledButton.icon(
                    onPressed: _addFixture,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('Add fixture'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<_MatchTab>(
                segments: const [
                  ButtonSegment(
                    value: _MatchTab.live,
                    icon: Icon(Icons.live_tv_rounded),
                    label: Text('Live'),
                  ),
                  ButtonSegment(
                    value: _MatchTab.upcoming,
                    icon: Icon(Icons.upcoming_rounded),
                    label: Text('Upcoming'),
                  ),
                  ButtonSegment(
                    value: _MatchTab.results,
                    icon: Icon(Icons.history_rounded),
                    label: Text('Results'),
                  ),
                ],
                selected: {_selectedTab},
                onSelectionChanged: (selection) {
                  setState(() => _selectedTab = selection.first);
                },
                style: ButtonStyle(
                  textStyle: WidgetStateProperty.all(
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (liveVisible) ...[
                if (widget.liveMatch != null)
                  _LiveFixtureCard(
                    match: widget.liveMatch!,
                    onTap: () => widget.onStartScoring(
                      ClubFixture(
                        opponent: widget.liveMatch!.opponent,
                        venue: widget.liveMatch!.venue,
                        date: widget.liveMatch!.date,
                        time: widget.liveMatch!.time,
                        competition: widget.liveMatch!.competition,
                        isHome: widget.liveMatch!.isHome,
                      ),
                    ),
                  )
                else
                  const ClubSurfaceCard(
                    child: Text(
                      'No live match is currently being scored.',
                      style: TextStyle(color: ClubColors.muted, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 18),
                ClubSectionHeading(
                  title: 'Upcoming fixtures',
                  actionLabel: '${widget.upcoming.length} MATCHES',
                ),
                const SizedBox(height: 12),
                ...widget.upcoming.map(
                  (fixture) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _FixtureCard(
                      fixture: fixture,
                      onStartScoring: () => widget.onStartScoring(fixture),
                      onViewResult: () => widget.onViewResult(fixture),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ClubSectionHeading(
                  title: 'Series',
                  actionLabel: '${widget.series.length} SERIES',
                ),
                const SizedBox(height: 12),
                ...widget.series.map(
                  (series) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _SeriesCard(
                      series: series,
                      onSelect: () => widget.onSelectSeries(series),
                    ),
                  ),
                ),
                if (widget.series.isEmpty)
                  const ClubSurfaceCard(
                    child: Text(
                      'No series yet. Add a series to set up a multi-match schedule.',
                      style: TextStyle(color: ClubColors.muted, fontSize: 12),
                    ),
                  ),
                if (widget.upcoming.isEmpty)
                  const ClubSurfaceCard(
                    child: Text(
                      'No fixtures yet. Add a match to build your schedule.',
                      style: TextStyle(color: ClubColors.muted, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 7),
                const _SeasonNote(),
              ] else ...[
                if (_selectedTab == _MatchTab.results && widget.results.isNotEmpty)
                  _CricHeroesNrrCard(
                    stats: calculateTeamSeasonStats(widget.results),
                  ),
                ClubSectionHeading(
                  title: _selectedTab == _MatchTab.upcoming
                      ? 'Autumn league'
                      : 'Recent results',
                  actionLabel: _selectedTab == _MatchTab.upcoming
                      ? '${fixtures.length} MATCHES'
                      : null,
                ),
                const SizedBox(height: 12),
                ...fixtures.map(
                  (fixture) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _FixtureCard(
                      fixture: fixture,
                      onStartScoring: () => widget.onStartScoring(fixture),
                      onViewResult: () => widget.onViewResult(fixture),
                    ),
                  ),
                ),
                if (fixtures.isEmpty)
                  const ClubSurfaceCard(
                    child: Text(
                      'No fixtures yet. Add a match to build your schedule.',
                      style: TextStyle(color: ClubColors.muted, fontSize: 12),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addFixture() async {
    final fixture = await Navigator.of(context).push<ClubFixture>(
      MaterialPageRoute<ClubFixture>(
        builder: (_) => const FixtureWizard(),
      ),
    );
    if (fixture != null && mounted) widget.onCreateFixture(fixture);
  }

  Future<void> _addSeries() async {
    final series = await Navigator.of(context).push<ClubSeries>(
      MaterialPageRoute<ClubSeries>(
        builder: (_) => ScheduleWizard(
          isTournament: false,
          teams: List<ClubTeam>.unmodifiable(clubTeams),
        ),
      ),
    );
    if (series != null && mounted) widget.onCreateSeries(series);
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({required this.series, required this.onSelect});

  final ClubSeries series;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final completed = series.matchesPlayed >= series.totalMatches;
    return ClubSurfaceCard(
      child: Row(
        children: [
          const Icon(Icons.compare_arrows_rounded, color: ClubColors.goldDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  series.name,
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  completed
                      ? 'Complete · ${series.matchesPlayed} matches'
                      : '${series.matchesPlayed} of ${series.totalMatches} '
                          'matches played',
                  style: const TextStyle(
                    color: ClubColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: completed ? null : onSelect,
            child: Text(completed ? 'Complete' : 'Set up'),
          ),
        ],
      ),
    );
  }
}

class _AddSeriesDialog extends StatefulWidget {
  const _AddSeriesDialog();

  @override
  State<_AddSeriesDialog> createState() => _AddSeriesDialogState();
}

class _AddSeriesDialogState extends State<_AddSeriesDialog> {
  final _nameController = TextEditingController(text: 'Cricket Series');
  final _customLengthController = TextEditingController(text: '3');
  final _formKey = GlobalKey<FormState>();
  int _matchCount = 3;
  bool _customLength = false;

  @override
  void dispose() {
    _nameController.dispose();
    _customLengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set up series'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Series name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a series name'
                    : null,
              ),
              const SizedBox(height: 14),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 3, label: Text('3 matches')),
                  ButtonSegment(value: 5, label: Text('5 matches')),
                  ButtonSegment(value: 0, label: Text('Custom')),
                ],
                selected: {_customLength ? 0 : _matchCount},
                onSelectionChanged: (selection) => setState(() {
                  _customLength = selection.first == 0;
                  if (!_customLength) _matchCount = selection.first;
                }),
              ),
              if (_customLength) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _customLengthController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of matches',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final count = int.tryParse(value?.trim() ?? '');
                    return count == null || count < 1
                        ? 'Enter at least 1 match'
                        : null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final count = _customLength
                ? int.parse(_customLengthController.text.trim())
                : _matchCount;
            Navigator.of(context).pop(
              ClubSeries(
                id: 'series-${DateTime.now().microsecondsSinceEpoch}',
                name: _nameController.text.trim(),
                totalMatches: count,
              ),
            );
          },
          child: const Text('Create series'),
        ),
      ],
    );
  }
}

class _AddFixtureDialog extends StatefulWidget {
  const _AddFixtureDialog();

  @override
  State<_AddFixtureDialog> createState() => _AddFixtureDialogState();
}

class _AddFixtureDialogState extends State<_AddFixtureDialog> {
  final _opponentController = TextEditingController();
  final _venueController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController(text: '10:30 AM');
  final _competitionController = TextEditingController(text: 'Friendly');
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _opponentController.dispose();
    _venueController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _competitionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add fixture'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FixtureField(
                controller: _opponentController,
                label: 'Opponent team',
                requiredField: true,
              ),
              _FixtureField(
                controller: _venueController,
                label: 'Venue',
                requiredField: true,
              ),
              _FixtureField(
                controller: _dateController,
                label: 'Date (e.g. SAT, 07 NOV)',
                requiredField: true,
              ),
              _FixtureField(controller: _timeController, label: 'Time'),
              _FixtureField(
                controller: _competitionController,
                label: 'Competition',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(
              ClubFixture(
                opponent: _opponentController.text.trim(),
                venue: _venueController.text.trim(),
                date: _dateController.text.trim(),
                time: _timeController.text.trim().isEmpty
                    ? 'TBC'
                    : _timeController.text.trim(),
                competition: _competitionController.text.trim().isEmpty
                    ? 'Friendly'
                    : _competitionController.text.trim(),
                isHome: true,
              ),
            );
          },
          child: const Text('Save fixture'),
        ),
      ],
    );
  }
}

enum _MatchTab { live, upcoming, results }

class _FixtureField extends StatelessWidget {
  const _FixtureField({
    required this.controller,
    required this.label,
    this.requiredField = false,
  });

  final TextEditingController controller;
  final String label;
  final bool requiredField;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: requiredField
            ? (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null
            : null,
      ),
    );
  }
}

class _LiveFixtureCard extends StatelessWidget {
  const _LiveFixtureCard({required this.match, required this.onTap});

  final LiveMatchSummary match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      child: Row(
        children: [
          const Icon(Icons.circle, size: 9, color: ClubColors.red),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LIVE MATCH',
                  style: TextStyle(
                    color: ClubColors.goldDark,
                    fontSize: 9,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${match.battingTeam} ${match.score} (${match.oversText})',
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'vs ${match.bowlingTeam}',
                  style: const TextStyle(
                    color: ClubColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onTap,
            tooltip: 'Continue scoring',
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
  }
}

class _FixtureCard extends StatefulWidget {
  const _FixtureCard({
    required this.fixture,
    required this.onStartScoring,
    required this.onViewResult,
  });

  final ClubFixture fixture;
  final VoidCallback onStartScoring;
  final VoidCallback onViewResult;

  @override
  State<_FixtureCard> createState() => _FixtureCardState();
}

class _FixtureCardState extends State<_FixtureCard> {
  bool _reminderSet = false;

  @override
  Widget build(BuildContext context) {
    final fixture = widget.fixture;
    final completed = !fixture.isUpcoming;
    final resultIsWin = fixture.result?.startsWith('Won') ?? false;
    final resultIsLoss = fixture.result?.startsWith('Lost') ?? false;

    return Container(
      decoration: BoxDecoration(
        color: ClubColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: ClubColors.line),
        boxShadow: [
          BoxShadow(
            color: ClubColors.ink.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(15, 7, 15, 7),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
          leading: Container(
            width: 51,
            height: 55,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ClubColors.paper,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  fixture.date.split(', ').last.split(' ').first,
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  fixture.date.split(' ').last,
                  style: const TextStyle(
                    color: ClubColors.goldDark,
                    fontSize: 8,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          title: Text(
            fixture.opponent,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${fixture.isHome ? 'HOME' : 'AWAY'}  ·  ${fixture.time}',
                  style: const TextStyle(
                    color: ClubColors.muted,
                    fontSize: 9,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (completed && fixture.result != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    fixture.result!,
                    style: TextStyle(
                      color: resultIsWin
                          ? ClubColors.green
                          : resultIsLoss
                              ? ClubColors.red
                              : ClubColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          children: [
            const Divider(height: 1, color: ClubColors.line),
            const SizedBox(height: 13),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: ClubColors.goldDark,
                  size: 15,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fixture.venue,
                    style: const TextStyle(
                      color: ClubColors.inkSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  fixture.competition,
                  style: const TextStyle(
                    color: ClubColors.muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
            if (completed) ...[
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _ScoreBox(
                      label: fixture.homeTeamName.toUpperCase(),
                      score: fixture.falconsScore ?? '—',
                      highlighted: resultIsWin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ScoreBox(
                      label: fixture.opponent.toUpperCase(),
                      score: fixture.opponentScore ?? '—',
                      highlighted: resultIsLoss,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onViewResult,
                  icon: const Icon(Icons.scoreboard_outlined, size: 17),
                  label: const Text('View full scorecard'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onStartScoring,
                  icon: const Icon(Icons.sports_cricket_rounded, size: 17),
                  label: const Text('Start scoring from fixture'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _reminderSet = !_reminderSet);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            _reminderSet
                                ? 'Reminder added for this session.'
                                : 'Match reminder removed.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  },
                  icon: Icon(
                    _reminderSet
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 17,
                  ),
                  label: Text(
                    _reminderSet ? 'Reminder set' : 'Remind me',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ClubColors.ink,
                    side: BorderSide(
                      color:
                          _reminderSet ? ClubColors.goldDark : ClubColors.line,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({
    required this.label,
    required this.score,
    required this.highlighted,
  });

  final String label;
  final String score;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      decoration: BoxDecoration(
        color: highlighted
            ? ClubColors.gold.withValues(alpha: 0.13)
            : ClubColors.paper,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 8,
              letterSpacing: 0.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            score,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeasonNote extends StatelessWidget {
  const _SeasonNote();

  @override
  Widget build(BuildContext context) {
    return const ClubSurfaceCard(
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: ClubColors.goldDark),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Fixture details are sample club data. Reminders are session-only and will not send notifications.',
              style: TextStyle(
                color: ClubColors.muted,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CricHeroesNrrCard extends StatelessWidget {
  const _CricHeroesNrrCard({required this.stats});

  final TeamSeasonStats stats;

  @override
  Widget build(BuildContext context) {
    final nrrColor = stats.netRunRate >= 0 ? ClubColors.green : ClubColors.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClubColors.ink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.leaderboard_rounded, color: ClubColors.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NET RUN RATE (NRR)',
                  style: TextStyle(
                    color: ClubColors.gold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${stats.played} Played · ${stats.won} Won · ${stats.points} Pts',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: nrrColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: nrrColor.withValues(alpha: 0.4)),
            ),
            child: Text(
              'NRR ${stats.formattedNrr}',
              style: TextStyle(
                color: nrrColor,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

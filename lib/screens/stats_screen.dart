import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';

enum _StatType { batting, bowling }

class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    this.results,
    this.players,
  });

  final List<ClubFixture>? results;
  final List<ClubPlayer>? players;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _StatType _statType = _StatType.batting;

  List<ClubFixture> get _results => widget.results ?? recentFixtures;
  List<ClubPlayer> get _players => widget.players ?? clubPlayers;

  int get _matchesPlayed => _results.length;

  int get _matchesWon => _results
      .where((fixture) => fixture.result?.startsWith('Won') ?? false)
      .length;

  String get _winRate => _matchesPlayed == 0
      ? '—'
      : '${(_matchesWon / _matchesPlayed * 100).toStringAsFixed(1)}%';

  String get _topScore {
    final scores = _results
        .map((fixture) => fixture.falconsScore)
        .whereType<String>()
        .toList()
      ..sort((a, b) => _scoreRuns(b).compareTo(_scoreRuns(a)));
    return scores.isEmpty ? '—' : scores.first;
  }

  List<ClubPlayer> get _leaders {
    final players = _players.where(
      (player) =>
          _statType == _StatType.batting ? player.runs > 0 : player.wickets > 0,
    );
    final sorted = players.toList()
      ..sort(
        (a, b) => _statType == _StatType.batting
            ? b.runs.compareTo(a.runs)
            : b.wickets.compareTo(a.wickets),
      );
    return sorted.take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    final leaders = _leaders;
    final maximum = leaders.isEmpty
        ? 0.0
        : _statType == _StatType.batting
            ? leaders.first.runs.toDouble()
            : leaders.first.wickets.toDouble();
    final teamStats = calculateTeamSeasonStats(_results);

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
                title: 'Season stats',
                subtitle: 'The numbers behind the moments.',
              ),
              const SizedBox(height: 20),
              _TeamSeasonCard(
                matchesWon: _matchesWon,
                matchesPlayed: _matchesPlayed,
              ),
              const SizedBox(height: 14),
              _CricHeroesStandingsCard(stats: teamStats),
              const SizedBox(height: 24),
              SegmentedButton<_StatType>(
                segments: const [
                  ButtonSegment(
                    value: _StatType.batting,
                    icon: Icon(Icons.sports_cricket_rounded),
                    label: Text('Batting'),
                  ),
                  ButtonSegment(
                    value: _StatType.bowling,
                    icon: Icon(Icons.sports_baseball_rounded),
                    label: Text('Bowling'),
                  ),
                ],
                selected: {_statType},
                onSelectionChanged: (selection) {
                  setState(() => _statType = selection.first);
                },
                style: ButtonStyle(
                  textStyle: WidgetStateProperty.all(
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 21),
              ClubSectionHeading(
                title: _statType == _StatType.batting
                    ? 'Run makers'
                    : 'Wicket takers',
                actionLabel: 'TOP 5',
              ),
              const SizedBox(height: 12),
              if (leaders.isEmpty)
                const _EmptyLeaderboard()
              else
                ClubSurfaceCard(
                  padding: const EdgeInsets.fromLTRB(15, 8, 15, 13),
                  child: Column(
                    children: List.generate(leaders.length, (index) {
                      final player = leaders[index];
                      final value = _statType == _StatType.batting
                          ? player.runs.toDouble()
                          : player.wickets.toDouble();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: _LeaderRow(
                          player: player,
                          rank: index + 1,
                          value: value,
                          maximum: maximum,
                          valueLabel: _statType == _StatType.batting
                              ? '${player.runs} runs'
                              : '${player.wickets} wkts',
                          detailLabel: _statType == _StatType.batting
                              ? 'AVG ${player.average.toStringAsFixed(1)}  ·  SR ${player.strikeRate.toStringAsFixed(1)}'
                              : '${player.role.toUpperCase()}  ·  #${player.number}',
                          onTap: () => _showPlayerSummary(context, player),
                        ),
                      );
                    }),
                  ),
                ),
              const SizedBox(height: 24),
              const ClubSectionHeading(title: 'Team snapshot'),
              const SizedBox(height: 12),
              _SeasonMetrics(
                matchesPlayed: _matchesPlayed,
                matchesWon: _matchesWon,
                winRate: _winRate,
                topScore: _topScore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

int _scoreRuns(String score) {
  final runs = int.tryParse(score.split('/').first);
  return runs ?? 0;
}

class _TeamSeasonCard extends StatelessWidget {
  const _TeamSeasonCard({
    required this.matchesWon,
    required this.matchesPlayed,
  });

  final int matchesWon;
  final int matchesPlayed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ClubColors.inkSoft, ClubColors.ink],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              ClubMark(size: 38),
              SizedBox(width: 11),
              Expanded(
                child: Text(
                  'CLUB SEASON',
                  style: TextStyle(
                    color: ClubColors.gold,
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.trending_up_rounded, color: ClubColors.gold, size: 20),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            '$matchesWon WINS  ·  $matchesPlayed MATCHES',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'A season built on courage and character.',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({
    required this.player,
    required this.rank,
    required this.value,
    required this.maximum,
    required this.valueLabel,
    required this.detailLabel,
    required this.onTap,
  });

  final ClubPlayer player;
  final int rank;
  final double value;
  final double maximum;
  final String valueLabel;
  final String detailLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fraction = (value / maximum).clamp(0.0, 1.0).toDouble();
    return Semantics(
      button: true,
      label:
          '$rank. ${player.name}, $valueLabel, $detailLabel. View player stats.',
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 23,
                  child: Text(
                    rank.toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: rank == 1 ? ClubColors.goldDark : ClubColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _LeaderAvatar(initials: player.initials),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              player.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ClubColors.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            valueLabel,
                            style: const TextStyle(
                              color: ClubColors.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 5,
                          backgroundColor: ClubColors.paper,
                          valueColor: AlwaysStoppedAnimation(
                            rank == 1
                                ? ClubColors.goldDark
                                : ClubColors.inkSoft,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        detailLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ClubColors.muted,
                          fontSize: 8,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyLeaderboard extends StatelessWidget {
  const _EmptyLeaderboard();

  @override
  Widget build(BuildContext context) {
    return const ClubSurfaceCard(
      child: SizedBox(
        width: double.infinity,
        child: Text(
          'No player statistics are available for this category yet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ClubColors.muted,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

void _showPlayerSummary(BuildContext context, ClubPlayer player) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: ClubColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _LeaderAvatar(initials: player.initials),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          style: const TextStyle(
                            color: ClubColors.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '#${player.number}  ·  ${player.role}',
                          style: const TextStyle(
                            color: ClubColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close player stats',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                player.bio,
                style: const TextStyle(
                  color: ClubColors.inkSoft,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: _ProfileStat(label: 'RUNS', value: '${player.runs}'),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _ProfileStat(
                      label: 'WICKETS',
                      value: '${player.wickets}',
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _ProfileStat(
                      label: 'STRIKE RATE',
                      value: player.strikeRate.toStringAsFixed(1),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _LeaderAvatar extends StatelessWidget {
  const _LeaderAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 33,
      height: 33,
      alignment: Alignment.center,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: ClubColors.gold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: ClubColors.goldDark,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _SeasonMetrics extends StatelessWidget {
  const _SeasonMetrics({
    required this.matchesPlayed,
    required this.matchesWon,
    required this.winRate,
    required this.topScore,
  });

  final int matchesPlayed;
  final int matchesWon;
  final String winRate;
  final String topScore;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'MATCHES',
                value: '$matchesPlayed',
                icon: Icons.sports_cricket_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'WINS',
                value: '$matchesWon',
                icon: Icons.emoji_events_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'TOP SCORE',
                value: topScore,
                icon: Icons.bolt_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'WIN RATE',
                value: winRate,
                icon: Icons.trending_up_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 7,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: ClubColors.goldDark, size: 20),
          const SizedBox(width: 10),
          Expanded(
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
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CricHeroesStandingsCard extends StatelessWidget {
  const _CricHeroesStandingsCard({required this.stats});

  final TeamSeasonStats stats;

  @override
  Widget build(BuildContext context) {
    final nrrColor = stats.netRunRate >= 0 ? ClubColors.green : ClubColors.red;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClubColors.ink,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: ClubColors.ink.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.leaderboard_rounded, color: ClubColors.gold, size: 18),
              const SizedBox(width: 8),
              const Text(
                'CRICHEROES STANDINGS & NRR',
                style: TextStyle(
                  color: ClubColors.gold,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: nrrColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: nrrColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'NRR ${stats.formattedNrr}',
                  style: TextStyle(
                    color: nrrColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StandingsColumn(label: 'P', value: '${stats.played}'),
              _StandingsColumn(label: 'W', value: '${stats.won}'),
              _StandingsColumn(label: 'L', value: '${stats.lost}'),
              _StandingsColumn(label: 'T/NR', value: '${stats.tied + stats.noResult}'),
              _StandingsColumn(label: 'PTS', value: '${stats.points}', isHighlight: true),
              _StandingsColumn(label: 'WIN %', value: stats.winPercentage),
            ],
          ),
        ],
      ),
    );
  }
}

class _StandingsColumn extends StatelessWidget {
  const _StandingsColumn({
    required this.label,
    required this.value,
    this.isHighlight = false,
  });

  final String label;
  final String value;
  final bool isHighlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: isHighlight ? ClubColors.gold : Colors.white60,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: isHighlight ? ClubColors.gold : Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

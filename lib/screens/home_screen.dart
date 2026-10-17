import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNavigate,
    required this.nextFixture,
    required this.onContinueScoring,
    required this.onStartScoring,
    required this.onStartQuickMatch,
    this.liveMatch,
    this.latestResult,
    this.recentMatches = const [],
  });

  final ValueChanged<int> onNavigate;
  final VoidCallback onContinueScoring;
  final ValueChanged<ClubFixture> onStartScoring;
  final VoidCallback onStartQuickMatch;
  final ClubFixture nextFixture;
  final LiveMatchSummary? liveMatch;
  final ClubFixture? latestResult;
  final List<ClubFixture> recentMatches;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WelcomeHeader(onTap: () => onNavigate(1)),
              const SizedBox(height: 26),
              if (liveMatch != null)
                _LiveMatchCard(
                  match: liveMatch!,
                  onTap: onContinueScoring,
                )
              else
                _NextMatchCard(
                  fixture: nextFixture,
                  onTap: () => onStartScoring(nextFixture),
                ),
              if (liveMatch == null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onStartQuickMatch,
                    icon: const Icon(Icons.bolt_rounded),
                    label: const Text('Start quick match'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ClubColors.ink,
                      side: const BorderSide(color: ClubColors.goldDark),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
              ],
              if (latestResult != null) ...[
                const SizedBox(height: 16),
                _LatestResultCard(fixture: latestResult!),
              ],
              const SizedBox(height: 26),
              ClubSectionHeading(
                title: 'The season so far',
                actionLabel: 'Full stats',
                onAction: () => onNavigate(3),
              ),
              const SizedBox(height: 12),
              const _SeasonSnapshot(),
              const SizedBox(height: 26),
              ClubSectionHeading(
                title: 'Recent Matches',
                actionLabel: 'All matches',
                onAction: () => onNavigate(2),
              ),
              const SizedBox(height: 12),
              if (recentMatches.isEmpty)
                const ClubSurfaceCard(
                  child: Text(
                    'No recent matches yet.',
                    style: TextStyle(color: ClubColors.muted, fontSize: 12),
                  ),
                )
              else
                ...recentMatches.take(3).map(
                      (fixture) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecentMatchCard(fixture: fixture),
                      ),
                    ),
              const SizedBox(height: 26),
              ClubSectionHeading(
                title: 'Around the club',
                actionLabel: 'Meet the teams',
                onAction: () => onNavigate(1),
              ),
              const SizedBox(height: 12),
              _ClubLinks(onNavigate: onNavigate),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'FEARLESS BY NATURE  •  UNITED BY THE GAME',
                  style: TextStyle(
                    color: ClubColors.muted,
                    fontSize: 9,
                    letterSpacing: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveMatchCard extends StatelessWidget {
  const _LiveMatchCard({required this.match, required this.onTap});

  final LiveMatchSummary match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ClubColors.ink,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ClubColors.ink.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, color: ClubColors.red, size: 9),
              const SizedBox(width: 7),
              const Text(
                'LIVE NOW',
                style: TextStyle(
                  color: ClubColors.gold,
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${match.oversText} / ${match.overs} ov',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${match.battingTeam} batting vs ${match.bowlingTeam}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            match.score,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${match.title} · ${match.venue}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.sports_cricket_rounded, size: 17),
              label: const Text('Continue scoring'),
              style: FilledButton.styleFrom(
                backgroundColor: ClubColors.gold,
                foregroundColor: ClubColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestResultCard extends StatelessWidget {
  const _LatestResultCard({required this.fixture});

  final ClubFixture fixture;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      child: Row(
        children: [
          const Icon(Icons.flag_rounded, color: ClubColors.goldDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LATEST RESULT',
                  style: TextStyle(
                    color: ClubColors.goldDark,
                    fontSize: 9,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'vs ${fixture.opponent} · ${fixture.result}',
                  style: const TextStyle(
                    color: ClubColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ClubMark(),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FEARLESS FALCONS',
                style: TextStyle(
                  color: ClubColors.goldDark,
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Clubhouse',
                style: TextStyle(
                  color: ClubColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onTap,
          tooltip: 'Open squad',
          style: IconButton.styleFrom(
            backgroundColor: ClubColors.surface,
            foregroundColor: ClubColors.ink,
            fixedSize: const Size(44, 44),
            side: const BorderSide(color: ClubColors.line),
          ),
          icon: const Icon(Icons.person_outline_rounded),
        ),
      ],
    );
  }
}

class _NextMatchCard extends StatelessWidget {
  const _NextMatchCard({required this.fixture, required this.onTap});

  final ClubFixture fixture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ClubColors.inkSoft, ClubColors.ink],
        ),
        boxShadow: [
          BoxShadow(
            color: ClubColors.ink.withValues(alpha: 0.19),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -42,
            top: -52,
            child: _BallWatermark(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ClubColors.gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: ClubColors.gold.withValues(alpha: 0.24),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            color: ClubColors.gold,
                            size: 7,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'SCHEDULED MATCH',
                            style: TextStyle(
                              color: ClubColors.gold,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      fixture.date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                Row(
                  children: [
                    Expanded(
                      child: _TeamBadge(
                        name: _teamLabel('Fearless Falcons'),
                        isFalcons: true,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'VS',
                        style: TextStyle(
                          color: ClubColors.gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _TeamBadge(
                        name: _teamLabel(fixture.opponent),
                        isFalcons: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: ClubColors.gold,
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${fixture.venue}  ·  ${fixture.time}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        foregroundColor: ClubColors.ink,
                        backgroundColor: ClubColors.gold,
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Start Scoring'),
                          SizedBox(width: 5),
                          Icon(Icons.arrow_forward_rounded, size: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _teamLabel(String team) {
    final words = team.trim().toUpperCase().split(RegExp(r'\s+'));
    if (words.length < 2) return words.join();
    final split = (words.length / 2).ceil();
    return '${words.take(split).join(' ')}\n${words.skip(split).join(' ')}';
  }
}

class _TeamBadge extends StatelessWidget {
  const _TeamBadge({required this.name, required this.isFalcons});

  final String name;
  final bool isFalcons;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: isFalcons
                ? ClubColors.ink
                : Colors.white.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isFalcons
                  ? ClubColors.gold.withValues(alpha: 0.65)
                  : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: isFalcons
              ? const ClubMark(size: 52)
              : const Icon(
                  Icons.shield_outlined,
                  color: Colors.white70,
                  size: 30,
                ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            height: 1.4,
            letterSpacing: 0.65,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _BallWatermark extends StatelessWidget {
  const _BallWatermark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      height: 190,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.035), width: 2),
      ),
      child: Center(
        child: Container(
          width: 144,
          height: 144,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: ClubColors.gold.withValues(alpha: 0.08),
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _SeasonSnapshot extends StatelessWidget {
  const _SeasonSnapshot();

  @override
  Widget build(BuildContext context) {
    final matchesPlayed = autumnLeagueResults.length;
    final matchesWon = autumnLeagueWins;
    final winRate = matchesPlayed == 0
        ? '—'
        : '${(matchesWon / matchesPlayed * 100).toStringAsFixed(1)}%';

    return Row(
      children: [
        Expanded(
          child: _SnapshotCard(
            value: matchesPlayed.toString().padLeft(2, '0'),
            label: 'MATCHES',
            icon: Icons.sports_cricket_rounded,
            accent: ClubColors.goldDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            value: matchesWon.toString().padLeft(2, '0'),
            label: 'WINS',
            icon: Icons.emoji_events_outlined,
            accent: ClubColors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            value: winRate,
            label: 'WIN RATE',
            icon: Icons.trending_up_rounded,
            accent: ClubColors.ink,
          ),
        ),
      ],
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.accent,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 13, 10, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 17),
          const SizedBox(height: 13),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: ClubColors.ink,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 8,
              letterSpacing: 0.75,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentMatchCard extends StatelessWidget {
  const _RecentMatchCard({required this.fixture});

  final ClubFixture fixture;

  Color get _resultColor {
    final result = fixture.result?.toLowerCase() ?? '';
    if (result.contains('won')) return ClubColors.green;
    if (result.contains('lost')) return ClubColors.red;
    return ClubColors.goldDark;
  }

  String _scoreForTeam(String? score, String teamName) {
    final value = score?.trim();
    if (value == null || value.isEmpty) return '—';
    if (value.toLowerCase().startsWith(teamName.toLowerCase())) {
      return value.substring(teamName.length).trim();
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final result = fixture.result?.trim();
    final competition = fixture.competition.trim();
    final locationAndDate = [
      if (fixture.venue.trim().isNotEmpty) fixture.venue.trim(),
      if (fixture.date.trim().isNotEmpty) fixture.date.trim(),
    ].join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('recent-match-card-${fixture.opponent}'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _MatchScorecardSheet(fixture: fixture),
        ),
        child: ClubSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'RESULT',
                      style: TextStyle(
                        color: ClubColors.goldDark,
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (result != null && result.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: _resultColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        result.toLowerCase().contains('won')
                            ? 'WIN'
                            : result.toLowerCase().contains('lost')
                                ? 'LOSS'
                                : 'FINAL',
                        style: TextStyle(
                          color: _resultColor,
                          fontSize: 9,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: ClubColors.muted,
                    size: 19,
                  ),
                ],
              ),
              if (competition.isNotEmpty || locationAndDate.isNotEmpty) ...[
                const SizedBox(height: 5),
                if (competition.isNotEmpty)
                  Text(
                    competition,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ClubColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (locationAndDate.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    locationAndDate,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ClubColors.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              _RecentMatchTeamRow(
                name: fixture.homeTeamName,
                score:
                    _scoreForTeam(fixture.falconsScore, fixture.homeTeamName),
                highlighted:
                    fixture.result?.toLowerCase().contains('won') == true,
              ),
              const SizedBox(height: 9),
              _RecentMatchTeamRow(
                name: fixture.opponent,
                score: _scoreForTeam(fixture.opponentScore, fixture.opponent),
                highlighted:
                    fixture.result?.toLowerCase().contains('lost') == true,
              ),
              if (result != null && result.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: ClubColors.line)),
                  ),
                  child: Text(
                    result,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _resultColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchScorecardSheet extends StatelessWidget {
  const _MatchScorecardSheet({required this.fixture});

  final ClubFixture fixture;

  Color get _resultColor {
    final result = fixture.result?.toLowerCase() ?? '';
    if (result.contains('won')) return ClubColors.green;
    if (result.contains('lost')) return ClubColors.red;
    return ClubColors.goldDark;
  }

  String _scoreForTeam(String? score, String teamName) {
    final value = score?.trim();
    if (value == null || value.isEmpty) return '—';
    if (value.toLowerCase().startsWith(teamName.toLowerCase())) {
      return value.substring(teamName.length).trim();
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final result = fixture.result?.trim();
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: ClubColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ClubColors.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'MATCH SCORECARD',
                      style: TextStyle(
                        color: ClubColors.goldDark,
                        fontSize: 11,
                        letterSpacing: 1.1,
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
              Text(
                fixture.competition,
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${fixture.date} · ${fixture.time}',
                style: const TextStyle(
                  color: ClubColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              ClubSurfaceCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'INNINGS SCORES',
                      style: TextStyle(
                        color: ClubColors.muted,
                        fontSize: 10,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RecentMatchTeamRow(
                      name: fixture.homeTeamName,
                      score: _scoreForTeam(
                          fixture.falconsScore, fixture.homeTeamName),
                      highlighted:
                          fixture.result?.toLowerCase().contains('won') == true,
                    ),
                    const SizedBox(height: 10),
                    _RecentMatchTeamRow(
                      name: fixture.opponent,
                      score: _scoreForTeam(
                          fixture.opponentScore, fixture.opponent),
                      highlighted:
                          fixture.result?.toLowerCase().contains('lost') ==
                              true,
                    ),
                    if (result != null && result.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(top: 12),
                        decoration: const BoxDecoration(
                          border:
                              Border(top: BorderSide(color: ClubColors.line)),
                        ),
                        child: Text(
                          result,
                          style: TextStyle(
                            color: _resultColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'MATCH DETAILS',
                style: TextStyle(
                  color: ClubColors.ink,
                  fontSize: 12,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              ClubSurfaceCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    _MatchDetailRow(
                      icon: Icons.groups_outlined,
                      label: 'Fixture',
                      value: fixture.isHome
                          ? '${fixture.homeTeamName} vs ${fixture.opponent}'
                          : '${fixture.opponent} vs ${fixture.homeTeamName}',
                    ),
                    _MatchDetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Venue',
                      value: fixture.venue,
                    ),
                    _MatchDetailRow(
                      icon: Icons.event_outlined,
                      label: 'Date',
                      value: fixture.date,
                    ),
                    _MatchDetailRow(
                      icon: Icons.schedule_rounded,
                      label: 'Time',
                      value: fixture.time,
                    ),
                    _MatchDetailRow(
                      icon: Icons.emoji_events_outlined,
                      label: 'Competition',
                      value: fixture.competition,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchDetailRow extends StatelessWidget {
  const _MatchDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: ClubColors.line)),
            ),
      child: Row(
        children: [
          Icon(icon, color: ClubColors.goldDark, size: 17),
          const SizedBox(width: 10),
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(color: ClubColors.muted, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: ClubColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentMatchTeamRow extends StatelessWidget {
  const _RecentMatchTeamRow({
    required this.name,
    required this.score,
    required this.highlighted,
  });

  final String name;
  final String score;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlighted
                ? ClubColors.gold.withValues(alpha: 0.2)
                : ClubColors.paper,
            shape: BoxShape.circle,
          ),
          child: Text(
            initials,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlighted ? ClubColors.ink : ClubColors.inkSoft,
              fontSize: 13,
              fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          score,
          style: TextStyle(
            color: highlighted ? ClubColors.ink : ClubColors.inkSoft,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _ClubLinks extends StatelessWidget {
  const _ClubLinks({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ClubLinkCard(
            title: 'Squad',
            subtitle: 'Meet your team',
            icon: Icons.groups_2_rounded,
            onTap: () => onNavigate(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ClubLinkCard(
            title: 'Season stats',
            subtitle: 'Numbers that matter',
            icon: Icons.bar_chart_rounded,
            onTap: () => onNavigate(3),
          ),
        ),
      ],
    );
  }
}

class _ClubLinkCard extends StatelessWidget {
  const _ClubLinkCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ClubColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClubColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: ClubColors.goldDark, size: 20),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ClubColors.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

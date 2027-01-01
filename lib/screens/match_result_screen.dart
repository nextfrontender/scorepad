import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../data/match_result_pdf.dart';
import '../widgets/club_widgets.dart';

class MatchResultScreen extends StatelessWidget {
  const MatchResultScreen({super.key, required this.fixture});

  final ClubFixture fixture;

  String _scoreFor(String? value, String teamName) {
    final score = value?.trim();
    if (score == null || score.isEmpty) return '—';
    if (score.toLowerCase().startsWith(teamName.toLowerCase())) {
      return score.substring(teamName.length).trim();
    }
    return score;
  }

  Color _resultColor(BuildContext context) {
    final result = fixture.result?.toLowerCase() ?? '';
    if (result.contains('won')) return ClubColors.green;
    if (result.contains('lost')) return ClubColors.red;
    return Theme.of(context).colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final result = fixture.result?.trim();
    final resultColor = _resultColor(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              title: const Text('Match summary'),
              leading: IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              actions: [
                IconButton(
                  tooltip: 'Share match scorecard',
                  onPressed: () => _exportPdf(context),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _ResultHero(
                    fixture: fixture,
                    homeScore:
                        _scoreFor(fixture.falconsScore, fixture.homeTeamName),
                    opponentScore:
                        _scoreFor(fixture.opponentScore, fixture.opponent),
                    result: result,
                    resultColor: resultColor,
                  ),
                  const SizedBox(height: 18),
                  if (fixture.manOfTheMatch?.trim().isNotEmpty == true) ...[
                    _PlayerOfTheMatch(name: fixture.manOfTheMatch!.trim()),
                    const SizedBox(height: 18),
                  ],
                  const ClubSectionHeading(title: 'Match details'),
                  const SizedBox(height: 10),
                  _MatchInformation(fixture: fixture),
                  const SizedBox(height: 18),
                  const ClubSectionHeading(title: 'Innings scorecards'),
                  const SizedBox(height: 10),
                  if (fixture.inningsScorecards.isEmpty)
                    _SummaryScorecard(
                      fixture: fixture,
                      homeScore:
                          _scoreFor(fixture.falconsScore, fixture.homeTeamName),
                      opponentScore:
                          _scoreFor(fixture.opponentScore, fixture.opponent),
                    )
                  else
                    ...fixture.inningsScorecards.indexed.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _InningsScorecard(
                          innings: entry.$2,
                          inningsNumber: entry.$1 + 1,
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context) async {
    final choice = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: ClubColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Download Match PDF',
                style: TextStyle(
                  color: ClubColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose your preferred PDF scorecard format.',
                style: TextStyle(color: ClubColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ClubColors.gold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded,
                      color: ClubColors.goldDark),
                ),
                title: const Text('Scoresheet Summary PDF',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text(
                    'Official BCB scoresheet template with filled match data'),
                onTap: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ClubColors.ink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.description_rounded,
                      color: ClubColors.ink),
                ),
                title: const Text('Full Scorecard PDF',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text(
                    'Comprehensive multi-page text and table report'),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !context.mounted) return;

    try {
      final bytes = choice
          ? await MatchResultPdf.buildSummary(fixture)
          : await MatchResultPdf.buildFull(fixture);
      final fileNamePart = fixture.opponent
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-|-$'), '');
      final datePart = fixture.date
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-|-$'), '');
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${[
          'match-result',
          if (fileNamePart.isNotEmpty) fileNamePart,
          if (datePart.isNotEmpty) datePart,
        ].join('-')}.pdf',
        subject: '${fixture.homeTeamName} vs ${fixture.opponent} match result',
        body: fixture.result,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not export match PDF: $error')),
        );
    }
  }
}

class _ResultHero extends StatelessWidget {
  const _ResultHero({
    required this.fixture,
    required this.homeScore,
    required this.opponentScore,
    required this.result,
    required this.resultColor,
  });

  final ClubFixture fixture;
  final String homeScore;
  final String opponentScore;
  final String? result;
  final Color resultColor;

  @override
  Widget build(BuildContext context) {
    final resultText = result?.trim();
    final homeWon = resultText?.toLowerCase().contains('won') == true;
    final opponentWon = resultText?.toLowerCase().contains('lost') == true;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ClubColors.ink,
        borderRadius: BorderRadius.circular(22),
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
            children: [
              const Icon(Icons.sports_cricket_rounded,
                  color: ClubColors.gold, size: 17),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  fixture.competition.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ClubColors.gold,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: resultColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'FINAL',
                  style: TextStyle(
                    color: resultColor == ClubColors.green
                        ? const Color(0xFF82D5AA)
                        : resultColor == ClubColors.red
                            ? const Color(0xFFFF9A8F)
                            : ClubColors.gold,
                    fontSize: 9,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _TeamScoreRow(
            name: fixture.homeTeamName,
            score: homeScore,
            highlighted: homeWon,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Color(0x334C5B6B), height: 1),
          ),
          _TeamScoreRow(
            name: fixture.opponent,
            score: opponentScore,
            highlighted: opponentWon,
          ),
          if (resultText != null && resultText.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              resultText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TeamScoreRow extends StatelessWidget {
  const _TeamScoreRow({
    required this.name,
    required this.score,
    required this.highlighted,
  });

  final String name;
  final String score;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClubTeamLogo(name: name, size: 38),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlighted ? ClubColors.gold : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          score,
          style: TextStyle(
            color: highlighted ? ClubColors.gold : Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SummaryScorecard extends StatelessWidget {
  const _SummaryScorecard({
    required this.fixture,
    required this.homeScore,
    required this.opponentScore,
  });

  final ClubFixture fixture;
  final String homeScore;
  final String opponentScore;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryInnings(
            label: '${fixture.homeTeamName} · innings',
            score: homeScore,
          ),
          const Divider(height: 22),
          _SummaryInnings(
            label: '${fixture.opponent} · innings',
            score: opponentScore,
          ),
          const SizedBox(height: 12),
          const Text(
            'Ball-by-ball batting and bowling figures are not available for this result.',
            style:
                TextStyle(color: ClubColors.muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _SummaryInnings extends StatelessWidget {
  const _SummaryInnings({required this.label, required this.score});

  final String label;
  final String score;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: ClubColors.inkSoft,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          score,
          style: const TextStyle(
            color: ClubColors.ink,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _InningsScorecard extends StatelessWidget {
  const _InningsScorecard({
    required this.innings,
    required this.inningsNumber,
  });

  final MatchInningsScorecard innings;
  final int inningsNumber;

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
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${innings.overs} overs${innings.oversLimit > 0 ? ' · ${innings.oversLimit} overs' : ''} · CRR $runRate',
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 15),
          const _TableSectionTitle(title: 'Batting'),
          const SizedBox(height: 7),
          const _ScoreTableHeader(
            firstColumn: 'Batter',
            columns: ['R', 'B', '4s', '6s', 'SR'],
            widths: [38, 34, 34, 34, 48],
          ),
          ...innings.batters.map(
            (batter) => _ScoreTableRow(
              firstColumn: '${batter.name} · ${batter.status}',
              columns: [
                '${batter.runs}',
                '${batter.balls}',
                '${batter.fours}',
                '${batter.sixes}',
                batter.strikeRate.toStringAsFixed(1),
              ],
              widths: const [38, 34, 34, 34, 48],
              emphasize: batter.status == 'not out',
            ),
          ),
          _ScoreTableRow(
            firstColumn: 'Extras',
            columns: ['${innings.extras}', '', '', '', ''],
            widths: const [38, 34, 34, 34, 48],
            emphasize: true,
          ),
          const Divider(height: 16),
          _ScoreTableRow(
            firstColumn: 'Total',
            columns: [
              '${innings.runs}/${innings.wickets}',
              '${innings.overs} ov',
              '',
              '',
              runRate,
            ],
            widths: const [38, 34, 34, 34, 48],
            emphasize: true,
          ),
          if (innings.bowlers.isNotEmpty) ...[
            const SizedBox(height: 17),
            const _TableSectionTitle(title: 'Bowling'),
            const SizedBox(height: 7),
            const _ScoreTableHeader(
              firstColumn: 'Bowler',
              columns: ['O', 'R', 'W', 'Econ'],
              widths: [40, 40, 40, 48],
            ),
            ...innings.bowlers.map(
              (bowler) => _ScoreTableRow(
                firstColumn: bowler.name,
                columns: [
                  bowler.overs,
                  '${bowler.runs}',
                  '${bowler.wickets}',
                  bowler.economy,
                ],
                widths: const [40, 40, 40, 48],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TableSectionTitle extends StatelessWidget {
  const _TableSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: ClubColors.goldDark,
          fontSize: 10,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w900,
        ),
      );
}

class _ScoreTableHeader extends StatelessWidget {
  const _ScoreTableHeader({
    required this.firstColumn,
    required this.columns,
    required this.widths,
  });

  final String firstColumn;
  final List<String> columns;
  final List<double> widths;

  @override
  Widget build(BuildContext context) => _ScoreTableRow(
        firstColumn: firstColumn,
        columns: columns,
        widths: widths,
        header: true,
      );
}

class _ScoreTableRow extends StatelessWidget {
  const _ScoreTableRow({
    required this.firstColumn,
    required this.columns,
    required this.widths,
    this.header = false,
    this.emphasize = false,
  });

  final String firstColumn;
  final List<String> columns;
  final List<double> widths;
  final bool header;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: header ? ClubColors.muted : ClubColors.ink,
      fontSize: header ? 9 : 10,
      fontWeight: header || emphasize ? FontWeight.w800 : FontWeight.w500,
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: header ? 6 : 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              firstColumn,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          for (var index = 0; index < columns.length; index++)
            SizedBox(
              width: widths[index],
              child: Text(
                columns[index],
                textAlign: TextAlign.end,
                style: style.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlayerOfTheMatch extends StatelessWidget {
  const _PlayerOfTheMatch({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => ClubSurfaceCard(
        child: Row(
          children: [
            const Icon(Icons.emoji_events_rounded, color: ClubColors.goldDark),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PLAYER OF THE MATCH',
                    style: TextStyle(
                      color: ClubColors.muted,
                      fontSize: 9,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    style: const TextStyle(
                      color: ClubColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _MatchInformation extends StatelessWidget {
  const _MatchInformation({required this.fixture});

  final ClubFixture fixture;

  @override
  Widget build(BuildContext context) => ClubSurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          children: [
            _MatchInfoRow(
              label: 'Fixture',
              value: fixture.isHome
                  ? '${fixture.homeTeamName} vs ${fixture.opponent}'
                  : '${fixture.opponent} vs ${fixture.homeTeamName}',
              icon: Icons.groups_outlined,
            ),
            _MatchInfoRow(
              label: 'Venue',
              value: fixture.venue,
              icon: Icons.location_on_outlined,
            ),
            _MatchInfoRow(
              label: 'Date & time',
              value: '${fixture.date} · ${fixture.time}',
              icon: Icons.schedule_rounded,
            ),
            _MatchInfoRow(
              label: 'Competition',
              value: fixture.competition,
              icon: Icons.emoji_events_outlined,
              last: true,
            ),
          ],
        ),
      );
}

class _MatchInfoRow extends StatelessWidget {
  const _MatchInfoRow({
    required this.label,
    required this.value,
    required this.icon,
    this.last = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: last
            ? null
            : const BoxDecoration(
                border: Border(bottom: BorderSide(color: ClubColors.line)),
              ),
        child: Row(
          children: [
            Icon(icon, color: ClubColors.goldDark, size: 17),
            const SizedBox(width: 9),
            SizedBox(
              width: 88,
              child: Text(
                label,
                style: const TextStyle(color: ClubColors.muted, fontSize: 10),
              ),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: ClubColors.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
}

import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../data/local_json_database.dart';
import '../widgets/club_widgets.dart';
import 'match_result_screen.dart';

class _HistoryRecord {
  const _HistoryRecord(this.id, this.fixture);
  final String id;
  final ClubFixture fixture;
}

class MatchHistoryScreen extends StatefulWidget {
  const MatchHistoryScreen({
    super.key,
    required this.database,
    required this.liveMatch,
    required this.onResumeMatch,
  });

  final LocalJsonDatabase database;
  final LiveMatchSummary? liveMatch;
  final VoidCallback onResumeMatch;

  @override
  State<MatchHistoryScreen> createState() => _MatchHistoryScreenState();
}

class _MatchHistoryScreenState extends State<MatchHistoryScreen> {
  bool _loading = true;
  List<_HistoryRecord> _completedMatches = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final records = await widget.database.readAll('fixtures');
      final items = records
          .map((record) {
            final id = record['id'] as String?;
            final data = record['data'];
            if (id != null && data is Map<String, dynamic>) {
              return _HistoryRecord(id, ClubFixture.fromJson(data));
            }
            return null;
          })
          .whereType<_HistoryRecord>()
          .toList();
      if (mounted) {
        setState(() {
          _completedMatches = items;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _deleteMatch(String recordId, ClubFixture fixture) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete match?'),
        content: Text(
          'Are you sure you want to delete the match vs ${fixture.opponent}? This will permanently remove it from local database storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: ClubColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await widget.database.delete('fixtures', recordId);
    await _loadHistory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Match vs ${fixture.opponent} deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasActiveMatch = widget.liveMatch != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match History'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  const ClubPageHeading(
                    title: 'Past & Active Matches',
                    subtitle:
                        'Resume active scoring or review and manage completed match results saved locally.',
                  ),
                  const SizedBox(height: 20),
                  if (hasActiveMatch) ...[
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: ClubColors.ink,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: ClubColors.ink.withValues(alpha: 0.2),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.circle,
                                  color: ClubColors.gold, size: 9),
                              SizedBox(width: 7),
                              Text(
                                'ACTIVE UNCOMPLETED MATCH',
                                style: TextStyle(
                                  color: ClubColors.gold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${widget.liveMatch!.battingTeam} vs ${widget.liveMatch!.bowlingTeam}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Score: ${widget.liveMatch!.score}  ·  Overs: ${widget.liveMatch!.oversText}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                widget.onResumeMatch();
                              },
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Resume Match Now'),
                              style: FilledButton.styleFrom(
                                backgroundColor: ClubColors.gold,
                                foregroundColor: ClubColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  const ClubSectionHeading(title: 'Completed match results'),
                  const SizedBox(height: 12),
                  if (_completedMatches.isEmpty)
                    const ClubSurfaceCard(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'No completed matches saved in local storage yet.\nComplete a live match to save it here automatically.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: ClubColors.muted, fontSize: 12),
                        ),
                      ),
                    )
                  else
                    ..._completedMatches.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ClubSurfaceCard(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      MatchResultScreen(fixture: item.fixture),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: ClubColors.gold
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.sports_cricket_rounded,
                                      color: ClubColors.goldDark,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'vs ${item.fixture.opponent}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${item.fixture.date}  ·  ${item.fixture.competition}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        if (item.fixture.result != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            item.fixture.result!,
                                            style: const TextStyle(
                                              color: ClubColors.green,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete match result',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: ClubColors.red,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _deleteMatch(item.id, item.fixture),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: ClubColors.muted,
                                  ),
                                ],
                              ),
                            ),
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

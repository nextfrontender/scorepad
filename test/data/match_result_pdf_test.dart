import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fearless_falcons/club_data.dart';
import 'package:fearless_falcons/data/match_result_pdf.dart';

void main() {
  test('round-trips completed fixture scorecards through JSON', () {
    const fixture = ClubFixture(
      opponent: 'Riverside Rangers',
      venue: 'City Oval',
      date: '28 OCT 2026',
      time: '10:30 AM',
      competition: 'Friendly',
      isHome: true,
      result: 'Won by 5 runs',
      inningsScorecards: [
        MatchInningsScorecard(
          battingTeam: 'Falcons',
          bowlingTeam: 'Rangers',
          runs: 160,
          wickets: 6,
          balls: 120,
          oversLimit: 20,
          extras: 4,
          batters: [
            MatchBatterScore(
              name: 'Player One',
              runs: 70,
              balls: 45,
              fours: 8,
              sixes: 2,
              strikeRate: 155.5,
              status: 'not out',
            ),
          ],
          bowlers: [
            MatchBowlerScore(
              name: 'Player Two',
              balls: 24,
              runs: 22,
              wickets: 2,
            ),
          ],
        ),
      ],
    );

    final restored = ClubFixture.fromJson(fixture.toJson());

    expect(restored.inningsScorecards.single.runs, 160);
    expect(restored.inningsScorecards.single.batters.single.strikeRate, 155.5);
    expect(restored.inningsScorecards.single.bowlers.single.economy, '5.50');
  });

  test('builds a PDF containing the match result', () async {
    final bytes = await MatchResultPdf.build(
      const ClubFixture(
        opponent: 'Riverside Rangers',
        venue: 'City Oval',
        date: '28 OCT 2026',
        time: '10:30 AM',
        competition: 'Friendly',
        isHome: true,
        result: 'Won by 5 runs',
        falconsScore: '160/6',
        opponentScore: '155/9',
      ),
    );

    expect(bytes, isNotEmpty);
    expect(utf8.decode(bytes.take(4).toList()), '%PDF');
  });
}

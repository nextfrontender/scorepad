import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../club_data.dart';

class MatchResultPdf {
  const MatchResultPdf._();

  static Future<Uint8List> build(ClubFixture fixture) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'CRICKET MATCH RESULT',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${fixture.homeTeamName} vs ${fixture.opponent}',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${fixture.competition}  |  ${fixture.date} ${fixture.time}',
          ),
          pw.Text('Venue: ${fixture.venue}'),
          pw.SizedBox(height: 12),
          pw.Text(
            fixture.result ?? 'Result unavailable',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${fixture.homeTeamName}: ${fixture.falconsScore ?? 'N/A'}',
          ),
          pw.Text('${fixture.opponent}: ${fixture.opponentScore ?? 'N/A'}'),
          if (fixture.manOfTheMatch?.trim().isNotEmpty == true) ...[
            pw.SizedBox(height: 8),
            pw.Text('Player of the match: ${fixture.manOfTheMatch}'),
          ],
          pw.SizedBox(height: 20),
          pw.Text(
            'DETAILED SCORECARD',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (fixture.inningsScorecards.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 8),
              child: pw.Text('Detailed innings data is not available.'),
            )
          else
            ...fixture.inningsScorecards.indexed.map(
              (entry) => _innings(entry.$2, entry.$1 + 1),
            ),
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _innings(MatchInningsScorecard innings, int number) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 16),
        pw.Text(
          'Innings $number: ${innings.battingTeam} '
          '${innings.runs}/${innings.wickets} (${innings.overs} overs)',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'Batting: ${innings.battingTeam}  |  '
          'Bowling: ${innings.bowlingTeam}  |  Extras: ${innings.extras}',
        ),
        pw.SizedBox(height: 6),
        _table(
          ['Batter', 'R', 'B', '4s', '6s', 'SR', 'Dismissal'],
          innings.batters.map((batter) => [
                batter.name,
                '${batter.runs}',
                '${batter.balls}',
                '${batter.fours}',
                '${batter.sixes}',
                batter.strikeRate.toStringAsFixed(1),
                batter.status,
              ]),
        ),
        pw.SizedBox(height: 8),
        _table(
          ['Bowler', 'O', 'R', 'W', 'Econ'],
          innings.bowlers.map((bowler) => [
                bowler.name,
                bowler.overs,
                '${bowler.runs}',
                '${bowler.wickets}',
                bowler.economy,
              ]),
        ),
      ],
    );
  }

  static pw.Widget _table(List<String> headings, Iterable<List<String>> rows) {
    return pw.TableHelper.fromTextArray(
      headers: headings,
      data: rows.toList(growable: false),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        fontSize: 8,
      ),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    );
  }
}

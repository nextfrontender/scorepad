import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../club_data.dart';

class MatchResultPdf {
  const MatchResultPdf._();

  static Future<Uint8List> build(ClubFixture fixture) => buildSummary(fixture);

  static Future<Uint8List> buildSummary(ClubFixture fixture) async {
    final document = pw.Document();

    Uint8List? templateBytes;
    Uint8List? logoBytes;
    try {
      final templateData =
          await rootBundle.load('assets/images/bcb_scoresheet_template.png');
      templateBytes = templateData.buffer.asUint8List();
    } catch (_) {}

    try {
      final logoData = await rootBundle.load('assets/images/main_logo_512.png');
      logoBytes = logoData.buffer.asUint8List();
    } catch (_) {}

    final templateImage =
        templateBytes != null ? pw.MemoryImage(templateBytes) : null;
    final winningLogo = logoBytes != null ? pw.MemoryImage(logoBytes) : null;

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (context) {
          return pw.Stack(
            children: [
              if (templateImage != null)
                pw.Positioned.fill(
                  child: pw.Image(templateImage, fit: pw.BoxFit.fill),
                ),
              // Cover the vertical # JHENIDAH_U18 box on the right side
              pw.Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: pw.SizedBox(
                  width: 32,
                  child: pw.Container(color: PdfColors.white),
                ),
              ),
              // Winning team logo at top right side
              if (winningLogo != null)
                pw.Positioned(
                  right: 44,
                  top: 26,
                  child: pw.SizedBox(
                    width: 44,
                    height: 44,
                    child: pw.ClipOval(
                      child: pw.Image(winningLogo, fit: pw.BoxFit.cover),
                    ),
                  ),
                ),
              pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(40, 24, 40, 24),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(height: 52),
                    _buildMatchMetaRow(fixture),
                    pw.SizedBox(height: 16),
                    if (fixture.inningsScorecards.isNotEmpty) ...[
                      _buildInningsSection(fixture.inningsScorecards.first, 1),
                      pw.SizedBox(height: 20),
                      if (fixture.inningsScorecards.length > 1)
                        _buildInningsSection(fixture.inningsScorecards[1], 2),
                    ] else ...[
                      _buildFallbackInnings(fixture),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return document.save();
  }

  static Future<Uint8List> buildFull(ClubFixture fixture) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'CRICKET MATCH RESULT - FULL SCORECARD',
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
              (entry) => _fullInnings(entry.$2, entry.$1 + 1),
            ),
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _buildMatchMetaRow(ClubFixture fixture) {
    return pw.DefaultTextStyle(
      style: const pw.TextStyle(fontSize: 8, color: PdfColors.black),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Text('Type of Match: '),
              pw.Expanded(
                child: pw.Text(
                  fixture.competition,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Text('Date: '),
              pw.SizedBox(
                width: 80,
                child: pw.Text(
                  fixture.date,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            children: [
              pw.Text('Teams: '),
              pw.Expanded(
                child: pw.Text(
                  '${fixture.homeTeamName} vs ${fixture.opponent}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Text('Venue: '),
              pw.SizedBox(
                width: 120,
                child: pw.Text(
                  fixture.venue,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            children: [
              pw.Text('Result: '),
              pw.Expanded(
                child: pw.Text(
                  fixture.result ?? 'Completed',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Text('Man of the Match: '),
              pw.SizedBox(
                width: 100,
                child: pw.Text(
                  fixture.manOfTheMatch ?? '—',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildInningsSection(
    MatchInningsScorecard innings,
    int number,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Text(
              'INNINGS OF: ',
              style:
                  pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              innings.battingTeam,
              style:
                  pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
            pw.Spacer(),
            pw.Text(
              'Total: ${innings.runs}/${innings.wickets} (${innings.overs} ov)',
              style:
                  pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.SizedBox(height: 3),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
          columnWidths: const {
            0: pw.FlexColumnWidth(3),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(3),
            3: pw.FixedColumnWidth(26),
            4: pw.FixedColumnWidth(26),
            5: pw.FixedColumnWidth(26),
            6: pw.FixedColumnWidth(22),
            7: pw.FixedColumnWidth(22),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('BATTER',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('HOW OUT',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('BOWLER',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('R',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('B',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('MIN',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('4s',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(2),
                  child: pw.Text('6s',
                      style: pw.TextStyle(
                          fontSize: 7, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
            ...innings.batters.take(11).map(
                  (batter) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text(batter.name,
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text(batter.status,
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('${batter.runs}',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('${batter.balls}',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('${batter.fours}',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Text('${batter.sixes}',
                            style: const pw.TextStyle(fontSize: 7)),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _fullInnings(MatchInningsScorecard innings, int number) {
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

  static pw.Widget _buildFallbackInnings(ClubFixture fixture) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Match Summary Score:',
            style:
                pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
            '${fixture.homeTeamName}: ${fixture.falconsScore ?? 'N/A'}',
            style: const pw.TextStyle(fontSize: 8)),
        pw.Text(
            '${fixture.opponent}: ${fixture.opponentScore ?? 'N/A'}',
            style: const pw.TextStyle(fontSize: 8)),
      ],
    );
  }
}

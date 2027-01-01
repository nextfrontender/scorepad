import 'package:flutter/foundation.dart' show kReleaseMode;

class ClubPlayer {
  const ClubPlayer({
    required this.name,
    required this.initials,
    required this.number,
    required this.role,
    required this.runs,
    required this.wickets,
    required this.average,
    required this.strikeRate,
    required this.bio,
    this.photoUrl = '',
    this.fullBio = '',
    this.teamId = 'fearless-falcons',
  });

  final String name;
  final String initials;
  final int number;
  final String role;
  final int runs;
  final int wickets;
  final double average;
  final double strikeRate;
  final String bio;
  final String photoUrl;
  final String fullBio;
  final String teamId;

  String get category {
    if (role == 'Batter' || role.contains('Batter')) return 'Batters';
    if (role == 'Bowler' || role.contains('Bowler')) return 'Bowlers';
    if (role == 'Wicket-keeper' || role.contains('Wicket-keeper')) {
      return 'Keepers';
    }
    return 'All-rounders';
  }

  String get summaryBio => fullBio.isNotEmpty ? fullBio : bio;

  static String initialsFromName(String input) {
    final parts = input.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'FF';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class ClubTeam {
  ClubTeam({
    required this.id,
    required this.name,
    this.shortName = '',
    this.logoUrl = '',
    List<ClubPlayer>? members,
  }) : members = members ?? <ClubPlayer>[];

  final String id;
  String name;
  String shortName;
  String logoUrl;
  final List<ClubPlayer> members;

  String get displayName => shortName.isNotEmpty ? shortName : name;
}

String selectedTeamId = 'fearless-falcons';

final List<ClubTeam> _sampleClubTeams = [
  ClubTeam(
    id: 'fearless-falcons',
    name: 'Fearless Falcons',
    shortName: 'FF',
    members: [
      ClubPlayer(
        name: 'Arjun Rahman',
        initials: 'AR',
        number: 7,
        role: 'Captain · All-rounder',
        runs: 386,
        wickets: 12,
        average: 48.3,
        strikeRate: 132.4,
        bio:
            'Leads from the front with calm, clever cricket and a reliable all-round game.',
        fullBio:
            'Arjun Rahman is the club captain and a pivotal all-round presence for Fearless Falcons. He combines calm decision-making with match-winning contributions in both the middle overs and the final overs.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Zain Malik',
        initials: 'ZM',
        number: 18,
        role: 'Batter',
        runs: 412,
        wickets: 0,
        average: 51.5,
        strikeRate: 141.8,
        bio:
            'An attacking top-order batter who loves to take the game on in the powerplay.',
        fullBio:
            'Zain Malik is an aggressive top-order batter known for attacking starts and high-value partnerships. He handles pace and spin with ease and often puts pressure back on the opposition.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Imran Khan',
        initials: 'IK',
        number: 33,
        role: 'Bowler',
        runs: 54,
        wickets: 17,
        average: 13.5,
        strikeRate: 108.0,
        bio:
            'A skilful new-ball bowler who brings pace, movement, and relentless energy.',
        fullBio:
            'Imran Khan is a disciplined bowler with strong control and a dangerous new-ball spell. He consistently creates chances and is trusted with early breakthroughs.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Sameer Iqbal',
        initials: 'SI',
        number: 11,
        role: 'Wicket-keeper',
        runs: 274,
        wickets: 0,
        average: 34.3,
        strikeRate: 126.7,
        bio:
            'A sharp keeper and adaptable middle-order batter with excellent game awareness.',
        fullBio:
            'Sameer Iqbal blends safe keeping with smart middle-order batting. He is known for quick stumpings, strong glovework, and calm innings when the match requires control.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Daniyal Shah',
        initials: 'DS',
        number: 25,
        role: 'All-rounder',
        runs: 228,
        wickets: 9,
        average: 32.6,
        strikeRate: 119.4,
        bio:
            'A dependable seam-bowling all-rounder who brings balance to the XI.',
        fullBio:
            'Daniyal Shah gives the side balance with his seam bowling and middle-order power. He is a reliable overs option and can finish a game with useful late hitting.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Bilal Hussain',
        initials: 'BH',
        number: 4,
        role: 'Batter',
        runs: 198,
        wickets: 0,
        average: 28.3,
        strikeRate: 114.5,
        bio: 'A composed top-order presence who builds strong partnerships.',
        fullBio:
            'Bilal Hussain is a composed batter who values rhythm and structure. He turns small starts into meaningful innings and often anchors the middle overs.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Hamza Ali',
        initials: 'HA',
        number: 41,
        role: 'Bowler',
        runs: 38,
        wickets: 14,
        average: 11.2,
        strikeRate: 92.1,
        bio:
            'A clever spinner who controls the middle overs and creates wicket-taking chances.',
        fullBio:
            'Hamza Ali is a wicket-taking spin option who thrives in the middle overs. He creates pressure with flight and accuracy, and is especially dangerous in tight game states.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Rayan Ahmed',
        initials: 'RA',
        number: 9,
        role: 'All-rounder',
        runs: 156,
        wickets: 8,
        average: 26.0,
        strikeRate: 122.8,
        bio:
            'A dynamic fielder and energetic all-round option in every phase of the match.',
        fullBio:
            'Rayan Ahmed offers energy across the field and a useful all-round skill set. He contributes in batting bursts, bowling spells, and tight fielding situations.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Omar Farooq',
        initials: 'OF',
        number: 22,
        role: 'Bowler',
        runs: 23,
        wickets: 11,
        average: 8.0,
        strikeRate: 76.7,
        bio:
            'A disciplined bowler who hits his areas and finishes an innings with intent.',
        fullBio:
            'Omar Farooq is a disciplined seam bowler who uses smart variations and relentless accuracy. He is a valuable death-overs option and a consistent wicket threat.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Tariq Mahmood',
        initials: 'TM',
        number: 16,
        role: 'Batter',
        runs: 143,
        wickets: 0,
        average: 23.8,
        strikeRate: 109.2,
        bio: 'A technically sound batter who thrives under pressure.',
        fullBio:
            'Tariq Mahmood brings solidity and composure to the batting order. He plays under pressure well and anchors innings while keeping the strike rotating.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Faris Siddiqui',
        initials: 'FS',
        number: 30,
        role: 'Bowler',
        runs: 17,
        wickets: 7,
        average: 8.5,
        strikeRate: 70.8,
        bio: 'A young fast bowler with a sharp yorker and a fearless approach.',
        fullBio:
            'Faris Siddiqui is an exciting young seamer who thrives on pace and courage. His yorkers and sharp finish create pressure at the business end of innings.',
        teamId: 'fearless-falcons',
      ),
      ClubPlayer(
        name: 'Kabir Noor',
        initials: 'KN',
        number: 3,
        role: 'All-rounder',
        runs: 118,
        wickets: 5,
        average: 29.5,
        strikeRate: 127.2,
        bio: 'A versatile player who adds quick runs and dependable overs.',
        fullBio:
            'Kabir Noor brings utility value to the XI with useful all-round performances. He is capable of changing the tempo of an innings and bowling tidy spells when needed.',
        teamId: 'fearless-falcons',
      ),
    ],
  ),
];

final List<ClubTeam> clubTeams = kReleaseMode ? <ClubTeam>[] : _sampleClubTeams;

List<ClubPlayer> get clubPlayers =>
    clubTeams.expand((team) => team.members).toList(growable: false);

ClubTeam get activeClubTeam {
  return clubTeams.firstWhere(
    (team) => team.id == selectedTeamId,
    orElse: () => clubTeams.first,
  );
}

List<ClubPlayer> get activeTeamPlayers => activeClubTeam.members;

class ClubFixture {
  const ClubFixture({
    required this.opponent,
    required this.venue,
    required this.date,
    required this.time,
    required this.competition,
    required this.isHome,
    this.homeTeamName = 'Fearless Falcons',
    this.result,
    this.falconsScore,
    this.opponentScore,
    this.manOfTheMatch,
    this.inningsScorecards = const [],
    this.overs = 20,
    this.powerplayOvers = 6,
    this.superSubAvailable = true,
    this.maxWickets = 10,
    this.ballType = 'Tape Tennis',
  });

  final String opponent;
  final String venue;
  final String date;
  final String time;
  final String competition;
  final bool isHome;
  final String homeTeamName;
  final String? result;
  final String? falconsScore;
  final String? opponentScore;
  final String? manOfTheMatch;
  final List<MatchInningsScorecard> inningsScorecards;
  final int overs;
  final int powerplayOvers;
  final bool superSubAvailable;
  final int maxWickets;
  final String ballType;

  bool get isUpcoming => result == null;

  factory ClubFixture.fromJson(Map<String, dynamic> json) => ClubFixture(
        opponent: json['opponent'] as String? ?? 'Opponent',
        venue: json['venue'] as String? ?? '',
        date: json['date'] as String? ?? '',
        time: json['time'] as String? ?? '',
        competition: json['competition'] as String? ?? 'Friendly',
        isHome: json['isHome'] as bool? ?? true,
        homeTeamName: json['homeTeamName'] as String? ?? 'Fearless Falcons',
        result: json['result'] as String?,
        falconsScore: json['falconsScore'] as String?,
        opponentScore: json['opponentScore'] as String?,
        manOfTheMatch: json['manOfTheMatch'] as String?,
        inningsScorecards: (json['inningsScorecards'] as List<dynamic>? ?? [])
            .map(
              (scorecard) => MatchInningsScorecard.fromJson(
                Map<String, dynamic>.from(scorecard as Map),
              ),
            )
            .toList(growable: false),
        overs: json['overs'] as int? ?? 20,
        powerplayOvers: json['powerplayOvers'] as int? ?? 6,
        superSubAvailable: json['superSubAvailable'] as bool? ?? true,
        maxWickets: json['maxWickets'] as int? ?? 10,
        ballType: json['ballType'] as String? ?? 'Tape Tennis',
      );

  Map<String, dynamic> toJson() => {
        'opponent': opponent,
        'venue': venue,
        'date': date,
        'time': time,
        'competition': competition,
        'isHome': isHome,
        'homeTeamName': homeTeamName,
        'result': result,
        'falconsScore': falconsScore,
        'opponentScore': opponentScore,
        'manOfTheMatch': manOfTheMatch,
        'inningsScorecards':
            inningsScorecards.map((scorecard) => scorecard.toJson()).toList(),
        'overs': overs,
        'powerplayOvers': powerplayOvers,
        'superSubAvailable': superSubAvailable,
        'maxWickets': maxWickets,
        'ballType': ballType,
      };
}

class MatchInningsScorecard {
  const MatchInningsScorecard({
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
  final List<MatchBatterScore> batters;
  final List<MatchBowlerScore> bowlers;

  String get overs => '${balls ~/ 6}.${balls % 6}';

  factory MatchInningsScorecard.fromJson(Map<String, dynamic> json) =>
      MatchInningsScorecard(
        battingTeam: json['battingTeam'] as String? ?? '',
        bowlingTeam: json['bowlingTeam'] as String? ?? '',
        runs: json['runs'] as int? ?? 0,
        wickets: json['wickets'] as int? ?? 0,
        balls: json['balls'] as int? ?? 0,
        oversLimit: json['oversLimit'] as int? ?? 0,
        extras: json['extras'] as int? ?? 0,
        batters: (json['batters'] as List<dynamic>? ?? [])
            .map(
              (batter) => MatchBatterScore.fromJson(
                Map<String, dynamic>.from(batter as Map),
              ),
            )
            .toList(growable: false),
        bowlers: (json['bowlers'] as List<dynamic>? ?? [])
            .map(
              (bowler) => MatchBowlerScore.fromJson(
                Map<String, dynamic>.from(bowler as Map),
              ),
            )
            .toList(growable: false),
      );

  Map<String, dynamic> toJson() => {
        'battingTeam': battingTeam,
        'bowlingTeam': bowlingTeam,
        'runs': runs,
        'wickets': wickets,
        'balls': balls,
        'oversLimit': oversLimit,
        'extras': extras,
        'batters': batters.map((batter) => batter.toJson()).toList(),
        'bowlers': bowlers.map((bowler) => bowler.toJson()).toList(),
      };
}

class MatchBatterScore {
  const MatchBatterScore({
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

  factory MatchBatterScore.fromJson(Map<String, dynamic> json) =>
      MatchBatterScore(
        name: json['name'] as String? ?? '',
        runs: json['runs'] as int? ?? 0,
        balls: json['balls'] as int? ?? 0,
        fours: json['fours'] as int? ?? 0,
        sixes: json['sixes'] as int? ?? 0,
        strikeRate: (json['strikeRate'] as num?)?.toDouble() ?? 0,
        status: json['status'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'runs': runs,
        'balls': balls,
        'fours': fours,
        'sixes': sixes,
        'strikeRate': strikeRate,
        'status': status,
      };
}

class MatchBowlerScore {
  const MatchBowlerScore({
    required this.name,
    required this.balls,
    required this.runs,
    required this.wickets,
  });

  final String name;
  final int balls;
  final int runs;
  final int wickets;

  factory MatchBowlerScore.fromJson(Map<String, dynamic> json) =>
      MatchBowlerScore(
        name: json['name'] as String? ?? '',
        balls: json['balls'] as int? ?? 0,
        runs: json['runs'] as int? ?? 0,
        wickets: json['wickets'] as int? ?? 0,
      );

  String get overs => '${balls ~/ 6}.${balls % 6}';
  String get economy =>
      balls == 0 ? '0.00' : (runs * 6 / balls).toStringAsFixed(2);

  Map<String, dynamic> toJson() => {
        'name': name,
        'balls': balls,
        'runs': runs,
        'wickets': wickets,
      };
}

class ClubSeries {
  ClubSeries({
    required this.id,
    required this.name,
    required this.totalMatches,
    this.matchesPlayed = 0,
    this.hostTeamId,
    this.opponentTeamId,
  });

  final String id;
  String name;
  final int totalMatches;
  int matchesPlayed;
  String? hostTeamId;
  String? opponentTeamId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'totalMatches': totalMatches,
        'matchesPlayed': matchesPlayed,
        'hostTeamId': hostTeamId,
        'opponentTeamId': opponentTeamId,
      };

  factory ClubSeries.fromJson(Map<String, dynamic> json) => ClubSeries(
        id: json['id'] as String,
        name: json['name'] as String,
        totalMatches: json['totalMatches'] as int,
        matchesPlayed: json['matchesPlayed'] as int? ?? 0,
        hostTeamId: json['hostTeamId'] as String?,
        opponentTeamId: json['opponentTeamId'] as String?,
      );
}

class LiveMatchSummary {
  const LiveMatchSummary({
    required this.title,
    required this.opponent,
    required this.homeTeam,
    required this.battingTeam,
    required this.bowlingTeam,
    required this.runs,
    required this.wickets,
    required this.balls,
    required this.overs,
    required this.venue,
    required this.date,
    required this.time,
    required this.competition,
    required this.isHome,
    this.isSecondInnings = false,
    this.firstInningsRuns,
    this.targetRuns,
    this.usesDlsTarget = false,
    this.scoringState,
  });

  final String title;
  final String opponent;
  final String homeTeam;
  final String battingTeam;
  final String bowlingTeam;
  final int runs;
  final int wickets;
  final int balls;
  final int overs;
  final String venue;
  final String date;
  final String time;
  final String competition;
  final bool isHome;
  final bool isSecondInnings;
  final int? firstInningsRuns;
  final int? targetRuns;
  final bool usesDlsTarget;
  final Map<String, dynamic>? scoringState;

  String get score => '$runs/$wickets';
  String get oversText => '${balls ~/ 6}.${balls % 6}';

  Map<String, dynamic> toJson() => {
        'title': title,
        'opponent': opponent,
        'homeTeam': homeTeam,
        'battingTeam': battingTeam,
        'bowlingTeam': bowlingTeam,
        'runs': runs,
        'wickets': wickets,
        'balls': balls,
        'overs': overs,
        'venue': venue,
        'date': date,
        'time': time,
        'competition': competition,
        'isHome': isHome,
        'isSecondInnings': isSecondInnings,
        'firstInningsRuns': firstInningsRuns,
        'targetRuns': targetRuns,
        'usesDlsTarget': usesDlsTarget,
        'scoringState': scoringState,
      };

  factory LiveMatchSummary.fromJson(Map<String, dynamic> json) {
    return LiveMatchSummary(
      title: json['title'] as String? ?? 'Live match',
      opponent: json['opponent'] as String? ?? 'Opponent',
      homeTeam: json['homeTeam'] as String? ?? 'Fearless Falcons',
      battingTeam: json['battingTeam'] as String? ?? 'Fearless Falcons',
      bowlingTeam: json['bowlingTeam'] as String? ?? 'Opponent',
      runs: json['runs'] as int? ?? 0,
      wickets: json['wickets'] as int? ?? 0,
      balls: json['balls'] as int? ?? 0,
      overs: json['overs'] as int? ?? 0,
      venue: json['venue'] as String? ?? 'Venue to be confirmed',
      date: json['date'] as String? ?? 'Today',
      time: json['time'] as String? ?? 'TBC',
      competition: json['competition'] as String? ?? 'Live match',
      isHome: json['isHome'] as bool? ?? true,
      isSecondInnings: json['isSecondInnings'] as bool? ?? false,
      firstInningsRuns: json['firstInningsRuns'] as int?,
      targetRuns: json['targetRuns'] as int?,
      usesDlsTarget: json['usesDlsTarget'] as bool? ?? false,
      scoringState: json['scoringState'] is Map
          ? Map<String, dynamic>.from(json['scoringState'] as Map)
          : null,
    );
  }
}

const _sampleUpcomingFixtures = [
  ClubFixture(
    opponent: 'Riverside Rangers',
    venue: 'Falcon Ground',
    date: 'SAT, 07 NOV',
    time: '10:30 AM',
    competition: 'Autumn League · Round 6',
    isHome: true,
  ),
  ClubFixture(
    opponent: 'Hillview Hawks',
    venue: 'Hillview Oval',
    date: 'SAT, 14 NOV',
    time: '11:00 AM',
    competition: 'Autumn League · Round 7',
    isHome: false,
  ),
  ClubFixture(
    opponent: 'East End Eagles',
    venue: 'Falcon Ground',
    date: 'SAT, 21 NOV',
    time: '10:30 AM',
    competition: 'Autumn League · Round 8',
    isHome: true,
  ),
];

final upcomingFixtures =
    kReleaseMode ? const <ClubFixture>[] : _sampleUpcomingFixtures;

const _sampleRecentFixtures = [
  ClubFixture(
    opponent: 'Westfield Warriors',
    venue: 'Falcon Ground',
    date: 'SAT, 03 OCT',
    time: '10:30 AM',
    competition: 'Autumn League · Round 5',
    isHome: true,
    result: 'Won by 14 runs',
    falconsScore: '162/7',
    opponentScore: '148/9',
  ),
  ClubFixture(
    opponent: 'Lakeside Lions',
    venue: 'Lakeside Park',
    date: 'SAT, 26 SEP',
    time: '11:00 AM',
    competition: 'Autumn League · Round 4',
    isHome: false,
    result: 'Lost by 3 wickets',
    falconsScore: '139/8',
    opponentScore: '140/7',
  ),
  ClubFixture(
    opponent: 'Meadowbrook CC',
    venue: 'Falcon Ground',
    date: 'SAT, 19 SEP',
    time: '10:30 AM',
    competition: 'Autumn League · Round 3',
    isHome: true,
    result: 'Won by 5 wickets',
    falconsScore: '128/5',
    opponentScore: '127/10',
  ),
  ClubFixture(
    opponent: 'Northgate Nomads',
    venue: 'Northgate Fields',
    date: 'SAT, 12 SEP',
    time: '11:00 AM',
    competition: 'Autumn League · Round 2',
    isHome: false,
    result: 'Won by 22 runs',
    falconsScore: '174/6',
    opponentScore: '152/8',
  ),
  ClubFixture(
    opponent: 'Oakwood Outlaws',
    venue: 'Falcon Ground',
    date: 'SAT, 05 SEP',
    time: '10:30 AM',
    competition: 'Autumn League · Round 1',
    isHome: true,
    result: 'Won by 8 wickets',
    falconsScore: '121/2',
    opponentScore: '120/10',
  ),
  ClubFixture(
    opponent: 'Southbank Spartans',
    venue: 'Southbank Cricket Club',
    date: 'SAT, 29 AUG',
    time: '11:00 AM',
    competition: 'Pre-season friendly',
    isHome: false,
    result: 'Lost by 19 runs',
    falconsScore: '143/9',
    opponentScore: '162/7',
  ),
  ClubFixture(
    opponent: 'Redbridge Royals',
    venue: 'Falcon Ground',
    date: 'SAT, 22 AUG',
    time: '10:30 AM',
    competition: 'Pre-season friendly',
    isHome: true,
    result: 'Lost by 4 wickets',
    falconsScore: '136/10',
    opponentScore: '137/6',
  ),
  ClubFixture(
    opponent: 'Parkside Panthers',
    venue: 'Parkside Recreation Ground',
    date: 'SAT, 15 AUG',
    time: '11:00 AM',
    competition: 'Pre-season friendly',
    isHome: false,
    result: 'Won by 31 runs',
    falconsScore: '169/5',
    opponentScore: '138/10',
  ),
];

final recentFixtures =
    kReleaseMode ? const <ClubFixture>[] : _sampleRecentFixtures;

final configuredTournamentNames = kReleaseMode
    ? const <String>[]
    : const <String>['Autumn League', 'Pre-season friendly'];

List<ClubFixture> fixturesForTournament(String tournament) {
  final normalized = tournament.trim();
  if (normalized.isEmpty) return const <ClubFixture>[];

  final fixtures = <ClubFixture>[...upcomingFixtures, ...recentFixtures];
  return fixtures
      .where((fixture) => fixture.competition.startsWith(normalized))
      .toList(growable: false);
}

final autumnLeagueResults = recentFixtures
    .where((fixture) => fixture.competition.startsWith('Autumn League'))
    .toList(growable: false);

int get autumnLeagueWins => autumnLeagueResults
    .where((fixture) => fixture.result?.startsWith('Won') ?? false)
    .length;

class ClubRepository {
  const ClubRepository();

  List<ClubPlayer> get players => clubPlayers;
  List<ClubFixture> get upcomingMatches => upcomingFixtures;
  List<ClubFixture> get recentMatches => recentFixtures;

  List<ClubFixture> getFixturesForTournament(String tournament) =>
      fixturesForTournament(tournament);

  ClubSummary snapshot() => ClubSummary(
        players: players,
        upcomingMatches: upcomingMatches,
        recentMatches: recentMatches,
        wins: autumnLeagueWins,
        matchesPlayed: autumnLeagueResults.length,
      );
}

final clubRepository = ClubRepository();

class ClubSummary {
  const ClubSummary({
    required this.players,
    required this.upcomingMatches,
    required this.recentMatches,
    required this.wins,
    required this.matchesPlayed,
  });

  final List<ClubPlayer> players;
  final List<ClubFixture> upcomingMatches;
  final List<ClubFixture> recentMatches;
  final int wins;
  final int matchesPlayed;

  double get winRate => matchesPlayed == 0 ? 0 : (wins / matchesPlayed) * 100;
}

class TeamSeasonStats {
  const TeamSeasonStats({
    required this.played,
    required this.won,
    required this.lost,
    required this.tied,
    required this.noResult,
    required this.points,
    required this.netRunRate,
    required this.runsScored,
    required this.oversBatted,
    required this.runsConceded,
    required this.oversBowled,
  });

  final int played;
  final int won;
  final int lost;
  final int tied;
  final int noResult;
  final int points;
  final double netRunRate;
  final int runsScored;
  final double oversBatted;
  final int runsConceded;
  final double oversBowled;

  String get formattedNrr {
    final prefix = netRunRate > 0 ? '+' : '';
    return '$prefix${netRunRate.toStringAsFixed(3)}';
  }

  String get winPercentage =>
      played == 0 ? '0.0%' : '${((won / played) * 100).toStringAsFixed(1)}%';
}

TeamSeasonStats calculateTeamSeasonStats(
  List<ClubFixture> fixtures, {
  String teamName = 'Fearless Falcons',
}) {
  int played = 0;
  int won = 0;
  int lost = 0;
  int tied = 0;
  int noResult = 0;
  int runsScored = 0;
  double oversBatted = 0.0;
  int runsConceded = 0;
  double oversBowled = 0.0;

  for (final fixture in fixtures) {
    if (fixture.result == null) continue;
    played++;

    final resultStr = fixture.result!.toLowerCase();
    if (resultStr.contains('won') || resultStr.contains('win')) {
      won++;
    } else if (resultStr.contains('lost') || resultStr.contains('loss')) {
      lost++;
    } else if (resultStr.contains('tie') || resultStr.contains('tied')) {
      tied++;
    } else {
      noResult++;
    }

    if (fixture.inningsScorecards.isNotEmpty) {
      for (final scorecard in fixture.inningsScorecards) {
        final isBatting = scorecard.battingTeam.toLowerCase().contains(teamName.toLowerCase()) ||
            scorecard.battingTeam.toLowerCase().contains('falcons');
        final isAllOut = scorecard.wickets >= 10;
        final actualOvers = (scorecard.balls ~/ 6) + (scorecard.balls % 6) / 6.0;
        final effectiveOvers = (isAllOut && scorecard.oversLimit > 0)
            ? scorecard.oversLimit.toDouble()
            : (actualOvers == 0 ? 20.0 : actualOvers);

        if (isBatting) {
          runsScored += scorecard.runs;
          oversBatted += effectiveOvers;
        } else {
          runsConceded += scorecard.runs;
          oversBowled += effectiveOvers;
        }
      }
    } else {
      final falconsParsed = _parseScoreString(fixture.falconsScore);
      final opponentParsed = _parseScoreString(fixture.opponentScore);
      if (falconsParsed != null && opponentParsed != null) {
        runsScored += falconsParsed.runs;
        oversBatted += falconsParsed.isAllOut
            ? (falconsParsed.oversLimit > 0 ? falconsParsed.oversLimit : 20.0)
            : falconsParsed.overs;
        runsConceded += opponentParsed.runs;
        oversBowled += opponentParsed.isAllOut
            ? (opponentParsed.oversLimit > 0 ? opponentParsed.oversLimit : 20.0)
            : opponentParsed.overs;
      }
    }
  }

  final points = (won * 2) + (tied * 1) + (noResult * 1);
  final nrr = (oversBatted > 0 && oversBowled > 0)
      ? (runsScored / oversBatted) - (runsConceded / oversBowled)
      : 0.0;

  return TeamSeasonStats(
    played: played,
    won: won,
    lost: lost,
    tied: tied,
    noResult: noResult,
    points: points,
    netRunRate: nrr,
    runsScored: runsScored,
    oversBatted: oversBatted,
    runsConceded: runsConceded,
    oversBowled: oversBowled,
  );
}

class _ParsedScore {
  const _ParsedScore(this.runs, this.wickets, this.overs, this.oversLimit, this.isAllOut);
  final int runs;
  final int wickets;
  final double overs;
  final double oversLimit;
  final bool isAllOut;
}

_ParsedScore? _parseScoreString(String? scoreStr) {
  if (scoreStr == null || scoreStr.isEmpty) return null;
  final match = RegExp(r'(\d+)(?:/(\d+))?\s*(?:\(([\d.]+)\))?').firstMatch(scoreStr);
  if (match == null) return null;
  final runs = int.tryParse(match.group(1) ?? '0') ?? 0;
  final wickets = int.tryParse(match.group(2) ?? '0') ?? 0;
  final oversVal = double.tryParse(match.group(3) ?? '20.0') ?? 20.0;
  final isAllOut = wickets >= 10;
  return _ParsedScore(runs, wickets, oversVal, 20.0, isAllOut);
}


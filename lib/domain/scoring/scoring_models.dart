enum CricketFormat { test, odi, t20, custom }

enum RunOrigin { bat, bye, legBye, none }

enum DismissalType {
  bowled,
  caught,
  hitBallTwice,
  hitWicket,
  lbw,
  obstructingField,
  runOut,
  stumped,
  timedOut,
  retiredOut,
}

enum RetirementKind { hurt, out }

enum InningsEndReason {
  allOut,
  oversComplete,
  declaration,
  forfeiture,
  noAvailableBatter,
  timeExpired,
}

enum MatchResultKind {
  winByRuns,
  winByWickets,
  tie,
  draw,
  conceded,
  awarded,
  noResult,
}

enum PenaltySide { batting, fielding }

enum BoundaryKind { four, six }

const _defaultNoBallDismissals = <DismissalType>{
  DismissalType.hitBallTwice,
  DismissalType.obstructingField,
  DismissalType.runOut,
};

const _defaultWideDismissals = <DismissalType>{
  DismissalType.hitWicket,
  DismissalType.obstructingField,
  DismissalType.runOut,
  DismissalType.stumped,
};

const _defaultBowlerWickets = <DismissalType>{
  DismissalType.bowled,
  DismissalType.caught,
  DismissalType.hitWicket,
  DismissalType.lbw,
  DismissalType.stumped,
};

class ScoringRules {
  ScoringRules({
    required this.format,
    int? inningsPerSide,
    this.oversPerInnings,
    this.ballsPerOver = 6,
    this.maxWickets = 10,
    int? maxOversPerBowler,
    this.boundaryFourRuns = 4,
    this.boundarySixRuns = 6,
    this.noBallPenaltyRuns = 1,
    this.widePenaltyRuns = 1,
    bool? freeHitAfterNoBall,
    bool? allowDeclarations,
    bool? allowForfeits,
    Set<DismissalType>? dismissalsOnNoBall,
    Set<DismissalType>? dismissalsOnWide,
    Set<DismissalType>? wicketsCreditedToBowler,
  })  : inningsPerSide = inningsPerSide ?? _defaultInningsPerSide(format),
        maxOversPerBowler = maxOversPerBowler ??
            _defaultMaxOversPerBowler(format, oversPerInnings),
        freeHitAfterNoBall = freeHitAfterNoBall ??
            (format == CricketFormat.odi || format == CricketFormat.t20),
        allowDeclarations = allowDeclarations ?? format == CricketFormat.test,
        allowForfeits = allowForfeits ?? format == CricketFormat.test,
        dismissalsOnNoBall = Set.unmodifiable(
          dismissalsOnNoBall ?? _defaultNoBallDismissals,
        ),
        dismissalsOnWide = Set.unmodifiable(
          dismissalsOnWide ?? _defaultWideDismissals,
        ),
        wicketsCreditedToBowler = Set.unmodifiable(
          wicketsCreditedToBowler ?? _defaultBowlerWickets,
        );

  factory ScoringRules.forFormat(
    CricketFormat format, {
    int? oversPerInnings,
    int? inningsPerSide,
    int ballsPerOver = 6,
    int maxWickets = 10,
    int? maxOversPerBowler,
    int boundaryFourRuns = 4,
    int boundarySixRuns = 6,
    int noBallPenaltyRuns = 1,
    int widePenaltyRuns = 1,
    bool? freeHitAfterNoBall,
    bool? allowDeclarations,
    bool? allowForfeits,
  }) {
    final resolvedOvers = oversPerInnings ??
        switch (format) {
          CricketFormat.test || CricketFormat.custom => null,
          CricketFormat.odi => 50,
          CricketFormat.t20 => 20,
        };
    return ScoringRules(
      format: format,
      inningsPerSide: inningsPerSide,
      oversPerInnings: resolvedOvers,
      ballsPerOver: ballsPerOver,
      maxWickets: maxWickets,
      maxOversPerBowler: maxOversPerBowler,
      boundaryFourRuns: boundaryFourRuns,
      boundarySixRuns: boundarySixRuns,
      noBallPenaltyRuns: noBallPenaltyRuns,
      widePenaltyRuns: widePenaltyRuns,
      freeHitAfterNoBall: freeHitAfterNoBall,
      allowDeclarations: allowDeclarations,
      allowForfeits: allowForfeits,
    );
  }

  final CricketFormat format;
  final int inningsPerSide;
  final int? oversPerInnings;
  final int ballsPerOver;
  final int maxWickets;
  final int? maxOversPerBowler;
  final int boundaryFourRuns;
  final int boundarySixRuns;
  final int noBallPenaltyRuns;
  final int widePenaltyRuns;
  final bool freeHitAfterNoBall;
  final bool allowDeclarations;
  final bool allowForfeits;
  final Set<DismissalType> dismissalsOnNoBall;
  final Set<DismissalType> dismissalsOnWide;
  final Set<DismissalType> wicketsCreditedToBowler;

  static int _defaultInningsPerSide(CricketFormat format) =>
      format == CricketFormat.test ? 2 : 1;

  static int? _defaultMaxOversPerBowler(
    CricketFormat format,
    int? oversPerInnings,
  ) {
    if ((format != CricketFormat.odi && format != CricketFormat.t20) ||
        oversPerInnings == null) {
      return null;
    }
    return (oversPerInnings + 4) ~/ 5;
  }
}

class OpeningPair {
  const OpeningPair({required this.strikerId, required this.nonStrikerId});

  final String strikerId;
  final String nonStrikerId;
}

class MatchConfiguration {
  MatchConfiguration({
    required this.teamAId,
    required this.teamBId,
    required List<String> inningsOrder,
    required Map<String, List<String>> playerLineups,
    required this.rules,
    Map<int, OpeningPair> openingBatters = const {},
    Map<int, String> openingBowlers = const {},
    Map<int, int> targetOverridesByInnings = const {},
  })  : inningsOrder = List.unmodifiable(inningsOrder),
        playerLineups = Map.unmodifiable({
          for (final entry in playerLineups.entries)
            entry.key: List<String>.unmodifiable(entry.value),
        }),
        openingBatters = Map.unmodifiable(openingBatters),
        openingBowlers = Map.unmodifiable(openingBowlers),
        targetOverridesByInnings = Map.unmodifiable(targetOverridesByInnings);

  final String teamAId;
  final String teamBId;
  final List<String> inningsOrder;
  final Map<String, List<String>> playerLineups;
  final Map<int, OpeningPair> openingBatters;
  final Map<int, String> openingBowlers;
  final Map<int, int> targetOverridesByInnings;
  final ScoringRules rules;
}

class BoundaryAssessment {
  const BoundaryAssessment({
    required this.kind,
    required this.struckByBat,
    required this.firstGroundedInsideBoundary,
    this.isOverthrow = false,
  });

  final BoundaryKind kind;
  final bool struckByBat;
  final bool firstGroundedInsideBoundary;
  final bool isOverthrow;
}

class Dismissal {
  const Dismissal({
    required this.type,
    required this.batterId,
    this.crossedAtDismissal = false,
    this.runsDisallowed = false,
    this.replacementBatterId,
    this.fielderId,
  });

  final DismissalType type;
  final String batterId;
  final bool crossedAtDismissal;
  final bool runsDisallowed;
  final String? replacementBatterId;
  final String? fielderId;
}

class DeliveryInput {
  const DeliveryInput({
    required this.bowlerId,
    this.runsCompleted = 0,
    this.runInProgressCrossed = false,
    this.runOrigin = RunOrigin.bat,
    this.isNoBall = false,
    this.isWide = false,
    this.legByeAllowed = true,
    this.batterHadOpportunity = true,
    this.wasDelivered = true,
    this.deadBeforeOpportunity = false,
    this.boundary,
    this.dismissal,
    this.penaltyRunsToBatting = 0,
    this.penaltyRunsToFielding = 0,
    this.bowlerChangeReason,
    this.expectedRevision,
  });

  final String bowlerId;
  final int runsCompleted;
  final bool runInProgressCrossed;
  final RunOrigin runOrigin;
  final bool isNoBall;
  final bool isWide;
  final bool legByeAllowed;
  final bool batterHadOpportunity;
  final bool wasDelivered;
  final bool deadBeforeOpportunity;
  final BoundaryAssessment? boundary;
  final Dismissal? dismissal;
  final int penaltyRunsToBatting;
  final int penaltyRunsToFielding;
  final String? bowlerChangeReason;
  final int? expectedRevision;
}

class PenaltyAward {
  const PenaltyAward({
    required this.teamId,
    required this.runs,
    required this.reason,
    this.expectedRevision,
  });

  final String teamId;
  final int runs;
  final String reason;
  final int? expectedRevision;
}

class InningsState {
  InningsState({
    required this.number,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.strikerId,
    required this.nonStrikerId,
    required this.nextBatterIndex,
    required List<String> battingLineup,
    required this.runs,
    required this.wickets,
    required this.validBalls,
    required this.extras,
    required Map<String, BatterFigures> batters,
    required Map<String, BowlerFigures> bowlers,
    required this.currentOver,
    required List<OverState> completedOvers,
    required List<String> retiredHurtBatterIds,
    required this.isComplete,
    this.endReason,
  })  : battingLineup = List.unmodifiable(battingLineup),
        batters = Map.unmodifiable(batters),
        bowlers = Map.unmodifiable(bowlers),
        completedOvers = List.unmodifiable(completedOvers),
        retiredHurtBatterIds = List.unmodifiable(retiredHurtBatterIds);

  final int number;
  final String battingTeamId;
  final String bowlingTeamId;
  final String? strikerId;
  final String? nonStrikerId;
  final int nextBatterIndex;
  final List<String> battingLineup;
  final int runs;
  final int wickets;
  final int validBalls;
  final ExtrasFigures extras;
  final Map<String, BatterFigures> batters;
  final Map<String, BowlerFigures> bowlers;
  final OverState currentOver;
  final List<OverState> completedOvers;
  final List<String> retiredHurtBatterIds;
  final bool isComplete;
  final InningsEndReason? endReason;

  String oversText(int ballsPerOver) =>
      '${validBalls ~/ ballsPerOver}.${validBalls % ballsPerOver}';
}

class ExtrasFigures {
  const ExtrasFigures({
    this.wides = 0,
    this.noBalls = 0,
    this.byes = 0,
    this.legByes = 0,
    this.penalty = 0,
  });

  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final int penalty;

  int get total => wides + noBalls + byes + legByes + penalty;
}

class BatterFigures {
  const BatterFigures({
    this.runs = 0,
    this.ballsFaced = 0,
    this.fours = 0,
    this.sixes = 0,
    this.dismissal,
    this.retiredHurt = false,
  });

  final int runs;
  final int ballsFaced;
  final int fours;
  final int sixes;
  final DismissalType? dismissal;
  final bool retiredHurt;

  double get strikeRate => ballsFaced == 0 ? 0 : runs * 100 / ballsFaced;
}

class BowlerFigures {
  const BowlerFigures({
    this.legalBalls = 0,
    this.maidens = 0,
    this.runsConceded = 0,
    this.wickets = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.noBallRuns = 0,
  });

  final int legalBalls;
  final int maidens;
  final int runsConceded;
  final int wickets;
  final int wides;
  final int noBallRuns;
  final int noBalls;

  String oversText(int ballsPerOver) =>
      '${legalBalls ~/ ballsPerOver}.${legalBalls % ballsPerOver}';

  double economy(int ballsPerOver) =>
      legalBalls == 0 ? 0 : runsConceded * ballsPerOver / legalBalls;
}

class OverState {
  OverState({
    required this.number,
    required this.validBalls,
    required this.totalRunsConceded,
    required Map<String, int> runsConcededByBowler,
    required List<String> bowlerIds,
    required List<String> deliveryEventIds,
    required this.isComplete,
  })  : runsConcededByBowler = Map.unmodifiable(runsConcededByBowler),
        bowlerIds = List.unmodifiable(bowlerIds),
        deliveryEventIds = List.unmodifiable(deliveryEventIds);

  factory OverState.empty(int number) => OverState(
        number: number,
        validBalls: 0,
        totalRunsConceded: 0,
        runsConcededByBowler: const {},
        bowlerIds: const [],
        deliveryEventIds: const [],
        isComplete: false,
      );

  final int number;
  final int validBalls;
  final int totalRunsConceded;
  final Map<String, int> runsConcededByBowler;
  final List<String> bowlerIds;
  final List<String> deliveryEventIds;
  final bool isComplete;
}

class MatchResult {
  const MatchResult({
    required this.kind,
    this.winnerTeamId,
    this.margin = 0,
    this.reason,
  });

  final MatchResultKind kind;
  final String? winnerTeamId;
  final int margin;
  final String? reason;
}

sealed class ScoringHistoryEntry {
  const ScoringHistoryEntry({required this.eventId, required this.revision});

  final String eventId;
  final int revision;
}

class DeliveryHistoryEntry extends ScoringHistoryEntry {
  const DeliveryHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.inningsNumber,
    required this.bowlerId,
    required this.input,
    required this.batterRuns,
    required this.wideRuns,
    required this.noBallRuns,
    required this.byeRuns,
    required this.legByeRuns,
    required this.penaltyRunsToBatting,
    required this.penaltyRunsToFielding,
    required this.isValidBall,
    required this.batterFaced,
    required this.dismissalCounted,
    required this.overNumber,
    required this.ballNumber,
  });

  final int inningsNumber;
  final String bowlerId;
  final DeliveryInput input;
  final int batterRuns;
  final int wideRuns;
  final int noBallRuns;
  final int byeRuns;
  final int legByeRuns;
  final int penaltyRunsToBatting;
  final int penaltyRunsToFielding;
  final bool isValidBall;
  final bool batterFaced;
  final bool dismissalCounted;
  final int overNumber;
  final int ballNumber;

  int get battingTeamRuns =>
      batterRuns +
      wideRuns +
      noBallRuns +
      byeRuns +
      legByeRuns +
      penaltyRunsToBatting;
}

class PenaltyHistoryEntry extends ScoringHistoryEntry {
  const PenaltyHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.award,
  });

  final PenaltyAward award;
}

class InningsHistoryEntry extends ScoringHistoryEntry {
  const InningsHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.inningsNumber,
    required this.reason,
  });

  final int inningsNumber;
  final InningsEndReason reason;
}

class MatchResultHistoryEntry extends ScoringHistoryEntry {
  const MatchResultHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.result,
  });

  final MatchResult result;
}

class RetirementHistoryEntry extends ScoringHistoryEntry {
  const RetirementHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.batterId,
    required this.kind,
  });

  final String batterId;
  final RetirementKind kind;
}

class DismissalHistoryEntry extends ScoringHistoryEntry {
  const DismissalHistoryEntry({
    required super.eventId,
    required super.revision,
    required this.batterId,
    required this.type,
    this.replacementBatterId,
  });

  final String batterId;
  final DismissalType type;
  final String? replacementBatterId;
}

class UndoHistoryEntry extends ScoringHistoryEntry {
  UndoHistoryEntry({
    required super.eventId,
    required super.revision,
    required List<String> reversedEventIds,
  }) : reversedEventIds = List.unmodifiable(reversedEventIds);

  final List<String> reversedEventIds;
}

class UndoFrame {
  UndoFrame({
    required List<String> actionEventIds,
    required List<InningsState> innings,
    required this.currentInningsIndex,
    required Map<String, int> penaltyAdjustments,
    required this.result,
    required this.freeHitPending,
  })  : actionEventIds = List.unmodifiable(actionEventIds),
        innings = List.unmodifiable(innings),
        penaltyAdjustments = Map.unmodifiable(penaltyAdjustments);

  final List<String> actionEventIds;
  final List<InningsState> innings;
  final int currentInningsIndex;
  final Map<String, int> penaltyAdjustments;
  final MatchResult? result;
  final bool freeHitPending;
}

class MatchState {
  MatchState({
    required this.configuration,
    required List<InningsState> innings,
    required this.currentInningsIndex,
    required Map<String, int> penaltyAdjustments,
    required this.result,
    required this.freeHitPending,
    required List<ScoringHistoryEntry> history,
    required Set<String> reversedEventIds,
    required List<UndoFrame> undoFrames,
    required this.revision,
  })  : innings = List.unmodifiable(innings),
        penaltyAdjustments = Map.unmodifiable(penaltyAdjustments),
        history = List.unmodifiable(history),
        reversedEventIds = Set.unmodifiable(reversedEventIds),
        undoFrames = List.unmodifiable(undoFrames);

  final MatchConfiguration configuration;
  final List<InningsState> innings;
  final int currentInningsIndex;
  final Map<String, int> penaltyAdjustments;
  final MatchResult? result;
  final bool freeHitPending;
  final List<ScoringHistoryEntry> history;
  final Set<String> reversedEventIds;
  final List<UndoFrame> undoFrames;
  final int revision;

  bool get isComplete => result != null;
  InningsState get currentInnings => innings[currentInningsIndex];

  int totalForTeam(String teamId) {
    final inningsTotal = innings
        .where((inningsState) => inningsState.battingTeamId == teamId)
        .fold<int>(0, (total, inningsState) => total + inningsState.runs);
    return inningsTotal + (penaltyAdjustments[teamId] ?? 0);
  }

  int? get targetForCurrentInnings {
    if (isComplete ||
        currentInnings.number != configuration.inningsOrder.length) {
      return null;
    }
    final override =
        configuration.targetOverridesByInnings[currentInnings.number];
    if (override != null) return override;
    final current = currentInnings;
    final battingScoreBeforeInnings =
        totalForTeam(current.battingTeamId) - current.runs;
    return totalForTeam(current.bowlingTeamId) - battingScoreBeforeInnings + 1;
  }

  int get runsRequired {
    final target = targetForCurrentInnings;
    if (target == null) return 0;
    final remaining = target - currentInnings.runs;
    return remaining > 0 ? remaining : 0;
  }
}

class ScoringException implements Exception {
  const ScoringException(this.message);

  final String message;

  @override
  String toString() => 'ScoringException: $message';
}

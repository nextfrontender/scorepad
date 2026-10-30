import 'scoring_models.dart';

class ScoringEngine {
  const ScoringEngine._();
  static const Object _unchanged = Object();

  static MatchState startMatch(MatchConfiguration configuration) {
    _validateConfiguration(configuration);
    final firstInnings = _createInnings(configuration, 0);
    return MatchState(
      configuration: configuration,
      innings: [firstInnings],
      currentInningsIndex: 0,
      penaltyAdjustments: const {},
      result: null,
      freeHitPending: false,
      history: const [],
      reversedEventIds: const {},
      undoFrames: const [],
      revision: 0,
    );
  }

  static MatchState recordDelivery(
    MatchState state,
    DeliveryInput input,
  ) {
    _validateRevision(state, input.expectedRevision);
    _ensureActive(state);
    _validateDelivery(state, input);

    final rules = state.configuration.rules;
    final current = state.currentInnings;
    final overIsStarting = current.currentOver.isComplete;
    final over = overIsStarting
        ? OverState.empty(current.currentOver.number + 1)
        : current.currentOver;
    _validateBowlerForOver(state, current, over, input);

    final isValidBall = input.wasDelivered &&
        !input.deadBeforeOpportunity &&
        !input.isNoBall &&
        !input.isWide;
    final batterFaced = input.wasDelivered &&
        !input.deadBeforeOpportunity &&
        !input.isWide &&
        input.batterHadOpportunity;
    final runsFromPlay = _runsFromPlay(input, rules);
    final batterRuns = input.runOrigin == RunOrigin.bat ? runsFromPlay : 0;
    final noBallRuns = input.isNoBall ? rules.noBallPenaltyRuns : 0;
    final wideRuns = input.isWide ? rules.widePenaltyRuns + runsFromPlay : 0;
    final byeRuns =
        !input.isWide && input.runOrigin == RunOrigin.bye ? runsFromPlay : 0;
    final legByeRuns =
        !input.isWide && input.runOrigin == RunOrigin.legBye ? runsFromPlay : 0;
    final battingPenalty = input.penaltyRunsToBatting;
    final fieldingPenalty = input.penaltyRunsToFielding;
    final bowlerRuns = batterRuns + noBallRuns + wideRuns;
    final provisionalBattingRuns = batterRuns +
        wideRuns +
        noBallRuns +
        byeRuns +
        legByeRuns +
        battingPenalty;
    final targetOverride =
        state.configuration.targetOverridesByInnings[current.number];
    final dismissalAfterResult = input.dismissal != null &&
        current.number == state.configuration.inningsOrder.length &&
        (targetOverride != null
            ? current.runs + provisionalBattingRuns >= targetOverride
            : _teamTotal(
                      state.innings,
                      state.penaltyAdjustments,
                      current.battingTeamId,
                    ) +
                    provisionalBattingRuns >
                _teamTotal(
                      state.innings,
                      state.penaltyAdjustments,
                      current.bowlingTeamId,
                    ) +
                    fieldingPenalty);
    final dismissal = dismissalAfterResult ? null : input.dismissal;

    final eventId = _nextEventId(state, 0);
    final nextRevision = state.revision + 1;
    final currentBallNumber = over.validBalls + (isValidBall ? 1 : 0);
    final deliveryEvent = DeliveryHistoryEntry(
      eventId: eventId,
      revision: nextRevision,
      inningsNumber: current.number,
      bowlerId: input.bowlerId,
      input: input,
      batterRuns: batterRuns,
      wideRuns: wideRuns,
      noBallRuns: noBallRuns,
      byeRuns: byeRuns,
      legByeRuns: legByeRuns,
      penaltyRunsToBatting: battingPenalty,
      penaltyRunsToFielding: fieldingPenalty,
      isValidBall: isValidBall,
      batterFaced: batterFaced,
      dismissalCounted: dismissal != null,
      overNumber: over.number,
      ballNumber: currentBallNumber,
    );

    final batters = Map<String, BatterFigures>.from(current.batters);
    final bowlers = Map<String, BowlerFigures>.from(current.bowlers);
    final strikerBefore = current.strikerId;
    final nonStrikerBefore = current.nonStrikerId;
    var striker = strikerBefore;
    var nonStriker = nonStrikerBefore;
    var nextBatterIndex = current.nextBatterIndex;
    var wickets = current.wickets;

    if (strikerBefore != null && batterFaced) {
      final oldBatter = batters[strikerBefore] ?? const BatterFigures();
      batters[strikerBefore] = BatterFigures(
        runs: oldBatter.runs + batterRuns,
        ballsFaced: oldBatter.ballsFaced + 1,
        fours: oldBatter.fours + _boundaryCount(input, BoundaryKind.four),
        sixes: oldBatter.sixes + _boundaryCount(input, BoundaryKind.six),
        dismissal: oldBatter.dismissal,
        retiredHurt: oldBatter.retiredHurt,
      );
    } else if (strikerBefore != null && batterRuns > 0) {
      final oldBatter = batters[strikerBefore] ?? const BatterFigures();
      batters[strikerBefore] = BatterFigures(
        runs: oldBatter.runs + batterRuns,
        ballsFaced: oldBatter.ballsFaced,
        fours: oldBatter.fours + _boundaryCount(input, BoundaryKind.four),
        sixes: oldBatter.sixes + _boundaryCount(input, BoundaryKind.six),
        dismissal: oldBatter.dismissal,
        retiredHurt: oldBatter.retiredHurt,
      );
    }

    if (dismissal != null) {
      wickets += 1;
      final dismissedFigures =
          batters[dismissal.batterId] ?? const BatterFigures();
      batters[dismissal.batterId] = BatterFigures(
        runs: dismissedFigures.runs,
        ballsFaced: dismissedFigures.ballsFaced,
        fours: dismissedFigures.fours,
        sixes: dismissedFigures.sixes,
        dismissal: dismissal.type,
      );

      if (_dismissalHasRunRotation(dismissal)) {
        final physicalRuns =
            input.runsCompleted + (dismissal.crossedAtDismissal ? 1 : 0);
        if (physicalRuns.isOdd) {
          final previousStriker = striker;
          striker = nonStriker;
          nonStriker = previousStriker;
        }
      }

      final replacement = _replacementBatter(
        state.configuration,
        current,
        dismissal,
        nextBatterIndex,
        strikerBefore!,
        nonStrikerBefore!,
      );
      if (replacement != null) {
        nextBatterIndex = replacement.nextIndex;
        if (striker == dismissal.batterId) {
          striker = replacement.playerId;
        } else if (nonStriker == dismissal.batterId) {
          nonStriker = replacement.playerId;
        }
        batters.putIfAbsent(replacement.playerId, () => const BatterFigures());
      } else {
        if (striker == dismissal.batterId) {
          striker = null;
        } else if (nonStriker == dismissal.batterId) {
          nonStriker = null;
        }
      }
    }

    final oldBowler = bowlers[input.bowlerId] ?? const BowlerFigures();
    final isBowlerWicket = dismissal != null &&
        rules.wicketsCreditedToBowler.contains(dismissal.type);
    bowlers[input.bowlerId] = BowlerFigures(
      legalBalls: oldBowler.legalBalls + (isValidBall ? 1 : 0),
      maidens: oldBowler.maidens,
      runsConceded: oldBowler.runsConceded + bowlerRuns,
      wickets: oldBowler.wickets + (isBowlerWicket ? 1 : 0),
      wides: oldBowler.wides + wideRuns,
      noBalls: oldBowler.noBalls + (input.isNoBall ? 1 : 0),
      noBallRuns: oldBowler.noBallRuns + noBallRuns,
    );

    final bowlerRunMap = Map<String, int>.from(over.runsConcededByBowler);
    bowlerRunMap[input.bowlerId] =
        (bowlerRunMap[input.bowlerId] ?? 0) + bowlerRuns;
    final bowlerIds = List<String>.from(over.bowlerIds);
    if (!bowlerIds.contains(input.bowlerId)) bowlerIds.add(input.bowlerId);
    final overDeliveryIds = [...over.deliveryEventIds, eventId];
    final validBallsInOver = over.validBalls + (isValidBall ? 1 : 0);
    final overComplete = validBallsInOver == rules.ballsPerOver;
    final updatedOver = OverState(
      number: over.number,
      validBalls: validBallsInOver,
      totalRunsConceded: over.totalRunsConceded + bowlerRuns,
      runsConcededByBowler: bowlerRunMap,
      bowlerIds: bowlerIds,
      deliveryEventIds: overDeliveryIds,
      isComplete: overComplete,
    );
    if (overComplete &&
        updatedOver.totalRunsConceded == 0 &&
        updatedOver.bowlerIds.length == 1) {
      final maidenBowler = updatedOver.bowlerIds.single;
      final figures = bowlers[maidenBowler] ?? const BowlerFigures();
      bowlers[maidenBowler] = BowlerFigures(
        legalBalls: figures.legalBalls,
        maidens: figures.maidens + 1,
        runsConceded: figures.runsConceded,
        wickets: figures.wickets,
        wides: figures.wides,
        noBalls: figures.noBalls,
        noBallRuns: figures.noBallRuns,
      );
    }

    final extras = ExtrasFigures(
      wides: current.extras.wides + wideRuns,
      noBalls: current.extras.noBalls + noBallRuns,
      byes: current.extras.byes + byeRuns,
      legByes: current.extras.legByes + legByeRuns,
      penalty: current.extras.penalty + battingPenalty,
    );
    final completedOvers = List<OverState>.from(current.completedOvers);
    if (overComplete) completedOvers.add(updatedOver);
    final validBalls = current.validBalls + (isValidBall ? 1 : 0);
    final rotationRuns = input.dismissal == null
        ? _strikeRotationRuns(input, rules)
        : dismissalAfterResult
            ? input.runsCompleted
            : _strikeRotationRuns(input, rules);
    if (dismissal == null && rotationRuns.isOdd) {
      final previousStriker = striker;
      striker = nonStriker;
      nonStriker = previousStriker;
    }
    if (overComplete && striker != null && nonStriker != null) {
      final previousStriker = striker;
      striker = nonStriker;
      nonStriker = previousStriker;
    }

    final updatedInnings = _copyInnings(
      current,
      strikerId: striker,
      nonStrikerId: nonStriker,
      nextBatterIndex: nextBatterIndex,
      runs: current.runs + deliveryEvent.battingTeamRuns,
      wickets: wickets,
      validBalls: validBalls,
      extras: extras,
      batters: batters,
      bowlers: bowlers,
      currentOver: updatedOver,
      completedOvers: completedOvers,
    );
    var innings = List<InningsState>.from(state.innings)
      ..[state.currentInningsIndex] = updatedInnings;
    final penaltyAdjustments = Map<String, int>.from(state.penaltyAdjustments);
    penaltyAdjustments[current.bowlingTeamId] =
        (penaltyAdjustments[current.bowlingTeamId] ?? 0) + fieldingPenalty;

    final events = <ScoringHistoryEntry>[deliveryEvent];
    final nextFreeHitPending = rules.freeHitAfterNoBall && input.isNoBall
        ? true
        : isValidBall
            ? false
            : state.freeHitPending;
    var nextInningsIndex = state.currentInningsIndex;
    MatchResult? result = state.result;

    if (_finalInningsTargetReached(
      innings: innings,
      currentInningsIndex: nextInningsIndex,
      configuration: state.configuration,
      penaltyAdjustments: penaltyAdjustments,
    )) {
      result = _winByWickets(innings, nextInningsIndex, penaltyAdjustments,
          innings[nextInningsIndex].wickets, rules.maxWickets);
      events.add(
        MatchResultHistoryEntry(
          eventId: _nextEventId(state, events.length),
          revision: nextRevision,
          result: result,
        ),
      );
    } else {
      final endReason = _automaticInningsEnd(updatedInnings, rules);
      if (endReason != null) {
        final closeResult = _closeInnings(
          state: state,
          innings: List<InningsState>.from(innings),
          currentInningsIndex: nextInningsIndex,
          penaltyAdjustments: penaltyAdjustments,
          reason: endReason,
          events: events,
          revision: nextRevision,
        );
        innings = List<InningsState>.from(closeResult.innings);
        nextInningsIndex = closeResult.currentInningsIndex;
        result = closeResult.result;
      }
    }

    return _commit(
      state: state,
      innings: innings,
      currentInningsIndex: nextInningsIndex,
      penaltyAdjustments: penaltyAdjustments,
      result: result,
      freeHitPending: nextFreeHitPending,
      events: events,
    );
  }

  static MatchState awardPenalty(MatchState state, PenaltyAward award) {
    _validateRevision(state, award.expectedRevision);
    _ensureActive(state);
    if (award.runs <= 0) {
      throw const ScoringException('Penalty runs must be positive.');
    }
    if (!_isTeam(state.configuration, award.teamId)) {
      throw const ScoringException('Penalty award references an unknown team.');
    }

    final revision = state.revision + 1;
    final event = PenaltyHistoryEntry(
      eventId: _nextEventId(state, 0),
      revision: revision,
      award: award,
    );
    var innings = List<InningsState>.from(state.innings);
    final penaltyAdjustments = Map<String, int>.from(state.penaltyAdjustments);
    if (award.teamId == state.currentInnings.battingTeamId) {
      final current = state.currentInnings;
      innings[state.currentInningsIndex] = _copyInnings(
        current,
        runs: current.runs + award.runs,
        extras: ExtrasFigures(
          wides: current.extras.wides,
          noBalls: current.extras.noBalls,
          byes: current.extras.byes,
          legByes: current.extras.legByes,
          penalty: current.extras.penalty + award.runs,
        ),
      );
    } else {
      penaltyAdjustments[award.teamId] =
          (penaltyAdjustments[award.teamId] ?? 0) + award.runs;
    }
    final events = <ScoringHistoryEntry>[event];
    var result = state.result;
    if (_finalInningsTargetReached(
      innings: innings,
      currentInningsIndex: state.currentInningsIndex,
      configuration: state.configuration,
      penaltyAdjustments: penaltyAdjustments,
    )) {
      result = _winByWickets(
        innings,
        state.currentInningsIndex,
        penaltyAdjustments,
        state.currentInnings.wickets,
        state.configuration.rules.maxWickets,
      );
      events.add(
        MatchResultHistoryEntry(
          eventId: _nextEventId(state, events.length),
          revision: state.revision + 1,
          result: result,
        ),
      );
    }
    return _commit(
      state: state,
      innings: innings,
      currentInningsIndex: state.currentInningsIndex,
      penaltyAdjustments: penaltyAdjustments,
      result: result,
      freeHitPending: state.freeHitPending,
      events: events,
    );
  }

  static MatchState endInnings(
    MatchState state,
    InningsEndReason reason, {
    int? expectedRevision,
  }) {
    _validateRevision(state, expectedRevision);
    _ensureActive(state);
    final rules = state.configuration.rules;
    final current = state.currentInnings;
    switch (reason) {
      case InningsEndReason.allOut:
        if (current.wickets < rules.maxWickets) {
          throw const ScoringException('The innings is not all out.');
        }
      case InningsEndReason.oversComplete:
        if (rules.oversPerInnings == null ||
            current.validBalls < rules.oversPerInnings! * rules.ballsPerOver) {
          throw const ScoringException(
              'The configured over limit is not complete.');
        }
      case InningsEndReason.declaration:
        if (!rules.allowDeclarations ||
            state.currentInningsIndex ==
                state.configuration.inningsOrder.length - 1) {
          throw const ScoringException('A declaration is not permitted here.');
        }
      case InningsEndReason.forfeiture:
        if (!rules.allowForfeits ||
            state.currentInningsIndex ==
                state.configuration.inningsOrder.length - 1 ||
            current.validBalls != 0 ||
            current.runs != 0 ||
            current.wickets != 0) {
          throw const ScoringException(
            'An innings can only be forfeited before it begins.',
          );
        }
      case InningsEndReason.noAvailableBatter:
        if (current.strikerId != null && current.nonStrikerId != null) {
          throw const ScoringException(
              'A batter is still available at the wicket.');
        }
      case InningsEndReason.timeExpired:
        if (rules.format != CricketFormat.test &&
            rules.format != CricketFormat.custom) {
          throw const ScoringException(
              'Time expiry is not configured for this format.');
        }
    }

    final events = <ScoringHistoryEntry>[];
    final closeResult = _closeInnings(
      state: state,
      innings: List<InningsState>.from(state.innings),
      currentInningsIndex: state.currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      reason: reason,
      events: events,
      revision: state.revision + 1,
    );
    return _commit(
      state: state,
      innings: closeResult.innings,
      currentInningsIndex: closeResult.currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: closeResult.result,
      freeHitPending: false,
      events: events,
    );
  }

  static MatchState retireBatter(
    MatchState state, {
    required String batterId,
    required RetirementKind kind,
    String? replacementBatterId,
    int? expectedRevision,
  }) {
    _validateRevision(state, expectedRevision);
    _ensureActive(state);
    final current = state.currentInnings;
    if (batterId != current.strikerId && batterId != current.nonStrikerId) {
      throw const ScoringException('Only a batter at the wicket can retire.');
    }
    if (replacementBatterId == batterId) {
      throw const ScoringException('A batter cannot replace themselves.');
    }

    var innings = List<InningsState>.from(state.innings);
    final batters = Map<String, BatterFigures>.from(current.batters);
    final oldFigures = batters[batterId] ?? const BatterFigures();
    final wickets = current.wickets + (kind == RetirementKind.out ? 1 : 0);
    batters[batterId] = BatterFigures(
      runs: oldFigures.runs,
      ballsFaced: oldFigures.ballsFaced,
      fours: oldFigures.fours,
      sixes: oldFigures.sixes,
      dismissal: kind == RetirementKind.out ? DismissalType.retiredOut : null,
      retiredHurt: kind == RetirementKind.hurt,
    );

    final dismissal = Dismissal(
      type: DismissalType.retiredOut,
      batterId: batterId,
      replacementBatterId: replacementBatterId,
    );
    final replacement = _replacementBatter(
      state.configuration,
      current,
      dismissal,
      current.nextBatterIndex,
      current.strikerId!,
      current.nonStrikerId!,
      excluding: {batterId},
    );
    final selectedReplacement = replacementBatterId == null
        ? replacement
        : _explicitReplacement(
            state.configuration,
            current,
            replacementBatterId,
            current.strikerId!,
            current.nonStrikerId!,
            excluding: {batterId},
          );
    var striker = current.strikerId;
    var nonStriker = current.nonStrikerId;
    var nextBatterIndex = current.nextBatterIndex;
    if (selectedReplacement != null) {
      nextBatterIndex = selectedReplacement.nextIndex;
      if (striker == batterId) {
        striker = selectedReplacement.playerId;
      } else {
        nonStriker = selectedReplacement.playerId;
      }
    } else if (striker == batterId) {
      striker = null;
    } else {
      nonStriker = null;
    }
    if (kind == RetirementKind.hurt) {
      final retired = [...current.retiredHurtBatterIds, batterId];
      innings[state.currentInningsIndex] = _copyInnings(
        current,
        strikerId: striker,
        nonStrikerId: nonStriker,
        nextBatterIndex: nextBatterIndex,
        batters: batters,
        retiredHurtBatterIds: retired,
      );
    } else {
      innings[state.currentInningsIndex] = _copyInnings(
        current,
        strikerId: striker,
        nonStrikerId: nonStriker,
        nextBatterIndex: nextBatterIndex,
        wickets: wickets,
        batters: batters,
      );
    }

    final revision = state.revision + 1;
    final retirementEvent = RetirementHistoryEntry(
      eventId: _nextEventId(state, 0),
      revision: revision,
      batterId: batterId,
      kind: kind,
    );
    final events = <ScoringHistoryEntry>[retirementEvent];
    var result = state.result;
    var currentInningsIndex = state.currentInningsIndex;
    final updated = innings[currentInningsIndex];
    final endReason = _automaticInningsEnd(updated, state.configuration.rules);
    if (endReason != null) {
      final closed = _closeInnings(
        state: state,
        innings: List<InningsState>.from(innings),
        currentInningsIndex: currentInningsIndex,
        penaltyAdjustments: state.penaltyAdjustments,
        reason: endReason,
        events: events,
        revision: revision,
      );
      innings = List<InningsState>.from(closed.innings);
      currentInningsIndex = closed.currentInningsIndex;
      result = closed.result;
    }
    return _commit(
      state: state,
      innings: innings,
      currentInningsIndex: currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: result,
      freeHitPending: state.freeHitPending,
      events: events,
    );
  }

  static MatchState dismissBetweenDeliveries(
    MatchState state, {
    required DismissalType type,
    required String batterId,
    String? replacementBatterId,
    int? expectedRevision,
  }) {
    _validateRevision(state, expectedRevision);
    _ensureActive(state);
    if (type != DismissalType.timedOut) {
      throw const ScoringException(
        'Only Timed out is recorded between deliveries; use retireBatter for retirement.',
      );
    }
    final current = state.currentInnings;
    if (batterId != current.strikerId && batterId != current.nonStrikerId) {
      throw const ScoringException(
          'The dismissed batter is not at the wicket.');
    }
    final dismissal = Dismissal(
      type: type,
      batterId: batterId,
      replacementBatterId: replacementBatterId,
    );
    final replacement = _replacementBatter(
      state.configuration,
      current,
      dismissal,
      current.nextBatterIndex,
      current.strikerId!,
      current.nonStrikerId!,
    );
    final batters = Map<String, BatterFigures>.from(current.batters);
    final figures = batters[batterId] ?? const BatterFigures();
    batters[batterId] = BatterFigures(
      runs: figures.runs,
      ballsFaced: figures.ballsFaced,
      fours: figures.fours,
      sixes: figures.sixes,
      dismissal: type,
    );
    final striker = current.strikerId == batterId
        ? replacement?.playerId
        : current.strikerId;
    final nonStriker = current.nonStrikerId == batterId
        ? replacement?.playerId
        : current.nonStrikerId;
    if (replacement != null) {
      batters.putIfAbsent(replacement.playerId, () => const BatterFigures());
    }
    final innings = List<InningsState>.from(state.innings);
    innings[state.currentInningsIndex] = _copyInnings(
      current,
      strikerId: striker,
      nonStrikerId: nonStriker,
      nextBatterIndex: replacement?.nextIndex ?? current.nextBatterIndex,
      wickets: current.wickets + 1,
      batters: batters,
    );
    final revision = state.revision + 1;
    final events = <ScoringHistoryEntry>[
      DismissalHistoryEntry(
        eventId: _nextEventId(state, 0),
        revision: revision,
        batterId: batterId,
        type: type,
        replacementBatterId: replacement?.playerId,
      ),
    ];
    var currentInningsIndex = state.currentInningsIndex;
    MatchResult? result = state.result;
    final updated = innings[currentInningsIndex];
    final endReason = _automaticInningsEnd(updated, state.configuration.rules);
    if (endReason != null) {
      final closed = _closeInnings(
        state: state,
        innings: List<InningsState>.from(innings),
        currentInningsIndex: currentInningsIndex,
        penaltyAdjustments: state.penaltyAdjustments,
        reason: endReason,
        events: events,
        revision: revision,
      );
      innings
        ..clear()
        ..addAll(closed.innings);
      currentInningsIndex = closed.currentInningsIndex;
      result = closed.result;
    }
    return _commit(
      state: state,
      innings: innings,
      currentInningsIndex: currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: result,
      freeHitPending: state.freeHitPending,
      events: events,
    );
  }

  static MatchState resumeRetiredBatter(
    MatchState state, {
    required String batterId,
    required String replaceBatterId,
    required bool opponentConsent,
    int? expectedRevision,
  }) {
    _validateRevision(state, expectedRevision);
    _ensureActive(state);
    if (!opponentConsent) {
      throw const ScoringException(
          'The opposing captain must consent to a return.');
    }
    final current = state.currentInnings;
    if (!current.retiredHurtBatterIds.contains(batterId)) {
      throw const ScoringException('The batter is not retired hurt.');
    }
    if (replaceBatterId != current.strikerId &&
        replaceBatterId != current.nonStrikerId) {
      throw const ScoringException(
          'The batter to replace is not at the wicket.');
    }
    final batters = Map<String, BatterFigures>.from(current.batters);
    final returning = batters[batterId] ?? const BatterFigures();
    batters[batterId] = BatterFigures(
      runs: returning.runs,
      ballsFaced: returning.ballsFaced,
      fours: returning.fours,
      sixes: returning.sixes,
    );
    final innings = List<InningsState>.from(state.innings);
    innings[state.currentInningsIndex] = _copyInnings(
      current,
      strikerId:
          replaceBatterId == current.strikerId ? batterId : current.strikerId,
      nonStrikerId: replaceBatterId == current.nonStrikerId
          ? batterId
          : current.nonStrikerId,
      batters: batters,
      retiredHurtBatterIds:
          current.retiredHurtBatterIds.where((id) => id != batterId).toList(),
    );
    final event = RetirementHistoryEntry(
      eventId: _nextEventId(state, 0),
      revision: state.revision + 1,
      batterId: batterId,
      kind: RetirementKind.hurt,
    );
    return _commit(
      state: state,
      innings: innings,
      currentInningsIndex: state.currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: state.result,
      freeHitPending: state.freeHitPending,
      events: [event],
    );
  }

  static MatchState finishByDecision(
    MatchState state, {
    required MatchResultKind kind,
    String? winnerTeamId,
    int margin = 0,
    String? reason,
    int? expectedRevision,
  }) {
    _validateRevision(state, expectedRevision);
    _ensureActive(state);
    final requiresWinner = kind != MatchResultKind.draw &&
        kind != MatchResultKind.tie &&
        kind != MatchResultKind.noResult;
    if (requiresWinner &&
        (winnerTeamId == null || !_isTeam(state.configuration, winnerTeamId))) {
      throw const ScoringException('A winning team must be specified.');
    }
    if (!requiresWinner && winnerTeamId != null) {
      throw const ScoringException('This result kind cannot have a winner.');
    }
    if (margin < 0) {
      throw const ScoringException('Result margin cannot be negative.');
    }
    if ((kind == MatchResultKind.winByRuns ||
            kind == MatchResultKind.winByWickets) &&
        margin == 0) {
      throw const ScoringException('A win margin must be positive.');
    }
    final result = MatchResult(
      kind: kind,
      winnerTeamId: winnerTeamId,
      margin: margin,
      reason: reason,
    );
    final event = MatchResultHistoryEntry(
      eventId: _nextEventId(state, 0),
      revision: state.revision + 1,
      result: result,
    );
    return _commit(
      state: state,
      innings: state.innings,
      currentInningsIndex: state.currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: result,
      freeHitPending: false,
      events: [event],
    );
  }

  static MatchState undo(MatchState state, {int? expectedRevision}) {
    _validateRevision(state, expectedRevision);
    if (state.undoFrames.isEmpty) {
      throw const ScoringException('There is no scoring action to undo.');
    }
    final frame = state.undoFrames.last;
    final revision = state.revision + 1;
    final undoEvent = UndoHistoryEntry(
      eventId: _nextEventId(state, 0),
      revision: revision,
      reversedEventIds: frame.actionEventIds,
    );
    return MatchState(
      configuration: state.configuration,
      innings: frame.innings,
      currentInningsIndex: frame.currentInningsIndex,
      penaltyAdjustments: frame.penaltyAdjustments,
      result: frame.result,
      freeHitPending: frame.freeHitPending,
      history: [...state.history, undoEvent],
      reversedEventIds: {...state.reversedEventIds, ...frame.actionEventIds},
      undoFrames: state.undoFrames.take(state.undoFrames.length - 1).toList(),
      revision: revision,
    );
  }

  static MatchState _commit({
    required MatchState state,
    required List<InningsState> innings,
    required int currentInningsIndex,
    required Map<String, int> penaltyAdjustments,
    required MatchResult? result,
    required bool freeHitPending,
    required List<ScoringHistoryEntry> events,
  }) {
    final ids = events.map((event) => event.eventId).toList();
    final frame = UndoFrame(
      actionEventIds: ids,
      innings: state.innings,
      currentInningsIndex: state.currentInningsIndex,
      penaltyAdjustments: state.penaltyAdjustments,
      result: state.result,
      freeHitPending: state.freeHitPending,
    );
    return MatchState(
      configuration: state.configuration,
      innings: innings,
      currentInningsIndex: currentInningsIndex,
      penaltyAdjustments: penaltyAdjustments,
      result: result,
      freeHitPending: freeHitPending,
      history: [...state.history, ...events],
      reversedEventIds: state.reversedEventIds,
      undoFrames: [...state.undoFrames, frame],
      revision: state.revision + 1,
    );
  }

  static void _validateConfiguration(MatchConfiguration config) {
    final rules = config.rules;
    if (config.teamAId.trim().isEmpty ||
        config.teamBId.trim().isEmpty ||
        config.teamAId == config.teamBId) {
      throw const ScoringException('Two distinct team IDs are required.');
    }
    if (rules.ballsPerOver <= 0 ||
        rules.maxWickets <= 0 ||
        rules.inningsPerSide <= 0 ||
        rules.boundaryFourRuns <= 0 ||
        rules.boundarySixRuns <= 0 ||
        rules.noBallPenaltyRuns < 0 ||
        rules.widePenaltyRuns < 0 ||
        (rules.oversPerInnings != null && rules.oversPerInnings! <= 0) ||
        (rules.maxOversPerBowler != null && rules.maxOversPerBowler! <= 0)) {
      throw const ScoringException('Scoring rules contain invalid limits.');
    }
    if (config.inningsOrder.length != rules.inningsPerSide * 2) {
      throw const ScoringException(
        'Innings order must contain one innings per configured side inning.',
      );
    }
    for (final entry in config.targetOverridesByInnings.entries) {
      if (entry.key < 1 ||
          entry.key > config.inningsOrder.length ||
          entry.value <= 0) {
        throw const ScoringException(
            'Target overrides must reference an innings and be positive.');
      }
    }
    final counts = <String, int>{config.teamAId: 0, config.teamBId: 0};
    for (final teamId in config.inningsOrder) {
      if (!counts.containsKey(teamId)) {
        throw const ScoringException('Innings order contains an unknown team.');
      }
      counts[teamId] = counts[teamId]! + 1;
    }
    if (counts.values.any((count) => count != rules.inningsPerSide)) {
      throw const ScoringException(
        'Each side must have the configured number of innings.',
      );
    }
    for (final teamId in [config.teamAId, config.teamBId]) {
      final lineup = config.playerLineups[teamId];
      if (lineup == null ||
          lineup.length < 2 ||
          lineup.any((player) => player.trim().isEmpty) ||
          lineup.toSet().length != lineup.length) {
        throw ScoringException(
            'Team $teamId needs a valid unique batting lineup.');
      }
    }
    for (var i = 0; i < config.inningsOrder.length; i++) {
      final battingTeam = config.inningsOrder[i];
      final bowlingTeam =
          battingTeam == config.teamAId ? config.teamBId : config.teamAId;
      final pair = config.openingBatters[i + 1];
      final battingLineup = config.playerLineups[battingTeam]!;
      if (pair != null &&
          (pair.strikerId == pair.nonStrikerId ||
              !battingLineup.contains(pair.strikerId) ||
              !battingLineup.contains(pair.nonStrikerId))) {
        throw ScoringException('Invalid opening batters for innings ${i + 1}.');
      }
      final openingBowler = config.openingBowlers[i + 1];
      if (openingBowler != null &&
          !config.playerLineups[bowlingTeam]!.contains(openingBowler)) {
        throw ScoringException('Invalid opening bowler for innings ${i + 1}.');
      }
    }
  }

  static InningsState _createInnings(
    MatchConfiguration config,
    int index,
  ) {
    final battingTeamId = config.inningsOrder[index];
    final bowlingTeamId =
        battingTeamId == config.teamAId ? config.teamBId : config.teamAId;
    final battingLineup = config.playerLineups[battingTeamId]!;
    final bowlingLineup = config.playerLineups[bowlingTeamId]!;
    final pair = config.openingBatters[index + 1] ??
        OpeningPair(
          strikerId: battingLineup[0],
          nonStrikerId: battingLineup[1],
        );
    return InningsState(
      number: index + 1,
      battingTeamId: battingTeamId,
      bowlingTeamId: bowlingTeamId,
      strikerId: pair.strikerId,
      nonStrikerId: pair.nonStrikerId,
      nextBatterIndex: 2,
      battingLineup: battingLineup,
      runs: 0,
      wickets: 0,
      validBalls: 0,
      extras: const ExtrasFigures(),
      batters: {
        for (final player in battingLineup) player: const BatterFigures(),
      },
      bowlers: {
        for (final player in bowlingLineup) player: const BowlerFigures(),
      },
      currentOver: OverState.empty(1),
      completedOvers: const [],
      retiredHurtBatterIds: const [],
      isComplete: false,
    );
  }

  static void _validateDelivery(MatchState state, DeliveryInput input) {
    final current = state.currentInnings;
    final rules = state.configuration.rules;
    if (input.expectedRevision != null &&
        input.expectedRevision != state.revision) {
      throw const ScoringException(
          'The match state has changed; refresh and retry.');
    }
    if (input.runsCompleted < 0 ||
        input.penaltyRunsToBatting < 0 ||
        input.penaltyRunsToFielding < 0) {
      throw const ScoringException('Runs cannot be negative.');
    }
    if (input.isNoBall && input.isWide) {
      throw const ScoringException(
          'A delivery cannot be both a No-ball and a Wide.');
    }
    if ((input.isNoBall || input.isWide) && !input.wasDelivered) {
      throw const ScoringException(
          'No-ball and Wide calls require a delivery.');
    }
    if (input.isWide && input.runOrigin != RunOrigin.none) {
      throw const ScoringException(
        'Runs from a Wide are scored as Wide extras, not bat, Bye or Leg-bye runs.',
      );
    }
    if (input.runOrigin == RunOrigin.none &&
        input.runsCompleted > 0 &&
        !input.isWide) {
      throw const ScoringException('Completed runs need a scoring origin.');
    }
    if (input.deadBeforeOpportunity &&
        (input.isNoBall ||
            input.isWide ||
            input.boundary != null ||
            input.runsCompleted != 0 ||
            input.runInProgressCrossed ||
            input.runOrigin != RunOrigin.none ||
            input.batterHadOpportunity)) {
      throw const ScoringException(
        'A dead ball before the batter had an opportunity cannot score delivery runs.',
      );
    }
    if (!input.wasDelivered &&
        (input.dismissal?.type != DismissalType.runOut ||
            input.dismissal?.batterId != current.nonStrikerId)) {
      throw const ScoringException(
        'Only the non-striker leaving early can be dismissed before delivery.',
      );
    }
    if (input.dismissal?.type == DismissalType.timedOut ||
        input.dismissal?.type == DismissalType.retiredOut) {
      throw const ScoringException(
        'Timed out and Retired out are recorded between deliveries.',
      );
    }
    if (input.dismissal != null && input.boundary != null) {
      throw const ScoringException(
        'A completed boundary cannot also contain a wicket event.',
      );
    }
    final dismissal = input.dismissal;
    if (dismissal != null) {
      if (dismissal.batterId != current.strikerId &&
          dismissal.batterId != current.nonStrikerId) {
        throw const ScoringException('Dismissed batter is not at the wicket.');
      }
      if (dismissal.crossedAtDismissal &&
          dismissal.type != DismissalType.runOut &&
          dismissal.type != DismissalType.obstructingField) {
        throw const ScoringException(
          'Crossing state is only applicable to Run out or Obstructing the field.',
        );
      }
      if (dismissal.crossedAtDismissal && input.runsCompleted == 0) {
        throw const ScoringException(
          'A batter cannot cross during a run when no run was completed.',
        );
      }
      if (input.isNoBall &&
          !rules.dismissalsOnNoBall.contains(dismissal.type)) {
        throw ScoringException(
            '${dismissal.type.name} is not permitted from a No-ball.');
      }
      if (input.isWide && !rules.dismissalsOnWide.contains(dismissal.type)) {
        throw ScoringException(
            '${dismissal.type.name} is not permitted from a Wide.');
      }
      if (state.freeHitPending &&
          !rules.dismissalsOnNoBall.contains(dismissal.type)) {
        throw ScoringException(
          '${dismissal.type.name} is not permitted on a free hit.',
        );
      }
      if ((input.isNoBall || input.isWide) &&
          dismissal.type != DismissalType.runOut &&
          dismissal.type != DismissalType.obstructingField &&
          !dismissal.runsDisallowed &&
          input.runsCompleted > 0) {
        throw const ScoringException(
          'Runs completed before this dismissal cannot be credited.',
        );
      }
      if (current.wickets >= rules.maxWickets) {
        throw const ScoringException('The innings is already all out.');
      }
    }
    if (input.boundary != null) {
      final boundary = input.boundary!;
      if (boundary.kind == BoundaryKind.six &&
          (!boundary.struckByBat ||
              boundary.firstGroundedInsideBoundary ||
              input.runOrigin != RunOrigin.bat ||
              boundary.isOverthrow)) {
        throw const ScoringException(
          'A six requires the ball to be hit by the bat and first grounded beyond the boundary.',
        );
      }
      if (boundary.kind == BoundaryKind.four &&
          boundary.struckByBat &&
          !boundary.firstGroundedInsideBoundary &&
          !boundary.isOverthrow) {
        throw const ScoringException(
          'A hit boundary that first grounds beyond the boundary is a six.',
        );
      }
      if (boundary.struckByBat != (input.runOrigin == RunOrigin.bat)) {
        throw const ScoringException(
          'Boundary bat-contact assessment conflicts with the run origin.',
        );
      }
    }
    if (!input.legByeAllowed && input.runOrigin != RunOrigin.legBye) {
      throw const ScoringException(
        'Leg-bye permission only applies to a ball scored as Leg-byes.',
      );
    }
    if (!input.legByeAllowed && input.runInProgressCrossed) {
      throw const ScoringException(
          'Disallowed Leg-byes cannot include a run in progress.');
    }
    if (input.bowlerId.trim().isEmpty ||
        !state.configuration.playerLineups[current.bowlingTeamId]!
            .contains(input.bowlerId)) {
      throw const ScoringException(
          'Bowler must be in the fielding team lineup.');
    }
    if (input.penaltyRunsToBatting > 0 && current.battingTeamId.isEmpty) {
      throw const ScoringException('No batting team is active.');
    }
    if (rules.oversPerInnings != null &&
        current.validBalls >= rules.oversPerInnings! * rules.ballsPerOver) {
      throw const ScoringException('The innings over limit has been reached.');
    }
  }

  static void _validateBowlerForOver(
    MatchState state,
    InningsState innings,
    OverState over,
    DeliveryInput input,
  ) {
    final rules = state.configuration.rules;
    final newOver = innings.currentOver.isComplete;
    if (newOver && innings.currentOver.bowlerIds.contains(input.bowlerId)) {
      throw const ScoringException(
        'A bowler who bowled any part of the previous over cannot bowl the next over.',
      );
    }
    if (!newOver &&
        over.bowlerIds.isNotEmpty &&
        over.bowlerIds.last != input.bowlerId &&
        (input.bowlerChangeReason == null ||
            input.bowlerChangeReason!.trim().isEmpty)) {
      throw const ScoringException(
        'Changing bowler during an over requires an incapacity or suspension reason.',
      );
    }
    final oldFigures = innings.bowlers[input.bowlerId] ?? const BowlerFigures();
    final willCount = input.wasDelivered &&
        !input.deadBeforeOpportunity &&
        !input.isNoBall &&
        !input.isWide;
    if (willCount &&
        rules.maxOversPerBowler != null &&
        oldFigures.legalBalls + 1 >
            rules.maxOversPerBowler! * rules.ballsPerOver) {
      throw const ScoringException(
          'Bowler has reached the configured over limit.');
    }
  }

  static int _runsFromPlay(DeliveryInput input, ScoringRules rules) {
    final dismissal = input.dismissal;
    if (!input.legByeAllowed && input.runOrigin == RunOrigin.legBye) return 0;
    if (dismissal != null) {
      if (dismissal.runsDisallowed) return 0;
      if (dismissal.type == DismissalType.runOut ||
          dismissal.type == DismissalType.obstructingField) {
        return input.runsCompleted;
      }
      return 0;
    }
    final boundary = input.boundary;
    if (boundary != null) {
      final allowance = boundary.kind == BoundaryKind.six
          ? rules.boundarySixRuns
          : rules.boundaryFourRuns;
      if (boundary.isOverthrow) {
        return allowance +
            input.runsCompleted +
            (input.runInProgressCrossed ? 1 : 0);
      }
      final runsAtBoundary =
          input.runsCompleted + (input.runInProgressCrossed ? 1 : 0);
      return runsAtBoundary > allowance ? runsAtBoundary : allowance;
    }
    return input.runsCompleted + (input.runInProgressCrossed ? 1 : 0);
  }

  static int _strikeRotationRuns(
    DeliveryInput input,
    ScoringRules rules,
  ) {
    final dismissal = input.dismissal;
    if (dismissal != null) {
      if (!_dismissalHasRunRotation(dismissal)) return 0;
      return input.runsCompleted + (dismissal.crossedAtDismissal ? 1 : 0);
    }
    final boundary = input.boundary;
    if (boundary == null) {
      return input.runsCompleted + (input.runInProgressCrossed ? 1 : 0);
    }
    final allowance = boundary.kind == BoundaryKind.six
        ? rules.boundarySixRuns
        : rules.boundaryFourRuns;
    if (boundary.isOverthrow) {
      return input.runsCompleted + (input.runInProgressCrossed ? 1 : 0);
    }
    final runsAtBoundary =
        input.runsCompleted + (input.runInProgressCrossed ? 1 : 0);
    return runsAtBoundary > allowance ? runsAtBoundary : 0;
  }

  static int _boundaryCount(DeliveryInput input, BoundaryKind kind) {
    final boundary = input.boundary;
    if (boundary == null ||
        boundary.isOverthrow ||
        !boundary.struckByBat ||
        boundary.kind != kind) {
      return 0;
    }
    return 1;
  }

  static bool _dismissalHasRunRotation(Dismissal dismissal) =>
      !dismissal.runsDisallowed &&
      (dismissal.type == DismissalType.runOut ||
          dismissal.type == DismissalType.obstructingField);

  static _Replacement? _replacementBatter(
    MatchConfiguration configuration,
    InningsState innings,
    Dismissal dismissal,
    int nextBatterIndex,
    String strikerBefore,
    String nonStrikerBefore, {
    Set<String> excluding = const {},
  }) {
    final explicit = dismissal.replacementBatterId;
    if (explicit != null) {
      return _explicitReplacement(
        configuration,
        innings,
        explicit,
        strikerBefore,
        nonStrikerBefore,
        excluding: {...excluding, dismissal.batterId},
      );
    }
    for (var i = nextBatterIndex; i < innings.battingLineup.length; i++) {
      final candidate = innings.battingLineup[i];
      if (candidate == dismissal.batterId ||
          candidate == strikerBefore ||
          candidate == nonStrikerBefore ||
          excluding.contains(candidate) ||
          innings.batters[candidate]?.dismissal != null ||
          innings.retiredHurtBatterIds.contains(candidate)) {
        continue;
      }
      return _Replacement(candidate, i + 1);
    }
    return null;
  }

  static _Replacement? _explicitReplacement(
    MatchConfiguration configuration,
    InningsState innings,
    String batterId,
    String strikerBefore,
    String nonStrikerBefore, {
    Set<String> excluding = const {},
  }) {
    if (!configuration.playerLineups[innings.battingTeamId]!
            .contains(batterId) ||
        batterId == strikerBefore ||
        batterId == nonStrikerBefore ||
        excluding.contains(batterId) ||
        innings.batters[batterId]?.dismissal != null ||
        innings.retiredHurtBatterIds.contains(batterId)) {
      throw const ScoringException('Replacement batter is not available.');
    }
    return _Replacement(batterId, innings.battingLineup.indexOf(batterId) + 1);
  }

  static InningsEndReason? _automaticInningsEnd(
    InningsState innings,
    ScoringRules rules,
  ) {
    if (innings.wickets >= rules.maxWickets) return InningsEndReason.allOut;
    if (innings.strikerId == null || innings.nonStrikerId == null) {
      return InningsEndReason.noAvailableBatter;
    }
    if (rules.oversPerInnings != null &&
        innings.validBalls >= rules.oversPerInnings! * rules.ballsPerOver) {
      return InningsEndReason.oversComplete;
    }
    return null;
  }

  static _CloseResult _closeInnings({
    required MatchState state,
    required List<InningsState> innings,
    required int currentInningsIndex,
    required Map<String, int> penaltyAdjustments,
    required InningsEndReason reason,
    required List<ScoringHistoryEntry> events,
    required int revision,
  }) {
    final current = innings[currentInningsIndex];
    innings[currentInningsIndex] = _copyInnings(
      current,
      isComplete: true,
      endReason: reason,
    );
    events.add(
      InningsHistoryEntry(
        eventId: _nextEventId(state, events.length),
        revision: revision,
        inningsNumber: current.number,
        reason: reason,
      ),
    );

    if (reason == InningsEndReason.timeExpired) {
      final result = MatchResult(
        kind: MatchResultKind.draw,
        reason: 'Time expired',
      );
      events.add(
        MatchResultHistoryEntry(
          eventId: _nextEventId(state, events.length),
          revision: revision,
          result: result,
        ),
      );
      return _CloseResult(innings, currentInningsIndex, result);
    }

    final nextIndex = currentInningsIndex + 1;
    if (nextIndex >= state.configuration.inningsOrder.length) {
      final result = _resultAfterFinalInnings(
        state.configuration,
        innings,
        penaltyAdjustments,
        currentInningsIndex,
      );
      events.add(
        MatchResultHistoryEntry(
          eventId: _nextEventId(state, events.length),
          revision: revision,
          result: result,
        ),
      );
      return _CloseResult(innings, currentInningsIndex, result);
    }

    if (nextIndex == state.configuration.inningsOrder.length - 1) {
      final nextBattingTeam = state.configuration.inningsOrder[nextIndex];
      final nextBowlingTeam = nextBattingTeam == state.configuration.teamAId
          ? state.configuration.teamBId
          : state.configuration.teamAId;
      final target =
          state.configuration.targetOverridesByInnings[nextIndex + 1] ??
              _teamTotal(innings, penaltyAdjustments, nextBowlingTeam) -
                  _teamTotal(innings, penaltyAdjustments, nextBattingTeam) +
                  1;
      if (target <= 0) {
        final result = MatchResult(
          kind: MatchResultKind.winByRuns,
          winnerTeamId: nextBattingTeam,
          margin: _teamTotal(innings, penaltyAdjustments, nextBattingTeam) -
              _teamTotal(innings, penaltyAdjustments, nextBowlingTeam),
        );
        events.add(
          MatchResultHistoryEntry(
            eventId: _nextEventId(state, events.length),
            revision: revision,
            result: result,
          ),
        );
        return _CloseResult(innings, currentInningsIndex, result);
      }
    }
    final nextInnings = _createInnings(state.configuration, nextIndex);
    innings.add(nextInnings);
    return _CloseResult(innings, nextIndex, null);
  }

  static MatchResult _resultAfterFinalInnings(
    MatchConfiguration configuration,
    List<InningsState> innings,
    Map<String, int> penaltyAdjustments,
    int finalInningsIndex,
  ) {
    final finalInnings = innings[finalInningsIndex];
    final battingTotal =
        _teamTotal(innings, penaltyAdjustments, finalInnings.battingTeamId);
    final bowlingTotal =
        _teamTotal(innings, penaltyAdjustments, finalInnings.bowlingTeamId);
    if (battingTotal == bowlingTotal) {
      return const MatchResult(kind: MatchResultKind.tie);
    }
    if (battingTotal > bowlingTotal) {
      return MatchResult(
        kind: MatchResultKind.winByWickets,
        winnerTeamId: finalInnings.battingTeamId,
        margin: configuration.rules.maxWickets - finalInnings.wickets,
      );
    }
    return MatchResult(
      kind: MatchResultKind.winByRuns,
      winnerTeamId: finalInnings.bowlingTeamId,
      margin: bowlingTotal - battingTotal,
    );
  }

  static bool _finalInningsTargetReached({
    required List<InningsState> innings,
    required int currentInningsIndex,
    required MatchConfiguration configuration,
    required Map<String, int> penaltyAdjustments,
  }) {
    if (currentInningsIndex != configuration.inningsOrder.length - 1) {
      return false;
    }
    final current = innings[currentInningsIndex];
    final targetOverride =
        configuration.targetOverridesByInnings[current.number];
    if (targetOverride != null) return current.runs >= targetOverride;
    return _teamTotal(innings, penaltyAdjustments, current.battingTeamId) >
        _teamTotal(innings, penaltyAdjustments, current.bowlingTeamId);
  }

  static MatchResult _winByWickets(
    List<InningsState> innings,
    int index,
    Map<String, int> penaltyAdjustments,
    int wickets,
    int maxWickets,
  ) {
    final current = innings[index];
    return MatchResult(
      kind: MatchResultKind.winByWickets,
      winnerTeamId: current.battingTeamId,
      margin: maxWickets - wickets,
    );
  }

  static int _teamTotal(
    List<InningsState> innings,
    Map<String, int> penaltyAdjustments,
    String teamId,
  ) {
    return innings
            .where((inningsState) => inningsState.battingTeamId == teamId)
            .fold<int>(0, (sum, inningsState) => sum + inningsState.runs) +
        (penaltyAdjustments[teamId] ?? 0);
  }

  static bool _isTeam(MatchConfiguration config, String teamId) =>
      teamId == config.teamAId || teamId == config.teamBId;

  static void _validateRevision(MatchState state, int? expected) {
    if (expected != null && expected != state.revision) {
      throw const ScoringException(
          'The match state has changed; refresh and retry.');
    }
  }

  static void _ensureActive(MatchState state) {
    if (state.isComplete) {
      throw const ScoringException('The match is complete.');
    }
    if (state.currentInnings.isComplete) {
      throw const ScoringException('The current innings is complete.');
    }
  }

  static String _nextEventId(MatchState state, int offset) =>
      'event-${state.history.length + offset + 1}';

  static InningsState _copyInnings(
    InningsState state, {
    Object? strikerId = _unchanged,
    Object? nonStrikerId = _unchanged,
    int? nextBatterIndex,
    int? runs,
    int? wickets,
    int? validBalls,
    ExtrasFigures? extras,
    Map<String, BatterFigures>? batters,
    Map<String, BowlerFigures>? bowlers,
    OverState? currentOver,
    List<OverState>? completedOvers,
    List<String>? retiredHurtBatterIds,
    bool? isComplete,
    InningsEndReason? endReason,
  }) =>
      InningsState(
        number: state.number,
        battingTeamId: state.battingTeamId,
        bowlingTeamId: state.bowlingTeamId,
        strikerId: identical(strikerId, _unchanged)
            ? state.strikerId
            : strikerId as String?,
        nonStrikerId: identical(nonStrikerId, _unchanged)
            ? state.nonStrikerId
            : nonStrikerId as String?,
        nextBatterIndex: nextBatterIndex ?? state.nextBatterIndex,
        battingLineup: state.battingLineup,
        runs: runs ?? state.runs,
        wickets: wickets ?? state.wickets,
        validBalls: validBalls ?? state.validBalls,
        extras: extras ?? state.extras,
        batters: batters ?? state.batters,
        bowlers: bowlers ?? state.bowlers,
        currentOver: currentOver ?? state.currentOver,
        completedOvers: completedOvers ?? state.completedOvers,
        retiredHurtBatterIds:
            retiredHurtBatterIds ?? state.retiredHurtBatterIds,
        isComplete: isComplete ?? state.isComplete,
        endReason: endReason ?? state.endReason,
      );
}

class _Replacement {
  const _Replacement(this.playerId, this.nextIndex);

  final String playerId;
  final int nextIndex;
}

class _CloseResult {
  const _CloseResult(this.innings, this.currentInningsIndex, this.result);

  final List<InningsState> innings;
  final int currentInningsIndex;
  final MatchResult? result;
}

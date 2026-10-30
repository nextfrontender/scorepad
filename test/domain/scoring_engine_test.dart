import 'package:flutter_test/flutter_test.dart';
import 'package:fearless_falcons/domain/scoring/scoring_engine.dart';
import 'package:fearless_falcons/domain/scoring/scoring_models.dart';

void main() {
  group('delivery scoring', () {
    test('scores dots, 0-6, and arbitrary completed runs', () {
      var state = _newMatch();
      final runSequence = [0, 1, 2, 3, 4, 5, 6, 11];
      var expectedRuns = 0;
      for (var index = 0; index < runSequence.length; index++) {
        expectedRuns += runSequence[index];
        state = ScoringEngine.recordDelivery(
          state,
          DeliveryInput(
            bowlerId: index < 6 ? 'B1' : 'B2',
            runsCompleted: runSequence[index],
          ),
        );
        expect(state.currentInnings.runs, expectedRuns,
            reason: 'delivery $index');
      }

      expect(
        state.history
            .whereType<DeliveryHistoryEntry>()
            .map((event) => event.battingTeamRuns),
        runSequence,
      );
      expect(
        state.currentInnings.runs,
        32,
        reason: state.history
            .whereType<DeliveryHistoryEntry>()
            .map((event) =>
                '${event.input.runsCompleted}:${event.battingTeamRuns}')
            .join(', '),
      );
      expect(state.currentInnings.validBalls, 8);
      expect(
        state.currentInnings.batters.values.fold<int>(
          0,
          (total, batter) => total + batter.runs,
        ),
        32,
      );
      expect(
        state.currentInnings.batters.values.fold<int>(
          0,
          (total, batter) => total + batter.ballsFaced,
        ),
        8,
      );
      expect(state.currentInnings.batters['A1']!.fours, 0);
      expect(state.currentInnings.batters['A1']!.sixes, 0);
      for (final batter in state.currentInnings.batters.values) {
        expect(
          batter.strikeRate,
          batter.ballsFaced == 0 ? 0 : batter.runs * 100 / batter.ballsFaced,
        );
      }
    });

    test('wide adds penalty plus completed runs and is not a valid ball', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          isWide: true,
          runOrigin: RunOrigin.none,
          runsCompleted: 3,
        ),
      );

      expect(state.currentInnings.runs, 4);
      expect(state.currentInnings.extras.wides, 4);
      expect(state.currentInnings.validBalls, 0);
      expect(state.currentInnings.batters['A1']!.ballsFaced, 0);
      expect(state.currentInnings.bowlers['B1']!.wides, 4);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 4);
      expect(
          (state.history.single as DeliveryHistoryEntry).isValidBall, isFalse);
    });

    test('no-ball penalty and bat runs are separately credited', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          isNoBall: true,
          runsCompleted: 2,
          runOrigin: RunOrigin.bat,
        ),
      );

      expect(state.currentInnings.runs, 3);
      expect(state.currentInnings.extras.noBalls, 1);
      expect(state.currentInnings.batters['A1']!.runs, 2);
      expect(state.currentInnings.batters['A1']!.ballsFaced, 1);
      expect(state.currentInnings.validBalls, 0);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 3);
      expect(state.currentInnings.bowlers['B1']!.noBalls, 1);
      expect(state.currentInnings.bowlers['B1']!.noBallRuns, 1);
      expect(state.freeHitPending, isFalse);
    });

    test('configurable no-ball penalties preserve delivery and run totals', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(
          rules: ScoringRules(
            format: CricketFormat.custom,
            inningsPerSide: 1,
            oversPerInnings: 2,
            noBallPenaltyRuns: 2,
          ),
        ),
        const DeliveryInput(bowlerId: 'B1', isNoBall: true),
      );

      expect(state.currentInnings.runs, 2);
      expect(state.currentInnings.extras.noBalls, 2);
      expect(state.currentInnings.bowlers['B1']!.noBalls, 1);
      expect(state.currentInnings.bowlers['B1']!.noBallRuns, 2);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 2);
    });

    test('no-ball byes keep the no-ball penalty with the bowler', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          isNoBall: true,
          runOrigin: RunOrigin.bye,
          runsCompleted: 3,
        ),
      );

      expect(state.currentInnings.runs, 4);
      expect(state.currentInnings.extras.noBalls, 1);
      expect(state.currentInnings.extras.byes, 3);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 1);
      expect(state.currentInnings.validBalls, 0);
    });

    test('byes and leg-byes count as valid balls but not bowler runs', () {
      var state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runOrigin: RunOrigin.bye,
          runsCompleted: 2,
        ),
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          runOrigin: RunOrigin.legBye,
          runsCompleted: 1,
        ),
      );

      expect(state.currentInnings.runs, 3);
      expect(state.currentInnings.extras.byes, 2);
      expect(state.currentInnings.extras.legByes, 1);
      expect(state.currentInnings.validBalls, 2);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 0);
      expect(state.currentInnings.batters['A1']!.ballsFaced, 2);
    });

    test('unapproved leg-byes are disallowed but the delivery remains valid',
        () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runOrigin: RunOrigin.legBye,
          legByeAllowed: false,
          runsCompleted: 2,
        ),
      );

      expect(state.currentInnings.runs, 0);
      expect(state.currentInnings.extras.legByes, 0);
      expect(state.currentInnings.validBalls, 1);
    });

    test('boundary allowances and strike rotation follow run totals', () {
      var state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          boundary: BoundaryAssessment(
            kind: BoundaryKind.four,
            struckByBat: true,
            firstGroundedInsideBoundary: true,
          ),
        ),
      );
      expect(state.currentInnings.runs, 4);
      expect(state.currentInnings.batters['A1']!.fours, 1);
      expect(state.currentInnings.strikerId, 'A1');

      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          boundary: BoundaryAssessment(
            kind: BoundaryKind.six,
            struckByBat: true,
            firstGroundedInsideBoundary: false,
          ),
        ),
      );
      expect(state.currentInnings.runs, 10);
      expect(state.currentInnings.batters['A1']!.sixes, 1);
      expect(state.currentInnings.strikerId, 'A1');
    });

    test('completed overthrows add allowance and crossed run', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runsCompleted: 2,
          runInProgressCrossed: true,
          boundary: BoundaryAssessment(
            kind: BoundaryKind.four,
            struckByBat: false,
            firstGroundedInsideBoundary: true,
            isOverthrow: true,
          ),
          runOrigin: RunOrigin.bye,
        ),
      );

      expect(state.currentInnings.runs, 7);
      expect(state.currentInnings.extras.byes, 7);
      expect(state.currentInnings.strikerId, 'A2');
    });

    test('run out retains completed runs but excludes the run in progress', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runsCompleted: 2,
          runOrigin: RunOrigin.bat,
          dismissal: Dismissal(
            type: DismissalType.runOut,
            batterId: 'A1',
            crossedAtDismissal: true,
            replacementBatterId: 'A3',
          ),
        ),
      );

      expect(state.currentInnings.runs, 2);
      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.batters['A1']!.runs, 2);
      expect(
          state.currentInnings.batters['A1']!.dismissal, DismissalType.runOut);
      expect(state.currentInnings.bowlers['B1']!.wickets, 0);
      expect(state.currentInnings.strikerId, 'A2');
      expect(state.currentInnings.nonStrikerId, 'A3');
    });

    test('a run-out after an odd completed run uses crossing state for ends',
        () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runsCompleted: 1,
          runOrigin: RunOrigin.bat,
          dismissal: Dismissal(
            type: DismissalType.runOut,
            batterId: 'A1',
            crossedAtDismissal: false,
            replacementBatterId: 'A3',
          ),
        ),
      );

      expect(state.currentInnings.runs, 1);
      expect(state.currentInnings.strikerId, 'A2');
      expect(state.currentInnings.nonStrikerId, 'A3');
    });

    test('wickets on no-balls are restricted and run-outs remain valid', () {
      final initial = _newMatch(
        rules: ScoringRules.forFormat(CricketFormat.t20, oversPerInnings: 2),
      );
      expect(
        () => ScoringEngine.recordDelivery(
          initial,
          const DeliveryInput(
            bowlerId: 'B1',
            isNoBall: true,
            dismissal: Dismissal(
              type: DismissalType.bowled,
              batterId: 'A1',
            ),
          ),
        ),
        throwsA(isA<ScoringException>()),
      );
      expect(initial.currentInnings.runs, 0);
      expect(initial.history, isEmpty);

      final state = ScoringEngine.recordDelivery(
        initial,
        const DeliveryInput(
          bowlerId: 'B1',
          isNoBall: true,
          runsCompleted: 1,
          dismissal: Dismissal(
            type: DismissalType.runOut,
            batterId: 'A1',
            replacementBatterId: 'A3',
          ),
        ),
      );
      expect(state.currentInnings.runs, 2);
      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.validBalls, 0);
      expect(state.freeHitPending, isTrue);
    });

    test('wickets on wides are restricted to permitted modes', () {
      expect(
        () => ScoringEngine.recordDelivery(
          _newMatch(),
          const DeliveryInput(
            bowlerId: 'B1',
            isWide: true,
            runOrigin: RunOrigin.none,
            dismissal: Dismissal(
              type: DismissalType.bowled,
              batterId: 'A1',
            ),
          ),
        ),
        throwsA(isA<ScoringException>()),
      );

      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          isWide: true,
          runOrigin: RunOrigin.none,
          dismissal: Dismissal(
            type: DismissalType.stumped,
            batterId: 'A1',
            replacementBatterId: 'A3',
          ),
        ),
      );
      expect(state.currentInnings.runs, 1);
      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.validBalls, 0);
    });

    test('strike rotates on odd runs and after a completed over', () {
      var state = ScoringEngine.recordDelivery(
        _newMatch(overs: 2),
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 1),
      );
      expect(state.currentInnings.strikerId, 'A2');
      expect(state.currentInnings.nonStrikerId, 'A1');

      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      expect(state.currentInnings.currentOver.isComplete, isTrue);
      expect(state.currentInnings.validBalls, 6);
      expect(state.currentInnings.strikerId, 'A1');
      expect(state.currentInnings.nonStrikerId, 'A2');
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        ),
        throwsA(isA<ScoringException>()),
      );
    });

    test('illegal deliveries do not complete an over or consume free hit', () {
      final rules =
          ScoringRules.forFormat(CricketFormat.t20, oversPerInnings: 2);
      var state = _newMatch(rules: rules);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', isNoBall: true),
      );
      expect(state.freeHitPending, isTrue);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          isWide: true,
          runOrigin: RunOrigin.none,
        ),
      );
      expect(state.freeHitPending, isTrue);
      expect(state.currentInnings.validBalls, 0);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1'),
      );
      expect(state.freeHitPending, isFalse);
      expect(state.currentInnings.validBalls, 1);
    });

    test('six valid balls complete an over and bowler stats count legal balls',
        () {
      var state = _newMatch(overs: 2);
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', isNoBall: true),
      );
      expect(state.currentInnings.validBalls, 5);
      expect(state.currentInnings.currentOver.isComplete, isFalse);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1'),
      );
      expect(state.currentInnings.validBalls, 6);
      expect(state.currentInnings.currentOver.isComplete, isTrue);
      expect(state.currentInnings.bowlers['B1']!.legalBalls, 6);
      expect(state.currentInnings.bowlers['B1']!.noBalls, 1);
    });

    test('maiden ignores byes but not runs conceded by the bowler', () {
      var state = _newMatch(overs: 2);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          runOrigin: RunOrigin.bye,
          runsCompleted: 1,
        ),
      );
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }

      expect(state.currentInnings.runs, 1);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 0);
      expect(state.currentInnings.bowlers['B1']!.maidens, 1);
    });

    test('bowler figures allocate runs and credited wickets correctly', () {
      var state = _newMatch(overs: 2);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 3),
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          isWide: true,
          runOrigin: RunOrigin.none,
          runsCompleted: 2,
        ),
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          isNoBall: true,
          runsCompleted: 2,
        ),
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          dismissal: Dismissal(type: DismissalType.bowled, batterId: 'A1'),
        ),
      );

      final bowler = state.currentInnings.bowlers['B1']!;
      expect(bowler.runsConceded, 9);
      expect(bowler.wides, 3);
      expect(bowler.noBalls, 1);
      expect(bowler.wickets, 1);
      expect(bowler.legalBalls, 2);
    });

    test('penalty awards update the correct team and can be undone', () {
      var state = _newMatch();
      state = ScoringEngine.awardPenalty(
        state,
        const PenaltyAward(teamId: 'B', runs: 5, reason: 'fielding breach'),
      );
      expect(state.totalForTeam('B'), 5);
      expect(state.currentInnings.runs, 0);
      state = ScoringEngine.undo(state);
      expect(state.totalForTeam('B'), 0);
      expect(state.history.last, isA<UndoHistoryEntry>());
    });
  });

  group('innings, results, and state history', () {
    test('target is derived from completed innings and result is by wickets',
        () {
      final rules = ScoringRules.forFormat(
        CricketFormat.t20,
        oversPerInnings: 1,
        maxOversPerBowler: 1,
      );
      var state = _newMatch(rules: rules);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 10),
      );
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }

      expect(state.currentInnings.number, 2);
      expect(state.targetForCurrentInnings, 11);
      expect(state.runsRequired, 11);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'A1', runsCompleted: 11),
      );
      expect(state.isComplete, isTrue);
      expect(state.result!.kind, MatchResultKind.winByWickets);
      expect(state.result!.winnerTeamId, 'B');
      expect(state.result!.margin, 10);
    });

    test('competition-supplied revised target overrides the standard target',
        () {
      final rules = ScoringRules.forFormat(
        CricketFormat.t20,
        oversPerInnings: 1,
      );
      var state = _newMatch(
        rules: rules,
        targetOverridesByInnings: const {2: 7},
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 5),
      );
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      expect(state.targetForCurrentInnings, 7);

      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'A1', runsCompleted: 6),
      );
      expect(state.runsRequired, 1);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'A1', runsCompleted: 1),
      );
      expect(state.result!.kind, MatchResultKind.winByWickets);
    });

    test('a winning completed run ends the match before a later run-out', () {
      final rules = ScoringRules.forFormat(
        CricketFormat.odi,
        oversPerInnings: 1,
      );
      var state = _newMatch(rules: rules);
      for (var i = 0; i < 6; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'A1',
          runsCompleted: 1,
          dismissal: Dismissal(
            type: DismissalType.runOut,
            batterId: 'B1',
            replacementBatterId: 'B3',
          ),
        ),
      );

      expect(state.isComplete, isTrue);
      expect(state.currentInnings.runs, 1);
      expect(state.currentInnings.wickets, 0);
      final delivery = state.history.lastWhere(
        (entry) => entry is DeliveryHistoryEntry,
      ) as DeliveryHistoryEntry;
      expect(delivery.dismissalCounted, isFalse);
    });

    test('equal completed innings are tied', () {
      final rules = ScoringRules.forFormat(
        CricketFormat.odi,
        oversPerInnings: 1,
        maxOversPerBowler: 1,
      );
      var state = _newMatch(rules: rules);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 5),
      );
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'A1', runsCompleted: 5),
      );
      for (var i = 0; i < 5; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'A1'),
        );
      }

      expect(state.isComplete, isTrue);
      expect(state.result!.kind, MatchResultKind.tie);
    });

    test('declaration starts the next configured innings', () {
      final rules = ScoringRules.forFormat(CricketFormat.test);
      var state = _newMatch(
        rules: rules,
        inningsOrder: const ['A', 'B', 'A', 'B'],
      );
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 30),
      );
      state = ScoringEngine.endInnings(state, InningsEndReason.declaration);

      expect(state.currentInnings.number, 2);
      expect(state.currentInnings.battingTeamId, 'B');
      expect(state.currentInnings.runs, 0);
      expect(state.targetForCurrentInnings, isNull);
      state = ScoringEngine.endInnings(state, InningsEndReason.declaration);
      expect(state.targetForCurrentInnings, isNull);
      state = ScoringEngine.endInnings(state, InningsEndReason.declaration);
      expect(state.currentInnings.number, 4);
      expect(state.targetForCurrentInnings, 31);
    });

    test('forfeiture is allowed only before an innings begins', () {
      var state = _newMatch(
        rules: ScoringRules.forFormat(CricketFormat.test),
        inningsOrder: const ['A', 'B', 'A', 'B'],
      );
      state = ScoringEngine.endInnings(state, InningsEndReason.forfeiture);
      expect(state.currentInnings.number, 2);
      expect(state.history.first, isA<InningsHistoryEntry>());
    });

    test('time expiry ends the match as a draw', () {
      final state = ScoringEngine.endInnings(
        _newMatch(
          rules: ScoringRules.forFormat(CricketFormat.test),
          inningsOrder: const ['A', 'B', 'A', 'B'],
        ),
        InningsEndReason.timeExpired,
      );
      expect(state.isComplete, isTrue);
      expect(state.result!.kind, MatchResultKind.draw);
    });

    test('forfeiture is rejected for the final innings', () {
      var state = _newMatch(
        rules: ScoringRules.forFormat(CricketFormat.test),
        inningsOrder: const ['A', 'B', 'A', 'B'],
      );
      for (var inningsNumber = 0; inningsNumber < 3; inningsNumber++) {
        state = ScoringEngine.endInnings(state, InningsEndReason.forfeiture);
      }
      expect(
        () => ScoringEngine.endInnings(state, InningsEndReason.forfeiture),
        throwsA(isA<ScoringException>()),
      );
    });

    test('undo restores exact score, stats, striker, over, and free-hit state',
        () {
      var state = _newMatch();
      final initial = state;
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          isNoBall: true,
          runsCompleted: 1,
        ),
      );
      final afterNoBall = state;
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 2),
      );
      state = ScoringEngine.undo(state);

      expect(state.currentInnings.runs, afterNoBall.currentInnings.runs);
      expect(state.currentInnings.wickets, afterNoBall.currentInnings.wickets);
      expect(state.currentInnings.validBalls,
          afterNoBall.currentInnings.validBalls);
      expect(
          state.currentInnings.strikerId, afterNoBall.currentInnings.strikerId);
      expect(state.currentInnings.bowlers, afterNoBall.currentInnings.bowlers);
      expect(state.freeHitPending, afterNoBall.freeHitPending);
      expect(state.history.length, 3);
      expect(state.reversedEventIds, contains('event-2'));

      state = ScoringEngine.undo(state);
      expect(state.currentInnings.runs, initial.currentInnings.runs);
      expect(
          state.currentInnings.validBalls, initial.currentInnings.validBalls);
      expect(state.freeHitPending, isFalse);
      expect(state.history.whereType<DeliveryHistoryEntry>(), hasLength(2));
    });

    test('stale revisions and invalid events leave prior state unchanged', () {
      final state = _newMatch();
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(
            bowlerId: 'B1',
            isWide: true,
            isNoBall: true,
            runOrigin: RunOrigin.none,
          ),
        ),
        throwsA(isA<ScoringException>()),
      );
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1', expectedRevision: 1),
        ),
        throwsA(isA<ScoringException>()),
      );
      expect(state.currentInnings.runs, 0);
      expect(state.history, isEmpty);
    });

    test('history entries are immutable and undo appends a reversal record',
        () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(bowlerId: 'B1', runsCompleted: 1),
      );
      final history = state.history;
      final undone = ScoringEngine.undo(state);

      expect(history, hasLength(1));
      expect(undone.history, hasLength(2));
      expect(undone.history.first, same(history.first));
      expect(undone.history.last, isA<UndoHistoryEntry>());
      expect(undone.reversedEventIds, contains(history.first.eventId));
    });
  });

  group('dismissal and retirement', () {
    test('bowled is credited to the bowler and run-out is not', () {
      var state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          dismissal: Dismissal(type: DismissalType.bowled, batterId: 'A1'),
        ),
      );
      expect(state.currentInnings.bowlers['B1']!.wickets, 1);
      state = ScoringEngine.recordDelivery(
        state,
        const DeliveryInput(
          bowlerId: 'B1',
          dismissal: Dismissal(
            type: DismissalType.runOut,
            batterId: 'A2',
            replacementBatterId: 'A4',
          ),
        ),
      );
      expect(state.currentInnings.bowlers['B1']!.wickets, 1);
      expect(state.currentInnings.wickets, 2);
    });

    test('retired hurt is not a wicket and can resume with consent', () {
      var state = ScoringEngine.retireBatter(
        _newMatch(),
        batterId: 'A1',
        kind: RetirementKind.hurt,
        replacementBatterId: 'A3',
      );
      expect(state.currentInnings.wickets, 0);
      expect(state.currentInnings.strikerId, 'A3');
      expect(state.currentInnings.retiredHurtBatterIds, contains('A1'));

      state = ScoringEngine.resumeRetiredBatter(
        state,
        batterId: 'A1',
        replaceBatterId: 'A3',
        opponentConsent: true,
      );
      expect(state.currentInnings.strikerId, 'A1');
      expect(state.currentInnings.retiredHurtBatterIds, isEmpty);
      expect(state.currentInnings.wickets, 0);
    });

    test('retired out counts as a wicket but is not credited to bowler', () {
      final state = ScoringEngine.retireBatter(
        _newMatch(),
        batterId: 'A1',
        kind: RetirementKind.out,
        replacementBatterId: 'A3',
      );
      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.batters['A1']!.dismissal,
          DismissalType.retiredOut);
      expect(state.currentInnings.bowlers['B1']!.wickets, 0);
    });

    test('all remaining delivery dismissals update the wicket and bowler stats',
        () {
      for (final type in [
        DismissalType.caught,
        DismissalType.hitBallTwice,
        DismissalType.hitWicket,
        DismissalType.lbw,
        DismissalType.obstructingField,
        DismissalType.stumped,
      ]) {
        final state = ScoringEngine.recordDelivery(
          _newMatch(),
          DeliveryInput(
            bowlerId: 'B1',
            dismissal: Dismissal(type: type, batterId: 'A1'),
          ),
        );
        expect(state.currentInnings.wickets, 1, reason: type.name);
        expect(
          state.currentInnings.bowlers['B1']!.wickets,
          ScoringRules(format: CricketFormat.custom)
                  .wicketsCreditedToBowler
                  .contains(type)
              ? 1
              : 0,
          reason: type.name,
        );
      }
    });

    test('Timed out is a non-delivery wicket with no bowler credit', () {
      final state = ScoringEngine.dismissBetweenDeliveries(
        _newMatch(),
        type: DismissalType.timedOut,
        batterId: 'A1',
        replacementBatterId: 'A3',
      );

      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.validBalls, 0);
      expect(state.currentInnings.batters['A1']!.dismissal,
          DismissalType.timedOut);
      expect(state.currentInnings.bowlers['B1']!.wickets, 0);
      expect(state.history.single, isA<DismissalHistoryEntry>());
    });

    test('non-striker run-out before release does not count as a ball', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          wasDelivered: false,
          batterHadOpportunity: false,
          runOrigin: RunOrigin.none,
          dismissal: Dismissal(type: DismissalType.runOut, batterId: 'A2'),
        ),
      );

      expect(state.currentInnings.wickets, 1);
      expect(state.currentInnings.validBalls, 0);
      expect(state.currentInnings.strikerId, 'A1');
      expect(state.currentInnings.nonStrikerId, 'A3');
    });

    test('custom balls per over control over completion and bowler figures',
        () {
      final rules = ScoringRules(
        format: CricketFormat.custom,
        inningsPerSide: 1,
        oversPerInnings: 1,
        ballsPerOver: 4,
      );
      var state = _newMatch(rules: rules);
      for (var i = 0; i < 4; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }

      expect(state.innings.first.validBalls, 4);
      expect(state.innings.first.bowlers['B1']!.oversText(4), '1.0');
      expect(state.currentInnings.number, 2);
    });

    test('configured maximum overs per bowler is enforced', () {
      final rules = ScoringRules(
        format: CricketFormat.custom,
        inningsPerSide: 1,
        oversPerInnings: 3,
        ballsPerOver: 4,
        maxOversPerBowler: 1,
      );
      var state = _newMatch(rules: rules);
      for (var i = 0; i < 4; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        );
      }
      for (var i = 0; i < 4; i++) {
        state = ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B2'),
        );
      }
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(bowlerId: 'B1'),
        ),
        throwsA(isA<ScoringException>()),
      );
    });

    test('delivery penalty runs credit both sides without charging bowler', () {
      final state = ScoringEngine.recordDelivery(
        _newMatch(),
        const DeliveryInput(
          bowlerId: 'B1',
          runOrigin: RunOrigin.none,
          penaltyRunsToBatting: 5,
          penaltyRunsToFielding: 5,
        ),
      );

      expect(state.currentInnings.runs, 5);
      expect(state.currentInnings.extras.penalty, 5);
      expect(state.totalForTeam('B'), 5);
      expect(state.currentInnings.bowlers['B1']!.runsConceded, 0);
    });

    test('boundary assessments reject an invalid six and invalid four', () {
      final state = _newMatch();
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(
            bowlerId: 'B1',
            boundary: BoundaryAssessment(
              kind: BoundaryKind.six,
              struckByBat: false,
              firstGroundedInsideBoundary: true,
            ),
            runOrigin: RunOrigin.bye,
          ),
        ),
        throwsA(isA<ScoringException>()),
      );
      expect(
        () => ScoringEngine.recordDelivery(
          state,
          const DeliveryInput(
            bowlerId: 'B1',
            boundary: BoundaryAssessment(
              kind: BoundaryKind.four,
              struckByBat: true,
              firstGroundedInsideBoundary: false,
            ),
          ),
        ),
        throwsA(isA<ScoringException>()),
      );
      expect(state.history, isEmpty);
    });
  });
}

MatchState _newMatch({
  ScoringRules? rules,
  int overs = 2,
  List<String>? inningsOrder,
  Map<int, int> targetOverridesByInnings = const {},
}) {
  final configuredRules = rules ??
      ScoringRules(
        format: CricketFormat.custom,
        inningsPerSide: 1,
        oversPerInnings: overs,
      );
  return ScoringEngine.startMatch(
    MatchConfiguration(
      teamAId: 'A',
      teamBId: 'B',
      inningsOrder: inningsOrder ?? const ['A', 'B'],
      playerLineups: {
        'A': [for (var i = 1; i <= 12; i++) 'A$i'],
        'B': [for (var i = 1; i <= 12; i++) 'B$i'],
      },
      targetOverridesByInnings: targetOverridesByInnings,
      rules: configuredRules,
    ),
  );
}

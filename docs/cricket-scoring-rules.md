# Cricket Scoring Engine: Rule Sources

The domain engine is UI- and storage-independent. It applies the scoring rules to a scorekeeper's adjudicated event; it does not infer umpire decisions from ball-tracking data.

## Official sources

- MCC, *Laws of Cricket*, 2017 Code, fourth edition (2026): [MCC Laws portal](https://www.lords.org/mcc/the-laws-of-cricket) and [all Laws](https://lawsofcricket.lords.org/laws-of-cricket/all-laws).
- MCC Laws 17-23: [The over](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/the-over), [Scoring runs](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/scoring-runs), [Boundaries](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/boundaries), [No ball](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/no-ball), [Wide ball](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/wide-ball), and [Bye and leg bye](https://lawsofcricket.lords.org/laws-of-cricket/the-over-scoring-runs-dead-ball-and-extras/bye-and-leg-bye).
- MCC Laws 13-16: [Innings](https://lawsofcricket.lords.org/laws-of-cricket/innings-and-results/innings), [Declaration and forfeiture](https://lawsofcricket.lords.org/laws-of-cricket/innings-and-results/declaration-and-forfeiture), and [The result](https://lawsofcricket.lords.org/laws-of-cricket/innings-and-results/the-result).
- ICC, [Men's Playing Conditions](https://www.icc-cricket.com/about/cricket/rules-and-regulations/playing-conditions), including the October 2026 [Test](https://images.icc-cricket.com/image/upload/prd/a8114zro5tkioifz0jqg.pdf), [ODI](https://images.icc-cricket.com/image/upload/prd/bxkzkcyvfn6tvi70zh0w.pdf), and [T20I](https://images.icc-cricket.com/image/upload/prd/bsxcho7ufe2pjban0wjp.pdf) conditions.

ICC Playing Conditions apply where they vary the MCC Laws for a competition. The exact competition document and its amendments remain authoritative; the format factory is a configurable starting profile, not a substitute for those regulations.

## Rule decisions implemented

| Engine behavior | Rule reference |
| --- | --- |
| An over completes only after the configured number of valid balls. No-balls, wides, and deliveries dead before the striker has an opportunity do not count as valid balls. A bowler cannot bowl consecutive overs; a change during an over requires an explicit incapacity/suspension reason. | MCC Laws 17.1, 17.3, 17.6-17.8 |
| A No-ball adds the configured penalty, overrides a Wide call, is not a valid ball, and permits only the dismissals listed in Law 21.17. Runs off the bat are batter runs; other runs are categorized as Byes or Leg-byes. | MCC Laws 18.10, 21.12, 21.14-21.17 |
| A Wide adds its penalty and any completed runs/boundary allowance as Wide extras, is not a valid ball, and permits only Hit wicket, Obstructing the field, Run out, or Stumped. | MCC Laws 18.10, 22.6-22.9 |
| Byes and Leg-byes are not charged to the bowler. A Leg-bye requires the umpire's adjudication that the striker attempted to play or avoid the ball; when that is false, the run input is disallowed. A No-ball penalty remains separate from any Bye/Leg-bye runs. | MCC Laws 18.10, 21.15, 23.1-23.3 |
| On Run out, only runs completed before the wicket is fairly broken score; the crossing state at that instant determines the surviving batter's end. For other dismissals, the `runsDisallowed` fact carries the applicable Law 18 ruling. | MCC Laws 18.8, 18.11-18.13, 38 |
| A normal boundary scores the greater of the allowance or completed runs plus a run in progress if the batters had crossed. An overthrow/wilful act uses the runs completed at the throw plus a crossed run and the boundary allowance. A six requires a bat hit and first grounding beyond the boundary. | MCC Laws 19.6-19.8 |
| A batter's 4s/6s counters count hit boundary events (not the running total that may replace a boundary allowance under Law 19.7.3). Overthrow boundaries are not hit-boundary counters. | Scorebook convention layered on MCC Laws 19.7-19.8 |
| Team penalty runs are separate from bowler-conceded runs. Bowler runs conceded include batter runs, No-ball penalties, and Wide runs; the engine stores No-ball deliveries and No-ball runs separately. Wickets are credited only for the configured bowler-credit dismissal set. Maidens use runs charged to the bowler, so Byes/Leg-byes do not by themselves prevent a maiden. | MCC Laws 18.6, 18.10; ICC Playing Conditions scorekeeping provisions |
| Innings end on all-out, no available batter, configured overs, declaration, forfeiture, or time expiry. A final innings target is the opposing match total less the batting side's prior total plus one; an explicit per-innings target override can carry a competition-issued revised target. Once the target is reached, a later same-delivery Run out is not included in the result. | MCC Laws 13.3, 15.1-15.3, 16.1-16.7 |
| ODI/T20 profiles enable the no-ball free-hit behavior; a Wide or dead-before-opportunity event does not consume a pending free hit. Test and custom rules can override this. | ICC ODI/T20I Playing Conditions, Free Hit provisions; `ScoringRules` configuration |

## Adjudicated input contract

`DeliveryInput` is a final scoring decision, not a raw sensor observation. The caller must provide whether a No-ball/Wide was called, whether a Leg-bye was allowed, runs completed, whether batters crossed at a run-out/dead-ball boundary, and the boundary/overthrow assessment. These are umpire judgments under Laws 18-23. The engine rejects contradictory combinations instead of guessing.

For declarations and forfeitures, the caller must use the corresponding innings-ending action. For a competition-adjusted target (including DLS), pass the official target in `targetOverridesByInnings`; this package does not implement the DLS Professional resource calculation. Likewise, Super Over/tie-break procedures are represented by a new configured innings order rather than inferred from format alone.

## Configurable format profile

`ScoringRules.forFormat` provides defaults for Test, ODI, and T20 (innings count, quota, free hit, and bowler quota) while allowing overrides. `ScoringRules` also accepts custom balls per over, innings/wicket limits, boundary allowances, penalty values, legal-dismissal sets, and bowler limits. Competition-specific playing conditions should override these values explicitly.
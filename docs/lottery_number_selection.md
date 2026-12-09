# Lottery number selection

This document describes the unified number selector used by the existing
machine-pick action in the betting simulator. The UI action remains a single
machine-pick action. The selector combines the existing balanced random
sampler, the interval and gap rules from the first reference article, and the
multi-factor historical analysis from the second reference article.

The selector is a way to produce one plausible, varied ticket when choosing
numbers is difficult. Historical statistics describe past draws and do not
change the odds of a valid ticket in a fair, independent draw.

## Code locations

- `lib/utils/lottery_number_selector.dart` contains the normalized draw type
  and the pure candidate-generation and scoring logic.
- `lib/services/lottery_number_history_service.dart` reads the existing local
  lottery repositories and converts their draw models to the normalized type.
- `lib/screens/betting_simulator_screen.dart` loads history for the active
  lottery and passes each single or batch machine pick through the selector.
- `lib/models/lottery_simulation.dart` contains the existing ticket model and
  the game-specific ticket rules.

## Entry points and parameters

`LotteryNumberSelector.generateTicket` is the single selector entry point. It
accepts the lottery, normalized history, a `Random` instance, and the active
Happy Eight play count. It also accepts these parameters:

| Parameter | Default | Purpose |
| --- | ---: | --- |
| `analysisPeriods` | 100 | Maximum recent draws used by the selector |
| `omissionPeriods` | 50 | Recent draws used to score omission length |
| `trendPeriods` | 30 | Recent draws used for the short-window trend |
| `candidateCount` | 128 | Candidate sets scored for each number area |
| `shortlistSize` | 12 | Number of highest-scoring candidates eligible for random selection |
| `excludedSpanCount` | 2 | Number of high-combination-count spans receiving the reference article's exclusion penalty |

`LotteryNumberHistoryService.loadRecent` has a `periods` parameter with a
default of 100. The simulator currently uses that default. The history service
reads already-synced local records. The 10 draws shown in the simulator remain
a display limit and do not set the analysis history size. If fewer records are
available locally, the selector uses the available valid records. If there
are no valid records, it falls back to `SimulationTicket.random`.

All period and candidate parameters can be changed at the call site without
adding a settings control to the simulator.

## Unified selection flow

1. Read the active lottery's most recent valid draws from its existing Hive
   repository.
2. Generate candidates using the existing `simulationHeuristicSample` for
   unordered combinations. Position-based games generate each digit in its
   actual position and allow repeated digits.
3. Score each candidate from three components. The current sampler's number
   shape score, the interval and gap score, and the multi-factor historical
   score receive equal top-level weight.
4. Select randomly from the highest-scoring shortlist. Repeated calls can
   return different valid tickets.
5. Convert the selected numbers into the existing `SimulationTicket`,
   including Happy Eight play count and supported dan-tuo fields.

For each number area, the multi-factor historical score keeps the reference
article's weights:

```text
30% frequency + 25% omission + 25% trend + 10% sum + 10% zone distribution
```

The trend component is the average of recent-rate change, linear-regression
slope, and a smoothed transition-probability score. Hot and cold numbers are
therefore signals inside one score, rather than separate user choices.

## Statistical definitions

### Frequency

For combination draws, the expected inclusion rate for one number is the
number drawn in that area divided by the size of its number pool. For a
position, the expected rate is one divided by the digit pool size. Observed
rates are standardized against the corresponding binomial standard error and
mapped to a bounded score.

### Omission

Omission is the number of most recent draws since a number last appeared,
capped by `omissionPeriods`. If it did not occur in that window, the score
uses the full capped omission length. The score compares omission length with
the theoretical average waiting time implied by the area's draw rate.

### Recent trend and linear regression

The recent-rate feature compares the last `trendPeriods` with the full
`analysisPeriods` sample. Linear regression uses a 0/1 appearance series in
chronological order. Position games fit a separate series for each position.
The regression slope contributes a bounded trend score. Regression is a
description of the sampled history and is not treated as a causal forecast.

### Markov transition feature

Transition scoring uses consecutive historical draws and Laplace smoothing.
For combination areas, it measures whether a candidate number tended to
appear after historical draws overlapping the latest draw. For position
games, it measures transitions from the latest value at the same position.
Smoothing prevents unseen transitions from receiving an infinite penalty.

### Sum and normal approximation

The sum score compares a candidate's area sum with the recent empirical sum
distribution. It scales the historical mean and standard deviation to the
candidate's pick count, then scores closeness with `exp(-z²/2)`. The scale is
the candidate pick count divided by the historical draw count. The standard
deviation uses the larger of the scaled empirical deviation and the theoretical
deviation. The theoretical variance includes a finite-population correction
for combinations and the with-replacement variance for positional digits.
Primary and secondary areas are scored separately.

### Zone distribution

Combination pools are divided into two or three equal numeric zones. The
candidate is scored by its deviation from the allocation expected from the
candidate size and each zone's share of the pool. Position-based digit games
do not use numeric-zone scoring.

## Interval and gap logic

For combination areas, the latest draw is sorted and its largest internal gap
defines a closed interval from the two gap endpoints. Historical consecutive
draw pairs estimate how many candidate numbers fall in a similar interval.
When no pairs exist, the expected occupancy is calculated from the interval
width and candidate size.

Candidate spacing also reuses the first article's three gap observations.
Thresholds are scaled by the number-pool size, and the number of gaps checked
is scaled to the candidate size. The checks reduce the interval score when a
candidate has many unusually long or unusually short gaps.

The article's span rule identifies the most common combinatorial span values.
The implementation gives those spans a substantial score penalty through
`excludedSpanCount`, with a default of two values. This reproduces the
reference's exclusion preference. The span count is a count of possible
combinations, not evidence that a particular span is less likely in a fair
draw. This penalty is documented so it can be changed directly at the call
site.

For digit games, sorted-number spans do not apply. Their interval component
scores the candidate's adjacent-position difference profile against recent
draws instead.

## Existing balanced-random component

The existing sampler continues to generate unordered combination candidates.
Its shape score also contributes through odd/even balance, lower/upper
balance, consecutive pairs, and repeated final digits. Positional games keep
their valid digit order and repetition rules. Their interval component compares
adjacent-position differences with recent draws and does not penalize repeats.

## Lottery-specific history mapping

| Game | Primary area | Secondary area | Special handling |
| --- | --- | --- | --- |
| Super Lotto | 5 of 1–35 | 2 of 1–12 | Supports the existing front and back dan-tuo modes |
| Seven Star | Six ordered digits, 0–9 | One digit, 0–14 | Position-specific scoring and repeated digits |
| Seven Digits | Seven ordered digits, 0–9 | None | Position-specific scoring and repeated digits |
| Double Color Ball | 6 of 1–33 | 1 of 1–16 | Supports the existing front dan-tuo mode |
| Happy Eight | Selected play count, 1–80 | None | Draw history contains 20 numbers; ticket count follows the active play |
| Seven Lotto | 7 of 1–30 | No separately selected secondary number | Draw history includes the special result from 1–30 for prize matching |

Combination areas are validated for range, expected draw count, and uniqueness.
Digit-game areas retain order and validate each position's range. Seven Lotto
history retains its special result for historical analysis and prize matching,
while a ticket selects only the seven basic numbers.

## Extension guidance

The machine-pick button calls the unified selector directly. To change the
default period or scoring behavior, update the named arguments at the
`generateTicket` call in `betting_simulator_screen.dart`. To add another
selection strategy later, add it behind the selector's internal scoring or
candidate-generation code and keep the same ticket and history contracts. No
page-level strategy switch is part of this implementation.

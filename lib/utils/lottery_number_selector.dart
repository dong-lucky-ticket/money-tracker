import 'dart:isolate';
import 'dart:math';

import '../models/lottery_simulation.dart';

/// Normalized draw data used by the number selector.
///
/// [primary] and [secondary] preserve draw order for digit games. Combination
/// games may store their numbers in ascending order.
class LotteryDrawSample {
  final String issue;
  final List<int> primary;
  final List<int> secondary;

  LotteryDrawSample({
    required this.issue,
    required List<int> primary,
    List<int> secondary = const [],
  })  : primary = List.unmodifiable(primary),
        secondary = List.unmodifiable(secondary);
}

/// Builds one ticket by blending the existing shape sampler, interval rules,
/// and a multi-factor historical score.
class LotteryNumberSelector {
  static const int defaultAnalysisPeriods = 100;
  static const int defaultOmissionPeriods = 50;
  static const int defaultTrendPeriods = 30;
  static const int defaultCandidateCount = 128;
  static const int defaultShortlistSize = 12;
  static const int defaultExcludedSpanCount = 2;

  const LotteryNumberSelector();

  Future<List<SimulationTicket>> generateTicketsInBackground({
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required int randomSeed,
    int count = 1,
    int happyEightCount = 10,
    int analysisPeriods = defaultAnalysisPeriods,
    int omissionPeriods = defaultOmissionPeriods,
    int trendPeriods = defaultTrendPeriods,
    int candidateCount = defaultCandidateCount,
    int shortlistSize = defaultShortlistSize,
    int excludedSpanCount = defaultExcludedSpanCount,
    bool primaryDanTuo = false,
    bool secondaryDanTuo = false,
  }) {
    final request = _TicketGenerationRequest(
      lottery: lottery,
      history: history,
      randomSeed: randomSeed,
      count: count,
      happyEightCount: happyEightCount,
      analysisPeriods: analysisPeriods,
      omissionPeriods: omissionPeriods,
      trendPeriods: trendPeriods,
      candidateCount: candidateCount,
      shortlistSize: shortlistSize,
      excludedSpanCount: excludedSpanCount,
      primaryDanTuo: primaryDanTuo,
      secondaryDanTuo: secondaryDanTuo,
    );
    return Isolate.run(() => _generateTicketsInIsolate(request));
  }

  static List<SimulationTicket> _generateTicketsInIsolate(
    _TicketGenerationRequest request,
  ) =>
      const LotteryNumberSelector().generateTickets(
        lottery: request.lottery,
        history: request.history,
        random: Random(request.randomSeed),
        count: request.count,
        happyEightCount: request.happyEightCount,
        analysisPeriods: request.analysisPeriods,
        omissionPeriods: request.omissionPeriods,
        trendPeriods: request.trendPeriods,
        candidateCount: request.candidateCount,
        shortlistSize: request.shortlistSize,
        excludedSpanCount: request.excludedSpanCount,
        primaryDanTuo: request.primaryDanTuo,
        secondaryDanTuo: request.secondaryDanTuo,
      );

  List<SimulationTicket> generateTickets({
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required Random random,
    int count = 1,
    int happyEightCount = 10,
    int analysisPeriods = defaultAnalysisPeriods,
    int omissionPeriods = defaultOmissionPeriods,
    int trendPeriods = defaultTrendPeriods,
    int candidateCount = defaultCandidateCount,
    int shortlistSize = defaultShortlistSize,
    int excludedSpanCount = defaultExcludedSpanCount,
    bool primaryDanTuo = false,
    bool secondaryDanTuo = false,
  }) {
    if (count < 0) throw ArgumentError.value(count, 'count');
    if (count == 0) return const [];
    if (analysisPeriods <= 0 || omissionPeriods <= 0 || trendPeriods <= 0) {
      throw ArgumentError(
          'Analysis, omission, and trend periods must be positive.');
    }
    if (candidateCount <= 0 || shortlistSize <= 0) {
      throw ArgumentError('Candidate and shortlist counts must be positive.');
    }
    if (lottery == SimulationLottery.happyEight &&
        (happyEightCount < 1 || happyEightCount > 10)) {
      throw ArgumentError.value(happyEightCount, 'happyEightCount');
    }
    if (secondaryDanTuo && lottery != SimulationLottery.superLotto) {
      throw ArgumentError(
          'Secondary dan-tuo is only supported by Super Lotto.');
    }

    final recentHistory = history.take(analysisPeriods).toList();
    if (recentHistory.isEmpty) {
      return List.generate(count, (_) {
        if ((primaryDanTuo || secondaryDanTuo) &&
            (lottery == SimulationLottery.superLotto ||
                lottery == SimulationLottery.doubleColorBall)) {
          return SimulationTicket.danTuoRandom(
            lottery,
            random,
            front: primaryDanTuo,
            back: secondaryDanTuo,
          );
        }
        return SimulationTicket.random(lottery, random,
            happyEightCount: happyEightCount);
      });
    }

    final cache = _SelectionCache();
    return List.generate(
      count,
      (_) => _generateTicket(
        lottery: lottery,
        history: recentHistory,
        random: random,
        happyEightCount: happyEightCount,
        candidateCount: candidateCount,
        shortlistSize: shortlistSize,
        excludedSpanCount: excludedSpanCount,
        omissionPeriods: omissionPeriods,
        trendPeriods: trendPeriods,
        primaryDanTuo: primaryDanTuo,
        secondaryDanTuo: secondaryDanTuo,
        cache: cache,
      ),
    );
  }

  SimulationTicket generateTicket({
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required Random random,
    int happyEightCount = 10,
    int analysisPeriods = defaultAnalysisPeriods,
    int omissionPeriods = defaultOmissionPeriods,
    int trendPeriods = defaultTrendPeriods,
    int candidateCount = defaultCandidateCount,
    int shortlistSize = defaultShortlistSize,
    int excludedSpanCount = defaultExcludedSpanCount,
    bool primaryDanTuo = false,
    bool secondaryDanTuo = false,
  }) =>
      generateTickets(
        lottery: lottery,
        history: history,
        random: random,
        count: 1,
        happyEightCount: happyEightCount,
        analysisPeriods: analysisPeriods,
        omissionPeriods: omissionPeriods,
        trendPeriods: trendPeriods,
        candidateCount: candidateCount,
        shortlistSize: shortlistSize,
        excludedSpanCount: excludedSpanCount,
        primaryDanTuo: primaryDanTuo,
        secondaryDanTuo: secondaryDanTuo,
      ).single;

  SimulationTicket _generateTicket({
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required Random random,
    required int happyEightCount,
    required int candidateCount,
    required int shortlistSize,
    required int excludedSpanCount,
    required int omissionPeriods,
    required int trendPeriods,
    required bool primaryDanTuo,
    required bool secondaryDanTuo,
    required _SelectionCache cache,
  }) {
    final positional = _isPositionalLottery(lottery);
    final primaryCount =
        _primaryPickCount(lottery, happyEightCount) + (primaryDanTuo ? 1 : 0);
    final secondaryCount = lottery.secondaryCount + (secondaryDanTuo ? 1 : 0);
    final primary = _selectGroup(
      lottery: lottery,
      history: history,
      random: random,
      secondary: false,
      pickCount: primaryCount,
      positional: positional,
      candidateCount: candidateCount,
      shortlistSize: shortlistSize,
      excludedSpanCount: excludedSpanCount,
      omissionPeriods: omissionPeriods,
      trendPeriods: trendPeriods,
      cache: cache,
    );
    final secondary = lottery == SimulationLottery.sevenDigits
        ? const <int>[]
        : _selectGroup(
            lottery: lottery,
            history: history,
            random: random,
            secondary: true,
            pickCount: secondaryCount,
            positional: lottery == SimulationLottery.sevenStar,
            candidateCount: candidateCount,
            shortlistSize: shortlistSize,
            excludedSpanCount: excludedSpanCount,
            omissionPeriods: omissionPeriods,
            trendPeriods: trendPeriods,
            cache: cache,
          );

    final primaryDan = <int>[];
    final primaryTuo = <int>[];
    final secondaryDan = <int>[];
    final secondaryTuo = <int>[];
    var regularPrimary = primary;
    var regularSecondary = secondary;

    if (primaryDanTuo) {
      final shuffled = List<int>.of(primary)..shuffle(random);
      final danCount = 1 + random.nextInt(lottery.primaryCount - 1);
      primaryDan.addAll(shuffled.take(danCount));
      primaryTuo.addAll(shuffled.skip(danCount));
      regularPrimary = const [];
    }
    if (secondaryDanTuo) {
      final shuffled = List<int>.of(secondary)..shuffle(random);
      secondaryDan.add(shuffled.first);
      secondaryTuo.addAll(shuffled.skip(1));
      regularSecondary = const [];
    }

    return SimulationTicket(
      lottery: lottery,
      primary: primaryDanTuo ? [...primaryDan, ...primaryTuo] : regularPrimary,
      secondary: secondaryDanTuo
          ? [...secondaryDan, ...secondaryTuo]
          : regularSecondary,
      happyEightCount: happyEightCount,
      primaryDan: primaryDan,
      primaryTuo: primaryTuo,
      secondaryDan: secondaryDan,
      secondaryTuo: secondaryTuo,
    );
  }

  List<int> _selectGroup({
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required Random random,
    required bool secondary,
    required int pickCount,
    required bool positional,
    required int candidateCount,
    required int shortlistSize,
    required int excludedSpanCount,
    required int omissionPeriods,
    required int trendPeriods,
    required _SelectionCache cache,
  }) {
    final maxNumber = _groupMax(lottery, secondary);
    final minNumber = positional ? 0 : 1;
    if (pickCount <= 0 || maxNumber < minNumber) return const [];

    final candidates = <String, List<int>>{};
    for (var index = 0; index < candidateCount; index++) {
      final candidate = positional
          ? List<int>.generate(
              pickCount,
              (_) => random.nextInt(maxNumber - minNumber + 1) + minNumber,
            )
          : simulationHeuristicSample(
              max: maxNumber,
              count: pickCount,
              random: random,
            );
      final key = candidate.join(',');
      candidates.putIfAbsent(key, () => candidate);
    }

    final scored = candidates.values
        .map((numbers) => _ScoredCandidate(
              numbers,
              _combinedScore(
                numbers: numbers,
                lottery: lottery,
                history: history,
                secondary: secondary,
                positional: positional,
                excludedSpanCount: excludedSpanCount,
                omissionPeriods: omissionPeriods,
                trendPeriods: trendPeriods,
                cache: cache,
              ),
            ))
        .toList()
      ..sort((left, right) => right.score.compareTo(left.score));

    final shortlist = scored.take(min(shortlistSize, scored.length)).toList();
    final selected = shortlist[random.nextInt(shortlist.length)].numbers;
    return positional ? selected : (List<int>.of(selected)..sort());
  }

  double _combinedScore({
    required List<int> numbers,
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required bool secondary,
    required bool positional,
    required int excludedSpanCount,
    required int omissionPeriods,
    required int trendPeriods,
    required _SelectionCache cache,
  }) {
    final legacyShape =
        _legacyShapeScore(numbers, lottery, secondary, positional);
    final interval = positional
        ? _positionDifferenceScore(numbers, history, secondary, cache)
        : _intervalScore(
            numbers: numbers,
            lottery: lottery,
            history: history,
            secondary: secondary,
            excludedSpanCount: excludedSpanCount,
            cache: cache,
          );
    final statistical = _multiFactorScore(
      numbers: numbers,
      lottery: lottery,
      history: history,
      secondary: secondary,
      positional: positional,
      omissionPeriods: omissionPeriods,
      trendPeriods: trendPeriods,
      cache: cache,
    );

    // Equal top-level blend retains a visible contribution from each source.
    return (legacyShape + interval + statistical) / 3;
  }

  double _multiFactorScore({
    required List<int> numbers,
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required bool secondary,
    required bool positional,
    required int omissionPeriods,
    required int trendPeriods,
    required _SelectionCache cache,
  }) {
    final numberScore = numbers.indexed.map((entry) {
      final position = positional ? entry.$1 : null;
      final key =
          '$secondary:${entry.$2}:$position:$omissionPeriods:$trendPeriods';
      return cache.numberScores.putIfAbsent(
        key,
        () => _numberScore(
          number: entry.$2,
          position: position,
          lottery: lottery,
          history: history,
          secondary: secondary,
          omissionPeriods: omissionPeriods,
          trendPeriods: trendPeriods,
          cache: cache,
        ),
      );
    }).toList();
    final frequency = _mean(numberScore.map((score) => score.frequency));
    final omission = _mean(numberScore.map((score) => score.omission));
    final trend = _mean(numberScore.map((score) => score.trend));
    final sumFit =
        _sumFit(numbers, lottery, history, secondary, positional, cache);
    final zoneFit = positional
        ? 0.5
        : _zoneFit(numbers, lottery, history, secondary, cache);

    // Original article's multi-factor weights. Trend is decomposed into
    // recent-rate change, linear regression, and Markov transition signals.
    return .30 * frequency +
        .25 * omission +
        .25 * trend +
        .10 * sumFit +
        .10 * zoneFit;
  }

  _NumberScore _numberScore({
    required int number,
    required int? position,
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required bool secondary,
    required int omissionPeriods,
    required int trendPeriods,
    required _SelectionCache cache,
  }) {
    final population =
        _groupMax(lottery, secondary) + (_isPositionalLottery(lottery) ? 1 : 0);
    final expectedPerDraw = position != null
        ? 1 / population
        : _drawPickCount(lottery, secondary) / population;
    var hits = 0;
    final omissionWindow = min(omissionPeriods, history.length);
    var omitted = omissionWindow;
    final chronological =
        cache.chronologicalHistory ??= history.reversed.toList();
    final recentWindow = min(trendPeriods, history.length);
    var recentHits = 0;
    var transitionHits = 0;
    var transitionTrials = 0;

    for (var index = 0; index < history.length; index++) {
      final values = _valuesFor(history[index], secondary);
      final contains = position == null
          ? values.contains(number)
          : position < values.length && values[position] == number;
      if (contains) {
        hits++;
        if (index < omissionWindow && omitted == omissionWindow) {
          omitted = index;
        }
        if (index < recentWindow) recentHits++;
      }
    }

    final lastValues = _valuesFor(history.first, secondary);
    for (var index = 1; index < chronological.length; index++) {
      final earlier = _valuesFor(chronological[index - 1], secondary);
      final later = _valuesFor(chronological[index], secondary);
      if (position == null) {
        if (!earlier.any(lastValues.contains)) continue;
        transitionTrials++;
        if (later.contains(number)) transitionHits++;
      } else if (position < earlier.length &&
          position < lastValues.length &&
          earlier[position] == lastValues[position]) {
        transitionTrials++;
        if (position < later.length && later[position] == number) {
          transitionHits++;
        }
      }
    }

    final frequency = _unitZScore(
      (hits / history.length - expectedPerDraw) /
          sqrt(max(.0001, expectedPerDraw * (1 - expectedPerDraw)) /
              history.length),
    );
    final expectedOmission = 1 / max(expectedPerDraw, .0001);
    final omissionScore = _unitZScore(
      (omitted - expectedOmission) / max(1, expectedOmission),
    );
    final recentRate = recentHits / recentWindow;
    final baseRate = hits / history.length;
    final recentTrend = _unitZScore(
      (recentRate - baseRate) /
          sqrt(max(.0001, baseRate * (1 - baseRate)) / recentWindow),
    );
    final regression = _regressionScore(
      number: number,
      position: position,
      history: chronological,
      secondary: secondary,
      expectedPerDraw: expectedPerDraw,
    );
    final transitionProbability = (transitionHits + 1) / (transitionTrials + 2);
    final transition = _unitZScore(
      (transitionProbability - expectedPerDraw) /
          sqrt(max(.0001, expectedPerDraw * (1 - expectedPerDraw))),
    );

    return _NumberScore(
      frequency: frequency,
      omission: omissionScore,
      trend: (recentTrend + regression + transition) / 3,
    );
  }

  double _regressionScore({
    required int number,
    required int? position,
    required List<LotteryDrawSample> history,
    required bool secondary,
    required double expectedPerDraw,
  }) {
    if (history.length < 3) return .5;
    final values = history.map((draw) {
      final group = _valuesFor(draw, secondary);
      if (position != null) {
        return position < group.length && group[position] == number ? 1.0 : 0.0;
      }
      return group.contains(number) ? 1.0 : 0.0;
    }).toList();
    final meanX = (values.length - 1) / 2;
    final meanY = _mean(values);
    var numerator = 0.0;
    var denominator = 0.0;
    for (var index = 0; index < values.length; index++) {
      final difference = index - meanX;
      numerator += difference * (values[index] - meanY);
      denominator += difference * difference;
    }
    if (denominator == 0) return .5;
    final slope = numerator / denominator;
    final scale = sqrt(max(.0001, expectedPerDraw * (1 - expectedPerDraw)) /
        max(1, values.length));
    return _unitZScore(slope * values.length / scale);
  }

  double _sumFit(
    List<int> numbers,
    SimulationLottery lottery,
    List<LotteryDrawSample> history,
    bool secondary,
    bool positional,
    _SelectionCache cache,
  ) {
    final historicalSums = cache.sumStats.putIfAbsent(secondary, () {
      final sums = history
          .map((draw) =>
              _valuesFor(draw, secondary).fold<int>(0, (a, b) => a + b))
          .toList();
      if (sums.length < 2) return const _HistoricalSumStats(0, 0, 0);
      final mean = _mean(sums);
      final variance =
          _mean(sums.map((value) => (value - mean) * (value - mean)));
      return _HistoricalSumStats(sums.length, mean, variance);
    });
    if (historicalSums.count < 2) return .5;
    final drawCount = _drawPickCount(lottery, secondary);
    final ticketCount = numbers.length;
    final maxValue = _groupMax(lottery, secondary);
    final poolSize = maxValue + (positional ? 1 : 0);
    final populationVariance = (poolSize * poolSize - 1) / 12;
    final averageNumber = positional ? (poolSize - 1) / 2 : (poolSize + 1) / 2;
    final theoreticalDrawMean = drawCount * averageNumber;
    final scale = ticketCount / max(1, drawCount);
    final expectedMean = ticketCount * averageNumber +
        (historicalSums.mean - theoreticalDrawMean) * scale;
    final theoreticalVariance = positional
        ? ticketCount * populationVariance
        : ticketCount *
            (maxValue - ticketCount) /
            max(1, maxValue - 1) *
            populationVariance;
    final standardDeviation = max(
      sqrt(max(0, historicalSums.variance)) * scale,
      sqrt(max(0, theoreticalVariance)),
    );
    if (standardDeviation == 0) return .5;
    final sum = numbers.fold<int>(0, (a, b) => a + b);
    final z = (sum - expectedMean) / standardDeviation;
    return exp(-.5 * z * z);
  }

  double _zoneFit(
    List<int> numbers,
    SimulationLottery lottery,
    List<LotteryDrawSample> history,
    bool secondary,
    _SelectionCache cache,
  ) {
    const minimum = 1;
    final maximum = _groupMax(lottery, secondary);
    final zoneCount = maximum <= 16 ? 2 : 3;
    final counts = List<int>.filled(zoneCount, 0);
    for (final number in numbers) {
      final zone = min(
          zoneCount - 1, ((number - minimum) * zoneCount / maximum).floor());
      counts[zone]++;
    }
    final historicalCounts = cache.zoneCounts.putIfAbsent(secondary, () {
      final counts = List<double>.filled(zoneCount, 0);
      for (final draw in history) {
        for (final number in _valuesFor(draw, secondary)) {
          final zone = min(zoneCount - 1,
              ((number - minimum) * zoneCount / maximum).floor());
          counts[zone]++;
        }
      }
      return counts;
    });
    final historicalDrawCount = _drawPickCount(lottery, secondary);
    final expected = historicalCounts
        .map((count) =>
            count / history.length * numbers.length / historicalDrawCount)
        .toList();
    final deviation = counts.asMap().entries.fold<double>(
        0, (total, entry) => total + (entry.value - expected[entry.key]).abs());
    return exp(-deviation / max(1, numbers.length));
  }

  double _legacyShapeScore(List<int> numbers, SimulationLottery lottery,
      bool secondary, bool positional) {
    if (numbers.length < 2) return .5;
    if (positional) return .5;
    final maximum = _groupMax(lottery, secondary);
    final target = numbers.length / 2;
    final odd = numbers.where((number) => number.isOdd).length;
    final lower = positional
        ? numbers.where((number) => number < maximum / 2).length
        : numbers.where((number) => number <= (maximum + 1) ~/ 2).length;
    var consecutive = 0;
    var repeatedTails = 0;
    final ordered = [...numbers]..sort();
    for (var index = 1; index < ordered.length; index++) {
      if (ordered[index] == ordered[index - 1] + 1) consecutive++;
    }
    repeatedTails = numbers.length - numbers.map((n) => n % 10).toSet().length;
    final imbalance = (odd - target).abs() / max(1, target) +
        (lower - target).abs() / max(1, target);
    final shapePenalty = imbalance * .4 +
        consecutive / max(1, numbers.length) * .35 +
        repeatedTails / max(1, numbers.length) * .25;
    return (1 - shapePenalty).clamp(0, 1).toDouble();
  }

  double _intervalScore({
    required List<int> numbers,
    required SimulationLottery lottery,
    required List<LotteryDrawSample> history,
    required bool secondary,
    required int excludedSpanCount,
    required _SelectionCache cache,
  }) {
    if (numbers.length < 2) return .5;
    final maxNumber = _groupMax(lottery, secondary);
    final sorted = [...numbers]..sort();
    final gaps = sorted
        .asMap()
        .entries
        .where((entry) => entry.key > 0)
        .map((entry) => entry.value - sorted[entry.key - 1])
        .toList();
    final span = sorted.last - sorted.first;
    final spanKey = '$maxNumber:${numbers.length}:$excludedSpanCount';
    final excludedSpans = cache.excludedSpans.putIfAbsent(
      spanKey,
      () => _mostCommonSpans(
        population: maxNumber,
        pickCount: numbers.length,
        excludedCount: excludedSpanCount,
      ),
    );
    final spanScore = excludedSpans.contains(span) ? .15 : 1.0;

    final intervalKey = '$secondary:${numbers.length}';
    final intervalTarget = cache.intervalTargets.putIfAbsent(
      intervalKey,
      () => _historicalIntervalOccupancy(
        history: history,
        secondary: secondary,
        candidateCount: numbers.length,
        lottery: lottery,
      ),
    );
    final latestRange = cache.latestGapRanges.putIfAbsent(secondary, () {
      final latest = [..._valuesFor(history.first, secondary)]..sort();
      if (latest.length < 2) return null;
      var largestGapIndex = 0;
      var largestGap = latest[1] - latest[0];
      for (var index = 2; index < latest.length; index++) {
        final gap = latest[index] - latest[index - 1];
        if (gap > largestGap) {
          largestGap = gap;
          largestGapIndex = index - 1;
        }
      }
      return _LatestGapRange(
        latest[largestGapIndex],
        latest[largestGapIndex + 1],
      );
    });
    if (latestRange == null) return spanScore;
    final rangeStart = latestRange.start;
    final rangeEnd = latestRange.end;
    final inRange =
        numbers.where((n) => n >= rangeStart && n <= rangeEnd).length;
    final gapWidth = rangeEnd - rangeStart + 1;
    final theoreticalTarget = numbers.length * gapWidth / maxNumber;
    final target = intervalTarget ?? theoreticalTarget;
    final intervalScore =
        exp(-.5 * pow((inRange - target) / sqrt(max(1, target)), 2));

    final scale = maxNumber / 33;
    final longCutoff = 10 * scale;
    final mediumCutoff = 6 * scale;
    final shortCutoff = 3 * scale;
    final intervalCount = gaps.length;
    final longLimit = max(1, (intervalCount * .4).ceil());
    final denseLimit = max(1, (intervalCount * .8).ceil());
    final violation = (gaps.where((gap) => gap > longCutoff).length >= longLimit
            ? 1
            : 0) +
        (gaps.where((gap) => gap > mediumCutoff).length >= denseLimit ? 1 : 0) +
        (gaps.where((gap) => gap < shortCutoff).length >= denseLimit ? 1 : 0);
    final gapPatternScore = 1 / (1 + violation);
    return (spanScore + intervalScore + gapPatternScore) / 3;
  }

  double? _historicalIntervalOccupancy({
    required List<LotteryDrawSample> history,
    required bool secondary,
    required int candidateCount,
    required SimulationLottery lottery,
  }) {
    if (history.length < 2) return null;
    final observed = <double>[];
    for (var index = 1; index < history.length; index++) {
      final previous = [..._valuesFor(history[index], secondary)]..sort();
      final next = _valuesFor(history[index - 1], secondary);
      if (previous.length < 2) continue;
      final differences = previous
          .asMap()
          .entries
          .where((entry) => entry.key > 0)
          .map((entry) => entry.value - previous[entry.key - 1])
          .toList();
      final gapIndex = differences.indexOf(differences.reduce(max));
      final start = previous[gapIndex];
      final end = previous[gapIndex + 1];
      final drawnCount = next.where((n) => n >= start && n <= end).length;
      final actualDrawCount = _drawPickCount(lottery, secondary);
      observed.add(drawnCount * candidateCount / max(1, actualDrawCount));
    }
    return observed.isEmpty ? null : _mean(observed);
  }

  double _positionDifferenceScore(
    List<int> numbers,
    List<LotteryDrawSample> history,
    bool secondary,
    _SelectionCache cache,
  ) {
    if (numbers.length < 2 || history.length < 2) return .5;
    final stats = cache.positionDifferenceStats.putIfAbsent(secondary, () {
      final historical = <double>[];
      for (final draw in history) {
        final values = _valuesFor(draw, secondary);
        for (var index = 1; index < values.length; index++) {
          historical.add((values[index] - values[index - 1]).abs().toDouble());
        }
      }
      if (historical.isEmpty) return const _PositionDifferenceStats(0, 0, 0);
      final target = _mean(historical);
      final deviation =
          sqrt(_mean(historical.map((value) => pow(value - target, 2))));
      return _PositionDifferenceStats(target, deviation, historical.length);
    });
    if (stats.sampleCount == 0) return .5;
    final candidateMean = _mean(numbers
        .asMap()
        .entries
        .where((entry) => entry.key > 0)
        .map((entry) =>
            (entry.value - numbers[entry.key - 1]).abs().toDouble()));
    return stats.deviation == 0
        ? (candidateMean == stats.target ? 1 : 0)
        : exp(-.5 * pow((candidateMean - stats.target) / stats.deviation, 2));
  }

  Set<int> _mostCommonSpans({
    required int population,
    required int pickCount,
    required int excludedCount,
  }) {
    if (pickCount < 2 || excludedCount <= 0) return const {};
    final counts = <MapEntry<int, double>>[];
    for (var span = pickCount - 1; span < population; span++) {
      final placements = population - span;
      counts.add(MapEntry(span, placements * _choose(span - 1, pickCount - 2)));
    }
    counts.sort((left, right) => right.value.compareTo(left.value));
    return counts.take(excludedCount).map((entry) => entry.key).toSet();
  }

  double _choose(int n, int k) {
    if (k < 0 || k > n) return 0;
    var result = 1.0;
    for (var index = 1; index <= k; index++) {
      result *= (n - index + 1) / index;
    }
    return result;
  }

  List<int> _valuesFor(LotteryDrawSample draw, bool secondary) =>
      secondary ? draw.secondary : draw.primary;

  int _groupMax(SimulationLottery lottery, bool secondary) {
    if (secondary) return lottery.secondaryMax;
    if (_isPositionalLottery(lottery)) return 9;
    return lottery.primaryMax;
  }

  int _drawPickCount(SimulationLottery lottery, bool secondary) {
    if (secondary) return lottery.secondaryCount;
    return switch (lottery) {
      SimulationLottery.happyEight => 20,
      SimulationLottery.sevenStar => 6,
      SimulationLottery.sevenDigits => 7,
      _ => lottery.primaryCount,
    };
  }

  int _primaryPickCount(SimulationLottery lottery, int happyEightCount) =>
      lottery == SimulationLottery.happyEight
          ? happyEightCount
          : lottery.primaryCount;

  bool _isPositionalLottery(SimulationLottery lottery) =>
      lottery == SimulationLottery.sevenStar ||
      lottery == SimulationLottery.sevenDigits;

  double _mean(Iterable<num> values) {
    final list = values.toList();
    if (list.isEmpty) return 0;
    return list.fold<double>(0, (sum, value) => sum + value.toDouble()) /
        list.length;
  }

  double _unitZScore(double value) =>
      (.5 + .5 * (value / (1 + value.abs()))).clamp(0, 1).toDouble();
}

class _NumberScore {
  final double frequency;
  final double omission;
  final double trend;

  const _NumberScore({
    required this.frequency,
    required this.omission,
    required this.trend,
  });
}

class _TicketGenerationRequest {
  final SimulationLottery lottery;
  final List<LotteryDrawSample> history;
  final int randomSeed;
  final int count;
  final int happyEightCount;
  final int analysisPeriods;
  final int omissionPeriods;
  final int trendPeriods;
  final int candidateCount;
  final int shortlistSize;
  final int excludedSpanCount;
  final bool primaryDanTuo;
  final bool secondaryDanTuo;

  const _TicketGenerationRequest({
    required this.lottery,
    required this.history,
    required this.randomSeed,
    required this.count,
    required this.happyEightCount,
    required this.analysisPeriods,
    required this.omissionPeriods,
    required this.trendPeriods,
    required this.candidateCount,
    required this.shortlistSize,
    required this.excludedSpanCount,
    required this.primaryDanTuo,
    required this.secondaryDanTuo,
  });
}

class _SelectionCache {
  final Map<String, _NumberScore> numberScores = {};
  final Map<String, double?> intervalTargets = {};
  final Map<String, Set<int>> excludedSpans = {};
  final Map<bool, _HistoricalSumStats> sumStats = {};
  final Map<bool, List<double>> zoneCounts = {};
  final Map<bool, _LatestGapRange?> latestGapRanges = {};
  final Map<bool, _PositionDifferenceStats> positionDifferenceStats = {};
  List<LotteryDrawSample>? chronologicalHistory;
}

class _LatestGapRange {
  final int start;
  final int end;

  const _LatestGapRange(this.start, this.end);
}

class _PositionDifferenceStats {
  final double target;
  final double deviation;
  final int sampleCount;

  const _PositionDifferenceStats(this.target, this.deviation, this.sampleCount);
}

class _HistoricalSumStats {
  final int count;
  final double mean;
  final double variance;

  const _HistoricalSumStats(this.count, this.mean, this.variance);
}

class _ScoredCandidate {
  final List<int> numbers;
  final double score;

  const _ScoredCandidate(this.numbers, this.score);
}

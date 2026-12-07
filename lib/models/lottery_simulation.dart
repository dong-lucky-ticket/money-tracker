import 'dart:math';

enum SimulationLottery {
  superLotto,
  sevenStar,
  sevenDigits,
  doubleColorBall,
  happyEight,
  qilecai,
}

extension SimulationLotteryInfo on SimulationLottery {
  String get label =>
      const ['体彩大乐透', '体彩七星彩', '体彩7位数', '福彩双色球', '福彩快乐8', '福彩七乐彩'][index];
  String get shortLabel =>
      const ['大乐透', '七星彩', '7位数', '双色球', '快乐8', '七乐彩'][index];
  int get primaryMax => const [35, 10, 10, 33, 80, 30][index];
  int get primaryCount => const [5, 6, 7, 6, 10, 7][index];
  int get secondaryMax => const [12, 14, 0, 16, 0, 0][index];
  int get secondaryCount => const [2, 1, 0, 1, 0, 0][index];
  String get primaryLabel {
    if (this == SimulationLottery.doubleColorBall) return '红球';
    if (this == SimulationLottery.happyEight) return '号码';
    if (this == SimulationLottery.sevenDigits) return '号码';
    if (this == SimulationLottery.qilecai) return '基本号码';
    return '前区';
  }

  String get secondaryLabel {
    if (this == SimulationLottery.doubleColorBall) return '蓝球';
    if (this == SimulationLottery.qilecai) return '特别号码';
    return '后区';
  }
}

int simulationCombinations(int n, int k) {
  if (n < k || k < 0) return 0;
  var result = 1;
  for (var i = 1; i <= k; i++) {
    result = result * (n - i + 1) ~/ i;
  }
  return result;
}

String happyEightPlayLabel(int count) =>
    '选${const ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十'][count - 1]}';

/// Randomly samples number sets that tend to have a balanced shape.
///
/// This is a presentation/selection preference only; it does not predict
/// draws or improve the probability of any individual valid combination.
List<int> simulationHeuristicSample({
  required int max,
  required int count,
  required Random random,
  bool allowDuplicates = false,
}) {
  if (max <= 0 || count <= 0) return const [];
  if (!allowDuplicates && count > max) {
    throw ArgumentError.value(count, 'count', 'must not exceed max');
  }

  List<int> candidate() {
    if (allowDuplicates) {
      return List<int>.generate(count, (_) => random.nextInt(max) + 1);
    }
    return (List<int>.generate(max, (index) => index + 1)..shuffle(random))
        .take(count)
        .toList();
  }

  double score(List<int> numbers) {
    final ordered = [...numbers]..sort();
    final oddCount = numbers.where((number) => number.isOdd).length;
    final lowBoundary = (max + 1) ~/ 2;
    final lowCount = numbers.where((number) => number <= lowBoundary).length;
    final targetHalf = count / 2;
    final targetSum = count * (max + 1) / 2;
    var consecutivePairs = 0;
    var repeatedTails = 0;
    for (var index = 1; index < ordered.length; index++) {
      if (ordered[index] == ordered[index - 1] + 1) consecutivePairs++;
    }
    final tails = <int>{};
    for (final number in numbers) {
      if (!tails.add(number % 10)) repeatedTails++;
    }
    final sum = numbers.fold<int>(0, (total, number) => total + number);
    final sumScale = max * count * .18;
    return (oddCount - targetHalf).abs() * 1.5 +
        (lowCount - targetHalf).abs() * 1.5 +
        (sum - targetSum).abs() / (sumScale == 0 ? 1 : sumScale) +
        consecutivePairs * .8 +
        repeatedTails * .25;
  }

  const candidateCount = 64;
  const shortlistSize = 8;
  final candidates = List.generate(candidateCount, (_) => candidate())
    ..sort((left, right) => score(left).compareTo(score(right)));
  final shortlistLength = min(shortlistSize, candidates.length);
  return List<int>.of(candidates[random.nextInt(shortlistLength)])..sort();
}

class SimulationTicket {
  final SimulationLottery lottery;
  final DateTime addedAt;
  final DateTime? updatedAt;
  final List<int> primary;
  final List<int> secondary;
  final List<int> primaryDan;
  final List<int> primaryTuo;
  final List<int> secondaryDan;
  final List<int> secondaryTuo;
  final int happyEightCount;

  SimulationTicket({
    required this.lottery,
    DateTime? addedAt,
    this.updatedAt,
    required List<int> primary,
    List<int> secondary = const [],
    this.happyEightCount = 10,
    List<int> primaryDan = const [],
    List<int> primaryTuo = const [],
    List<int> secondaryDan = const [],
    List<int> secondaryTuo = const [],
  })  : addedAt = addedAt ?? DateTime.now(),
        primaryDan = List.unmodifiable(_sortedNumbers(primaryDan)),
        primaryTuo = List.unmodifiable(_sortedNumbers(primaryTuo)),
        secondaryDan = List.unmodifiable(_sortedNumbers(secondaryDan)),
        secondaryTuo = List.unmodifiable(_sortedNumbers(secondaryTuo)),
        primary = List.unmodifiable(
            (primaryDan.isNotEmpty || primaryTuo.isNotEmpty)
                ? _unionNumbers(primaryDan, primaryTuo)
                : _normalizePrimary(lottery, primary, secondary)),
        secondary = List.unmodifiable(
            (secondaryDan.isNotEmpty || secondaryTuo.isNotEmpty)
                ? _unionNumbers(secondaryDan, secondaryTuo)
                : _normalizeSecondary(lottery, primary, secondary));

  bool get isPrimaryDanTuo => primaryDan.isNotEmpty || primaryTuo.isNotEmpty;
  bool get isSecondaryDanTuo =>
      secondaryDan.isNotEmpty || secondaryTuo.isNotEmpty;
  bool get isDanTuo => isPrimaryDanTuo || isSecondaryDanTuo;

  bool get isValid {
    if (lottery == SimulationLottery.sevenStar) {
      return primary.length == 6 &&
          primary.every((n) => n >= 0 && n <= 9) &&
          secondary.length == 1 &&
          secondary.single >= 0 &&
          secondary.single <= 14;
    }
    if (lottery == SimulationLottery.sevenDigits) {
      return primary.length == 7 &&
          primary.every((n) => n >= 0 && n <= 9) &&
          secondary.isEmpty;
    }
    if (isPrimaryDanTuo) {
      if (primaryDan.isEmpty ||
          primaryTuo.isEmpty ||
          primaryDan.length >= lottery.primaryCount ||
          primaryDan.toSet().length != primaryDan.length ||
          primaryTuo.toSet().length != primaryTuo.length ||
          primaryDan.toSet().intersection(primaryTuo.toSet()).isNotEmpty ||
          primaryDan.length + primaryTuo.length < lottery.primaryCount + 1) {
        return false;
      }
    }
    if (isSecondaryDanTuo) {
      if (lottery.secondaryCount < 2 ||
          secondaryDan.length != lottery.secondaryCount - 1 ||
          secondaryTuo.isEmpty ||
          secondaryDan.toSet().length != secondaryDan.length ||
          secondaryTuo.toSet().length != secondaryTuo.length ||
          secondaryDan.toSet().intersection(secondaryTuo.toSet()).isNotEmpty ||
          secondaryDan.length + secondaryTuo.length <
              lottery.secondaryCount + 1) {
        return false;
      }
    }
    if (primary.toSet().length != primary.length ||
        primary.any((n) => n < 1 || n > lottery.primaryMax)) return false;
    if (lottery == SimulationLottery.happyEight) {
      return happyEightCount >= 1 &&
          happyEightCount <= 10 &&
          primary.length >= happyEightCount &&
          secondary.isEmpty;
    }
    return primary.length >= lottery.primaryCount &&
        secondary.length >= lottery.secondaryCount &&
        secondary.toSet().length == secondary.length &&
        secondary.every((n) => n >= 1 && n <= lottery.secondaryMax);
  }

  int get lines {
    if (!isValid) return 0;
    if (lottery == SimulationLottery.sevenStar ||
        lottery == SimulationLottery.sevenDigits) return 1;
    final primaryLines = isPrimaryDanTuo
        ? simulationCombinations(
            primaryTuo.length, lottery.primaryCount - primaryDan.length)
        : lottery == SimulationLottery.happyEight
            ? simulationCombinations(primary.length, happyEightCount)
            : simulationCombinations(primary.length, lottery.primaryCount);
    final secondaryLines = isSecondaryDanTuo
        ? simulationCombinations(
            secondaryTuo.length, lottery.secondaryCount - secondaryDan.length)
        : simulationCombinations(secondary.length, lottery.secondaryCount);
    return primaryLines * secondaryLines;
  }

  String get playLabel {
    if (lottery == SimulationLottery.happyEight) {
      return '${happyEightPlayLabel(happyEightCount)}'
          '${primary.length > happyEightCount ? '复式' : ''}';
    }
    if (isDanTuo) return '胆拖';
    return lines > 1 ? '复式' : '单式';
  }

  SimulationTicket withTimestamps({DateTime? addedAt, DateTime? updatedAt}) =>
      SimulationTicket(
        lottery: lottery,
        addedAt: addedAt ?? this.addedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        primary: primary,
        secondary: secondary,
        happyEightCount: happyEightCount,
        primaryDan: primaryDan,
        primaryTuo: primaryTuo,
        secondaryDan: secondaryDan,
        secondaryTuo: secondaryTuo,
      );

  factory SimulationTicket.random(SimulationLottery lottery, Random random,
      {int happyEightCount = 10}) {
    return SimulationTicket(
      lottery: lottery,
      primary: lottery == SimulationLottery.sevenStar
          ? List<int>.generate(6, (_) => random.nextInt(10))
          : lottery == SimulationLottery.sevenDigits
              ? List<int>.generate(7, (_) => random.nextInt(10))
              : simulationHeuristicSample(
                  max: lottery.primaryMax,
                  count: lottery == SimulationLottery.happyEight
                      ? happyEightCount
                      : lottery.primaryCount,
                  random: random,
                ),
      secondary: lottery == SimulationLottery.sevenStar
          ? [random.nextInt(15)]
          : lottery == SimulationLottery.sevenDigits
              ? const []
              : simulationHeuristicSample(
                  max: lottery.secondaryMax,
                  count: lottery.secondaryCount,
                  random: random,
                ),
      happyEightCount: happyEightCount,
    );
  }

  /// Builds a random rule-compliant dan-tuo ticket. [front] enables a front
  /// (red/front-zone) dan-tuo with a total one above the basic front count;
  /// [back] enables a back-zone dan-tuo with the single back dan code plus two
  /// tuo codes.
  factory SimulationTicket.danTuoRandom(
    SimulationLottery lottery,
    Random random, {
    bool front = true,
    bool back = false,
  }) {
    final primaryPool = simulationHeuristicSample(
      max: lottery.primaryMax,
      count: front ? lottery.primaryCount + 1 : lottery.primaryCount,
      random: random,
    )..shuffle(random);
    final secondaryPool = simulationHeuristicSample(
      max: lottery.secondaryMax,
      count: back ? lottery.secondaryCount + 1 : lottery.secondaryCount,
      random: random,
    )..shuffle(random);

    List<int> dan = const [];
    List<int> tuo = const [];
    List<int> primary = const [];
    if (front) {
      final danCount = 1 + random.nextInt(lottery.primaryCount - 1);
      final tuoCount = (lottery.primaryCount + 1) - danCount;
      dan = primaryPool.take(danCount).toList();
      tuo = primaryPool.skip(danCount).take(tuoCount).toList();
    } else {
      primary = primaryPool.take(lottery.primaryCount).toList();
    }

    List<int> secondaryDan = const [];
    List<int> secondaryTuo = const [];
    List<int> secondary = const [];
    if (back) {
      final danCount = lottery.secondaryCount - 1;
      final tuoCount = (lottery.secondaryCount + 1) - danCount;
      secondaryDan = secondaryPool.take(danCount).toList();
      secondaryTuo = secondaryPool.skip(danCount).take(tuoCount).toList();
    } else {
      secondary = secondaryPool.take(lottery.secondaryCount).toList();
    }

    return SimulationTicket(
      lottery: lottery,
      primary: front ? [...dan, ...tuo] : primary,
      secondary: back ? [...secondaryDan, ...secondaryTuo] : secondary,
      primaryDan: dan,
      primaryTuo: tuo,
      secondaryDan: secondaryDan,
      secondaryTuo: secondaryTuo,
    );
  }

  Map<String, dynamic> toMap() => {
        'lottery': lottery.name,
        'addedAt': addedAt.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        'primary': primary,
        'secondary': secondary,
        'happyEightCount': happyEightCount,
        'primaryDan': primaryDan,
        'primaryTuo': primaryTuo,
        'secondaryDan': secondaryDan,
        'secondaryTuo': secondaryTuo,
      };

  factory SimulationTicket.fromMap(Map map) => SimulationTicket(
        lottery: SimulationLottery.values.byName(map['lottery'] as String),
        addedAt: map['addedAt'] is String
            ? DateTime.tryParse(map['addedAt'] as String)
            : null,
        updatedAt: map['updatedAt'] is String
            ? DateTime.tryParse(map['updatedAt'] as String)
            : null,
        primary: List<int>.from(map['primary'] as List),
        secondary: List<int>.from(map['secondary'] as List),
        happyEightCount: map['happyEightCount'] as int,
        primaryDan: map['primaryDan'] == null
            ? const []
            : List<int>.from(map['primaryDan'] as List),
        primaryTuo: map['primaryTuo'] == null
            ? const []
            : List<int>.from(map['primaryTuo'] as List),
        secondaryDan: map['secondaryDan'] == null
            ? const []
            : List<int>.from(map['secondaryDan'] as List),
        secondaryTuo: map['secondaryTuo'] == null
            ? const []
            : List<int>.from(map['secondaryTuo'] as List),
      );
}

List<int> _sortedNumbers(List<int> numbers) => List<int>.of(numbers)..sort();

List<int> _unionNumbers(List<int> first, List<int> second) =>
    ({...first, ...second}.toList()..sort());

List<int> _normalizePrimary(
    SimulationLottery lottery, List<int> primary, List<int> secondary) {
  if (lottery == SimulationLottery.sevenDigits) return List<int>.of(primary);
  if (lottery == SimulationLottery.sevenStar &&
      primary.length == 7 &&
      secondary.isEmpty) {
    return primary.take(6).toList();
  }
  return lottery == SimulationLottery.sevenStar
      ? List<int>.of(primary)
      : (List<int>.of(primary)..sort());
}

List<int> _normalizeSecondary(
    SimulationLottery lottery, List<int> primary, List<int> secondary) {
  if (lottery == SimulationLottery.sevenStar &&
      primary.length == 7 &&
      secondary.isEmpty) {
    return [primary.last];
  }
  return lottery == SimulationLottery.sevenStar
      ? List<int>.of(secondary)
      : (List<int>.of(secondary)..sort());
}

class SimulationRecord {
  final String id;
  final DateTime createdAt;
  final SimulationLottery lottery;
  final List<SimulationTicket> tickets;
  final int multiple;
  final bool additional;

  SimulationRecord({
    required this.id,
    required this.createdAt,
    required this.lottery,
    required List<SimulationTicket> tickets,
    required this.multiple,
    required this.additional,
  }) : tickets = List.unmodifiable(tickets);

  int get lines => tickets.fold(0, (sum, ticket) => sum + ticket.lines);
  int get amount =>
      lines *
      multiple *
      (additional && lottery == SimulationLottery.superLotto ? 3 : 2);

  Map<String, dynamic> toMap() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'lottery': lottery.name,
        'tickets': tickets.map((ticket) => ticket.toMap()).toList(),
        'multiple': multiple,
        'additional': additional,
      };

  factory SimulationRecord.fromMap(Map map) => SimulationRecord(
        id: map['id'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
        lottery: SimulationLottery.values.byName(map['lottery'] as String),
        tickets: (map['tickets'] as List)
            .map((ticket) => SimulationTicket.fromMap(ticket as Map))
            .toList(),
        multiple: map['multiple'] as int,
        additional: map['additional'] as bool,
      );
}

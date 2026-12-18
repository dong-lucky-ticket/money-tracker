import 'dart:math';

import '../models/lottery_simulation.dart';

/// Normalized draw data used by the simulator's recent-draw display.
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

class LotteryNumberSelector {
  static const int defaultRecentDrawCount = 10;

  const LotteryNumberSelector();

  SimulationTicket generateTicket({
    required SimulationLottery lottery,
    required Random random,
    int happyEightCount = 10,
    bool primaryDanTuo = false,
    bool secondaryDanTuo = false,
  }) {
    if (secondaryDanTuo && lottery != SimulationLottery.superLotto) {
      throw ArgumentError(
          'Secondary dan-tuo is only supported by Super Lotto.');
    }
    if (primaryDanTuo || secondaryDanTuo) {
      return SimulationTicket.danTuoRandom(
        lottery,
        random,
        front: primaryDanTuo,
        back: secondaryDanTuo,
      );
    }
    return SimulationTicket.random(
      lottery,
      random,
      happyEightCount: happyEightCount,
    );
  }

  List<SimulationTicket> generateTickets({
    required SimulationLottery lottery,
    required Random random,
    int count = 1,
    int happyEightCount = 10,
    bool primaryDanTuo = false,
    bool secondaryDanTuo = false,
  }) {
    if (count < 0) throw ArgumentError.value(count, 'count');
    if (count == 0) return const [];
    return List<SimulationTicket>.generate(
      count,
      (_) => generateTicket(
        lottery: lottery,
        random: random,
        happyEightCount: happyEightCount,
        primaryDanTuo: primaryDanTuo,
        secondaryDanTuo: secondaryDanTuo,
      ),
      growable: false,
    );
  }
}

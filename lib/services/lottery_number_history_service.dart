import '../models/lottery_simulation.dart';
import '../utils/lottery_number_selector.dart';
import 'double_color_ball_repository.dart';
import 'happy_eight_repository.dart';
import 'qilecai_repository.dart';
import 'seven_digits_repository.dart';
import 'seven_star_repository.dart';
import 'super_lotto_repository.dart';

/// Reads already-synced lottery history for the simulator's recent-draw display.
class LotteryNumberHistoryService {
  Future<List<LotteryDrawSample>> loadRecent({
    required SimulationLottery lottery,
    int periods = LotteryNumberSelector.defaultRecentDrawCount,
  }) async {
    if (periods <= 0) return const [];

    final samples = switch (lottery) {
      SimulationLottery.superLotto =>
        (await SuperLottoRepository().loadRecent(limit: periods))
            .map((draw) => LotteryDrawSample(
                  issue: draw.issue,
                  primary: _parseNumbers(draw.frontNumbers),
                  secondary: _parseNumbers(draw.backNumbers),
                )),
      SimulationLottery.doubleColorBall =>
        (await DoubleColorBallRepository().loadRecent(limit: periods))
            .map((draw) => LotteryDrawSample(
                  issue: draw.issue,
                  primary: _parseNumbers(draw.redNumbers),
                  secondary: _parseNumbers([draw.blueNumber]),
                )),
      SimulationLottery.sevenStar =>
        (await SevenStarRepository().loadRecent(limit: periods)).map((draw) {
          final numbers = _parseNumbers(draw.numbers);
          return LotteryDrawSample(
            issue: draw.issue,
            primary: numbers.take(6).toList(),
            secondary: numbers.skip(6).take(1).toList(),
          );
        }),
      SimulationLottery.sevenDigits =>
        (await SevenDigitsRepository().loadRecent(limit: periods))
            .map((draw) => LotteryDrawSample(
                  issue: draw.issue,
                  primary: _parseNumbers(draw.numbers),
                )),
      SimulationLottery.happyEight =>
        (await HappyEightRepository().loadRecent(limit: periods))
            .map((draw) => LotteryDrawSample(
                  issue: draw.issue,
                  primary: _parseNumbers(draw.numbers),
                )),
      SimulationLottery.qilecai =>
        (await QilecaiRepository().loadRecent(limit: periods))
            .map((draw) => LotteryDrawSample(
                  issue: draw.issue,
                  primary: _parseNumbers(draw.redNumbers),
                  secondary: _parseNumbers([draw.blueNumber]),
                )),
    };

    return samples.where((sample) => _isValidSample(lottery, sample)).toList();
  }

  List<int> _parseNumbers(List<String> numbers) =>
      numbers.map((number) => int.tryParse(number)).whereType<int>().toList();

  bool _isValidSample(SimulationLottery lottery, LotteryDrawSample sample) {
    if (lottery == SimulationLottery.sevenDigits) {
      return sample.primary.length == 7 &&
          sample.primary.every((number) => number >= 0 && number <= 9);
    }
    if (lottery == SimulationLottery.sevenStar) {
      return sample.primary.length == 6 &&
          sample.primary.every((number) => number >= 0 && number <= 9) &&
          sample.secondary.length == 1 &&
          sample.secondary.single >= 0 &&
          sample.secondary.single <= 14;
    }

    final expectedPrimary = switch (lottery) {
      SimulationLottery.superLotto => 5,
      SimulationLottery.doubleColorBall => 6,
      SimulationLottery.happyEight => 20,
      SimulationLottery.qilecai => 7,
      _ => 0,
    };
    final expectedSecondary = switch (lottery) {
      SimulationLottery.superLotto => 2,
      SimulationLottery.doubleColorBall => 1,
      SimulationLottery.qilecai => 1,
      _ => 0,
    };
    final primaryMax = lottery.primaryMax;
    final secondaryMax =
        lottery == SimulationLottery.qilecai ? 30 : lottery.secondaryMax;
    return sample.primary.length == expectedPrimary &&
        sample.primary.toSet().length == sample.primary.length &&
        sample.primary.every((number) => number >= 1 && number <= primaryMax) &&
        sample.secondary.length == expectedSecondary &&
        sample.secondary.toSet().length == sample.secondary.length &&
        sample.secondary
            .every((number) => number >= 1 && number <= secondaryMax);
  }
}

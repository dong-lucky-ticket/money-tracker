import 'dart:math';

import 'package:expensetracker/models/lottery_simulation.dart';
import 'package:expensetracker/utils/lottery_number_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const selector = LotteryNumberSelector();
  final history = List.generate(
    100,
    (index) => LotteryDrawSample(
      issue: '$index',
      primary: [
        1 + index % 35,
        2 + index % 34,
        3 + index % 33,
        4 + index % 32,
        5 + index % 31
      ],
      secondary: [1 + index % 12, 2 + index % 11],
    ),
  );

  test('background batch generation matches cached synchronous generation',
      () async {
    final expected = selector.generateTickets(
      lottery: SimulationLottery.superLotto,
      history: history,
      random: Random(17),
      count: 3,
    );
    final actual = await selector.generateTicketsInBackground(
      lottery: SimulationLottery.superLotto,
      history: history,
      randomSeed: 17,
      count: 3,
    );

    expect(actual, hasLength(3));
    for (var index = 0; index < actual.length; index++) {
      expect(actual[index].isValid, isTrue);
      expect(actual[index].primary, expected[index].primary);
      expect(actual[index].secondary, expected[index].secondary);
    }
  });

  test('background generation preserves dan-tuo selection mode', () async {
    final tickets = await selector.generateTicketsInBackground(
      lottery: SimulationLottery.doubleColorBall,
      history: history,
      randomSeed: 19,
      primaryDanTuo: true,
    );

    expect(tickets.single.isValid, isTrue);
    expect(tickets.single.isPrimaryDanTuo, isTrue);
  });

  test('no-history fallback preserves dan-tuo selection mode', () {
    final ticket = selector.generateTicket(
      lottery: SimulationLottery.doubleColorBall,
      history: const [],
      random: Random(23),
      primaryDanTuo: true,
    );

    expect(ticket.isValid, isTrue);
    expect(ticket.isPrimaryDanTuo, isTrue);
  });
}

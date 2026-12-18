import 'dart:math';

import 'package:expensetracker/models/lottery_simulation.dart';
import 'package:expensetracker/utils/lottery_number_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const selector = LotteryNumberSelector();
  test('batch generation produces valid independent tickets synchronously', () {
    final tickets = selector.generateTickets(
      lottery: SimulationLottery.superLotto,
      random: Random(17),
      count: 3,
    );

    expect(tickets, hasLength(3));
    expect(tickets.every((ticket) => ticket.isValid), isTrue);
  });

  test('batch generation preserves dan-tuo selection mode', () {
    final tickets = selector.generateTickets(
      lottery: SimulationLottery.doubleColorBall,
      random: Random(19),
      primaryDanTuo: true,
    );

    expect(tickets.single.isValid, isTrue);
    expect(tickets.single.isPrimaryDanTuo, isTrue);
  });

  test('single generation preserves Super Lotto dual dan-tuo mode', () {
    final ticket = selector.generateTicket(
      lottery: SimulationLottery.superLotto,
      random: Random(23),
      primaryDanTuo: true,
      secondaryDanTuo: true,
    );

    expect(ticket.isValid, isTrue);
    expect(ticket.isPrimaryDanTuo, isTrue);
    expect(ticket.isSecondaryDanTuo, isTrue);
  });
}

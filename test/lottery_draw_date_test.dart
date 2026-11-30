import 'package:expensetracker/utils/lottery_draw_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats a draw date with its Chinese weekday', () {
    expect(formatLotteryDrawDate(DateTime(2026, 11, 30)), '2026-11-30 星期一');
    expect(formatLotteryDrawDate(DateTime(2026, 11, 29)), '2026-11-29 星期日');
  });
}

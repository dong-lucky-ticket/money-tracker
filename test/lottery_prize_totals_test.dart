import 'package:expensetracker/utils/lottery_prize_totals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses formatted lottery counts and currency amounts', () {
    expect(parseLotteryAmount('1,234注'), 1234);
    expect(parseLotteryAmount('5,000,000元'), 5000000);
    expect(parseLotteryAmount('暂无'), isNull);
  });

  test('formats aggregate values with thousands separators', () {
    expect(sumLotteryValues(['1,234注', '56注']), 1290);
    expect(formatLotteryTotal(5000000), '5,000,000');
  });
}

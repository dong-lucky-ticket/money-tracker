import 'package:expensetracker/services/lottery_record_repair_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('repair detection skips complete numeric amounts', () {
    expect(needsLotteryAmountRepair('450,203,166', '0'), isFalse);
    expect(needsLotteryAmountRepair('450203166', '1,162,269,780.25'), isFalse);
  });

  test('repair detection flags missing or malformed amounts', () {
    expect(needsLotteryAmountRepair(null, '0'), isTrue);
    expect(needsLotteryAmountRepair('450,20,3166', '0'), isTrue);
    expect(needsLotteryAmountRepair('文本混入金额', '1,000'), isTrue);
  });
}

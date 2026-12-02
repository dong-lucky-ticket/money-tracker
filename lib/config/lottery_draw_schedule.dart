class LotteryDrawSchedule {
  final String drawDays;
  final String drawTime;
  final String salesStopTime;

  const LotteryDrawSchedule({
    required this.drawDays,
    required this.drawTime,
    required this.salesStopTime,
  });

  static const Map<String, LotteryDrawSchedule> byLottery = {
    '体彩大乐透': LotteryDrawSchedule(
      drawDays: '每周一、周三、周六',
      drawTime: '约21:25',
      salesStopTime: '开奖日21:00:00',
    ),
    '体彩七星彩': LotteryDrawSchedule(
      drawDays: '每周二、周五、周日',
      drawTime: '约21:25',
      salesStopTime: '开奖日21:00:00',
    ),
    '福彩双色球': LotteryDrawSchedule(
      drawDays: '每周二、周四、周日',
      drawTime: '约21:15',
      salesStopTime: '开奖日20:00:00',
    ),
    '福彩快乐8': LotteryDrawSchedule(
      drawDays: '每天',
      drawTime: '约21:30',
      salesStopTime: '每日21:00:00',
    ),
    '福彩七乐彩': LotteryDrawSchedule(
      drawDays: '每周一、周三、周五',
      drawTime: '约21:15',
      salesStopTime: '开奖日20:00:00',
    ),
  };

  static LotteryDrawSchedule forLottery(String lotteryName) =>
      byLottery[lotteryName] ?? byLottery['福彩双色球']!;
}

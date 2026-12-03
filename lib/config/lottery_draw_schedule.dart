class LotteryDrawSchedule {
  final String drawDays;
  final String drawTime;
  final String salesStopTime;
  final Set<int> weekdays;

  const LotteryDrawSchedule({
    required this.drawDays,
    required this.drawTime,
    required this.salesStopTime,
    required this.weekdays,
  });

  static const Map<String, LotteryDrawSchedule> byLottery = {
    '体彩大乐透': LotteryDrawSchedule(
      drawDays: '每周一、周三、周六',
      drawTime: '约21:25',
      salesStopTime: '开奖日21:00:00',
      weekdays: {DateTime.monday, DateTime.wednesday, DateTime.saturday},
    ),
    '体彩七星彩': LotteryDrawSchedule(
      drawDays: '每周二、周五、周日',
      drawTime: '约21:25',
      salesStopTime: '开奖日21:00:00',
      weekdays: {DateTime.tuesday, DateTime.friday, DateTime.sunday},
    ),
    '体彩7位数': LotteryDrawSchedule(
      drawDays: '每周二、周四、周五、周日',
      drawTime: '14:00（江苏交通广播网 FM101.1 直播）',
      salesStopTime: '开奖日13:50',
      weekdays: {
        DateTime.tuesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.sunday,
      },
    ),
    '福彩双色球': LotteryDrawSchedule(
      drawDays: '每周二、周四、周日',
      drawTime: '约21:15',
      salesStopTime: '开奖日20:00:00',
      weekdays: {DateTime.tuesday, DateTime.thursday, DateTime.sunday},
    ),
    '福彩快乐8': LotteryDrawSchedule(
      drawDays: '每天',
      drawTime: '约21:30',
      salesStopTime: '每日21:00:00',
      weekdays: {
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
        DateTime.sunday,
      },
    ),
    '福彩七乐彩': LotteryDrawSchedule(
      drawDays: '每周一、周三、周五',
      drawTime: '约21:15',
      salesStopTime: '开奖日20:00:00',
      weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
    ),
  };

  static LotteryDrawSchedule forLottery(String lotteryName) =>
      byLottery[lotteryName] ?? byLottery['福彩双色球']!;
}

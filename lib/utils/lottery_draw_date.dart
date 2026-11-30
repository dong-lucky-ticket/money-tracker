import 'package:intl/intl.dart';

String formatLotteryDrawDate(DateTime date) {
  const weekdays = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
  return '${DateFormat('yyyy-MM-dd').format(date)} ${weekdays[date.weekday - 1]}';
}

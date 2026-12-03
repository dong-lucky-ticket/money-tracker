import 'package:hive/hive.dart';

part 'seven_digits_draw.g.dart';

@HiveType(typeId: 13)
class SevenDigitsDraw extends HiveObject {
  @HiveField(0)
  final String issue;
  @HiveField(1)
  final DateTime publishDate;
  @HiveField(2)
  final List<String> numbers;
  @HiveField(3)
  final String announcementUrl;
  @HiveField(4)
  final List<SevenDigitsPrizeTier> prizeTiers;
  @HiveField(5)
  final String? salesAmount;
  @HiveField(6)
  final String? poolAmount;

  SevenDigitsDraw({
    required this.issue,
    required this.publishDate,
    required this.numbers,
    required this.announcementUrl,
    this.prizeTiers = const [],
    this.salesAmount,
    this.poolAmount,
  });

  SevenDigitsDraw withAnnouncement(SevenDigitsDraw details) => SevenDigitsDraw(
        issue: issue,
        publishDate: publishDate,
        numbers: numbers,
        announcementUrl: announcementUrl,
        prizeTiers: details.prizeTiers,
        salesAmount: details.salesAmount,
        poolAmount: details.poolAmount,
      );
}

@HiveType(typeId: 14)
class SevenDigitsPrizeTier {
  @HiveField(0)
  final String level;
  @HiveField(1)
  final String winnerCount;
  @HiveField(2)
  final String singlePrize;

  const SevenDigitsPrizeTier({
    required this.level,
    required this.winnerCount,
    required this.singlePrize,
  });
}

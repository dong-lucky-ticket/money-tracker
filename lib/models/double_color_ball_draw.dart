import 'package:hive/hive.dart';

part 'double_color_ball_draw.g.dart';

@HiveType(typeId: 5)
class DoubleColorBallDraw extends HiveObject {
  @HiveField(0)
  final String issue;

  @HiveField(1)
  final DateTime publishDate;

  @HiveField(2)
  final List<String> redNumbers;

  @HiveField(3)
  final String blueNumber;

  @HiveField(4)
  final String announcementUrl;

  @HiveField(5)
  final List<String> drawOrderNumbers;

  @HiveField(6)
  final List<DoubleColorBallPrizeTier> prizeTiers;

  @HiveField(7)
  final String? winnerSummary;

  @HiveField(8)
  final String? salesAmount;

  @HiveField(9)
  final String? poolAmount;

  @HiveField(10)
  final DateTime syncedAt;

  @HiveField(11)
  final String? secondPrizeSpecialAwardAmount;

  @HiveField(12)
  final String? sixthPrizeDoublingAwardBalance;

  @HiveField(13)
  final bool? promotionDetailsParsed;

  DoubleColorBallDraw({
    required this.issue,
    required this.publishDate,
    required this.redNumbers,
    required this.blueNumber,
    required this.announcementUrl,
    List<String>? drawOrderNumbers,
    List<DoubleColorBallPrizeTier>? prizeTiers,
    this.winnerSummary,
    this.salesAmount,
    this.poolAmount,
    this.secondPrizeSpecialAwardAmount,
    this.sixthPrizeDoublingAwardBalance,
    this.promotionDetailsParsed = false,
    DateTime? syncedAt,
  })  : drawOrderNumbers = drawOrderNumbers ?? const [],
        prizeTiers = prizeTiers ?? const [],
        syncedAt = syncedAt ?? DateTime.now();

  bool get hasAnnouncementDetails =>
      drawOrderNumbers.isNotEmpty || prizeTiers.isNotEmpty;

  DoubleColorBallDraw copyWith({
    String? salesAmount,
    String? poolAmount,
    String? secondPrizeSpecialAwardAmount,
    String? sixthPrizeDoublingAwardBalance,
    bool? promotionDetailsParsed,
  }) {
    return DoubleColorBallDraw(
      issue: issue,
      publishDate: publishDate,
      redNumbers: redNumbers,
      blueNumber: blueNumber,
      announcementUrl: announcementUrl,
      drawOrderNumbers: drawOrderNumbers,
      prizeTiers: prizeTiers,
      winnerSummary: winnerSummary,
      salesAmount: salesAmount ?? this.salesAmount,
      poolAmount: poolAmount ?? this.poolAmount,
      secondPrizeSpecialAwardAmount:
          secondPrizeSpecialAwardAmount ?? this.secondPrizeSpecialAwardAmount,
      sixthPrizeDoublingAwardBalance:
          sixthPrizeDoublingAwardBalance ?? this.sixthPrizeDoublingAwardBalance,
      promotionDetailsParsed:
          promotionDetailsParsed ?? this.promotionDetailsParsed,
      syncedAt: syncedAt,
    );
  }

  DoubleColorBallDraw withSalesAndPool({
    required String? salesAmount,
    required String? poolAmount,
  }) =>
      DoubleColorBallDraw(
        issue: issue,
        publishDate: publishDate,
        redNumbers: redNumbers,
        blueNumber: blueNumber,
        announcementUrl: announcementUrl,
        drawOrderNumbers: drawOrderNumbers,
        prizeTiers: prizeTiers,
        winnerSummary: winnerSummary,
        salesAmount: salesAmount,
        poolAmount: poolAmount,
        secondPrizeSpecialAwardAmount: secondPrizeSpecialAwardAmount,
        sixthPrizeDoublingAwardBalance: sixthPrizeDoublingAwardBalance,
        promotionDetailsParsed: promotionDetailsParsed,
        syncedAt: syncedAt,
      );
}

@HiveType(typeId: 6)
class DoubleColorBallPrizeTier {
  @HiveField(0)
  final String level;

  @HiveField(1)
  final String betCount;

  @HiveField(2)
  final String singlePrize;

  const DoubleColorBallPrizeTier({
    required this.level,
    required this.betCount,
    required this.singlePrize,
  });
}

import 'package:hive/hive.dart';

part 'qilecai_draw.g.dart';

@HiveType(typeId: 11)
class QilecaiDraw extends HiveObject {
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
  final List<QilecaiPrizeTier> prizeTiers;

  @HiveField(7)
  final String? winnerSummary;

  @HiveField(8)
  final String? salesAmount;

  @HiveField(9)
  final String? poolAmount;

  @HiveField(10)
  final DateTime syncedAt;

  QilecaiDraw({
    required this.issue,
    required this.publishDate,
    required this.redNumbers,
    required this.blueNumber,
    required this.announcementUrl,
    List<String>? drawOrderNumbers,
    List<QilecaiPrizeTier>? prizeTiers,
    this.winnerSummary,
    this.salesAmount,
    this.poolAmount,
    DateTime? syncedAt,
  })  : drawOrderNumbers = drawOrderNumbers ?? const [],
        prizeTiers = prizeTiers ?? const [],
        syncedAt = syncedAt ?? DateTime.now();

  bool get hasAnnouncementDetails =>
      drawOrderNumbers.isNotEmpty || prizeTiers.isNotEmpty;

  QilecaiDraw copyWith({String? salesAmount, String? poolAmount}) {
    return QilecaiDraw(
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
      syncedAt: syncedAt,
    );
  }

  QilecaiDraw withSalesAndPool({
    required String? salesAmount,
    required String? poolAmount,
  }) =>
      QilecaiDraw(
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
        syncedAt: syncedAt,
      );
}

@HiveType(typeId: 12)
class QilecaiPrizeTier {
  @HiveField(0)
  final String level;

  @HiveField(1)
  final String betCount;

  @HiveField(2)
  final String singlePrize;

  const QilecaiPrizeTier({
    required this.level,
    required this.betCount,
    required this.singlePrize,
  });
}

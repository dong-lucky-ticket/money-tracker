class LotteryRecordRepairResult {
  final String category;
  final int checkedCount;
  final int updatedCount;
  final int skippedCount;
  final List<String> failedIssues;
  final Map<String, String> failureDetails;
  final int deletedCount;

  const LotteryRecordRepairResult({
    required this.category,
    required this.checkedCount,
    required this.updatedCount,
    required this.skippedCount,
    required this.failedIssues,
    this.failureDetails = const {},
    this.deletedCount = 0,
  });
}

bool isValidLotteryAmount(String? value) =>
    value != null &&
    RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d+)?$').hasMatch(value.trim());

bool needsLotteryAmountRepair(String? salesAmount, String? poolAmount) =>
    !isValidLotteryAmount(salesAmount) || !isValidLotteryAmount(poolAmount);

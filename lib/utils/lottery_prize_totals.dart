String formatLotteryTotal(num value) {
  final fixed = value % 1 == 0 ? value.toInt().toString() : value.toString();
  final parts = fixed.split('.');
  final grouped = parts.first.replaceAllMapped(
    RegExp(r'(?<!^)(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return parts.length == 1 ? grouped : '$grouped.${parts[1]}';
}

num? parseLotteryAmount(String value) {
  final normalized = value.replaceAll(',', '');
  final match = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(normalized);
  return match == null ? null : num.tryParse(match.group(0)!);
}

num sumLotteryValues(Iterable<String> values) => values
    .map(parseLotteryAmount)
    .whereType<num>()
    .fold<num>(0, (sum, value) => sum + value);

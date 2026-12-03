import 'package:hive/hive.dart';

import '../models/seven_digits_draw.dart';
import 'seven_digits_crawler.dart';

class SevenDigitsRepository {
  static const _boxName = 'sevenDigitsDrawsBox';
  Box<SevenDigitsDraw>? _box;

  Future<List<SevenDigitsDraw>> loadRecent({int? limit = 30}) async {
    final box = await _getBox();
    final draws = box.values.toList()
      ..sort((a, b) {
        final date = b.publishDate.compareTo(a.publishDate);
        return date == 0 ? b.issue.compareTo(a.issue) : date;
      });
    return limit == null ? draws : draws.take(limit).toList();
  }

  Future<void> saveAll(Iterable<SevenDigitsDraw> draws) async {
    final box = await _getBox();
    await box.putAll({for (final draw in draws) draw.issue: draw});
  }

  Future<SevenDigitsDraw?> loadByIssue(String issue) async =>
      (await _getBox()).get(issue);

  Future<void> deleteIssue(String issue) async =>
      (await _getBox()).delete(issue);

  Future<Box<SevenDigitsDraw>> _getBox() async =>
      _box ??= await Hive.openBox<SevenDigitsDraw>(_boxName);
}

class SevenDigitsSyncService {
  final SevenDigitsCrawler _crawler;
  final SevenDigitsRepository _repository;

  SevenDigitsSyncService({
    SevenDigitsCrawler? crawler,
    SevenDigitsRepository? repository,
  })  : _crawler = crawler ?? SevenDigitsCrawler(),
        _repository = repository ?? SevenDigitsRepository();

  Future<List<SevenDigitsDraw>> loadCachedDraws({int? limit = 30}) =>
      _repository.loadRecent(limit: limit);

  Future<void> deleteIssue(String issue) => _repository.deleteIssue(issue);

  Future<SevenDigitsDraw> refreshAnnouncement(SevenDigitsDraw draw) async {
    final details = await _crawler.fetchAnnouncement(draw);
    await _repository.saveAll([details]);
    return details;
  }

  Future<SevenDigitsSyncResult> refreshLatest({int? limit = 30}) async {
    final listing = await _crawler.fetchDraws(limit: limit ?? 10000);
    final cached = await _repository.loadRecent(limit: null);
    final issues = cached.map((draw) => draw.issue).toSet();
    await _repository.saveAll(listing);
    return SevenDigitsSyncResult(
      draws: await _repository.loadRecent(limit: limit),
      addedDrawCount:
          listing.where((draw) => !issues.contains(draw.issue)).length,
    );
  }
}

class SevenDigitsSyncResult {
  final List<SevenDigitsDraw> draws;
  final int addedDrawCount;

  const SevenDigitsSyncResult(
      {required this.draws, required this.addedDrawCount});
}

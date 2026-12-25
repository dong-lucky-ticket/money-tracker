import 'package:hive/hive.dart';

import '../models/seven_star_draw.dart';
import 'lottery_record_repair_result.dart';
import 'seven_star_crawler.dart';

class SevenStarRepository {
  static const _boxName = 'sevenStarDrawsBox';

  Box<SevenStarDraw>? _box;

  Future<List<SevenStarDraw>> loadRecent({int? limit = 30}) async {
    final box = await _getBox();
    final draws = box.values.toList()
      ..sort((left, right) {
        final byDate = right.publishDate.compareTo(left.publishDate);
        return byDate != 0 ? byDate : right.issue.compareTo(left.issue);
      });
    return limit == null ? draws : draws.take(limit).toList();
  }

  Future<void> saveAll(Iterable<SevenStarDraw> draws) async {
    final box = await _getBox();
    await box.putAll({for (final draw in draws) draw.issue: draw});
  }

  Future<void> deleteIssue(String issue) async {
    final box = await _getBox();
    await box.delete(issue);
  }

  Future<SevenStarDraw?> loadByIssue(String issue) async {
    final box = await _getBox();
    return box.get(issue);
  }

  Future<Box<SevenStarDraw>> _getBox() async =>
      _box ??= await Hive.openBox<SevenStarDraw>(_boxName);
}

class SevenStarSyncResult {
  final List<SevenStarDraw> draws;
  final int addedDrawCount;

  const SevenStarSyncResult({
    required this.draws,
    required this.addedDrawCount,
  });
}

class SevenStarSyncService {
  final SevenStarCrawler _crawler;
  final SevenStarRepository _repository;

  SevenStarSyncService({
    SevenStarCrawler? crawler,
    SevenStarRepository? repository,
  })  : _crawler = crawler ?? SevenStarCrawler(),
        _repository = repository ?? SevenStarRepository();

  Future<List<SevenStarDraw>> loadCachedDraws({int? limit = 30}) =>
      _repository.loadRecent(limit: limit);

  Future<void> deleteIssue(String issue) => _repository.deleteIssue(issue);

  Future<SevenStarDraw> refreshIssue(String issue) async {
    final existing = await _repository.loadByIssue(issue);
    if (existing == null) {
      throw const SevenStarCrawlException('本地没有找到该期记录，请先同步开奖数据。');
    }
    final latestDraws = await _crawler.fetchDraws(
      limit: 100,
      announcementDetailIssues: {issue},
    );
    final refreshed = latestDraws.where((draw) => draw.issue == issue);
    if (refreshed.isEmpty) {
      throw SevenStarCrawlException('官方接口暂未返回第$issue期数据，请稍后重试。');
    }
    final draw = refreshed.first;
    await _repository.saveAll([draw]);
    return draw;
  }

  Future<LotteryRecordRepairResult> repairFinancialData({
    required Set<String> issueNumbers,
    void Function(int completed, int total)? onProgress,
  }) async {
    final cached = await _repository.loadRecent(limit: null);
    final candidates =
        cached.where((draw) => issueNumbers.contains(draw.issue)).toList();
    final listing = candidates.isEmpty
        ? const <SevenStarDraw>[]
        : await _crawler.fetchDraws(
            limit: cached.length,
            requestInterval: const Duration(seconds: 1),
            announcementDetailIssues: issueNumbers,
          );
    final sourceByIssue = {for (final draw in listing) draw.issue: draw};
    final failed = <String>[];
    final failureDetails = <String, String>{};
    var updated = 0;
    var skipped = 0;
    var completed = 0;
    onProgress?.call(0, candidates.length);
    for (final draw in candidates) {
      final source = sourceByIssue[draw.issue];
      if (source == null) {
        failed.add(draw.issue);
        failureDetails[draw.issue] = '官方历史接口未返回该期';
      } else if (!isValidLotteryAmount(source.salesAmount) ||
          !isValidLotteryAmount(source.poolAmount)) {
        failed.add(draw.issue);
        failureDetails[draw.issue] =
            '金额数据异常（销售额=${source.salesAmount}, 奖池=${source.poolAmount}）';
      } else if (source.winnerSummary == null) {
        failed.add(draw.issue);
        failureDetails[draw.issue] = '官方公告 PDF 未能读取';
      } else if (draw.salesAmount == source.salesAmount &&
          draw.poolAmount == source.poolAmount &&
          draw.winnerSummary == source.winnerSummary) {
        skipped++;
      } else {
        await _repository.saveAll([
          draw.withAnnouncementData(
            salesAmount: source.salesAmount,
            poolAmount: source.poolAmount,
            winnerSummary: source.winnerSummary ?? draw.winnerSummary,
          ),
        ]);
        updated++;
      }
      onProgress?.call(++completed, candidates.length);
    }
    return LotteryRecordRepairResult(
      category: '体彩七星彩',
      checkedCount: candidates.length,
      updatedCount: updated,
      skippedCount: skipped,
      failedIssues: failed,
      failureDetails: failureDetails,
    );
  }

  Future<SevenStarSyncResult> refreshLatest({
    int limit = 30,
    void Function(List<SevenStarDraw> draws)? onListingLoaded,
  }) async {
    final listing = await _crawler.fetchDraws(limit: limit);
    final cached = await _repository.loadRecent(limit: null);
    final cachedIssues = cached.map((draw) => draw.issue).toSet();
    final addedDrawCount =
        listing.where((draw) => !cachedIssues.contains(draw.issue)).length;
    await _repository.saveAll(listing);
    final loaded = await _repository.loadRecent(limit: limit);
    onListingLoaded?.call(loaded);
    return SevenStarSyncResult(
      draws: loaded,
      addedDrawCount: addedDrawCount,
    );
  }
}

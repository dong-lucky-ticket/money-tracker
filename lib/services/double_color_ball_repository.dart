import 'dart:math';

import 'package:hive/hive.dart';

import '../models/double_color_ball_draw.dart';
import 'lottery_record_repair_result.dart';
import 'double_color_ball_crawler.dart';

class DoubleColorBallSyncResult {
  final List<DoubleColorBallDraw> draws;
  final List<String> failedAnnouncementIssues;
  final int addedDrawCount;
  final int skippedAnnouncementCount;

  const DoubleColorBallSyncResult({
    required this.draws,
    required this.failedAnnouncementIssues,
    required this.addedDrawCount,
    required this.skippedAnnouncementCount,
  });
}

class DoubleColorBallRepository {
  static const _boxName = 'doubleColorBallDrawsBox';

  Box<DoubleColorBallDraw>? _box;

  Future<List<DoubleColorBallDraw>> loadRecent({int? limit = 30}) async {
    final box = await _getBox();
    final draws = box.values.toList()
      ..sort((left, right) {
        final byDate = right.publishDate.compareTo(left.publishDate);
        return byDate != 0 ? byDate : right.issue.compareTo(left.issue);
      });
    return limit == null ? draws : draws.take(limit).toList();
  }

  Future<void> saveAll(Iterable<DoubleColorBallDraw> draws) async {
    final box = await _getBox();
    await box.putAll({for (final draw in draws) draw.issue: draw});
  }

  Future<void> deleteIssue(String issue) async {
    final box = await _getBox();
    await box.delete(issue);
  }

  Future<Map<String, DoubleColorBallDraw>> loadByIssues(
    Iterable<String> issues,
  ) async {
    final box = await _getBox();
    return {
      for (final issue in issues)
        if (box.get(issue) case final draw?) issue: draw,
    };
  }

  Future<Box<DoubleColorBallDraw>> _getBox() async {
    return _box ??= await Hive.openBox<DoubleColorBallDraw>(_boxName);
  }
}

class DoubleColorBallSyncService {
  final DoubleColorBallCrawler _crawler;
  final DoubleColorBallRepository _repository;

  DoubleColorBallSyncService({
    DoubleColorBallCrawler? crawler,
    DoubleColorBallRepository? repository,
  })  : _crawler = crawler ?? DoubleColorBallCrawler(),
        _repository = repository ?? DoubleColorBallRepository();

  Future<List<DoubleColorBallDraw>> loadCachedDraws({int? limit = 30}) =>
      _repository.loadRecent(limit: limit);

  Future<void> deleteIssue(String issue) => _repository.deleteIssue(issue);

  Future<DoubleColorBallDraw> refreshIssue(String issue) async {
    final existing = (await _repository.loadByIssues([issue]))[issue];
    if (existing == null) {
      throw const DoubleColorBallCrawlException('本地没有找到该期记录，请先同步最近开奖数据。');
    }
    final refreshed = await _crawler.fetchAnnouncement(existing);
    await _repository.saveAll([refreshed]);
    return refreshed;
  }

  Future<LotteryRecordRepairResult> repairFinancialData({
    required Set<String> issueNumbers,
    void Function(int completed, int total)? onProgress,
  }) async {
    final cached = await _repository.loadRecent(limit: null);
    final candidates =
        cached.where((draw) => issueNumbers.contains(draw.issue)).toList();
    final listing = candidates.isEmpty
        ? const <DoubleColorBallDraw>[]
        : await _crawler.fetchLatestDraws(limit: cached.length);
    final sourceByIssue = {for (final draw in listing) draw.issue: draw};
    final failed = <String>[];
    var updated = 0;
    var skipped = 0;
    var completed = 0;
    onProgress?.call(0, candidates.length);
    for (final draw in candidates) {
      final source = sourceByIssue[draw.issue];
      if (source == null ||
          !isValidLotteryAmount(source.salesAmount) ||
          !isValidLotteryAmount(source.poolAmount)) {
        failed.add(draw.issue);
      } else if (draw.salesAmount == source.salesAmount &&
          draw.poolAmount == source.poolAmount) {
        skipped++;
      } else {
        await _repository.saveAll([
          draw.withSalesAndPool(
            salesAmount: source.salesAmount,
            poolAmount: source.poolAmount,
          ),
        ]);
        updated++;
      }
      onProgress?.call(++completed, candidates.length);
    }
    return LotteryRecordRepairResult(
      category: '福彩双色球',
      checkedCount: candidates.length,
      updatedCount: updated,
      skippedCount: skipped,
      failedIssues: failed,
    );
  }

  Future<DoubleColorBallSyncResult> refreshLatest({
    int limit = 30,
    void Function(List<DoubleColorBallDraw> draws)? onListingLoaded,
    void Function(int completed, int total)? onAnnouncementProgress,
  }) async {
    final listing = await _crawler.fetchLatestDraws(limit: limit);
    final existingByIssue = await _repository.loadByIssues(
      listing.map((draw) => draw.issue),
    );
    final mergedDraws = <DoubleColorBallDraw>[];
    var addedDrawCount = 0;
    var skippedAnnouncementCount = 0;

    for (final listedDraw in listing) {
      final existingDraw = existingByIssue[listedDraw.issue];
      if (existingDraw == null) {
        addedDrawCount++;
        mergedDraws.add(listedDraw);
      } else if (existingDraw.hasAnnouncementDetails) {
        if (existingDraw.promotionDetailsParsed == true) {
          skippedAnnouncementCount++;
        }
        mergedDraws.add(existingDraw.copyWith(
          salesAmount: listedDraw.salesAmount,
          poolAmount: listedDraw.poolAmount,
        ));
      } else {
        mergedDraws.add(listedDraw);
      }
    }

    await _repository.saveAll(mergedDraws);
    onListingLoaded?.call(await _repository.loadRecent(limit: limit));

    final pendingIndexes = <int>[
      for (var index = 0; index < mergedDraws.length; index++)
        if (!mergedDraws[index].hasAnnouncementDetails ||
            mergedDraws[index].promotionDetailsParsed != true)
          index,
    ];
    final resolved = List<DoubleColorBallDraw>.from(mergedDraws);
    final failedIssues = <String>[];
    var nextIndex = 0;
    var completed = 0;
    onAnnouncementProgress?.call(0, pendingIndexes.length);

    Future<void> worker() async {
      while (nextIndex < pendingIndexes.length) {
        final index = pendingIndexes[nextIndex++];
        final draw = mergedDraws[index];
        try {
          resolved[index] = await _crawler.fetchAnnouncement(draw);
        } catch (_) {
          failedIssues.add(draw.issue);
        } finally {
          completed++;
          onAnnouncementProgress?.call(completed, pendingIndexes.length);
        }
      }
    }

    await Future.wait(
      List.generate(min(4, pendingIndexes.length), (_) => worker()),
    );

    await _repository.saveAll(resolved);
    return DoubleColorBallSyncResult(
      draws: await _repository.loadRecent(limit: limit),
      failedAnnouncementIssues: failedIssues,
      addedDrawCount: addedDrawCount,
      skippedAnnouncementCount: skippedAnnouncementCount,
    );
  }
}

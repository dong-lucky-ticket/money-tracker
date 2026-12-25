import 'dart:io';

import 'package:expensetracker/models/super_lotto_draw.dart';
import 'package:expensetracker/services/super_lotto_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('super-lotto-repair-');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(SuperLottoDrawAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(SuperLottoPrizeTierAdapter());
    }
  });

  tearDown(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('repair removes draws before 2025 and keeps newer draw records',
      () async {
    final repository = SuperLottoRepository();
    await repository.saveAll([
      _draw('2024001', DateTime(2024, 12, 31)),
      _draw('2025001', DateTime(2025, 1, 1)),
      _draw('2026001', DateTime(2026, 1, 1)),
    ]);

    final result = await SuperLottoSyncService(repository: repository)
        .repairFinancialData(issueNumbers: const {});

    expect(result.deletedCount, 1);
    expect(result.checkedCount, 0);
    expect((await repository.loadRecent(limit: null)).map((draw) => draw.issue),
        ['2026001', '2025001']);
  });
}

SuperLottoDraw _draw(String issue, DateTime publishDate) => SuperLottoDraw(
      issue: issue,
      publishDate: publishDate,
      frontNumbers: const ['01', '02', '03', '04', '05'],
      backNumbers: const ['06', '07'],
      announcementUrl: 'https://example.com/$issue',
    );

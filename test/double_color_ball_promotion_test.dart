import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:expensetracker/models/double_color_ball_draw.dart';
import 'package:expensetracker/screens/double_color_ball_announcement_screen.dart';
import 'package:expensetracker/services/double_color_ball_crawler.dart';
import 'package:expensetracker/services/double_color_ball_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('parses promotion amounts from the official announcement labels',
      () async {
    final client = Dio()..httpClientAdapter = _AnnouncementAdapter();
    addTearDown(() => client.close(force: true));

    final draw =
        await DoubleColorBallCrawler(client: client).fetchAnnouncement(_draw);

    expect(draw.secondPrizeSpecialAwardAmount, '20,000,000');
    expect(draw.sixthPrizeDoublingAwardBalance, '356,982,710');
    expect(draw.promotionDetailsParsed, isTrue);
  });

  test('marks promotion information parsed when the announcement has none',
      () async {
    final client = Dio()
      ..httpClientAdapter = _AnnouncementAdapter(includePromotions: false);
    addTearDown(() => client.close(force: true));

    final draw =
        await DoubleColorBallCrawler(client: client).fetchAnnouncement(_draw);

    expect(draw.secondPrizeSpecialAwardAmount, isNull);
    expect(draw.sixthPrizeDoublingAwardBalance, isNull);
    expect(draw.promotionDetailsParsed, isTrue);
  });

  testWidgets('announcement displays both promotion amounts', (tester) async {
    final draw = DoubleColorBallDraw(
      issue: _draw.issue,
      publishDate: _draw.publishDate,
      redNumbers: _draw.redNumbers,
      blueNumber: _draw.blueNumber,
      announcementUrl: _draw.announcementUrl,
      prizeTiers: const [
        DoubleColorBallPrizeTier(
          level: '一等奖',
          betCount: '1注',
          singlePrize: '5,000,000元',
        ),
      ],
      secondPrizeSpecialAwardAmount: '20,000,000',
      sixthPrizeDoublingAwardBalance: '356,982,710',
      promotionDetailsParsed: true,
    );

    await tester.pumpWidget(MaterialApp(
      home: DoubleColorBallAnnouncementScreen(draw: draw),
    ));

    expect(find.text('派奖活动金额'), findsOneWidget);
    expect(find.text('下期二等奖特别奖派奖金额'), findsOneWidget);
    expect(find.text('20,000,000元'), findsOneWidget);
    expect(find.text('下期六等奖翻番奖奖金余额'), findsOneWidget);
    expect(find.text('356,982,710元'), findsOneWidget);
  });

  test('promotion amounts round-trip through Hive', () async {
    final directory = await Directory.systemTemp.createTemp('double-color-');
    Hive.init(directory.path);
    Hive.registerAdapter(DoubleColorBallDrawAdapter());
    Hive.registerAdapter(DoubleColorBallPrizeTierAdapter());
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });

    final box = await Hive.openBox<DoubleColorBallDraw>('draws');
    final draw = DoubleColorBallDraw(
      issue: _draw.issue,
      publishDate: _draw.publishDate,
      redNumbers: _draw.redNumbers,
      blueNumber: _draw.blueNumber,
      announcementUrl: _draw.announcementUrl,
      secondPrizeSpecialAwardAmount: '20,000,000',
      sixthPrizeDoublingAwardBalance: '356,982,710',
      promotionDetailsParsed: true,
    );
    await box.put(draw.issue, draw);

    final restored = box.get(draw.issue)!;
    expect(restored.secondPrizeSpecialAwardAmount, '20,000,000');
    expect(restored.sixthPrizeDoublingAwardBalance, '356,982,710');
    expect(restored.promotionDetailsParsed, isTrue);
  });

  test('sync backfills promotion details for existing announcements', () async {
    final directory = await Directory.systemTemp.createTemp('double-color-');
    Hive.init(directory.path);
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(DoubleColorBallDrawAdapter());
    }
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(DoubleColorBallPrizeTierAdapter());
    }
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });

    final repository = DoubleColorBallRepository();
    await repository.saveAll([
      DoubleColorBallDraw(
        issue: _draw.issue,
        publishDate: _draw.publishDate,
        redNumbers: _draw.redNumbers,
        blueNumber: _draw.blueNumber,
        announcementUrl: _draw.announcementUrl,
        drawOrderNumbers: const ['02', '09', '15', '20', '28', '33', '11'],
        prizeTiers: const [
          DoubleColorBallPrizeTier(
            level: '一等奖',
            betCount: '1注',
            singlePrize: '5,000,000元',
          ),
        ],
      ),
    ]);
    final client = Dio()..httpClientAdapter = _SyncAdapter();
    addTearDown(() => client.close(force: true));

    final result = await DoubleColorBallSyncService(
      crawler: DoubleColorBallCrawler(client: client),
      repository: repository,
    ).refreshLatest(limit: 1);

    expect(result.skippedAnnouncementCount, 0);
    expect(result.failedAnnouncementIssues, isEmpty);
    expect(result.draws.single.secondPrizeSpecialAwardAmount, '20,000,000');
    expect(result.draws.single.promotionDetailsParsed, isTrue);
  });
}

final _draw = DoubleColorBallDraw(
  issue: '2026139',
  publishDate: DateTime(2026, 12, 3),
  redNumbers: const ['02', '09', '15', '20', '28', '33'],
  blueNumber: '11',
  announcementUrl: 'https://www.cwl.gov.cn/c/2026/12/03/675283.shtml',
);

class _AnnouncementAdapter implements HttpClientAdapter {
  final bool includePromotions;

  _AnnouncementAdapter({this.includePromotions = true});

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromString(
      '''
      <div class="content-text">
        <table><tr><td>一等奖</td><td>15</td><td>5,000,000</td></tr></table>
      </div>
      <div class="awardDetailed">
        <div>
          <div class="divStyle divTitle">一等奖中奖情况：</div>
          <div class="divStyle winningProvinces">北京1注，共1注。</div>
        </div>
        <div><div class="divStyle divTitle">下期一等奖奖池累计金额：1,174,551,972元</div></div>
        ${includePromotions ? '''
        <div><div class="divStyle divTitle">下期二等奖特别奖派奖金额：20,000,000元</div></div>
        <div><div class="divStyle divTitle">下期六等奖翻番奖奖金余额：356,982,710元</div></div>
        ''' : ''}
      </div>
      <p>本期销售金额：100,000,000元</p>
      <script>
        var khHq = ['02','09','15','20','28','33'];
        var khLq = '11';
      </script>
      ''',
      200,
      headers: {
        Headers.contentTypeHeader: ['text/html; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _SyncAdapter extends _AnnouncementAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.uri.path.endsWith('/findDrawNotice')) {
      return ResponseBody.fromString(
        jsonEncode({
          'message': '查询成功',
          'result': [
            {
              'code': _draw.issue,
              'date': '2026-12-03(四)',
              'red': '02,09,15,20,28,33',
              'blue': '11',
              'detailsLink': '/c/2026/12/03/675283.shtml',
              'sales': '100000000',
              'poolmoney': '1174551972',
            },
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return super.fetch(options, requestStream, cancelFuture);
  }
}

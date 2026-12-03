import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:expensetracker/services/seven_digits_crawler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:expensetracker/models/seven_digits_draw.dart';

void main() {
  test('loads seven digit history and parses an announcement', () async {
    final adapter = _SevenDigitsAdapter();
    final client = Dio()..httpClientAdapter = adapter;
    addTearDown(() => client.close(force: true));
    final crawler = SevenDigitsCrawler(client: client);

    final draws = await crawler.fetchDraws(limit: 30);
    expect(draws, hasLength(1));
    expect(draws.single.issue, '26184');
    expect(draws.single.publishDate, DateTime(2026, 12, 1));
    expect(draws.single.numbers, ['0', '8', '4', '1', '9', '1', '9']);
    expect(draws.single.announcementUrl,
        'https://www.js-lottery.com/cms/post-148346.html');

    final announcement = await crawler.fetchAnnouncement(draws.single);
    expect(announcement.prizeTiers, hasLength(2));
    expect(announcement.prizeTiers.first.level, '特等奖');
    expect(announcement.prizeTiers.last.singlePrize, '23,373元');
    expect(announcement.salesAmount, '1,506,680');
    expect(announcement.poolAmount, '81,543,929.54');
    expect(adapter.requests.first.uri.path, '/Lottery/_ListData');
    expect(adapter.requests.first.uri.queryParameters['itemType'], 'p7');
    expect(adapter.requests.first.uri.queryParameters['pageindex'], '1');
  });

  test('stores seven digit draws and their prize tiers in the local cache',
      () async {
    final directory = await Directory.systemTemp.createTemp('seven-digits-');
    Hive.init(directory.path);
    Hive.registerAdapter(SevenDigitsDrawAdapter());
    Hive.registerAdapter(SevenDigitsPrizeTierAdapter());
    try {
      final box = await Hive.openBox<SevenDigitsDraw>('sevenDigitsDrawsBox');
      await box.put(
        '26184',
        SevenDigitsDraw(
          issue: '26184',
          publishDate: DateTime(2026, 12, 1),
          numbers: ['0', '8', '4', '1', '9', '1', '9'],
          announcementUrl: 'https://www.js-lottery.com/cms/post-148346.html',
          prizeTiers: const [
            SevenDigitsPrizeTier(
              level: '一等奖',
              winnerCount: '1注',
              singlePrize: '23,373元',
            ),
          ],
        ),
      );
      final restored = box.get('26184')!;
      expect(restored.numbers, ['0', '8', '4', '1', '9', '1', '9']);
      expect(restored.prizeTiers.single.singlePrize, '23,373元');
    } finally {
      await Hive.close();
      await directory.delete(recursive: true);
    }
  });
}

class _SevenDigitsAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.uri.path == '/Lottery/_ListData') {
      return ResponseBody.fromString('''
        <table class="table table-border"><tr><td>日期</td><td>期号</td><td>号码</td><td>详情</td></tr>
        <tr><td>2026-12-01</td><td>26184</td><td>0 8 4 1 9 1 9</td>
        <td><a href="/cms/post-148346.html">详细</a></td></tr></table>
      ''', 200);
    }
    return ResponseBody.fromString('''
      <p>开奖日期：2026年12月1日<br/>本期销售金额：1,506,680元<br/>
      本期开奖号码：0 8 4 1 9 1 9</p>
      <table><tr><th>奖级</th><th>本地中奖注数</th><th>单注奖金</th></tr>
      <tr><td>特等奖</td><td>0注</td><td>---</td></tr>
      <tr><td>一等奖</td><td>1注</td><td>23,373元</td></tr></table>
      <p>81,543,929.54元奖金滚入下期奖池。</p>
    ''', 200);
  }

  @override
  void close({bool force = false}) {}
}

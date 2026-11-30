import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:expensetracker/models/super_lotto_draw.dart';
import 'package:expensetracker/services/super_lotto_crawler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extracts sales and rolled-over pool from an announcement', () async {
    final client = Dio()..httpClientAdapter = _AnnouncementAdapter();
    addTearDown(() => client.close(force: true));
    final draw = SuperLottoDraw(
      issue: '26136',
      publishDate: DateTime(2026, 11, 28),
      frontNumbers: const ['01', '12', '24', '28', '32'],
      backNumbers: const ['01', '08'],
      announcementUrl: 'https://www.js-lottery.com/cms/post-148328.html',
    );

    final amounts =
        await SuperLottoCrawler(client: client).fetchSalesAndPool(draw);

    expect(amounts.salesAmount, '344,104,564');
    expect(amounts.poolAmount, '811,886,692.61');
  });
}

class _AnnouncementAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '<p>本期全国销售金额：344,104,564元</p>'
      '<p>811,886,692.61元奖金滚入下期奖池。</p>',
      200,
      headers: {
        Headers.contentTypeHeader: ['text/html; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/seven_star_draw.dart';

String? extractSevenStarWinnerSummary(String text) {
  // Syncfusion returns this PDF with a line break between nearly every glyph.
  // Remove all whitespace first so a city such as "云\r\n南" stays intact.
  final compact = text.replaceAll(RegExp(r'\s+'), '');
  final compactMatch = RegExp(
    r'(?:本期)?一等奖出自[：:]?(.+?。)',
  ).firstMatch(compact);
  final lineMatch = RegExp(
    r'(?:本期)?一等奖出自[：:]?([^\r\n]+)',
  ).firstMatch(text);
  final lineSummary = lineMatch?.group(1)?.trim();
  final summary = lineSummary != null &&
          (lineSummary.endsWith('。') ||
              lineSummary.endsWith(')') ||
              lineSummary.endsWith('）'))
      ? lineSummary
      : compactMatch?.group(1) ?? lineSummary;
  return summary == null || summary.isEmpty ? null : summary;
}

class SevenStarCrawlException implements Exception {
  final String message;
  final Object? cause;

  const SevenStarCrawlException(this.message, [this.cause]);

  @override
  String toString() => message;
}

class SevenStarCrawler {
  static const sourcePageUrl = 'https://www.lottery.gov.cn/kj/kjlb.html?qxc';
  static const _defaultApiBase = 'https://webapi.sporttery.cn';
  static const _historyPath = '/gateway/lottery/getHistoryPageListV1.qry';
  static const _pageSize = 100;

  final Dio _client;

  SevenStarCrawler({Dio? client})
      : _client = client ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'Mozilla/5.0',
                  'Referer': sourcePageUrl,
                },
              ),
            );

  Future<List<SevenStarDraw>> fetchDraws({
    int limit = 30,
    Duration requestInterval = Duration.zero,
    Set<String>? announcementDetailIssues,
  }) async {
    if (limit <= 0) return const [];

    final pageCount = (limit / _pageSize).ceil();
    final draws = <SevenStarDraw>[];
    try {
      final endpoint = await _endpointWithFallback();
      for (var page = 1; page <= pageCount; page++) {
        if (requestInterval > Duration.zero) {
          await Future<void>.delayed(requestInterval);
        }
        final response = await _requestHistoryPage(endpoint, page);
        final data = response.data;
        if (response.statusCode != 200 || data is! Map) {
          throw const SevenStarCrawlException('体彩官方接口响应异常，请稍后重试。');
        }
        final value = data['value'];
        final list = value is Map ? value['list'] : null;
        if (data['errorCode']?.toString() != '0' || list is! List) {
          throw const SevenStarCrawlException('体彩官方接口未返回体彩七星彩开奖记录。');
        }
        for (final item in list.whereType<Map>()) {
          final draw = _parseDraw(item);
          if (draw != null) {
            draws.add(announcementDetailIssues?.contains(draw.issue) == true
                ? await _withWinnerSummary(draw)
                : draw);
          }
        }
        if (list.length < _pageSize) break;
      }
    } on DioException catch (error) {
      throw SevenStarCrawlException(_networkMessage(error), error);
    } on SevenStarCrawlException {
      rethrow;
    } catch (error) {
      throw SevenStarCrawlException('体彩七星彩开奖数据解析失败，请稍后重试。', error);
    }

    if (draws.isEmpty) {
      throw const SevenStarCrawlException('未从体彩官方接口获取到体彩七星彩开奖记录。');
    }
    return draws.take(limit).toList();
  }

  Future<String> _endpointFromSourcePage() async {
    Response<String>? response;
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        response = await _client.get<String>(
          sourcePageUrl,
          options: Options(responseType: ResponseType.plain),
        );
        if (response.statusCode == 200 && response.data != null) break;
        lastError = StateError('status=${response.statusCode}');
      } on DioException catch (error) {
        lastError = error;
      }
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      }
    }
    if (response == null || response.statusCode != 200) {
      if (lastError is DioException) throw lastError;
      throw const SevenStarCrawlException('体彩七星彩开奖页面无法读取，请稍后重试。');
    }
    final html = response.data;
    if (response.statusCode != 200 ||
        html == null ||
        !RegExp(r'''qxc\s*:\s*['"]7xc\.html''').hasMatch(html)) {
      throw const SevenStarCrawlException('体彩七星彩开奖页面无法读取，请稍后重试。');
    }

    final apiBase =
        RegExp(r'''webApi\s*:\s*['"]([^'"]+)['"]''').firstMatch(html)?.group(1);
    final uri = apiBase == null
        ? null
        : Uri.tryParse(apiBase.startsWith('//') ? 'https:$apiBase' : apiBase);
    if (uri == null ||
        uri.scheme != 'https' ||
        !(uri.host == 'sporttery.cn' ||
            uri.host.endsWith('.sporttery.cn') ||
            uri.host == 'lottery.gov.cn' ||
            uri.host.endsWith('.lottery.gov.cn'))) {
      throw const SevenStarCrawlException('体彩七星彩开奖页面未提供有效数据地址。');
    }
    return uri.resolve(_historyPath).toString();
  }

  Future<String> _endpointWithFallback() async {
    try {
      return await _endpointFromSourcePage();
    } on SevenStarCrawlException {
      return Uri.parse(_defaultApiBase).resolve(_historyPath).toString();
    } on DioException {
      return Uri.parse(_defaultApiBase).resolve(_historyPath).toString();
    }
  }

  Future<Response<dynamic>> _requestHistoryPage(
      String endpoint, int page) async {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await _client.get<dynamic>(
          endpoint,
          queryParameters: {
            'gameNo': '04',
            'provinceId': '0',
            'pageSize': _pageSize,
            'isVerify': '1',
            'pageNo': page,
          },
        );
        if (response.statusCode == 200 && response.data is Map) {
          return response;
        }
        lastError = StateError('status=${response.statusCode}');
      } on DioException catch (error) {
        lastError = error;
      }
      if (attempt < 2) {
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      }
    }
    if (lastError is DioException) throw lastError;
    throw const SevenStarCrawlException('体彩官方接口响应异常，请稍后重试。');
  }

  SevenStarDraw? _parseDraw(Map item) {
    final issue = item['lotteryDrawNum']?.toString() ?? '';
    final publishDate = DateTime.tryParse(
      item['lotteryDrawTime']?.toString() ?? '',
    );
    final numbers = (item['lotteryDrawResult']?.toString() ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((number) => number.isNotEmpty)
        .toList();
    final prizeList = item['prizeLevelList'];
    if (issue.isEmpty || publishDate == null || numbers.length != 7) {
      return null;
    }

    final prizeTiers = prizeList is List
        ? prizeList.whereType<Map>().map(_parsePrizeTier).toList()
        : <SevenStarPrizeTier>[];
    return SevenStarDraw(
      issue: issue,
      publishDate: publishDate,
      numbers: numbers,
      announcementUrl: item['drawPdfUrl']?.toString() ?? '',
      prizeTiers: prizeTiers,
      salesAmount: item['totalSaleAmount']?.toString(),
      poolAmount: item['poolBalanceAfterdraw']?.toString(),
    );
  }

  SevenStarPrizeTier _parsePrizeTier(Map item) => SevenStarPrizeTier(
        level: item['prizeLevel']?.toString() ?? '',
        betCount: item['stakeCount']?.toString() ?? '0',
        singlePrize: item['stakeAmount']?.toString() ?? '0',
        totalPrize: item['totalPrizeamount']?.toString() ?? '0',
      );

  Future<SevenStarDraw> _withWinnerSummary(SevenStarDraw draw) async {
    if (draw.announcementUrl.isEmpty) return draw;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await _client.get<List<int>>(
          draw.announcementUrl,
          options: Options(
            responseType: ResponseType.bytes,
            headers: const {
              'Accept': 'application/pdf,*/*',
              'User-Agent': 'Mozilla/5.0',
              'Referer': sourcePageUrl,
            },
          ),
        );
        if (response.statusCode != 200 || response.data == null) continue;
        final document = PdfDocument(
          inputBytes: Uint8List.fromList(response.data!),
        );
        try {
          final text = PdfTextExtractor(document).extractText();
          final winnerSummary = extractSevenStarWinnerSummary(text) ?? '暂无中奖记录';
          return draw.withAnnouncementData(
            salesAmount: draw.salesAmount,
            poolAmount: draw.poolAmount,
            winnerSummary: winnerSummary,
          );
        } finally {
          document.dispose();
        }
      } catch (_) {
        // Retry one time for transient PDF and connection failures.
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return draw;
  }

  String _networkMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return '连接体彩官方接口超时，请检查网络后重试。';
      case DioExceptionType.connectionError:
        return '无法连接体彩官方接口，请检查网络后重试。';
      default:
        return '获取体彩七星彩开奖数据失败，请稍后重试。';
    }
  }
}

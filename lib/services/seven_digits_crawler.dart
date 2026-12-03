import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/seven_digits_draw.dart';

class SevenDigitsCrawlException implements Exception {
  final String message;
  final Object? cause;

  const SevenDigitsCrawlException(this.message, [this.cause]);

  @override
  String toString() => message;
}

class SevenDigitsCrawler {
  static const sourcePageUrl = 'https://www.js-lottery.com/wfzq/seven/data';
  static const rulesPageUrl =
      'https://www.js-lottery.com/wfzq/seven/wfzq/cms/post-13905.html';
  static const _origin = 'https://www.js-lottery.com';
  static const _listPath = '/Lottery/_ListData';
  static const _pageSize = 10;

  final Dio _client;

  SevenDigitsCrawler({Dio? client})
      : _client = client ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const {
                'Accept': 'text/html,application/xhtml+xml',
                'User-Agent': 'Mozilla/5.0',
                'Referer': sourcePageUrl,
              },
            ));

  Future<List<SevenDigitsDraw>> fetchDraws({
    int limit = 30,
    Duration requestInterval = Duration.zero,
  }) async {
    if (limit <= 0) return const [];
    final draws = <SevenDigitsDraw>[];
    final seen = <String>{};
    try {
      for (var page = 1; draws.length < limit; page++) {
        if (requestInterval > Duration.zero) {
          await Future<void>.delayed(requestInterval);
        }
        final document = await _getDocument(
          _listPath,
          queryParameters: {
            'itemType': 'p7',
            'pageindex': '$page',
            'pageSize': '$_pageSize',
          },
        );
        final parsed = _parseListPage(document);
        for (final draw in parsed) {
          if (seen.add(draw.issue)) draws.add(draw);
        }
        if (parsed.length < _pageSize || parsed.isEmpty) break;
      }
    } on DioException catch (error) {
      throw SevenDigitsCrawlException(_networkMessage(error), error);
    } on SevenDigitsCrawlException {
      rethrow;
    } catch (error) {
      throw SevenDigitsCrawlException('体彩7位数开奖数据解析失败，请稍后重试。', error);
    }
    if (draws.isEmpty) {
      throw const SevenDigitsCrawlException('未从江苏体彩网获取到体彩7位数开奖记录。');
    }
    return draws.take(limit).toList();
  }

  Future<SevenDigitsDraw> fetchAnnouncement(SevenDigitsDraw draw) async {
    final document = await _getDocumentUri(Uri.parse(draw.announcementUrl));
    final tiers = <SevenDigitsPrizeTier>[];
    for (final table in document.querySelectorAll('table')) {
      for (final row in table.querySelectorAll('tr')) {
        final cells = row.querySelectorAll('th, td').map(_text).toList();
        if (cells.length < 3 || cells.first == '奖级') continue;
        tiers.add(SevenDigitsPrizeTier(
          level: cells[0],
          winnerCount: cells[1],
          singlePrize: cells[2],
        ));
      }
      if (tiers.isNotEmpty) break;
    }
    final text = _text(document.body);
    final sales = RegExp(r'本期销售金额[：:]\s*([\d,.]+)\s*元').firstMatch(text);
    final pool = RegExp(r'([\d,.]+)\s*元奖金滚入下期奖池').firstMatch(text);
    return SevenDigitsDraw(
      issue: draw.issue,
      publishDate: draw.publishDate,
      numbers: draw.numbers,
      announcementUrl: draw.announcementUrl,
      prizeTiers: tiers,
      salesAmount: sales?.group(1),
      poolAmount: pool?.group(1),
    );
  }

  Future<Document> _getDocument(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) =>
      _getDocumentUri(Uri.parse(_origin)
          .resolve(path)
          .replace(queryParameters: queryParameters));

  Future<Document> _getDocumentUri(Uri uri) async {
    try {
      final response = await _client.get<String>(
        uri.toString(),
        options: Options(responseType: ResponseType.plain),
      );
      if (response.statusCode != 200 || response.data == null) {
        throw const SevenDigitsCrawlException('江苏体彩网响应异常，请稍后重试。');
      }
      return html_parser.parse(response.data!);
    } on DioException catch (error) {
      throw SevenDigitsCrawlException(_networkMessage(error), error);
    } on SevenDigitsCrawlException {
      rethrow;
    } catch (error) {
      throw SevenDigitsCrawlException('开奖数据解析失败，请稍后重试。', error);
    }
  }

  List<SevenDigitsDraw> _parseListPage(Document document) {
    final table = document.querySelector('table.table-border');
    if (table == null) {
      throw const SevenDigitsCrawlException('江苏体彩网开奖列表结构已变化，无法解析。');
    }
    final draws = <SevenDigitsDraw>[];
    for (final row in table.querySelectorAll('tr')) {
      final cells = row.querySelectorAll('td');
      if (cells.length < 4) continue;
      final date = DateTime.tryParse(_text(cells[0]));
      final issue = _text(cells[1]);
      final numbers = _numbers(_text(cells[2]));
      final href = cells[3].querySelector('a')?.attributes['href'];
      if (date == null ||
          issue.isEmpty ||
          numbers.length != 7 ||
          href == null) {
        continue;
      }
      draws.add(SevenDigitsDraw(
        issue: issue,
        publishDate: date,
        numbers: numbers,
        announcementUrl: Uri.parse(_origin).resolve(href).toString(),
      ));
    }
    return draws;
  }

  List<String> _numbers(String value) => value
      .trim()
      .split(RegExp(r'\s+'))
      .where((item) => RegExp(r'^\d$').hasMatch(item))
      .toList();

  String _text(Element? element) => (element?.text ?? '')
      .replaceAll('\u00a0', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String _networkMessage(DioException error) => switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          '连接江苏体彩网超时，请检查网络后重试。',
        DioExceptionType.connectionError => '无法连接江苏体彩网，请检查网络后重试。',
        _ => '获取体彩7位数开奖数据失败，请稍后重试。',
      };
}

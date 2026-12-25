import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../services/double_color_ball_repository.dart';
import '../services/happy_eight_repository.dart';
import '../services/lottery_record_repair_result.dart';
import '../services/qilecai_repository.dart';
import '../services/seven_star_repository.dart';
import '../services/super_lotto_repository.dart';
import '../theme/app_colors.dart';

class LotteryRecordRepairScreen extends StatefulWidget {
  const LotteryRecordRepairScreen({super.key});

  @override
  State<LotteryRecordRepairScreen> createState() =>
      _LotteryRecordRepairScreenState();
}

class _LotteryRecordRepairScreenState extends State<LotteryRecordRepairScreen> {
  static const _historyBoxName = 'lotteryRecordRepairHistoryBox';
  static const _categoryNames = [
    '体彩大乐透',
    '体彩七星彩',
    '福彩双色球',
    '福彩快乐8',
    '福彩七乐彩',
  ];

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _superLotto = SuperLottoSyncService();
  final _sevenStar = SevenStarSyncService();
  final _doubleColorBall = DoubleColorBallSyncService();
  final _happyEight = HappyEightSyncService();
  final _qilecai = QilecaiSyncService();
  final Map<String, List<_LocalFinancialRecord>> _records = {};
  final Map<String, Set<String>> _pendingIssues = {};
  final Map<String, List<String>> _taskLogs = {};
  List<Map<dynamic, dynamic>> _history = const [];
  String? _activeCategory;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLocalRecords();
    _loadHistory();
  }

  Future<List<_LocalFinancialRecord>> _recordsFor(String category) async {
    switch (category) {
      case '体彩大乐透':
        return (await _superLotto.loadCachedDraws(limit: null))
            .map((draw) => _LocalFinancialRecord(
                  issue: draw.issue,
                  salesAmount: draw.salesAmount,
                  poolAmount: draw.poolAmount,
                ))
            .toList();
      case '体彩七星彩':
        return (await _sevenStar.loadCachedDraws(limit: null))
            .map((draw) => _LocalFinancialRecord(
                  issue: draw.issue,
                  salesAmount: draw.salesAmount,
                  poolAmount: draw.poolAmount,
                  needsWinnerSummary: draw.winnerSummary == null,
                ))
            .toList();
      case '福彩双色球':
        return (await _doubleColorBall.loadCachedDraws(limit: null))
            .map((draw) => _LocalFinancialRecord(
                  issue: draw.issue,
                  salesAmount: draw.salesAmount,
                  poolAmount: draw.poolAmount,
                ))
            .toList();
      case '福彩快乐8':
        return (await _happyEight.loadCachedDraws(limit: null))
            .map((draw) => _LocalFinancialRecord(
                  issue: draw.issue,
                  salesAmount: draw.salesAmount,
                  poolAmount: draw.poolAmount,
                ))
            .toList();
      case '福彩七乐彩':
        return (await _qilecai.loadCachedDraws(limit: null))
            .map((draw) => _LocalFinancialRecord(
                  issue: draw.issue,
                  salesAmount: draw.salesAmount,
                  poolAmount: draw.poolAmount,
                ))
            .toList();
      default:
        return const [];
    }
  }

  Future<void> _loadLocalRecords() async {
    try {
      final values = await Future.wait(
        _categoryNames.map(_recordsFor),
      );
      final loaded = <String, List<_LocalFinancialRecord>>{
        for (var index = 0; index < _categoryNames.length; index++)
          _categoryNames[index]: values[index],
      };
      final pending = <String, Set<String>>{
        for (final category in _categoryNames)
          category: (loaded[category] ?? const <_LocalFinancialRecord>[])
              .where((record) =>
                  needsLotteryAmountRepair(
                    record.salesAmount,
                    record.poolAmount,
                  ) ||
                  record.needsWinnerSummary)
              .map((record) => record.issue)
              .toSet(),
      };
      if (!mounted) return;
      setState(() {
        _records
          ..clear()
          ..addAll(loaded);
        _pendingIssues
          ..clear()
          ..addAll(pending);
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '读取本地彩票记录失败，请稍后重试。';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _repairCategory(String category) async {
    if (_activeCategory != null || _records[category] == null) return;
    final records = _records[category] ?? const <_LocalFinancialRecord>[];
    final issues = _pendingIssues[category] ?? const <String>{};
    if (issues.isEmpty && category != '体彩大乐透') {
      setState(() => _taskLogs[category] = ['暂无数据需修复']);
      await _saveHistory(LotteryRecordRepairResult(
        category: category,
        checkedCount: records.length,
        updatedCount: 0,
        skippedCount: records.length,
        failedIssues: const [],
      ));
      return;
    }

    setState(() {
      _activeCategory = category;
      _taskLogs[category] = [
        category == '体彩大乐透'
            ? '整理大乐透记录并检查待修复数据…'
            : '修复中··· ···  0/${issues.length}',
      ];
      _error = null;
    });

    LotteryRecordRepairResult result;
    try {
      // Keep a one-second quiet interval before accessing the official source.
      await Future<void>.delayed(const Duration(seconds: 1));
      result = await switch (category) {
        '体彩大乐透' => _superLotto.repairFinancialData(
            issueNumbers: issues,
            onProgress: (completed, total) =>
                _updateRepairProgress(category, completed, total),
          ),
        '体彩七星彩' => _sevenStar.repairFinancialData(
            issueNumbers: issues,
            onProgress: (completed, total) =>
                _updateRepairProgress(category, completed, total),
          ),
        '福彩双色球' => _doubleColorBall.repairFinancialData(
            issueNumbers: issues,
            onProgress: (completed, total) =>
                _updateRepairProgress(category, completed, total),
          ),
        '福彩快乐8' => _happyEight.repairFinancialData(
            issueNumbers: issues,
            onProgress: (completed, total) =>
                _updateRepairProgress(category, completed, total),
          ),
        '福彩七乐彩' => _qilecai.repairFinancialData(
            issueNumbers: issues,
            onProgress: (completed, total) =>
                _updateRepairProgress(category, completed, total),
          ),
        _ => throw StateError('Unsupported lottery category: $category'),
      };
    } catch (error) {
      result = LotteryRecordRepairResult(
        category: category,
        checkedCount: issues.length,
        updatedCount: 0,
        skippedCount: 0,
        failedIssues: issues.toList()..sort(),
        failureDetails: {
          for (final issue in issues) issue: error.toString(),
        },
      );
      if (mounted) {
        setState(() => _taskLogs[category] = [
              '修复失败：官方数据暂时不可用',
              error.toString(),
            ]);
      }
    }

    final remaining = result.failedIssues.toSet();
    final refreshedRecords =
        category == '体彩大乐透' ? await _recordsFor(category) : null;
    if (mounted) {
      setState(() {
        if (refreshedRecords != null) {
          _records[category] = refreshedRecords;
        }
        _pendingIssues[category] = remaining;
        _taskLogs[category] = [
          if (result.failedIssues.isEmpty)
            '修复完成：更新 ${result.updatedCount} 期，跳过 ${result.skippedCount} 期${result.deletedCount > 0 ? '，删除过期 ${result.deletedCount} 期' : ''}'
          else
            '修复完成：更新 ${result.updatedCount} 期，${result.failedIssues.length} 期失败${result.deletedCount > 0 ? '，删除过期 ${result.deletedCount} 期' : ''}',
          if (result.failedIssues.isNotEmpty)
            '修复失败：${result.failedIssues.join('、')}',
          ...result.failureDetails.entries.map(
            (entry) => '${entry.key}期：${entry.value}',
          ),
        ];
        _activeCategory = null;
      });
    }
    await _saveHistory(result);
  }

  void _updateRepairProgress(String category, int completed, int total) {
    if (!mounted) return;
    setState(() {
      _taskLogs[category] = ['修复中··· ···  $completed/$total'];
    });
  }

  Future<void> _loadHistory() async {
    try {
      final box = await Hive.openBox(_historyBoxName);
      final entries = box.values.whereType<Map>().toList()
        ..sort((left, right) => (right['createdAt'] as int? ?? 0)
            .compareTo(left['createdAt'] as int? ?? 0));
      if (mounted) setState(() => _history = entries);
    } catch (_) {
      // History is supplementary and does not block local checks or repairs.
    }
  }

  Future<void> _saveHistory(LotteryRecordRepairResult result) async {
    try {
      final box = await Hive.openBox(_historyBoxName);
      await box.add({
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'results': [
          {
            'category': result.category,
            'checked': result.checkedCount,
            'updated': result.updatedCount,
            'skipped': result.skippedCount,
            'failed': result.failedIssues.length,
            'failedIssues': result.failedIssues,
            'failureDetails': result.failureDetails,
            'deleted': result.deletedCount,
          }
        ],
      });
      if (box.length > 50) {
        await box.deleteAll(box.keys.take(box.length - 50).toList());
      }
      await _loadHistory();
    } catch (_) {
      if (mounted) setState(() => _error = '修复已完成，但保存修复记录失败。');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: _buildHistoryDrawer(),
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: const Text('彩票记录修复'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: '修复记录',
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '进入页面后会自动检查本地记录，检查不访问网络。点击单个玩法的修复后，只修复该玩法待处理的期数，网络请求间隔至少 1 秒。',
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 16),
          ..._categoryNames.map(_buildCategoryCard),
          if (_error != null) ...[
            const SizedBox(height: 8),
            _MessageCard(message: _error!, isError: true),
          ],
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(String category) {
    final records = _records[category];
    final pending = _pendingIssues[category];
    final isActive = _activeCategory == category;
    final isBusy = _activeCategory != null;
    final logs = _taskLogs[category] ?? const <String>[];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(_iconFor(category), color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      records == null ? '读取中…' : '本地 ${records.length} 期',
                      style: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: isBusy || records == null
                    ? null
                    : () => _repairCategory(category),
                icon: isActive
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.build_outlined, size: 18),
                label: const Text('修复'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _isLoading || records == null
                  ? '正在检查本地记录…'
                  : '待修复 ${pending?.length ?? 0} 期',
              style: TextStyle(
                color: (pending?.isNotEmpty ?? false)
                    ? AppColors.warning
                    : AppColors.textTertiary,
                fontSize: 12,
                fontWeight: (pending?.isNotEmpty ?? false)
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ),
          if (logs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...logs.map(
                    (log) => Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        log,
                        style: TextStyle(
                          color: log.contains('失败')
                              ? AppColors.danger
                              : log.contains('需要修复')
                                  ? AppColors.warning
                                  : AppColors.textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconFor(String category) => category.startsWith('体彩')
      ? Icons.sports
      : Icons.confirmation_number_outlined;

  Widget _buildHistoryDrawer() => Drawer(
        width: MediaQuery.sizeOf(context).width * .88,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('修复记录',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _history.isEmpty
                    ? const Center(child: Text('暂无修复记录'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _history.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            _buildHistoryEntry(_history[index]),
                      ),
              ),
            ],
          ),
        ),
      );

  Widget _buildHistoryEntry(Map<dynamic, dynamic> entry) {
    final time = DateTime.fromMillisecondsSinceEpoch(
      entry['createdAt'] as int? ?? 0,
    );
    final results =
        (entry['results'] as List?)?.whereType<Map>().toList() ?? [];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}  ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...results.map((result) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${result['category']}: 检查 ${result['checked']}，更新 ${result['updated']}，跳过 ${result['skipped']}，失败 ${result['failed']}${(result['deleted'] as int? ?? 0) > 0 ? '，删除过期 ${result['deleted']} 期' : ''}',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    if ((result['failedIssues'] as List?)?.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '失败项：${(result['failedIssues'] as List).join('、')}',
                          style: const TextStyle(
                              color: AppColors.danger, fontSize: 11),
                        ),
                      ),
                    if ((result['failureDetails'] as Map?)?.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          (result['failureDetails'] as Map)
                              .entries
                              .map((entry) => '${entry.key}期：${entry.value}')
                              .join('\n'),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _LocalFinancialRecord {
  final String issue;
  final String? salesAmount;
  final String? poolAmount;
  final bool needsWinnerSummary;

  const _LocalFinancialRecord({
    required this.issue,
    required this.salesAmount,
    required this.poolAmount,
    this.needsWinnerSummary = false,
  });
}

class _MessageCard extends StatelessWidget {
  final String message;
  final bool isError;

  const _MessageCard({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFF1F0) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(message,
            style: TextStyle(
                color: isError ? AppColors.danger : AppColors.primary)),
      );
}

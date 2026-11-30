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
  final Map<String, int> _recordCounts = {};
  final Map<String, String> _categoryStates = {};
  final List<LotteryRecordRepairResult> _results = [];
  List<Map<dynamic, dynamic>> _history = const [];
  String? _activeCategory;
  String? _error;
  bool _isLoading = true;
  bool _isRunning = false;
  int _completedCategories = 0;
  int _issueProgress = 0;
  int _issueTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
    _loadHistory();
  }

  Future<void> _loadCounts() async {
    try {
      final counts = await Future.wait<int>([
        _superLotto.loadCachedDraws(limit: null).then((items) => items.length),
        _sevenStar.loadCachedDraws(limit: null).then((items) => items.length),
        _doubleColorBall
            .loadCachedDraws(limit: null)
            .then((items) => items.length),
        _happyEight.loadCachedDraws(limit: null).then((items) => items.length),
        _qilecai.loadCachedDraws(limit: null).then((items) => items.length),
      ]);
      if (!mounted) return;
      setState(() {
        for (var index = 0; index < _categoryNames.length; index++) {
          _recordCounts[_categoryNames[index]] = counts[index];
        }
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

  Future<void> _loadHistory() async {
    try {
      final box = await Hive.openBox(_historyBoxName);
      final entries = box.values.whereType<Map>().toList()
        ..sort((left, right) => (right['createdAt'] as int? ?? 0)
            .compareTo(left['createdAt'] as int? ?? 0));
      if (mounted) setState(() => _history = entries);
    } catch (_) {
      // History is supplementary; a history read error does not block repair.
    }
  }

  Future<void> _startRepair() async {
    if (_isRunning || _isLoading) return;
    final count =
        _recordCounts.values.fold<int>(0, (sum, value) => sum + value);
    if (count == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('检查并修复彩票记录'),
        content: const Text(
          '将核对本地已保存的五种彩票记录。福彩和七星彩使用官方历史列表批量比对；大乐透仅对销售额或奖池缺失、格式异常的期数逐条读取公告。'
          '请求之间至少间隔 1 秒，只更新销售额和奖池，不改动号码及中奖信息。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('开始检查'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isRunning = true;
      _completedCategories = 0;
      _issueProgress = 0;
      _issueTotal = 0;
      _activeCategory = null;
      _error = null;
      _results.clear();
      _categoryStates
        ..clear()
        ..addEntries(_categoryNames.map((name) => MapEntry(name, '等待检查')));
    });

    final categoryRepairs =
        <String, Future<LotteryRecordRepairResult> Function()>{
      '体彩大乐透': () => _superLotto.repairFinancialData(
            onProgress: (completed, total) {
              if (mounted) {
                setState(() {
                  _issueProgress = completed;
                  _issueTotal = total;
                });
              }
            },
          ),
      '体彩七星彩': _sevenStar.repairFinancialData,
      '福彩双色球': _doubleColorBall.repairFinancialData,
      '福彩快乐8': _happyEight.repairFinancialData,
      '福彩七乐彩': _qilecai.repairFinancialData,
    };

    for (final entry in categoryRepairs.entries) {
      if (!mounted) return;
      setState(() {
        _activeCategory = entry.key;
        _categoryStates[entry.key] = '正在检查';
        _issueProgress = 0;
        _issueTotal = 0;
      });
      try {
        if (_completedCategories > 0) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        final result = await entry.value();
        _results.add(result);
        if (mounted) {
          setState(() {
            _categoryStates[entry.key] = result.failedIssues.isEmpty
                ? '完成：更新 ${result.updatedCount}，跳过 ${result.skippedCount}'
                : '完成：更新 ${result.updatedCount}，失败 ${result.failedIssues.length}';
          });
        }
      } catch (_) {
        final result = LotteryRecordRepairResult(
          category: entry.key,
          checkedCount: _recordCounts[entry.key] ?? 0,
          updatedCount: 0,
          skippedCount: 0,
          failedIssues: const ['请求或解析失败'],
        );
        _results.add(result);
        if (mounted) setState(() => _categoryStates[entry.key] = '请求失败');
      }
      _completedCategories++;
    }

    await _saveHistory();
    if (mounted) {
      setState(() {
        _isRunning = false;
        _activeCategory = null;
      });
      await _loadCounts();
    }
  }

  Future<void> _saveHistory() async {
    try {
      final box = await Hive.openBox(_historyBoxName);
      await box.add({
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'results': _results
            .map((result) => {
                  'category': result.category,
                  'checked': result.checkedCount,
                  'updated': result.updatedCount,
                  'skipped': result.skippedCount,
                  'failed': result.failedIssues.length,
                  'failedIssues': result.failedIssues,
                })
            .toList(),
      });
      if (box.length > 50) {
        final oldestKeys = box.keys.take(box.length - 50).toList();
        await box.deleteAll(oldestKeys);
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
            '批量比对官方历史列表，并对大乐透先筛选缺失或格式异常的金额记录。只更新销售额和奖池，号码、开奖日期及中奖信息会保留。',
            style: TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 20),
          ..._categoryNames.map(_buildCategoryCard),
          if (_error != null) ...[
            const SizedBox(height: 8),
            _MessageCard(message: _error!, isError: true),
          ],
          if (_isRunning) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _completedCategories / _categoryNames.length,
            ),
            const SizedBox(height: 8),
            Text(_activeCategory == '体彩大乐透' && _issueTotal > 0
                ? '$_activeCategory：检查待修复期数 $_issueProgress/$_issueTotal'
                : '正在检查 ${_activeCategory ?? ''}'),
          ],
          if (!_isLoading && !_isRunning) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _recordCounts.values.every((count) => count == 0)
                    ? null
                    : _startRepair,
                icon: const Icon(Icons.manage_search),
                label: const Text('检查并修复记录'),
              ),
            ),
          ],
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(String category) {
    final count = _recordCounts[category];
    final state = _categoryStates[category];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(_iconFor(category), color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  state ?? (count == null ? '读取中…' : '本地 $count 期'),
                  style: const TextStyle(
                      color: AppColors.textTertiary, fontSize: 12),
                ),
              ],
            ),
          ),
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
                      '${result['category']}: 检查 ${result['checked']}，更新 ${result['updated']}，跳过 ${result['skipped']}，失败 ${result['failed']}',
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
                  ],
                ),
              )),
        ],
      ),
    );
  }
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

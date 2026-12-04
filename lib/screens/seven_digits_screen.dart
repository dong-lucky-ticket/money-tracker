import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lottery_simulation.dart';
import '../models/seven_digits_draw.dart';
import '../services/seven_digits_crawler.dart';
import '../services/seven_digits_repository.dart';
import '../theme/app_colors.dart';
import '../utils/lottery_draw_date.dart';
import '../utils/lottery_prize_totals.dart';
import '../widgets/common/app_toast.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/sales_and_pool_section.dart';
import '../widgets/lottery/lottery_simulator_fab.dart';
import 'in_app_web_view_screen.dart';
import 'lottery_rules_screen.dart';

class SevenDigitsScreen extends StatefulWidget {
  const SevenDigitsScreen({super.key});

  @override
  State<SevenDigitsScreen> createState() => _SevenDigitsScreenState();
}

class _SevenDigitsScreenState extends State<SevenDigitsScreen> {
  final _sync = SevenDigitsSyncService();
  List<SevenDigitsDraw> _draws = const [];
  String? _error;
  String? _message;
  Timer? _messageTimer;
  bool _loading = false;
  int? _limit = 30;

  @override
  void initState() {
    super.initState();
    _loadCached();
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadCached() async {
    try {
      final draws = await _sync.loadCachedDraws(limit: _limit);
      if (mounted) setState(() => _draws = draws);
    } catch (_) {
      if (mounted) setState(() => _error = '读取本地开奖记录失败，请稍后重试。');
    }
  }

  Future<void> _refresh() async {
    if (_loading) return;
    _messageTimer?.cancel();
    setState(() {
      _loading = true;
      _error = null;
      _message = null;
    });
    try {
      final result = await _sync.refreshLatest(limit: _limit);
      if (!mounted) return;
      setState(() {
        _draws = result.draws;
        _message = result.addedDrawCount > 0
            ? '已补齐 ${result.addedDrawCount} 期遗漏记录'
            : null;
        _loading = false;
      });
      if (_message != null) {
        _messageTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _message = null);
        });
      }
    } on SevenDigitsCrawlException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = '更新体彩7位数开奖数据时发生异常，请稍后重试。';
          _loading = false;
        });
      }
    }
  }

  Future<void> _changeLimit(int value) async {
    final limit = value == -1 ? null : value;
    if (limit == _limit || _loading) return;
    setState(() => _limit = limit);
    await _loadCached();
    await _refresh();
  }

  Future<void> _delete(SevenDigitsDraw draw) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除开奖记录'),
        content: Text('确定删除第${draw.issue}期的体彩7位数开奖记录吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('删除')),
        ],
      ),
    );
    if (confirmed != true) return;
    await _sync.deleteIssue(draw.issue);
    if (mounted) {
      setState(() =>
          _draws = _draws.where((item) => item.issue != draw.issue).toList());
    }
  }

  Future<void> _showActions(SevenDigitsDraw draw) async {
    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text('第${draw.issue}期'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'refresh'),
            child: const Text('重新抓取本期'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'delete'),
            child: const Text('删除本期'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'delete') await _delete(draw);
    if (action == 'refresh') {
      try {
        final updated = await _sync.refreshAnnouncement(draw);
        setState(() {
          final index = _draws.indexWhere((item) => item.issue == draw.issue);
          if (index >= 0) _draws = [..._draws]..[index] = updated;
        });
      } catch (_) {
        setState(() => _error = '重新抓取第${draw.issue}期失败，请稍后重试。');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppBar(
          title: const Text('体彩7位数'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              onPressed: _loading ? null : _refresh,
              tooltip: '同步体彩7位数数据',
              icon: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync),
            ),
            IconButton(
              tooltip: '体彩7位数玩法规则',
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const LotteryRulesScreen(lotteryType: '体彩7位数'),
                  )),
              icon: const Icon(Icons.rule, size: 18),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: _draws.isEmpty && _loading
            ? const Center(child: CircularProgressIndicator())
            : _draws.isEmpty && _error != null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off_outlined,
                        size: 48, color: AppColors.textMuted),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: const Text('重试')),
                  ]))
                : _draws.isEmpty
                    ? const Center(
                        child: EmptyState(
                        icon: Icon(Icons.confirmation_number_outlined,
                            size: 48, color: AppColors.textMuted),
                        title: '暂无开奖记录',
                      ))
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                          children: [
                            Row(children: [
                              const Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text('体彩7位数',
                                        style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary)),
                                    SizedBox(height: 4),
                                    Text('江苏体彩网历史数据',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textTertiary)),
                                  ])),
                              PopupMenuButton<int>(
                                enabled: !_loading,
                                tooltip: '选择显示范围',
                                onSelected: _changeLimit,
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 30, child: Text('最近30期')),
                                  PopupMenuItem(
                                      value: 50, child: Text('最近50期')),
                                  PopupMenuItem(
                                      value: 100, child: Text('最近100期')),
                                  PopupMenuItem(value: -1, child: Text('全部')),
                                ],
                                child: Row(children: [
                                  Text(_limit == null ? '全部' : '最近$_limit期',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textTertiary)),
                                  const Icon(Icons.arrow_drop_down,
                                      color: AppColors.textTertiary),
                                ]),
                              ),
                            ]),
                            if (_loading) ...[
                              const SizedBox(height: 12),
                              const LinearProgressIndicator()
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              _StatusLine(_error!, error: true)
                            ],
                            if (_message != null) ...[
                              const SizedBox(height: 12),
                              _StatusLine(_message!)
                            ],
                            const SizedBox(height: 16),
                            ..._draws.map((draw) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onLongPress: () => _showActions(draw),
                                      onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                SevenDigitsAnnouncementScreen(
                                                    draw: draw,
                                                    draws: _draws,
                                                    service: _sync),
                                          )),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: AppColors.border)),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(children: [
                                                Text('第${draw.issue}期',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: AppColors
                                                            .textPrimary)),
                                                const Spacer(),
                                                Text(
                                                    formatLotteryDrawDate(
                                                        draw.publishDate),
                                                    style: const TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .textTertiary)),
                                                const SizedBox(width: 4),
                                                const Icon(Icons.chevron_right,
                                                    size: 20,
                                                    color: AppColors.textMuted),
                                              ]),
                                              const SizedBox(height: 14),
                                              Wrap(
                                                  spacing: 7,
                                                  runSpacing: 7,
                                                  children: draw.numbers
                                                      .map((n) => _Ball(n))
                                                      .toList()),
                                            ]),
                                      ),
                                    ),
                                  ),
                                )),
                          ],
                        ),
                      ),
        floatingActionButton:
            const LotterySimulatorFab(lottery: SimulationLottery.sevenDigits),
      );
}

class SevenDigitsAnnouncementScreen extends StatefulWidget {
  final SevenDigitsDraw draw;
  final List<SevenDigitsDraw> draws;
  final SevenDigitsSyncService service;

  const SevenDigitsAnnouncementScreen(
      {super.key,
      required this.draw,
      required this.draws,
      required this.service});

  @override
  State<SevenDigitsAnnouncementScreen> createState() =>
      _SevenDigitsAnnouncementScreenState();
}

class _SevenDigitsAnnouncementScreenState
    extends State<SevenDigitsAnnouncementScreen> {
  static const _switchThreshold = 120.0;
  late int _index;
  late SevenDigitsDraw _draw;
  late final PageController _pageController;
  double _overscrollDistance = 0;
  int? _overscrollDirection;
  int? _dragStartedAtEdgeDirection;
  bool _isSwitching = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _index = widget.draws.indexWhere((item) => item.issue == widget.draw.issue);
    if (_index < 0) _index = 0;
    _draw = widget.draw;
    _pageController = PageController(initialPage: _index);
    if (_draw.prizeTiers.isEmpty) _loadDetails();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    final requestedDraw = _draw;
    setState(() => _loading = true);
    try {
      final updated = await widget.service.refreshAnnouncement(requestedDraw);
      if (mounted && _draw.issue == requestedDraw.issue) {
        setState(() {
          _draw = updated;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted && _draw.issue == requestedDraw.issue) {
        setState(() => _loading = false);
      }
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      final metrics = notification.metrics;
      final isAtTop = metrics.pixels <= metrics.minScrollExtent;
      final isAtBottom = metrics.pixels >= metrics.maxScrollExtent;
      _dragStartedAtEdgeDirection = notification.dragDetails == null
          ? null
          : isAtTop && isAtBottom
              ? 0
              : isAtTop
                  ? -1
                  : isAtBottom
                      ? 1
                      : null;
      _overscrollDistance = 0;
      _overscrollDirection = null;
      return false;
    }
    if (notification is ScrollEndNotification) {
      _overscrollDistance = 0;
      _overscrollDirection = null;
      _dragStartedAtEdgeDirection = null;
    }
    if (notification is! OverscrollNotification ||
        _isSwitching ||
        notification.dragDetails == null) {
      return false;
    }

    final isAtTop =
        notification.metrics.pixels <= notification.metrics.minScrollExtent;
    final isAtBottom =
        notification.metrics.pixels >= notification.metrics.maxScrollExtent;
    final direction = notification.overscroll < 0 && isAtTop
        ? -1
        : notification.overscroll > 0 && isAtBottom
            ? 1
            : 0;
    final targetIndex = _index + direction;
    if (direction == 0 ||
        (_dragStartedAtEdgeDirection != 0 &&
            direction != _dragStartedAtEdgeDirection) ||
        targetIndex < 0 ||
        targetIndex >= widget.draws.length) {
      return false;
    }

    if (_overscrollDirection != direction) {
      _overscrollDirection = direction;
      _overscrollDistance = 0;
    }
    _overscrollDistance += notification.overscroll.abs();
    if (_overscrollDistance >= _switchThreshold) {
      _isSwitching = true;
      _overscrollDistance = 0;
      _pageController
          .animateToPage(
            targetIndex,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          )
          .whenComplete(() => _isSwitching = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppBar(
          title: Text('第${_draw.issue}期开奖公告'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              tooltip: '体彩7位数玩法规则',
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const LotteryRulesScreen(lotteryType: '体彩7位数'))),
              icon: const Icon(Icons.rule, size: 18),
            ),
          ],
        ),
        body: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.draws.length,
          onPageChanged: (index) {
            setState(() {
              _index = index;
              _draw = widget.draws[index];
              _loading = _draw.prizeTiers.isEmpty;
              _overscrollDistance = 0;
              _overscrollDirection = null;
              _dragStartedAtEdgeDirection = null;
            });
            if (_draw.prizeTiers.isEmpty) _loadDetails();
          },
          itemBuilder: (context, index) {
            final draw = index == _index ? _draw : widget.draws[index];
            return NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: ListView(
                key: PageStorageKey('seven-digits-${draw.issue}'),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: [
                  const Text('体彩7位数',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text('发布日期 ${formatLotteryDrawDate(draw.publishDate)}',
                      style: const TextStyle(color: AppColors.textTertiary)),
                  const SizedBox(height: 20),
                  _Section(
                      title: '开奖号码',
                      child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: draw.numbers
                              .map((n) => _Ball(n, size: 36))
                              .toList())),
                  const SizedBox(height: 16),
                  _Section(
                      title: '本期中奖情况',
                      child: _loading && draw.issue == _draw.issue
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()))
                          : draw.prizeTiers.isEmpty
                              ? const Text('该期中奖详情暂未解析成功。')
                              : Table(
                                  columnWidths: const {
                                    0: FlexColumnWidth(1.15),
                                    1: FlexColumnWidth(1),
                                    2: FlexColumnWidth(1.25),
                                    3: FlexColumnWidth(1.45),
                                  },
                                  border:
                                      TableBorder.all(color: AppColors.border),
                                  children: [
                                    const TableRow(
                                        decoration: BoxDecoration(
                                            color: AppColors.surfaceMuted),
                                        children: [
                                          _Cell('奖级', true),
                                          _Cell('中奖注数', true),
                                          _Cell('单注奖金', true),
                                          _Cell('应派奖金合计', true),
                                        ]),
                                    ...draw.prizeTiers
                                        .map((tier) => TableRow(children: [
                                              _Cell(tier.level),
                                              _Cell(tier.winnerCount),
                                              _Cell(tier.singlePrize),
                                              _Cell(
                                                  '${formatLotteryTotal((parseLotteryAmount(tier.winnerCount) ?? 0) * (parseLotteryAmount(tier.singlePrize) ?? 0))}元'),
                                            ])),
                                    TableRow(
                                      decoration: const BoxDecoration(
                                          color: AppColors.surfaceMuted),
                                      children: [
                                        const _Cell('合计'),
                                        const _Cell('--'),
                                        const _Cell('--'),
                                        _Cell(
                                          '${formatLotteryTotal(draw.prizeTiers.fold<num>(0, (sum, tier) {
                                            final count = parseLotteryAmount(
                                                tier.winnerCount);
                                            final prize = parseLotteryAmount(
                                                tier.singlePrize);
                                            return sum +
                                                (count == null || prize == null
                                                    ? 0
                                                    : count * prize);
                                          }))}元',
                                        ),
                                      ],
                                    ),
                                  ],
                                )),
                  if (draw.salesAmount != null || draw.poolAmount != null) ...[
                    const SizedBox(height: 16),
                    SalesAndPoolSection(
                        salesAmount: draw.salesAmount,
                        poolAmount: draw.poolAmount),
                  ],
                  const SizedBox(height: 16),
                  _Section(
                      title: '公告链接',
                      child: InkWell(
                        onTap: () => openInAppWebView(context,
                            title: '开奖公告', url: draw.announcementUrl),
                        onLongPress: () async {
                          await Clipboard.setData(
                              ClipboardData(text: draw.announcementUrl));
                          if (context.mounted) {
                            AppToast.showSuccess(context, '公告链接已复制');
                          }
                        },
                        child: Text(draw.announcementUrl,
                            style: const TextStyle(
                                color: AppColors.primary,
                                decoration: TextDecoration.underline)),
                      )),
                ],
              ),
            );
          },
        ),
      );
}

class _Ball extends StatelessWidget {
  final String number;
  final double size;
  const _Ball(this.number, {this.size = 32});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
            color: AppColors.primary, shape: BoxShape.circle),
        child: Text(number,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border)),
            child: child),
      ]);
}

class _Cell extends StatelessWidget {
  final String text;
  final bool header;
  const _Cell(this.text, [this.header = false]);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 11,
              fontWeight: header ? FontWeight.w600 : FontWeight.normal,
              color: AppColors.textSecondary)));
}

class _StatusLine extends StatelessWidget {
  final String text;
  final bool error;
  const _StatusLine(this.text, {this.error = false});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(text,
          style: TextStyle(
              color: error ? AppColors.danger : AppColors.primary,
              fontSize: 12)));
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/super_lotto_draw.dart';
import '../theme/app_colors.dart';
import '../utils/lottery_draw_date.dart';
import '../widgets/common/app_toast.dart';
import '../widgets/common/sales_and_pool_section.dart';
import 'in_app_web_view_screen.dart';
import 'lottery_rules_screen.dart';

class SuperLottoAnnouncementScreen extends StatefulWidget {
  final SuperLottoDraw draw;
  final List<SuperLottoDraw> draws;

  const SuperLottoAnnouncementScreen({
    super.key,
    required this.draw,
    List<SuperLottoDraw>? draws,
  }) : draws = draws ?? const [];

  @override
  State<SuperLottoAnnouncementScreen> createState() =>
      _SuperLottoAnnouncementScreenState();
}

class _SuperLottoAnnouncementScreenState
    extends State<SuperLottoAnnouncementScreen> {
  static const _switchThreshold = 120.0;
  late final List<SuperLottoDraw> _draws;
  late final PageController _pageController;
  late int _currentIndex;
  double _overscrollDistance = 0;
  int? _overscrollDirection;
  int? _dragStartedAtEdgeDirection;
  bool _isSwitching = false;

  @override
  void initState() {
    super.initState();
    _draws = widget.draws.isEmpty ? [widget.draw] : widget.draws;
    _currentIndex =
        _draws.indexWhere((item) => item.issue == widget.draw.issue);
    if (_currentIndex < 0) {
      _currentIndex = 0;
    }
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
    if (direction == 0 ||
        (_dragStartedAtEdgeDirection != 0 &&
            direction != _dragStartedAtEdgeDirection) ||
        (_currentIndex + direction) < 0 ||
        (_currentIndex + direction) >= _draws.length) {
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
            _currentIndex + direction,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          )
          .whenComplete(() => _isSwitching = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final draw = _draws[_currentIndex];
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: Text('第${draw.issue}期开奖公告'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LotteryRulesScreen(
                  lotteryType: '体彩大乐透',
                  issue: draw.issue,
                  primaryNumbers: draw.frontNumbers,
                  secondaryNumbers: draw.backNumbers,
                ),
              ),
            ),
            icon: const Icon(Icons.rule, size: 18),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _draws.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
            _overscrollDistance = 0;
            _overscrollDirection = null;
            _dragStartedAtEdgeDirection = null;
          });
        },
        itemBuilder: (context, index) =>
            NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: _AnnouncementBody(draw: _draws[index]),
        ),
      ),
    );
  }
}

class _AnnouncementBody extends StatelessWidget {
  final SuperLottoDraw draw;

  const _AnnouncementBody({required this.draw});

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: PageStorageKey('super-lotto-${draw.issue}'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        Text(
          '超级大乐透',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          '发布日期 ${formatLotteryDrawDate(draw.publishDate)}',
          style: const TextStyle(color: AppColors.textTertiary),
        ),
        const SizedBox(height: 20),
        _AnnouncementSection(
          title: '开奖号码',
          child: _NumberGroups(draw: draw),
        ),
        const SizedBox(height: 16),
        _AnnouncementSection(
          title: '本期中奖情况',
          child: draw.prizeTiers.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    '该期中奖表格暂未解析成功。',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textTertiary),
                  ),
                )
              : _PrizeTierTable(tiers: draw.prizeTiers),
        ),
        if (draw.winnerSummary != null) ...[
          const SizedBox(height: 16),
          _AnnouncementSection(
            title: '一等奖出自',
            child: Text(
              draw.winnerSummary!,
              style: const TextStyle(
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
        if (draw.salesAmount != null || draw.poolAmount != null) ...[
          const SizedBox(height: 16),
          SalesAndPoolSection(
            salesAmount: draw.salesAmount,
            poolAmount: draw.poolAmount,
          ),
        ],
        const SizedBox(height: 16),
        _AnnouncementSection(
          title: '公告链接',
          child: Tooltip(
            message: '点击打开，长按复制',
            child: GestureDetector(
              onTap: () => openInAppWebView(
                context,
                title: '开奖公告',
                url: draw.announcementUrl,
              ),
              onLongPress: () async {
                await Clipboard.setData(
                    ClipboardData(text: draw.announcementUrl));
                if (context.mounted) {
                  AppToast.showSuccess(context, '公告链接已复制');
                }
              },
              child: Text(
                draw.announcementUrl,
                style: const TextStyle(
                  color: AppColors.primary,
                  height: 1.5,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _AnnouncementSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _NumberGroups extends StatelessWidget {
  final SuperLottoDraw draw;

  const _NumberGroups({required this.draw});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('本期开奖号码', style: TextStyle(color: AppColors.textTertiary)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...draw.frontNumbers.map(
              (number) => _LotteryBall(number: number, color: AppColors.danger),
            ),
            ...draw.backNumbers.map(
              (number) =>
                  _LotteryBall(number: number, color: AppColors.primary),
            ),
          ],
        ),
        if (draw.drawOrderNumbers.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('本期出球顺序', style: TextStyle(color: AppColors.textTertiary)),
          const SizedBox(height: 8),
          Text(
            draw.drawOrderNumbers.join('  '),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _PrizeTierTable extends StatelessWidget {
  final List<SuperLottoPrizeTier> tiers;

  const _PrizeTierTable({required this.tiers});

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.15),
        1: FlexColumnWidth(1),
        2: FlexColumnWidth(1.25),
        3: FlexColumnWidth(1.45),
      },
      border: TableBorder.all(color: AppColors.border),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        const TableRow(
          decoration: BoxDecoration(color: AppColors.surfaceMuted),
          children: [
            _TableCell('奖级', isHeader: true),
            _TableCell('中奖注数', isHeader: true),
            _TableCell('单注奖金', isHeader: true),
            _TableCell('应派奖金合计', isHeader: true),
          ],
        ),
        ...tiers.map(
          (tier) => TableRow(
            children: [
              _TableCell(tier.level),
              _TableCell(tier.betCount),
              _TableCell(tier.singlePrize),
              _TableCell(tier.totalPrize),
            ],
          ),
        ),
      ],
    );
  }
}

class _TableCell extends StatelessWidget {
  final String text;
  final bool isHeader;

  const _TableCell(this.text, {this.isHeader = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: isHeader ? FontWeight.w600 : FontWeight.normal,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _LotteryBall extends StatelessWidget {
  final String number;
  final Color color;

  const _LotteryBall({required this.number, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        number,
        style:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}

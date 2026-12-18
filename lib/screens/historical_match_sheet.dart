import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/double_color_ball_draw.dart';
import '../models/happy_eight_draw.dart';
import '../models/qilecai_draw.dart';
import '../models/lottery_simulation.dart';
import '../models/seven_star_draw.dart';
import '../models/seven_digits_draw.dart';
import '../models/super_lotto_draw.dart';
import '../services/double_color_ball_repository.dart';
import '../services/happy_eight_repository.dart';
import '../services/qilecai_repository.dart';
import '../services/seven_star_repository.dart';
import '../services/seven_digits_repository.dart';
import '../services/super_lotto_repository.dart';
import '../theme/app_colors.dart';
import '../utils/simulation_prize_match.dart';

class _HistoricalDraw {
  final String issue;
  final DateTime date;
  final List<int> primary;
  final List<int> secondary;

  const _HistoricalDraw(this.issue, this.date, this.primary,
      [this.secondary = const []]);
}

class HistoricalMatchSheet extends StatefulWidget {
  final SimulationTicket ticket;

  const HistoricalMatchSheet({super.key, required this.ticket});

  @override
  State<HistoricalMatchSheet> createState() => _HistoricalMatchSheetState();
}

class _HistoricalMatchSheetState extends State<HistoricalMatchSheet> {
  static const _blue = Color(0xFF1D67D4);
  static const _summaryHighlight = Color(0xFFE5737A);
  List<_HistoricalDraw> _draws = const [];
  bool _loading = true;
  bool _winnersOnly = false;
  bool _numbersExpanded = true;
  int? _limit = 30;

  @override
  void initState() {
    super.initState();
    _loadDraws();
  }

  Future<void> _loadDraws() async {
    setState(() => _loading = true);
    try {
      final lottery = widget.ticket.lottery;
      late final List<_HistoricalDraw> draws;
      switch (lottery) {
        case SimulationLottery.superLotto:
          final items = await SuperLottoRepository().loadRecent(limit: _limit);
          draws = items.map(_superLotto).toList();
        case SimulationLottery.doubleColorBall:
          final items =
              await DoubleColorBallRepository().loadRecent(limit: _limit);
          draws = items.map(_doubleColorBall).toList();
        case SimulationLottery.sevenStar:
          final items = await SevenStarRepository().loadRecent(limit: _limit);
          draws = items.map(_sevenStar).toList();
        case SimulationLottery.happyEight:
          final items = await HappyEightRepository().loadRecent(limit: _limit);
          draws = items.map(_happyEight).toList();
        case SimulationLottery.qilecai:
          final items = await QilecaiRepository().loadRecent(limit: _limit);
          draws = items.map(_qilecai).toList();
        case SimulationLottery.sevenDigits:
          final items = await SevenDigitsRepository().loadRecent(limit: _limit);
          draws = items.map(_sevenDigits).toList();
      }
      if (mounted) {
        setState(() {
          _draws = draws;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _draws = const [];
          _loading = false;
        });
      }
    }
  }

  _HistoricalDraw _superLotto(SuperLottoDraw draw) => _HistoricalDraw(
      draw.issue,
      draw.publishDate,
      _numbers(draw.frontNumbers),
      _numbers(draw.backNumbers));
  _HistoricalDraw _doubleColorBall(DoubleColorBallDraw draw) => _HistoricalDraw(
      draw.issue,
      draw.publishDate,
      _numbers(draw.redNumbers),
      _numbers([draw.blueNumber]));
  _HistoricalDraw _sevenStar(SevenStarDraw draw) => _HistoricalDraw(
        draw.issue,
        draw.publishDate,
        _numbers(draw.numbers.take(6).toList()),
        _numbers(draw.numbers.skip(6).take(1).toList()),
      );
  _HistoricalDraw _sevenDigits(SevenDigitsDraw draw) =>
      _HistoricalDraw(draw.issue, draw.publishDate, _numbers(draw.numbers));
  _HistoricalDraw _happyEight(HappyEightDraw draw) =>
      _HistoricalDraw(draw.issue, draw.publishDate, _numbers(draw.numbers));
  _HistoricalDraw _qilecai(QilecaiDraw draw) => _HistoricalDraw(draw.issue,
      draw.publishDate, _numbers(draw.redNumbers), _numbers([draw.blueNumber]));
  List<int> _numbers(List<String> values) =>
      values.map((value) => int.tryParse(value) ?? -1).toList();

  String? _prizeLabel(_HistoricalDraw draw) => simulationPrizeLabel(
        ticket: widget.ticket,
        primaryDraw: draw.primary,
        secondaryDraw: draw.secondary,
      );

  List<_HistoricalDraw> get _visibleDraws => _draws
      .where((draw) => !_winnersOnly || _prizeLabel(draw) != null)
      .toList();

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final visible = _visibleDraws;
    final winningDraws =
        _draws.map((draw) => _prizeLabel(draw)).whereType<String>().toList();
    final bestPrize = winningDraws.isEmpty
        ? null
        : winningDraws.reduce((best, current) =>
            _prizeRank(current) < _prizeRank(best) ? current : best);
    return FractionallySizedBox(
      heightFactor: .94,
      child: Material(
        color: AppColors.pageBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          Container(
            color: _blue,
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 18),
            child: Column(children: [
              Row(children: [
                const Expanded(
                    child: Text('历史中奖匹配',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700))),
                IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.pop(context),
                    color: Colors.white,
                    icon: const Icon(Icons.close)),
              ]),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => setState(
                            () => _numbersExpanded = !_numbersExpanded),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            const Expanded(
                                child: Text('当前选号',
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 13))),
                            Text(ticket.playLabel,
                                style: const TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 12)),
                            const SizedBox(width: 6),
                            Icon(
                              _numbersExpanded
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                          ]),
                        ),
                      ),
                      if (_numbersExpanded) ...[
                        const SizedBox(height: 12),
                        if (ticket.lottery == SimulationLottery.sevenStar)
                          _sevenStarBalls()
                        else if (ticket.lottery ==
                            SimulationLottery.sevenDigits)
                          _sevenDigitsBalls()
                        else if (ticket.isDanTuo) ...[
                          if (ticket.isPrimaryDanTuo) ...[
                            _numberGroup(
                                ticket.lottery == SimulationLottery.superLotto
                                    ? '前胆'
                                    : '红胆',
                                ticket.primaryDan,
                                const Color(0xFF4A9BD6)),
                            const SizedBox(height: 10),
                            _numberGroup(
                                ticket.lottery == SimulationLottery.superLotto
                                    ? '前拖'
                                    : '红拖',
                                ticket.primaryTuo,
                                const Color(0xFF4A9BD6)),
                          ] else
                            _numberGroup(ticket.lottery.primaryLabel,
                                ticket.primary, const Color(0xFF4A9BD6)),
                          if (ticket.isSecondaryDanTuo) ...[
                            const SizedBox(height: 10),
                            _numberGroup('后胆', ticket.secondaryDan,
                                const Color(0xFFE7A51B)),
                            const SizedBox(height: 10),
                            _numberGroup('后拖', ticket.secondaryTuo,
                                const Color(0xFFE7A51B)),
                          ] else if (ticket.secondary.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _numberGroup(ticket.lottery.secondaryLabel,
                                ticket.secondary, const Color(0xFFE7A51B)),
                          ],
                        ] else ...[
                          _numberGroup(
                              ticket.lottery == SimulationLottery.qilecai
                                  ? '基本'
                                  : ticket.lottery.primaryLabel,
                              ticket.primary,
                              const Color(0xFF4A9BD6)),
                          if (ticket.secondary.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _numberGroup(ticket.lottery.secondaryLabel,
                                ticket.secondary, const Color(0xFFE7A51B)),
                          ],
                        ],
                      ],
                    ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(children: [
              PopupMenuButton<int>(
                tooltip: '选择历史期数',
                onSelected: (value) {
                  setState(() => _limit = value < 0 ? null : value);
                  _loadDraws();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 30, child: Text('最近30期')),
                  PopupMenuItem(value: 50, child: Text('最近50期')),
                  PopupMenuItem(value: 100, child: Text('最近100期')),
                  PopupMenuItem(value: -1, child: Text('全部已缓存')),
                ],
                child: Row(children: [
                  Text(_limit == null ? '全部已缓存' : '最近$_limit期',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Icon(Icons.arrow_drop_down)
                ]),
              ),
              const Spacer(),
              const Text('只显示中奖期次',
                  style: TextStyle(color: AppColors.textSecondary)),
              Switch.adaptive(
                  value: _winnersOnly,
                  activeColor: _blue,
                  onChanged: (value) => setState(() => _winnersOnly = value)),
            ]),
          ),
          Container(
            width: double.infinity,
            color: const Color(0xFFF3F5F7),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            child: _loading
                ? const Text('正在读取本地开奖记录…',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 14))
                : _draws.isEmpty
                    ? const Text('暂无本地开奖记录',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 14))
                    : Text.rich(
                        TextSpan(
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 14),
                          children: [
                            TextSpan(text: '已匹配${_draws.length}期 · '),
                            TextSpan(
                              text: bestPrize == null
                                  ? '最高未中奖'
                                  : bestPrize.startsWith('中')
                                      ? '最高$bestPrize'
                                      : '最高中$bestPrize',
                              style: const TextStyle(
                                  color: _summaryHighlight,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
          ),
          Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _draws.isEmpty
                      ? _empty('暂无本地开奖记录', '先在开奖页面同步该彩种的历史数据')
                      : visible.isEmpty
                          ? _empty('没有中奖期次', '关闭“只显示中奖期次”查看全部结果')
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                              itemCount: visible.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, index) =>
                                  _drawRow(visible[index]),
                            )),
          SafeArea(
              top: false,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                        onPressed: () => Navigator.pop(context),
                        style: FilledButton.styleFrom(backgroundColor: _blue),
                        child: const Text('完成')),
                  ))),
        ]),
      ),
    );
  }

  int _prizeRank(String label) {
    if (label.startsWith('中')) {
      return -int.parse(label.substring(1, label.length - 1));
    }
    if (label == '特等奖') return 0;
    const ranks = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7};
    return ranks[label.substring(0, 1)] ?? 99;
  }

  Widget _numberGroup(String label, List<int> numbers, Color color,
          {bool pad = true, _HistoricalDraw? draw, List<int>? selected}) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
              width: 42,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12))),
          Expanded(
              child: _balls(numbers,
                  color: color, pad: pad, draw: draw, selected: selected))
        ],
      );

  Widget _balls(List<int> numbers,
      {Color color = const Color(0xFF4A9BD6),
      _HistoricalDraw? draw,
      List<int>? selected,
      bool pad = true}) {
    final selectedNumbers = selected ?? widget.ticket.primary;
    final List<Widget> balls = [
      for (var index = 0; index < numbers.length; index++)
        _ball(numbers[index], color,
            hit: draw != null && selectedNumbers.contains(numbers[index]),
            pad: pad),
    ];
    final defaultSize = draw == null ? 37.0 : 34.0;
    const minSize = 24.0;
    const spacing = 5.0;
    return LayoutBuilder(builder: (context, constraints) {
      final requiredWidth = numbers.length * minSize +
          (numbers.isEmpty ? 0 : (numbers.length - 1) * spacing);
      if (constraints.maxWidth.isFinite &&
          constraints.maxWidth >= requiredWidth) {
        final size = numbers.isEmpty
            ? defaultSize
            : (constraints.maxWidth - (numbers.length - 1) * spacing) /
                numbers.length;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < numbers.length; index++) ...[
              if (index > 0) const SizedBox(width: spacing),
              _ball(numbers[index], color,
                  hit: draw != null && selectedNumbers.contains(numbers[index]),
                  pad: pad,
                  size: size.clamp(minSize, defaultSize)),
            ],
          ],
        );
      }
      return Wrap(spacing: 7, runSpacing: 7, children: balls);
    });
  }

  Widget _sevenStarBalls({_HistoricalDraw? draw}) {
    final selected = [...widget.ticket.primary, ...widget.ticket.secondary];
    final numbers =
        draw == null ? selected : [...draw.primary, ...draw.secondary];
    const spacing = 5.0;
    const minSize = 24.0;
    final defaultSize = draw == null ? 37.0 : 34.0;
    return LayoutBuilder(builder: (context, constraints) {
      if (numbers.isEmpty) return const SizedBox.shrink();
      final available =
          (constraints.maxWidth - (numbers.length - 1) * spacing) /
              numbers.length;
      final size = available.clamp(minSize, defaultSize);
      final balls = [
        for (var index = 0; index < numbers.length; index++)
          _ball(
            numbers[index],
            index < 6 ? const Color(0xFF4A9BD6) : const Color(0xFFE7A51B),
            pad: false,
            hit: draw != null &&
                index < selected.length &&
                selected[index] == numbers[index],
            size: size,
          ),
      ];
      if (available >= minSize) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < balls.length; index++) ...[
              if (index > 0) const SizedBox(width: spacing),
              balls[index],
            ],
          ],
        );
      }
      return Wrap(spacing: spacing, runSpacing: 7, children: balls);
    });
  }

  Widget _sevenDigitsBalls({_HistoricalDraw? draw}) {
    final selected = widget.ticket.primary;
    final numbers = draw?.primary ?? selected;
    const spacing = 5.0;
    const minSize = 24.0;
    const defaultSize = 34.0;
    return LayoutBuilder(builder: (context, constraints) {
      if (numbers.isEmpty) return const SizedBox.shrink();
      final available =
          (constraints.maxWidth - (numbers.length - 1) * spacing) /
              numbers.length;
      final size = available.clamp(minSize, defaultSize);
      final balls = [
        for (var index = 0; index < numbers.length; index++)
          _ball(
            numbers[index],
            const Color(0xFF4A9BD6),
            pad: false,
            hit: draw != null &&
                index < selected.length &&
                selected[index] == numbers[index],
            size: size,
          ),
      ];
      if (available >= minSize) {
        return Row(mainAxisSize: MainAxisSize.min, children: [
          for (var index = 0; index < balls.length; index++) ...[
            if (index > 0) const SizedBox(width: spacing),
            balls[index],
          ],
        ]);
      }
      return Wrap(spacing: spacing, runSpacing: 7, children: balls);
    });
  }

  Widget _ball(int number, Color color,
          {bool hit = false, bool pad = true, double size = 37}) =>
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hit ? color : Colors.white,
            border: Border.all(
                color: color.withOpacity(hit ? 1 : .65), width: hit ? 1 : .8)),
        child: Text(pad ? number.toString().padLeft(2, '0') : '$number',
            style: TextStyle(
                color: hit ? Colors.white : color,
                fontSize: size < 30
                    ? size * .42
                    : size < 35
                        ? 13
                        : 14,
                fontWeight: hit ? FontWeight.w700 : FontWeight.w500)),
      );

  Widget _drawRow(_HistoricalDraw draw) {
    final prize = _prizeLabel(draw);
    final winning = prize != null;
    final lottery = widget.ticket.lottery;
    final primaryColor = lottery == SimulationLottery.doubleColorBall ||
            lottery == SimulationLottery.qilecai
        ? AppColors.danger
        : const Color(0xFF4A9BD6);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('第${draw.issue}期',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          Text(DateFormat('yyyy-MM-dd').format(draw.date),
              style:
                  const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
          const Spacer(),
          Text(prize ?? '未中奖',
              style: TextStyle(
                  fontSize: winning ? 13 : 12,
                  color: winning ? _summaryHighlight : AppColors.textTertiary,
                  fontWeight: winning ? FontWeight.w700 : FontWeight.normal)),
        ]),
        const SizedBox(height: 11),
        if (lottery == SimulationLottery.sevenStar)
          _sevenStarBalls(draw: draw)
        else if (lottery == SimulationLottery.sevenDigits)
          _sevenDigitsBalls(draw: draw)
        else
          _drawBalls(draw, primaryColor),
      ]),
    );
  }

  Widget _drawBalls(_HistoricalDraw draw, Color primaryColor) {
    const spacing = 5.0;
    const groupSpacing = 12.0;
    const minSize = 24.0;
    const defaultSize = 34.0;
    final balls = <(int, Color, bool)>[
      for (final number in draw.primary)
        (number, primaryColor, widget.ticket.primary.contains(number)),
      for (final number in draw.secondary)
        (
          number,
          const Color(0xFFE7A51B),
          widget.ticket.lottery == SimulationLottery.qilecai
              ? widget.ticket.primary.contains(number)
              : widget.ticket.secondary.contains(number)
        ),
    ];
    final gaps = (balls.length > 1 ? (balls.length - 1) * spacing : 0) +
        (draw.primary.isNotEmpty && draw.secondary.isNotEmpty
            ? groupSpacing - spacing
            : 0);

    return LayoutBuilder(builder: (context, constraints) {
      if (balls.isEmpty) return const SizedBox.shrink();
      final availableSize = (constraints.maxWidth - gaps) / balls.length;
      final useSingleLine = availableSize >= minSize;
      final size = useSingleLine
          ? availableSize.clamp(minSize, defaultSize)
          : defaultSize;
      final children = <Widget>[
        for (var index = 0; index < balls.length; index++) ...[
          if (index > 0)
            SizedBox(
                width: index == draw.primary.length ? groupSpacing : spacing),
          _ball(balls[index].$1, balls[index].$2,
              hit: balls[index].$3, size: size),
        ],
      ];
      return useSingleLine
          ? Row(mainAxisSize: MainAxisSize.min, children: children)
          : Wrap(spacing: spacing, runSpacing: 7, children: children);
    });
  }

  Widget _empty(String title, String subtitle) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.history, size: 36, color: AppColors.textMuted),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        Text(subtitle,
            style:
                const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
      ]));
}

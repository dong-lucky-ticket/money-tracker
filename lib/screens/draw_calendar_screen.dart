import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class DrawCalendarScreen extends StatelessWidget {
  const DrawCalendarScreen({super.key});

  static const _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
  static const _lotteries = [
    ('大乐透', {DateTime.monday, DateTime.wednesday, DateTime.saturday}),
    ('七星彩', {DateTime.tuesday, DateTime.friday, DateTime.sunday}),
    (
      '7位数',
      {DateTime.tuesday, DateTime.thursday, DateTime.friday, DateTime.sunday}
    ),
    ('双色球', {DateTime.tuesday, DateTime.thursday, DateTime.sunday}),
    ('快乐8', {1, 2, 3, 4, 5, 6, 7}),
    ('七乐彩', {DateTime.monday, DateTime.wednesday, DateTime.friday}),
  ];

  @override
  Widget build(BuildContext context) {
    final availableWidth = MediaQuery.sizeOf(context).width - 32;
    const minimumColumnWidth = 60.0;
    final tableWidth = availableWidth < minimumColumnWidth * 7
        ? minimumColumnWidth * 7
        : availableWidth;
    final columnWidth = tableWidth / 7;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: const Text('开奖日历'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Text(
              '每周开奖安排',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '高亮表示该玩法在对应星期开奖。',
              style: TextStyle(color: AppColors.textTertiary, height: 1.5),
            ),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: tableWidth,
                ),
                child: Table(
                  defaultColumnWidth: FixedColumnWidth(columnWidth),
                  border: TableBorder.all(color: AppColors.border),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      decoration:
                          const BoxDecoration(color: AppColors.surfaceMuted),
                      children: _weekdays
                          .map((day) => _CalendarCell('周$day', isHeader: true))
                          .toList(),
                    ),
                    ...List.generate(_lotteries.length, (lotteryIndex) {
                      final lottery = _lotteries[lotteryIndex];
                      return TableRow(
                        children: List.generate(7, (weekdayIndex) {
                          final isDrawDay =
                              lottery.$2.contains(weekdayIndex + 1);
                          return _CalendarCell(
                            lottery.$1,
                            isHighlighted: isDrawDay,
                          );
                        }),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  final String text;
  final bool isHeader;
  final bool isHighlighted;

  const _CalendarCell(
    this.text, {
    this.isHeader = false,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        alignment: Alignment.center,
        decoration: isHighlighted
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE5FAF3), Color(0xFFFFF3D6)],
                ),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: const Color(0xFFC9EBDD)),
              )
            : null,
        child: Text(
          text,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isHeader ? 14 : 12,
            height: 1,
            fontWeight:
                isHeader || isHighlighted ? FontWeight.w700 : FontWeight.normal,
            color: isHighlighted
                ? const Color(0xFF16745F)
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../config/lottery_draw_schedule.dart';
import '../../screens/double_color_ball_screen.dart';
import '../../screens/happy_eight_screen.dart';
import '../../screens/lottery_screen.dart';
import '../../screens/seven_digits_screen.dart';
import '../../screens/qilecai_screen.dart';
import '../../screens/seven_star_screen.dart';
import '../../theme/app_colors.dart';
import 'settings_section.dart';

class LotteryManagementSection extends StatelessWidget {
  final Future<void> Function(Widget page)? onOpenPage;
  final DateTime? date;

  const LotteryManagementSection({super.key, this.onOpenPage, this.date});

  @override
  Widget build(BuildContext context) {
    final today = date ?? DateTime.now();

    return Column(
      children: [
        const SettingsSectionTitle(title: '彩票管理'),
        SettingsSectionCard(
          children: [
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: AppColors.primary,
              title: '体彩大乐透',
              titleSuffix: _todayBadgeIfDrawing('体彩大乐透', today),
              showArrow: true,
              onTap: () => _openPage(context, const LotteryScreen()),
            ),
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: Colors.deepOrange,
              title: '体彩七星彩',
              titleSuffix: _todayBadgeIfDrawing('体彩七星彩', today),
              showArrow: true,
              onTap: () => _openPage(context, const SevenStarScreen()),
            ),
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: Colors.deepOrangeAccent,
              title: '体彩7位数',
              titleSuffix: _todayBadgeIfDrawing('体彩7位数', today),
              showArrow: true,
              onTap: () => _openPage(
                context,
                const SevenDigitsScreen(),
              ),
            ),
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: Colors.redAccent,
              title: '福彩双色球',
              titleSuffix: _todayBadgeIfDrawing('福彩双色球', today),
              showArrow: true,
              onTap: () => _openPage(context, const DoubleColorBallScreen()),
            ),
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: Colors.pinkAccent,
              title: '福彩快乐8',
              titleSuffix: _todayBadgeIfDrawing('福彩快乐8', today),
              showArrow: true,
              onTap: () => _openPage(context, const HappyEightScreen()),
            ),
            SettingsItem(
              icon: Icons.confirmation_number_outlined,
              iconColor: Colors.purpleAccent,
              title: '福彩七乐彩',
              titleSuffix: _todayBadgeIfDrawing('福彩七乐彩', today),
              showArrow: true,
              isLast: true,
              onTap: () => _openPage(context, const QilecaiScreen()),
            ),
          ],
        ),
      ],
    );
  }

  Widget? _todayBadgeIfDrawing(String lotteryName, DateTime date) {
    if (!LotteryDrawSchedule.forLottery(lotteryName)
        .weekdays
        .contains(date.weekday)) {
      return null;
    }

    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE5FAF3), Color(0xFFFFF3D6)],
        ),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFFC9EBDD)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '今日开奖',
            style: TextStyle(
              color: Color(0xFF16745F),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPage(BuildContext context, Widget page) async {
    if (onOpenPage != null) {
      await onOpenPage!(page);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => page,
      ),
    );
  }
}

import 'package:expensetracker/screens/double_color_ball_screen.dart';
import 'package:expensetracker/screens/happy_eight_screen.dart';
import 'package:expensetracker/screens/lottery_screen.dart';
import 'package:expensetracker/screens/qilecai_screen.dart';
import 'package:expensetracker/screens/seven_star_screen.dart';
import 'package:expensetracker/screens/seven_digits_screen.dart';
import 'package:expensetracker/widgets/settings/lottery_management_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marks only lotteries drawing on the supplied local date',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LotteryManagementSection(date: DateTime(2026, 12, 2)),
        ),
      ),
    );

    expect(find.text('今日开奖'), findsNWidgets(3));
    for (final lottery in ['体彩大乐透', '福彩快乐8', '福彩七乐彩']) {
      final titleRow = find.ancestor(
        of: find.text(lottery),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: titleRow, matching: find.text('今日开奖')),
        findsOneWidget,
      );
    }
    for (final lottery in ['体彩七星彩', '体彩7位数', '福彩双色球']) {
      final titleRow = find.ancestor(
        of: find.text(lottery),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: titleRow, matching: find.text('今日开奖')),
        findsNothing,
      );
    }
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('lottery entries open their pages directly', (tester) async {
    final openedPages = <Widget>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LotteryManagementSection(
            onOpenPage: (page) async => openedPages.add(page),
          ),
        ),
      ),
    );

    for (final (label, pageType) in [
      ('体彩大乐透', LotteryScreen),
      ('体彩七星彩', SevenStarScreen),
      ('体彩7位数', SevenDigitsScreen),
      ('福彩双色球', DoubleColorBallScreen),
      ('福彩快乐8', HappyEightScreen),
      ('福彩七乐彩', QilecaiScreen),
    ]) {
      await tester.tap(find.text(label));
      await tester.pump();
      expect(openedPages.last.runtimeType, pageType);
    }
  });
}

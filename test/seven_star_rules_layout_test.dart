import 'package:expensetracker/screens/lottery_rules_screen.dart';
import 'package:expensetracker/theme/app_colors.dart';
import 'package:expensetracker/widgets/lottery/prize_rules_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('all lottery rules show draw times after gameplay notes',
      (tester) async {
    final schedules = <String, (String, String, String)>{
      '体彩大乐透': ('每周一、周三、周六', '约21:25', '开奖日21:00:00'),
      '福彩双色球': ('每周二、周四、周日', '约21:15', '开奖日20:00:00'),
      '体彩七星彩': ('每周二、周五、周日', '约21:25', '开奖日21:00:00'),
      '体彩7位数': (
        '每周二、周四、周五、周日',
        '14:00（江苏交通广播网 FM101.1 直播）',
        '开奖日13:50',
      ),
      '福彩快乐8': ('每天', '约21:30', '每日21:00:00'),
      '福彩七乐彩': ('每周一、周三、周五', '约21:15', '开奖日20:00:00'),
    };

    for (final entry in schedules.entries) {
      await tester.pumpWidget(
        MaterialApp(home: LotteryRulesScreen(lotteryType: entry.key)),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(entry.value.$1),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('开奖时间'), findsNWidgets(2));
      expect(find.text('开奖日期'), findsOneWidget);
      expect(find.text(entry.value.$1), findsOneWidget);
      expect(find.text(entry.value.$2), findsOneWidget);
      expect(find.text('停售时间'), findsOneWidget);
      expect(find.text(entry.value.$3), findsOneWidget);
    }
  });

  testWidgets('Jiangsu 7-digit rules use the official source and schedule',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;

    for (final width in [320.0, 390.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(MaterialApp(
        home: LotteryRulesScreen(
          key: ValueKey(width),
          lotteryType: '体彩7位数',
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('体彩7位数中奖规则'), findsOneWidget);
      expect(find.text('奖级与中奖条件'), findsOneWidget);
      expect(find.text('任意连续6位号码与开奖号码对应位置相同'), findsOneWidget);
      expect(find.text('300元'), findsOneWidget);
      expect(find.text('20元'), findsOneWidget);
      expect(find.text('5元'), findsOneWidget);
      expect(find.textContaining('85%、5%、10%'), findsOneWidget);
      expect(find.textContaining('0000000-9999999'), findsOneWidget);
      expect(find.textContaining('500万元'), findsOneWidget);
      expect(find.text('体彩7位数的玩法及中奖条件请查看下方江苏体彩网官方规则。'), findsNothing);

      await tester.scrollUntilVisible(
        find.text(
            'https://www.js-lottery.com/wfzq/seven/wfzq/cms/post-13905.html'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
            'https://www.js-lottery.com/wfzq/seven/wfzq/cms/post-13905.html'),
        findsOneWidget,
      );
      expect(find.text('来源：江苏体彩网'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Happy 8 rules show the official prize schedule and source',
      (tester) async {
    final layoutErrors = <FlutterErrorDetails>[];
    final previousErrorHandler = FlutterError.onError;
    FlutterError.onError = layoutErrors.add;
    addTearDown(() => FlutterError.onError = previousErrorHandler);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;

    for (final width in [320.0, 390.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(const MaterialApp(
        home: LotteryRulesScreen(lotteryType: '福彩快乐8'),
      ));
      await tester.pumpAndSettle();

      expect(find.text('福彩快乐8中奖规则'), findsOneWidget);
      expect(find.text('奖级与中奖条件'), findsOneWidget);
      expect(find.text('最高500万元'), findsOneWidget);
      expect(find.text('4.5元'), findsOneWidget);
      await tester.scrollUntilVisible(
          find.text('https://www.cwl.gov.cn/fcpz/yxjs/kl8/'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(
          find.text('https://www.cwl.gov.cn/fcpz/yxjs/kl8/'), findsOneWidget);
    }

    expect(layoutErrors, isEmpty,
        reason: layoutErrors.map((error) => error.toString()).join('\n'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'all prize rules retain the original table layout without overflow',
      (tester) async {
    final layoutErrors = <FlutterErrorDetails>[];
    final previousErrorHandler = FlutterError.onError;
    FlutterError.onError = layoutErrors.add;
    addTearDown(() => FlutterError.onError = previousErrorHandler);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;

    for (final width in [320.0, 390.0]) {
      tester.view.physicalSize = Size(width, 800);
      for (final lotteryType in ['体彩大乐透', '福彩双色球', '体彩七星彩']) {
        await tester.pumpWidget(
          MaterialApp(home: LotteryRulesScreen(lotteryType: lotteryType)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PrizeRulesTable), findsOneWidget);
        expect(find.text('中奖条件'), findsOneWidget);
        final ruleTable = find.byType(PrizeRulesTable);
        final tables = tester
            .widgetList<Table>(
              find.descendant(of: ruleTable, matching: find.byType(Table)),
            )
            .toList();
        final mainTable = tables.first;
        expect(mainTable.defaultColumnWidth, isA<IntrinsicColumnWidth>());
        expect(mainTable.border!.top.color, AppColors.border);
        expect(mainTable.children.first.decoration,
            const BoxDecoration(color: AppColors.surfaceMuted));
        expect(mainTable.children.first.children.length,
            lotteryType == '体彩大乐透' ? 4 : 3);
        expect(find.descendant(of: ruleTable, matching: find.text('前区')),
            findsNothing);
        expect(find.descendant(of: ruleTable, matching: find.text('后区')),
            findsNothing);
        expect(find.descendant(of: ruleTable, matching: find.text('红球')),
            findsNothing);
        expect(find.descendant(of: ruleTable, matching: find.text('蓝球')),
            findsNothing);

        final firstCondition = find.byWidget(mainTable.children[1].children[1]);
        Finder ballsWithColor(Color color) => find.descendant(
              of: firstCondition,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).shape ==
                        BoxShape.circle &&
                    (widget.decoration as BoxDecoration).color == color,
              ),
            );
        expect(ballsWithColor(AppColors.danger),
            findsNWidgets(lotteryType == '体彩大乐透' ? 5 : 6));
        expect(ballsWithColor(AppColors.primary),
            findsNWidgets(lotteryType == '体彩大乐透' ? 2 : 1));

        if (lotteryType == '体彩大乐透') {
          expect(mainTable.children.length, 8);
          expect(find.text('体彩大乐透中奖规则'), findsOneWidget);
          expect(find.text('体彩大乐透'), findsOneWidget);
          expect(find.text('奖池8亿以下'), findsOneWidget);
          expect(find.text('奖池8亿及以上'), findsOneWidget);
          expect(find.text('6666元'), findsOneWidget);
        } else if (lotteryType == '体彩七星彩') {
          expect(mainTable.children.length, 7);
          expect(find.text('体彩七星彩中奖规则'), findsOneWidget);
          expect(find.text('体彩七星彩'), findsOneWidget);
          expect(find.text('最高可中\n500万元'), findsOneWidget);
          final fourthTierCondition = mainTable.children[4].children[1];
          final alternatives = tester.widget<Table>(find.descendant(
            of: find.byWidget(fourthTierCondition),
            matching: find.byType(Table),
          ));
          expect(alternatives.children.length, 2);
        } else {
          expect(mainTable.children.length, 8);
          expect(find.text('福彩双色球中奖规则'), findsOneWidget);
          expect(find.text('福彩双色球'), findsOneWidget);
        }
      }
    }
    expect(layoutErrors, isEmpty,
        reason: layoutErrors.map((error) => error.toString()).join('\n'));
    expect(tester.takeException(), isNull);
  });
}

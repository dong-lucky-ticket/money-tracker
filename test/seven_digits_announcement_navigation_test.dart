import 'package:expensetracker/models/seven_digits_draw.dart';
import 'package:expensetracker/screens/seven_digits_screen.dart';
import 'package:expensetracker/services/seven_digits_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('seven digit announcement switches by deliberate edge swipe',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SevenDigitsDraw draw(String issue) => SevenDigitsDraw(
          issue: issue,
          publishDate: DateTime(2026, 12, 1),
          numbers: const ['0', '8', '4', '1', '9', '1', '9'],
          announcementUrl: 'https://example.com/$issue.html',
          prizeTiers: List.generate(
            8,
            (index) => SevenDigitsPrizeTier(
              level: '奖级${index + 1}',
              winnerCount: '1注',
              singlePrize: '10元',
            ),
          ),
        );

    final current = draw('26184');
    final next = draw('26183');
    await tester.pumpWidget(MaterialApp(
      home: SevenDigitsAnnouncementScreen(
        draw: current,
        draws: [current, next],
        service: SevenDigitsSyncService(),
      ),
    ));

    final list = find.byType(ListView).first;
    await tester.drag(list, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('第26184期开奖公告'), findsOneWidget);

    await tester.drag(list, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(find.text('第26184期开奖公告'), findsOneWidget);

    await tester.drag(list, const Offset(0, -140));
    await tester.pumpAndSettle();
    expect(find.text('第26183期开奖公告'), findsOneWidget);
    expect(find.text('上一期'), findsNothing);
    expect(find.text('下一期'), findsNothing);

    await tester.drag(find.byType(ListView).first, const Offset(0, 140));
    await tester.pumpAndSettle();
    expect(find.text('第26184期开奖公告'), findsOneWidget);
  });
}

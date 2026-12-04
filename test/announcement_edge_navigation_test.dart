import 'package:expensetracker/models/seven_star_draw.dart';
import 'package:expensetracker/screens/seven_star_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('reaching the bottom does not switch until pulled from the edge',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SevenStarDraw draw(String issue) => SevenStarDraw(
          issue: issue,
          publishDate: DateTime(2026, 10, 11),
          numbers: const ['0', '1', '2', '3', '4', '5', '6'],
          announcementUrl: 'https://example.com/$issue.pdf',
          prizeTiers: List.generate(
            8,
            (index) => SevenStarPrizeTier(
              level: '奖级${index + 1}',
              betCount: '1注',
              singlePrize: '10元',
              totalPrize: '10元',
            ),
          ),
        );

    final current = draw('26116');
    final next = draw('26115');
    await tester.pumpWidget(MaterialApp(
      home: SevenStarAnnouncementScreen(draw: current, draws: [current, next]),
    ));

    final list = find.byType(ListView).first;
    await tester.drag(list, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('第26116期开奖公告'), findsOneWidget);

    await tester.drag(list, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(find.text('第26116期开奖公告'), findsOneWidget);

    await tester.drag(list, const Offset(0, -140));
    await tester.pumpAndSettle();
    expect(find.text('第26115期开奖公告'), findsOneWidget);
  });
}

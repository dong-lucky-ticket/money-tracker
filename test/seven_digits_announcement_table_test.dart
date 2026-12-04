import 'package:expensetracker/models/seven_digits_draw.dart';
import 'package:expensetracker/screens/seven_digits_screen.dart';
import 'package:expensetracker/services/seven_digits_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('seven digit announcement uses compact prize table labels',
      (tester) async {
    final draw = SevenDigitsDraw(
      issue: '26184',
      publishDate: DateTime(2026, 12, 1),
      numbers: const ['0', '8', '4', '1', '9', '1', '9'],
      announcementUrl: 'https://example.com/announcement',
      prizeTiers: const [
        SevenDigitsPrizeTier(
          level: '特等奖',
          winnerCount: '2注',
          singlePrize: '300,000元',
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(
      home: SevenDigitsAnnouncementScreen(
        draw: draw,
        draws: [draw],
        service: SevenDigitsSyncService(),
      ),
    ));

    expect(find.text('中奖注数'), findsOneWidget);
    expect(find.text('本地中奖注数'), findsNothing);
    final table = tester.widget<Table>(find.byType(Table));
    expect(table.columnWidths![0], const FlexColumnWidth(1.15));
    expect(table.children.last.children, hasLength(4));
    expect(find.text('--'), findsNWidgets(2));
    expect(find.text('600,000元'), findsNWidgets(2));
    expect(find.text('合计'), findsOneWidget);
    final totalLabel = tester.widget<Text>(find.text('合计'));
    expect(totalLabel.style?.fontWeight, FontWeight.normal);
  });
}

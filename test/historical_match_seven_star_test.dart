import 'dart:io';

import 'package:expensetracker/models/lottery_simulation.dart';
import 'package:expensetracker/models/seven_star_draw.dart';
import 'package:expensetracker/screens/historical_match_sheet.dart';
import 'package:expensetracker/screens/historical_record_match_screen.dart';
import 'package:expensetracker/services/seven_star_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory hiveDirectory;

  setUp(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('seven-star-match-');
    Hive.init(hiveDirectory.path);
    if (!Hive.isAdapterRegistered(7)) {
      Hive.registerAdapter(SevenStarDrawAdapter());
    }
    if (!Hive.isAdapterRegistered(8)) {
      Hive.registerAdapter(SevenStarPrizeTierAdapter());
    }
    await SevenStarRepository().saveAll([
      SevenStarDraw(
        issue: '26134',
        publishDate: DateTime(2026, 11, 22),
        numbers: const ['7', '2', '4', '7', '6', '3', '14'],
        announcementUrl: 'https://example.com/draw',
      ),
    ]);
  });

  tearDown(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  testWidgets('Seven Star historical match shows all seven balls on one row',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ticket = SimulationTicket(
      lottery: SimulationLottery.sevenStar,
      primary: [7, 2, 4, 7, 6, 3],
      secondary: [14],
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: HistoricalMatchSheet(ticket: ticket)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('前区'), findsNothing);
    expect(find.text('后区'), findsNothing);
    expect(find.text('14'), findsWidgets);
    final balls = find.byWidgetPredicate((widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle);
    expect(balls, findsNWidgets(14));
    expect(find.text('一等奖'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all cached period can be selected in both match views',
      (tester) async {
    final ticket = SimulationTicket(
      lottery: SimulationLottery.sevenStar,
      primary: [7, 2, 4, 7, 6, 3],
      secondary: [14],
    );
    final record = SimulationRecord(
      id: 'history-match-test',
      createdAt: DateTime(2026, 12, 18),
      lottery: SimulationLottery.sevenStar,
      tickets: [ticket],
      multiple: 1,
      additional: false,
    );

    for (final view in [
      HistoricalMatchSheet(ticket: ticket),
      HistoricalRecordMatchScreen(record: record),
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: view),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('已匹配1期'), findsOneWidget);

      await tester.tap(find.text('最近30期'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('全部已缓存'));
      await tester.pumpAndSettle();
      expect(find.text('全部已缓存'), findsOneWidget);
      expect(find.textContaining('已匹配1期'), findsOneWidget);
    }

    expect(tester.takeException(), isNull);
  });
}

import 'dart:io';

import 'package:expensetracker/models/happy_eight_draw.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('fixed prize pool round-trips through Hive', () async {
    final directory = await Directory.systemTemp.createTemp('happy-eight-');
    Hive.init(directory.path);
    Hive.registerAdapter(HappyEightDrawAdapter());
    Hive.registerAdapter(HappyEightPrizeTierAdapter());
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });

    final box = await Hive.openBox<HappyEightDraw>('draws');
    await box.put(
      '2026323',
      HappyEightDraw(
        issue: '2026323',
        publishDate: DateTime(2026, 12, 3),
        numbers: List.generate(20, (index) => '${index + 1}'.padLeft(2, '0')),
        announcementUrl: 'https://example.com/2026323.shtml',
        poolAmount: '115539027.70',
        fixedPoolAmount: '211724843.16',
      ),
    );

    expect(box.get('2026323')!.poolAmount, '115539027.70');
    expect(box.get('2026323')!.fixedPoolAmount, '211724843.16');
  });
}

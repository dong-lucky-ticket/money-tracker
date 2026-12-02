import 'package:flutter/material.dart';

import '../../models/lottery_simulation.dart';
import '../../screens/betting_simulator_screen.dart';
import '../../theme/app_colors.dart';

class LotterySimulatorFab extends StatelessWidget {
  final SimulationLottery lottery;

  const LotterySimulatorFab({super.key, required this.lottery});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: null,
      tooltip: '模拟投注${lottery.shortLabel}',
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: const CircleBorder(),
      child: const Icon(Icons.casino_outlined),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BettingSimulatorScreen(initialLottery: lottery),
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class SalesAndPoolSection extends StatelessWidget {
  final String? salesAmount;
  final String? poolAmount;
  final String? fixedPoolAmount;

  const SalesAndPoolSection({
    super.key,
    this.salesAmount,
    this.poolAmount,
    this.fixedPoolAmount,
  });

  @override
  Widget build(BuildContext context) {
    if (salesAmount == null && poolAmount == null && fixedPoolAmount == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '销售与奖池',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              if (salesAmount != null)
                _InfoRow(
                    label: '本期销售额', value: '${_formatAmount(salesAmount!)}元'),
              if (poolAmount != null)
                _InfoRow(
                    label: fixedPoolAmount == null ? '开奖后奖池' : '浮动奖奖池',
                    value: '${_formatAmount(poolAmount!)}元'),
              if (fixedPoolAmount != null)
                _InfoRow(
                    label: '固定奖奖池',
                    value: '${_formatAmount(fixedPoolAmount!)}元'),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatAmount(String value) {
  final normalized = value.replaceAll(',', '').replaceFirst(RegExp(r'元$'), '');
  final match = RegExp(r'^(-?)(\d+)(\.\d+)?$').firstMatch(normalized);
  if (match == null) {
    return value;
  }

  final integer = match.group(2)!.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      );
  return '${match.group(1)}$integer${match.group(3) ?? ''}';
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

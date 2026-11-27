import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

import '../../utils/scoring.dart';

class WordDiffView extends StatelessWidget {
  final List<WordDiff> diffs;

  const WordDiffView({super.key, required this.diffs});

  static const _statusColors = {
    WordDiffStatus.correct: PlatformColors.green,
    WordDiffStatus.spelling: PlatformColors.amber,
    WordDiffStatus.substitution: PlatformColors.red,
    WordDiffStatus.omission: PlatformColors.gray,
    WordDiffStatus.insertion: PlatformColors.amber,
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: diffs.map((diff) {
        final color = _statusColors[diff.status] ?? PlatformColors.gray;
        final label = switch (diff.status) {
          WordDiffStatus.correct => diff.expected!,
          WordDiffStatus.spelling => '拼写: ${diff.expected} → ${diff.typed}',
          WordDiffStatus.substitution => '替换: ${diff.expected} → ${diff.typed}',
          WordDiffStatus.omission => '漏词: ${diff.expected}',
          WordDiffStatus.insertion => '多词: ${diff.typed}',
        };

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: diff.status == WordDiffStatus.correct
                ? color.withAlpha(20)
                : color.withAlpha(30),
            borderRadius: BorderRadius.circular(4),
            border: diff.status == WordDiffStatus.omission
                ? Border.all(color: color.withAlpha(100))
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        );
      }).toList(),
    );
  }
}

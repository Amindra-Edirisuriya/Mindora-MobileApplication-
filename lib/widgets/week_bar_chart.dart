import 'package:flutter/material.dart';

import '../theme/mindora_theme.dart';
import '../utils/format.dart';

/// Seven bars (Mon–Sun) of focus minutes, with today's bar in the deep colour.
class WeekBarChart extends StatelessWidget {
  const WeekBarChart({super.key, required this.dailySeconds, this.highlightIndex, this.height = 110});

  final List<int> dailySeconds;
  final int? highlightIndex;
  final double height;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _fullDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final max = dailySeconds.fold<int>(0, (a, b) => b > a ? b : a);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 7),
                Expanded(
                  child: Tooltip(
                    message: '${_fullDays[i]}: ${formatMinutes(dailySeconds[i] ~/ 60)}',
                    child: Semantics(
                      label: '${_fullDays[i]}, ${formatMinutes(dailySeconds[i] ~/ 60)} focused',
                      child: Container(
                        // Empty days still show a short stub so the week reads as seven slots.
                        height: max == 0 ? 4 : (dailySeconds[i] / max * height).clamp(4, height),
                        decoration: BoxDecoration(
                          color: i == highlightIndex ? p.deep : p.sage,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                            bottom: Radius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _days[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: i == highlightIndex ? p.deep : p.muted,
                    fontWeight: i == highlightIndex ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

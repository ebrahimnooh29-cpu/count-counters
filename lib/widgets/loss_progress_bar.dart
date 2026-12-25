import 'package:flutter/material.dart';

class LossProgressBar extends StatelessWidget {
  final double lossPercent;
  final double thresholdPercent;
  final String label;

  const LossProgressBar({
    super.key,
    required this.lossPercent,
    required this.thresholdPercent,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final safeThreshold = thresholdPercent < 0 ? 0.0 : thresholdPercent;
    final isNegative = lossPercent < -0.001;
    final isOver = lossPercent > safeThreshold;
    final normalizedValue = lossPercent.clamp(0.0, 100.0) / 100.0;
    final thresholdFraction = safeThreshold.clamp(0.0, 100.0) / 100.0;

    final Color barColor;
    final Color trackColor;
    final Color textColor;

    if (isNegative) {
      barColor = const Color(0xFFD97706);
      trackColor = const Color(0xFFFEF3C7);
      textColor = const Color(0xFFB45309);
    } else if (isOver) {
      barColor = const Color(0xFFDC2626);
      trackColor = const Color(0xFFFEE2E2);
      textColor = const Color(0xFFB91C1C);
    } else {
      barColor = const Color(0xFF0D9488);
      trackColor = const Color(0xFFE2E8F0);
      textColor = const Color(0xFF0F766E);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isOver || isNegative ? textColor : Colors.black87,
                ),
              ),
            ),
            Text(
              '${lossPercent.toStringAsFixed(1)}% (الحد: ${safeThreshold.toStringAsFixed(0)}%)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final markerOffset = constraints.maxWidth * thresholdFraction;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: isNegative ? 0.0 : normalizedValue,
                    minHeight: 10,
                    backgroundColor: trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
                if (safeThreshold > 0 && safeThreshold <= 100)
                  Positioned(
                    left: (markerOffset - 1)
                        .clamp(0.0, constraints.maxWidth - 2),
                    child: Container(
                      width: 2,
                      height: 14,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
              ],
            );
          },
        ),
        if (isNegative)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'تنبيه: قيمة الفاقد سالبة — تحقق من القراءات أو وحدات المشتركين.',
              style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
            ),
          ),
      ],
    );
  }
}

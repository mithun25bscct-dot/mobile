import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../features/dashboard/domain/dashboard_stats.dart';

/// Pure-Flutter grouped bar chart comparing **Online (Synced)** vs
/// **Offline (Pending)** patrol shifts per month, read directly from SQLite.
class OfflineOnlineBarChart extends StatelessWidget {
  const OfflineOnlineBarChart({
    super.key,
    required this.monthlyStats,
  });

  final List<MonthlyDutyStat> monthlyStats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Online vs Offline Shifts (Monthly)',
              style: textTheme.titleMedium?.copyWith(
                color: AppTheme.textWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Row(
              children: [
                _LegendDot(color: AppTheme.electricBlue, label: 'Online (Synced)'),
                SizedBox(width: 16),
                _LegendDot(color: AppTheme.cyanSecondary, label: 'Offline (Queued)'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 185,
              width: double.infinity,
              child: monthlyStats.isEmpty
                  ? const Center(
                      child: Text(
                        'No shift data yet',
                        style: TextStyle(color: AppTheme.textLightGrey),
                      ),
                    )
                  : CustomPaint(
                      painter: _GroupedBarPainter(monthlyStats: monthlyStats),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedBarPainter extends CustomPainter {
  _GroupedBarPainter({required this.monthlyStats});

  final List<MonthlyDutyStat> monthlyStats;

  @override
  void paint(Canvas canvas, Size size) {
    final bottomLabelHeight = 26.0;
    final topPadding = 18.0;
    final chartHeight = size.height - bottomLabelHeight - topPadding;

    final maxValue = monthlyStats.fold<int>(
      1,
      (prev, item) => math.max(prev, math.max(item.onlineCount, item.offlineCount)),
    );

    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = AppTheme.cardBorder
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = topPadding + (chartHeight / 4) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final groupWidth = size.width / monthlyStats.length;
    final barWidth = math.min(20.0, groupWidth * 0.28);
    final gap = 5.0;

    final onlinePaint = Paint()..color = AppTheme.electricBlue;
    final offlinePaint = Paint()..color = AppTheme.cyanSecondary;

    for (var i = 0; i < monthlyStats.length; i++) {
      final item = monthlyStats[i];
      final centerX = groupWidth * i + groupWidth / 2;

      final onlineH = (item.onlineCount / maxValue) * chartHeight;
      final offlineH = (item.offlineCount / maxValue) * chartHeight;

      final onlineRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          centerX - barWidth - gap / 2,
          topPadding + chartHeight - onlineH,
          barWidth,
          onlineH,
        ),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      final offlineRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          centerX + gap / 2,
          topPadding + chartHeight - offlineH,
          barWidth,
          offlineH,
        ),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );

      canvas.drawRRect(onlineRect, onlinePaint);
      canvas.drawRRect(offlineRect, offlinePaint);

      // Value labels above bars
      _drawText(
        canvas,
        '${item.onlineCount}',
        Offset(centerX - barWidth / 2 - gap / 2, topPadding + chartHeight - onlineH - 14),
        const TextStyle(color: AppTheme.textWhite, fontSize: 10, fontWeight: FontWeight.w600),
      );
      _drawText(
        canvas,
        '${item.offlineCount}',
        Offset(centerX + barWidth / 2 + gap / 2, topPadding + chartHeight - offlineH - 14),
        const TextStyle(color: AppTheme.cyanSecondary, fontSize: 10, fontWeight: FontWeight.w600),
      );

      // Month label
      _drawText(
        canvas,
        item.monthLabel,
        Offset(centerX, topPadding + chartHeight + 8),
        const TextStyle(color: AppTheme.textLightGrey, fontSize: 11, fontWeight: FontWeight.w500),
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset centerTop, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerTop.dx - tp.width / 2, centerTop.dy));
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter oldDelegate) =>
      oldDelegate.monthlyStats != monthlyStats;
}

/// Pure-Flutter donut/pie chart showing total **Online (Synced)** vs
/// **Offline (Pending Sync)** record ratio across SQLite tables.
class OfflineOnlinePieChart extends StatelessWidget {
  const OfflineOnlinePieChart({
    super.key,
    required this.distribution,
  });

  final SyncDistribution distribution;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onlinePct = (distribution.onlineRatio * 100).round();
    final offlinePct = 100 - onlinePct;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Online vs Offline Data Distribution',
              style: textTheme.titleMedium?.copyWith(
                color: AppTheme.textWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 132,
                  height: 132,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(132, 132),
                        painter: _DonutPiePainter(
                          onlineRatio: distribution.onlineRatio,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$onlinePct%',
                            style: textTheme.titleLarge?.copyWith(
                              color: AppTheme.textWhite,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Online',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppTheme.textLightGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PieStatRow(
                        color: AppTheme.electricBlue,
                        label: 'Online / Synced',
                        value: '${distribution.onlineCount} ($onlinePct%)',
                      ),
                      const SizedBox(height: 10),
                      _PieStatRow(
                        color: AppTheme.cyanSecondary,
                        label: 'Offline / Pending',
                        value: '${distribution.offlineCount} ($offlinePct%)',
                      ),
                      const SizedBox(height: 10),
                      _PieStatRow(
                        color: AppTheme.offlineColor,
                        label: 'Sync Queue Items',
                        value: '${distribution.pendingQueueCount}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPiePainter extends CustomPainter {
  _DonutPiePainter({required this.onlineRatio});

  final double onlineRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 18.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = AppTheme.cardBorder;
    canvas.drawCircle(center, radius, trackPaint);

    final onlineSweep = 2 * math.pi * onlineRatio.clamp(0.0, 1.0);
    final offlineSweep = 2 * math.pi - onlineSweep;

    if (onlineSweep > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        onlineSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt
          ..color = AppTheme.electricBlue,
      );
    }

    if (offlineSweep > 0.001) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + onlineSweep,
        offlineSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt
          ..color = AppTheme.cyanSecondary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPiePainter oldDelegate) =>
      oldDelegate.onlineRatio != onlineRatio;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.textLightGrey,
              ),
        ),
      ],
    );
  }
}

class _PieStatRow extends StatelessWidget {
  const _PieStatRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textLightGrey,
                ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppTheme.textWhite,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

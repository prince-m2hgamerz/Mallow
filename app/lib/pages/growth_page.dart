import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../insights.dart';
import '../models.dart';
import '../scope.dart';
import '../sheets/log_sheets.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui.dart';

/// Weight, height and head measurements over time. Tap a tile to switch the
/// chart; tap a measurement to edit or delete it.
class GrowthPage extends StatefulWidget {
  const GrowthPage({super.key});

  @override
  State<GrowthPage> createState() => _GrowthPageState();
}

class _GrowthPageState extends State<GrowthPage> {
  GrowthMetric _metric = GrowthMetric.weight;

  String _doodle(GrowthMetric metric) => switch (metric) {
        GrowthMetric.weight => 'teddy',
        GrowthMetric.height => 'giraffe',
        GrowthMetric.head => 'flower',
      };

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final now = store.now;
    final measurements = store.eventsOf(EventKind.growth);
    final selectedReadings = store.growthReadings(_metric);

    if (measurements.isEmpty) {
      return PageScroll(
        children: [
          const MallowTopBar(),
          const SizedBox(height: 22),
          const PageHeading(
            eyebrow: 'Off the scale',
            title: 'Growth',
            subtitle:
                'Weight, height and head size over time. Weighed at home or at a check-up, both work.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
            decoration: BoxDecoration(
              color: MallowColors.surface.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: MallowColors.border),
            ),
            child: Column(
              children: [
                const Doodle('giraffe', size: 92),
                const SizedBox(height: 12),
                Text(
                  'No measurements yet',
                  style: MallowText.display(
                    size: 22,
                    weight: 600,
                    tracking: -0.025,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Add a weight, height, head size — or all three — from your '
                  'next check-up. The chart fills in from there.',
                  style: MallowText.body(
                    size: 14,
                    color: MallowColors.inkSoft,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                EmptyActionButton(
                  label: 'Add measurement',
                  onPressed: () =>
                      openLogSheet(context, kind: EventKind.growth),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return PageScroll(
      children: [
        const MallowTopBar(),
        const SizedBox(height: 22),
        const PageHeading(
          eyebrow: 'Since day one',
          title: 'Growth',
          subtitle:
              'Weight, height and head size over time. Tap a card to change the chart.',
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final metric in GrowthMetric.values) ...[
                if (metric != GrowthMetric.values.first)
                  const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    metric: metric,
                    store: store,
                    doodle: _doodle(metric),
                    selected: _metric == metric,
                    onTap: () => setState(() => _metric = metric),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ChartCard(
          metric: _metric,
          readings: selectedReadings,
          now: now,
        ),
        const SizedBox(height: 14),
        MallowButton(
          key: const ValueKey('add-measurement'),
          label: 'Add measurement',
          icon: Icons.add_rounded,
          onPressed: () => openLogSheet(context, kind: EventKind.growth),
        ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Eyebrow('Measurements'),
              const Spacer(),
              Text(
                '${measurements.length} '
                '${measurements.length == 1 ? 'entry' : 'entries'}',
                style: MallowText.body(
                  size: 11.5,
                  color: MallowColors.inkFaint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        MallowCard(
          radius: 24,
          child: Column(
            children: [
              for (var i = 0; i < measurements.length; i++) ...[
                _MeasurementTile(event: measurements[i], now: now),
                if (i < measurements.length - 1)
                  Container(
                    height: 1,
                    margin: const EdgeInsets.only(left: 62, right: 14),
                    color: MallowColors.rule,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.metric,
    required this.store,
    required this.doodle,
    required this.selected,
    required this.onTap,
  });

  final GrowthMetric metric;
  final AppStore store;
  final String doodle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final readings = store.growthReadings(metric);
    final latest = readings.isEmpty ? null : readings.last.value;
    final change = growthChange(readings, metric);
    final valueText = latest == null ? '—' : numberLabel(latest);
    final deltaText = change ??
        (readings.isEmpty
            ? 'Nothing yet'
            : 'First ${metric.lowerLabel}');
    return Semantics(
      button: true,
      selected: selected,
      label: selected
          ? '${metric.label}, $valueText ${metric.unit}, $deltaText. Shown on chart.'
          : '${metric.label}, $valueText ${metric.unit}, $deltaText. Show on chart.',
      excludeSemantics: true,
      child: Material(
        color: selected
            ? MallowColors.paper
            : MallowColors.surface.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: MallowColors.ink.withValues(alpha: 0.06),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? MallowColors.action
                    : MallowColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Doodle(doodle, size: 28),
                    const Spacer(),
                    AnimatedOpacity(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      opacity: selected ? 1 : 0,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: MallowColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  metric.label.toUpperCase(),
                  style: MallowText.eyebrow(color: MallowColors.inkFaint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        valueText,
                        style: MallowText.display(
                          size: 25,
                          weight: 600,
                          tracking: -0.035,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          metric.unit,
                          style: MallowText.body(
                            size: 11.5,
                            weight: 500,
                            color: MallowColors.inkSoft,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  deltaText,
                  style: MallowText.body(
                    size: 11,
                    weight: 500,
                    color: MallowColors.inkSoft,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.metric,
    required this.readings,
    required this.now,
  });

  final GrowthMetric metric;
  final List<GrowthReading> readings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final latest = readings.isEmpty ? null : readings.last.value;
    final headline = latest == null
        ? 'No data yet'
        : '${numberLabel(latest)} ${metric.unit}';
    final caption = growthCaption(readings, metric, now: now);
    final spoken = readings.isEmpty
        ? 'No readings yet.'
        : readings
            .map((r) =>
                '${dateShort(r.at)}: ${numberLabel(r.value)} ${metric.unit}')
            .join('. ');
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return MallowCard(
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${metric.label} over time',
                        style: MallowText.body(
                          size: 13,
                          weight: 600,
                          color: MallowColors.ink,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        headline,
                        style: MallowText.display(
                          size: 32,
                          weight: 600,
                          tracking: -0.035,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        caption,
                        style: MallowText.body(
                          size: 12.5,
                          color: MallowColors.inkSoft,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 4),
                  child: TagPill(
                    '${readings.length} '
                    '${readings.length == 1 ? 'reading' : 'readings'}',
                    background: MallowColors.sunken,
                    foreground: MallowColors.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              container: true,
              label: '${metric.label} chart. $spoken.',
              child: ExcludeSemantics(
                child: SizedBox(
                  height: 188,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, _) => CustomPaint(
                      painter: _GrowthChartPainter(
                        readings: readings,
                        now: now,
                        progress: progress,
                        line: MallowColors.action,
                        accent: MallowColors.accent,
                        paper: MallowColors.paper,
                        grid: MallowColors.rule,
                        labelColor: MallowColors.inkFaint,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GrowthChartPainter extends CustomPainter {
  _GrowthChartPainter({
    required this.readings,
    required this.now,
    required this.progress,
    required this.line,
    required this.accent,
    required this.paper,
    required this.grid,
    required this.labelColor,
  });

  final List<GrowthReading> readings;
  final DateTime now;
  final double progress;
  final Color line;
  final Color accent;
  final Color paper;
  final Color grid;
  final Color labelColor;

  static const _left = 34.0;
  static const _right = 10.0;
  static const _top = 10.0;
  static const _bottom = 26.0;

  void _paintLabel(
    Canvas canvas,
    String text,
    Offset anchor, {
    required double alignX,
    required double alignY,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: MallowText.body(
          size: 10.5,
          weight: 500,
          color: labelColor,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    tp.paint(
      canvas,
      Offset(
        anchor.dx - tp.width * alignX,
        anchor.dy - tp.height * alignY,
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(
      _left,
      _top,
      size.width - _right,
      size.height - _bottom,
    );
    if (plot.width <= 0 || plot.height <= 0) return;

    if (readings.isEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'No readings yet',
          style: MallowText.body(
            size: 13,
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          plot.center.dx - tp.width / 2,
          plot.center.dy - tp.height / 2,
        ),
      );
      return;
    }

    var minV = readings.map((r) => r.value).reduce(math.min);
    var maxV = readings.map((r) => r.value).reduce(math.max);
    if ((maxV - minV).abs() < 0.2) {
      maxV += 0.1;
      minV -= 0.1;
    } else {
      final pad = (maxV - minV) * 0.14;
      maxV += pad;
      minV -= pad;
    }
    final span = maxV - minV;

    // Horizontal guides with values.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final t = i / 2;
      final value = maxV - span * t;
      final y = plot.top + plot.height * t;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _paintLabel(
        canvas,
        numberLabel(value),
        Offset(plot.left - 7, y),
        alignX: 1,
        alignY: 0.5,
      );
    }

    // X positions spread by time between the first and latest reading.
    final firstAt = readings.first.at.millisecondsSinceEpoch;
    final lastAt = readings.last.at.millisecondsSinceEpoch;
    final timeSpan = lastAt - firstAt;
    List<Offset> points = [
      for (final r in readings)
        Offset(
          timeSpan <= 0
              ? plot.center.dx
              : plot.left +
                  ((r.at.millisecondsSinceEpoch - firstAt) / timeSpan) *
                      plot.width,
          plot.bottom - ((r.value - minV) / span) * plot.height,
        ),
    ];

    // Clip the drawing to the plot and grow it left to right with [progress].
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(plot.left - 8, 0, plot.left + plot.width * progress + 1, size.height),
    );

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final dx = (b.dx - a.dx) * 0.4;
      linePath.cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
    }

    if (points.length > 1) {
      final area = Path.from(linePath)
        ..lineTo(points.last.dx, plot.bottom)
        ..lineTo(points.first.dx, plot.bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              line.withValues(alpha: 0.16),
              line.withValues(alpha: 0.0),
            ],
          ).createShader(plot),
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < points.length; i++) {
      final isLatest = i == points.length - 1;
      final p = points[i];
      final radius = isLatest ? 5.5 : 4.0;
      canvas.drawCircle(
        p,
        radius + 2,
        Paint()..color = paper,
      );
      canvas.drawCircle(
        p,
        radius,
        Paint()..color = isLatest ? accent : paper,
      );
      canvas.drawCircle(
        p,
        radius,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
    canvas.restore();

    // Date labels: first and last, plus the middle reading when there is one.
    final first = readings.first.at;
    final last = readings.last.at;
    if (readings.length == 1) {
      _paintLabel(
        canvas,
        '${dateShort(last)} · ${clock12(last)}',
        Offset(plot.center.dx, plot.bottom + 9),
        alignX: 0.5,
        alignY: 0,
      );
    } else {
      _paintLabel(
        canvas,
        dateShort(first),
        Offset(plot.left, plot.bottom + 9),
        alignX: 0,
        alignY: 0,
      );
      _paintLabel(
        canvas,
        isSameDay(last, now) ? 'Latest' : dateShort(last),
        Offset(plot.right, plot.bottom + 9),
        alignX: 1,
        alignY: 0,
      );
      if (readings.length >= 3) {
        final mid = readings[readings.length ~/ 2].at;
        _paintLabel(
          canvas,
          dateShort(mid),
          Offset(plot.center.dx, plot.bottom + 9),
          alignX: 0.5,
          alignY: 0,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthChartPainter oldDelegate) {
    return oldDelegate.readings != readings ||
        oldDelegate.now != now ||
        oldDelegate.progress != progress ||
        oldDelegate.line != line;
  }
}

class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({required this.event, required this.now});

  final BabyEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openLogSheet(
        context,
        kind: EventKind.growth,
        existing: event,
      ),
      splashColor: MallowColors.ink.withValues(alpha: 0.06),
      highlightColor: MallowColors.ink.withValues(alpha: 0.03),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
        child: Row(
          children: [
            const IconDisc(icon: 'growth', size: 36, iconSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    growthInline(event),
                    style: MallowText.body(
                      size: 13.5,
                      weight: 600,
                      color: MallowColors.ink,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${dateMedium(event.at)} · ${timeAgo(event.at, now)}',
                    style: MallowText.body(
                      size: 12,
                      color: MallowColors.inkSoft,
                      height: 1.3,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: MallowColors.inkFaint.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

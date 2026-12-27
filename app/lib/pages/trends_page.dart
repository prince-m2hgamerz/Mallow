import 'package:material_ui/material_ui.dart';

import '../insights.dart';
import '../models.dart';
import '../scope.dart';
import '../sheets/log_sheets.dart';
import '../theme.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui.dart';

/// Seven-day bars for feeding, sleep, diapers, pumping and tummy time, all
/// computed on the phone from the entries you logged.
class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  State<TrendsPage> createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  TrendMetric _metric = TrendMetric.feeding;

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final report = store.trendReport(_metric);
    final emptyKind = switch (_metric) {
      TrendMetric.feeding => EventKind.feed,
      TrendMetric.sleep => EventKind.sleep,
      TrendMetric.diapers => EventKind.diaper,
      TrendMetric.pump => EventKind.pump,
      TrendMetric.tummy => EventKind.tummy,
    };
    final emptyLabel = switch (_metric) {
      TrendMetric.feeding => 'Log a feed',
      TrendMetric.sleep => 'Log sleep',
      TrendMetric.diapers => 'Log a diaper',
      TrendMetric.pump => 'Log a pump',
      TrendMetric.tummy => 'Log tummy time',
    };
    return PageScroll(
      children: [
        const MallowTopBar(),
        const SizedBox(height: 22),
        const PageHeading(
          eyebrow: 'The last 7 days',
          title: 'Trends',
          subtitle:
              'A plain look at the week, day by day. Nothing is sent anywhere.',
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final metric in TrendMetric.values)
              PillChip(
                label: metric.label,
                selected: _metric == metric,
                onTap: () => setState(() => _metric = metric),
                height: 38,
              ),
          ],
        ),
        const SizedBox(height: 16),
        _ChartCard(report: report),
        const SizedBox(height: 14),
        _SummaryCard(report: report),
        if (!report.hasData) ...[
          const SizedBox(height: 14),
          MallowButton(
            label: emptyLabel,
            icon: Icons.add_rounded,
            ghost: true,
            onPressed: () => openLogSheet(context, kind: emptyKind),
          ),
        ],
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.report});

  final TrendReport report;

  String _spoken(TrendPoint p) {
    final value = p.value.round();
    return switch (report.metric) {
      TrendMetric.feeding || TrendMetric.pump => '$value millilitres',
      TrendMetric.diapers => '$value diapers',
      TrendMetric.sleep || TrendMetric.tummy => '$value minutes',
    };
  }

  @override
  Widget build(BuildContext context) {
    final spoken = report.points
        .map((p) => '${p.dayLabel}: ${_spoken(p)}')
        .join('. ');
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final maxValue = report.points.fold<double>(
      0,
      (m, p) => p.value > m ? p.value : m,
    );
    return MallowCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.chartTitle,
            style: MallowText.body(
              size: 13.5,
              weight: 600,
              color: MallowColors.ink,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            report.headline,
            style: MallowText.display(
              size: 28,
              weight: 600,
              tracking: -0.03,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            report.headlineCaption,
            style: MallowText.body(
              size: 12,
              color: MallowColors.inkFaint,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            container: true,
            label: 'Last 7 days, ${report.chartTitle.toLowerCase()}. $spoken.',
            child: ExcludeSemantics(
              child: SizedBox(
                height: 158,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final point in report.points)
                      Expanded(
                        child: _Bar(
                          point: point,
                          fraction: maxValue <= 0 ? 0 : point.value / maxValue,
                          reduceMotion: reduceMotion,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.point,
    required this.fraction,
    required this.reduceMotion,
  });

  final TrendPoint point;
  final double fraction;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final height = point.value <= 0 ? 3.0 : 9 + fraction * 103;
    final color = point.isToday
        ? MallowColors.action
        : MallowColors.action.withValues(
            alpha: point.value <= 0 ? 0.10 : 0.22,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            point.valueLabel,
            style: MallowText.body(
              size: 10.5,
              weight: point.isToday ? 700 : 500,
              color: point.isToday ? MallowColors.ink : MallowColors.inkSoft,
              height: 1.0,
              tracking: 0,
            ),
            maxLines: 1,
            softWrap: false,
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            point.dayLabel,
            style: MallowText.body(
              size: 10.5,
              weight: point.isToday ? 600 : 500,
              color: point.isToday ? MallowColors.ink : MallowColors.inkFaint,
              height: 1.0,
              tracking: 0,
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.report});

  final TrendReport report;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.44),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MallowColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.averageLabel.toUpperCase(),
            style: MallowText.eyebrow(color: MallowColors.inkFaint),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  report.averageValue,
                  style: MallowText.display(
                    size: 34,
                    weight: 600,
                    tracking: -0.035,
                    height: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    report.averageCaption,
                    style: MallowText.body(
                      size: 12.5,
                      color: MallowColors.inkSoft,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: MallowColors.rule),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final stat in report.stats)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stat.label,
                        style: MallowText.body(
                          size: 11.5,
                          color: MallowColors.inkFaint,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stat.value,
                        style: MallowText.body(
                          size: 15,
                          weight: 600,
                          color: MallowColors.ink,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            report.blurb,
            style: MallowText.body(
              size: 13.5,
              color: MallowColors.inkSoft,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

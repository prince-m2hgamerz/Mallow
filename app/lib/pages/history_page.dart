import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../insights.dart';
import '../models.dart';
import '../scope.dart';
import '../sheets/log_sheets.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui.dart';

/// Everything logged, grouped by day, newest first. Filter by kind and tap an
/// entry to edit or delete it.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  EventKind? _filter;

  String _filterLabel(EventKind kind) => switch (kind) {
        EventKind.feed => 'Feeds',
        EventKind.sleep => 'Sleep',
        EventKind.diaper => 'Diapers',
        EventKind.pump => 'Pump',
        EventKind.tummy => 'Tummy',
        EventKind.growth => 'Growth',
        EventKind.food => 'Food',
      };

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final now = store.now;
    final all = store.events;
    final filtered = _filter == null
        ? all
        : all.where((e) => e.kind == _filter).toList();

    final groups = <DateTime, List<BabyEvent>>{};
    for (final event in filtered) {
      groups.putIfAbsent(dateOnly(event.at), () => []).add(event);
    }
    final days = groups.entries.toList();

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MallowTopBar(),
                      const SizedBox(height: 22),
                      const PageHeading(
                        eyebrow: 'Everything, in one place',
                        title: 'History',
                        subtitle:
                            'Every feed, nap and change, newest first. Only on this phone.',
                      ),
                      const SizedBox(height: 18),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: [
                            PillChip(
                              label: 'All',
                              selected: _filter == null,
                              onTap: () => setState(() => _filter = null),
                              height: 38,
                            ),
                            for (final kind in EventKind.values)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: PillChip(
                                  label: _filterLabel(kind),
                                  selected: _filter == kind,
                                  onTap: () => setState(() => _filter = kind),
                                  height: 38,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              if (days.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
                  sliver: SliverToBoxAdapter(
                    child: _HistoryEmpty(filter: _filter),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 132),
                  sliver: SliverList.builder(
                    itemCount: days.length,
                    itemBuilder: (context, index) {
                      final entry = days[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == days.length - 1 ? 0 : 16,
                        ),
                        child: _DayGroup(
                          day: entry.key,
                          events: entry.value,
                          now: now,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.day,
    required this.events,
    required this.now,
  });

  final DateTime day;
  final List<BabyEvent> events;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final summary = daySummaryLine(events);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dayLabel(day, now),
                style: MallowText.body(
                  size: 13,
                  weight: 600,
                  color: MallowColors.ink,
                  height: 1.2,
                ),
              ),
              if (summary.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  summary,
                  style: MallowText.body(
                    size: 11.5,
                    color: MallowColors.inkFaint,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        MallowCard(
          radius: 24,
          child: Column(
            children: [
              for (var i = 0; i < events.length; i++) ...[
                _EventTile(event: events[i], now: now),
                if (i < events.length - 1)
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

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, required this.now});

  final BabyEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openLogSheet(
        context,
        kind: event.kind,
        existing: event,
      ),
      splashColor: MallowColors.ink.withValues(alpha: 0.06),
      highlightColor: MallowColors.ink.withValues(alpha: 0.03),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
        child: Row(
          children: [
            IconDisc(icon: event.kind.icon, size: 36, iconSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.kind.label,
                    style: MallowText.body(
                      size: 13.5,
                      weight: 600,
                      color: MallowColors.ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    eventDetail(event),
                    style: MallowText.body(
                      size: 12,
                      color: MallowColors.inkSoft,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              clock12(event.at),
              style: MallowText.body(
                size: 12,
                weight: 500,
                color: MallowColors.inkFaint,
                height: 1.2,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: MallowColors.inkFaint.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({required this.filter});

  final EventKind? filter;

  @override
  Widget build(BuildContext context) {
    final filtered = filter != null;
    final title = filtered ? 'Nothing here yet' : 'Nothing logged yet';
    final body = filtered
        ? 'No entries match this filter. Pick another one, or log from the Activity tab.'
        : 'Log a feed, a nap or a change from the Activity tab and it will show up here, newest first.';
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      decoration: BoxDecoration(
        color: MallowColors.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MallowColors.border),
      ),
      child: Column(
        children: [
          Doodle(filtered ? 'moon' : 'owl', size: 84),
          const SizedBox(height: 12),
          Text(
            title,
            style: MallowText.display(size: 22, weight: 600, tracking: -0.025),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: MallowText.body(
              size: 14,
              color: MallowColors.inkSoft,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          if (!filtered) ...[
            const SizedBox(height: 16),
            EmptyActionButton(
              label: 'Log a feed',
              onPressed: () => openLogSheet(context, kind: EventKind.feed),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../insights.dart';
import '../models.dart';
import '../scope.dart';
import '../sheets/log_sheets.dart';
import '../sheets/profile_sheets.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import '../widgets/top_bar.dart';
import '../widgets/ui.dart';

/// The home screen from the marketing page: today's baby, the AI card, the
/// nap prediction, the big Feed card and four quick-log cards.
class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final now = store.now;
    final nap = store.napWindow;
    final showNap = nap != null && !store.napDismissed;
    return PageScroll(
      children: [
        const MallowTopBar(),
        const SizedBox(height: 22),
        _BabyHeading(store: store),
        const SizedBox(height: 16),
        if (!store.aiDismissed) ...[
          const _AiCard(),
          const SizedBox(height: 10),
        ],
        if (showNap) ...[
          _NapPill(window: nap),
          const SizedBox(height: 12),
        ],
        _FeedHeroCard(store: store, now: now),
        const SizedBox(height: 12),
        _MiniGrid(store: store, now: now),
      ],
    );
  }
}

class _BabyHeading extends StatelessWidget {
  const _BabyHeading({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Today'),
              const SizedBox(height: 7),
              Text(
                store.profile.name,
                style: MallowText.display(
                  size: 36,
                  weight: 600,
                  tracking: -0.035,
                  height: 1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            store.ageText,
            style: MallowText.body(
              size: 12.5,
              weight: 500,
              color: MallowColors.inkSoft,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _AiCard extends StatelessWidget {
  const _AiCard();

  Future<void> _dismiss(BuildContext context) async {
    final store = MallowScope.read(context);
    try {
      await store.setAiDismissed(true);
    } catch (_) {
      if (context.mounted) {
        showMallowSnack(context, 'Couldn\'t dismiss the card. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MallowCard(
      color: Colors.white.withValues(alpha: 0.44),
      radius: 22,
      border: Border.all(color: MallowColors.border),
      onTap: () => showAiInfoSheet(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconDisc(icon: 'spark', size: 38, iconSize: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connect Mallow to your AI',
                    style: MallowText.body(
                      size: 13,
                      weight: 600,
                      color: MallowColors.ink,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      style: MallowText.body(
                        size: 11.5,
                        color: MallowColors.inkSoft,
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Ask questions about your baby using their real data. ',
                        ),
                        TextSpan(
                          text: 'Learn more ›',
                          style: MallowText.body(
                            size: 11.5,
                            weight: 600,
                            color: MallowColors.ink,
                            height: 1.4,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 2),
            _CardXButton(
              key: const ValueKey('dismiss-ai'),
              label: 'Dismiss AI card',
              onTap: () => _dismiss(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _NapPill extends StatelessWidget {
  const _NapPill({required this.window});

  final NapWindow window;

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.read(context);
    final range = '${clockShort(window.start)}–${clockShort(window.end)}';
    final text = Text.rich(
      TextSpan(
        style: MallowText.body(
          size: 12.5,
          weight: 450,
          color: MallowColors.inkSoft,
          height: 1.2,
        ),
        children: window.overdue
            ? [
                TextSpan(
                  text: 'Nap likely due',
                  style: MallowText.body(
                    size: 12.5,
                    weight: 600,
                    color: MallowColors.ink,
                    height: 1.2,
                  ),
                ),
              ]
            : [
                const TextSpan(text: 'Next nap likely '),
                TextSpan(
                  text: range,
                  style: MallowText.body(
                    size: 12.5,
                    weight: 600,
                    color: MallowColors.ink,
                    height: 1.2,
                  ),
                ),
              ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return Material(
      color: MallowColors.sunken,
      shape: StadiumBorder(
        side: BorderSide(color: MallowColors.ink.withValues(alpha: 0.05)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: window.overdue
                  ? 'Nap likely due. Log a nap'
                  : 'Next nap likely $range. Log a nap',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => openLogSheet(context, kind: EventKind.sleep),
                splashColor: MallowColors.ink.withValues(alpha: 0.06),
                highlightColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 4, 6),
                  child: Row(
                    children: [
                      IconDisc(
                        icon: 'moon',
                        size: 28,
                        iconSize: 15,
                        background: MallowColors.paper.withValues(alpha: 0.72),
                        tint: MallowColors.action,
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: text),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: _CardXButton(
              key: const ValueKey('dismiss-nap'),
              label: 'Dismiss nap prediction',
              onTap: store.dismissNap,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardXButton extends StatelessWidget {
  const _CardXButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 20,
          containedInkWell: true,
          customBorder: const CircleBorder(),
          splashColor: MallowColors.ink.withValues(alpha: 0.08),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              Icons.close_rounded,
              size: 17,
              color: MallowColors.inkSoft.withValues(alpha: 0.82),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedHeroCard extends StatelessWidget {
  const _FeedHeroCard({required this.store, required this.now});

  final AppStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final last = store.lastFeed;
    final meta = last == null
        ? 'Nothing logged yet'
        : 'Last feeding ${timeAgo(last.at, now)}';
    final amount = last?.amountMl?.toString() ?? '—';
    return MallowCard(
      radius: 24,
      onTap: () => openLogSheet(context, kind: EventKind.feed),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconDisc(icon: 'bottle', size: 44),
                const Spacer(),
                AddButton(
                  key: const ValueKey('quick-add-feed'),
                  size: 42,
                  semanticLabel: 'Log a feed',
                  onTap: () => openLogSheet(context, kind: EventKind.feed),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Feed',
              style: MallowText.body(
                size: 13.5,
                weight: 600,
                color: MallowColors.ink,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              meta,
              style: MallowText.body(
                size: 12.5,
                color: MallowColors.inkSoft,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 1),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount,
                      style: MallowText.display(
                        size: 62,
                        weight: 600,
                        tracking: -0.04,
                        height: 0.98,
                      ),
                    ),
                  ),
                ),
                if (last != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, bottom: 8),
                    child: Text(
                      'mL',
                      style: MallowText.body(
                        size: 15,
                        weight: 500,
                        color: MallowColors.inkSoft,
                        height: 1,
                      ),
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

class _MiniGrid extends StatelessWidget {
  const _MiniGrid({required this.store, required this.now});

  final AppStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final lastSleep = store.lastSleep;
    final lastDiaper = store.lastDiaper;
    final sleepMeta =
        lastSleep == null ? 'Nothing logged yet' : timeAgo(lastSleep.at, now);
    final diaperMeta = lastDiaper == null
        ? 'Nothing logged yet'
        : (lastDiaper.diaperType?.lowerLabel ?? 'logged');
    final pumpMeta = store.latestOf(EventKind.pump) == null
        ? 'Nothing logged yet'
        : '${store.todayPumpMl} mL today';
    final tummyMeta = store.latestOf(EventKind.tummy) == null
        ? 'Nothing logged yet'
        : '${store.todayTummyMin}m today';

    Widget row(Widget left, Widget right) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Expanded(child: right),
            ],
          ),
        );

    return Column(
      children: [
        row(
          _MiniCard(key: const ValueKey('quick-add-sleep'), icon: 'sleep', title: 'Sleep', meta: sleepMeta, kind: EventKind.sleep),
          _MiniCard(key: const ValueKey('quick-add-diaper'), icon: 'diaper', title: 'Diaper', meta: diaperMeta, kind: EventKind.diaper),
        ),
        const SizedBox(height: 12),
        row(
          _MiniCard(key: const ValueKey('quick-add-pump'), icon: 'pump', title: 'Pump', meta: pumpMeta, kind: EventKind.pump),
          _MiniCard(key: const ValueKey('quick-add-tummy'), icon: 'tummy', title: 'Tummy time', meta: tummyMeta, kind: EventKind.tummy),
        ),
      ],
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    super.key,
    required this.icon,
    required this.title,
    required this.meta,
    required this.kind,
  });

  final String icon;
  final String title;
  final String meta;
  final EventKind kind;

  @override
  Widget build(BuildContext context) {
    return MallowCard(
      radius: 22,
      onTap: () => openLogSheet(context, kind: kind),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconDisc(icon: icon, size: 36, iconSize: 18),
                const Spacer(),
                AddButton(
                  key: ValueKey('mini-add-${kind.name}'),
                  size: 34,
                  semanticLabel: 'Log ${kind.label.toLowerCase()}',
                  onTap: () => openLogSheet(context, kind: kind),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: MallowText.body(
                size: 13.5,
                weight: 600,
                color: MallowColors.ink,
                height: 1.15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              meta,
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
    );
  }
}

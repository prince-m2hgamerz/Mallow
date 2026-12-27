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

/// First tastes: when solids usually start, every food tried, how it went,
/// and which ones are common allergens. Kept on the phone like everything else.
class FoodPage extends StatelessWidget {
  const FoodPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final now = store.now;
    final groups = store.foodGroups;

    return PageScroll(
      children: [
        const MallowTopBar(),
        const SizedBox(height: 22),
        const PageHeading(
          eyebrow: 'First tastes',
          title: 'Food',
          subtitle:
              'What you have tried, how it went, and what is worth asking the doctor about.',
        ),
        const SizedBox(height: 16),
        _ReadinessCard(store: store),
        const SizedBox(height: 18),
        if (groups.isEmpty)
          _FoodEmpty()
        else ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 2, bottom: 8),
            child: Row(
              children: [
                const Eyebrow('Foods tried'),
                const Spacer(),
                Text(
                  '${groups.length} ${groups.length == 1 ? 'food' : 'foods'}',
                  style: MallowText.body(
                    size: 11.5,
                    color: MallowColors.inkFaint,
                  ),
                ),
                const SizedBox(width: 8),
                AddButton(
                  key: const ValueKey('add-food'),
                  size: 36,
                  semanticLabel: 'Log a food',
                  onTap: () => openLogSheet(context, kind: EventKind.food),
                ),
              ],
            ),
          ),
          for (var i = 0; i < groups.length; i++) ...[
            _FoodGroupCard(group: groups[i], now: now),
            if (i < groups.length - 1) const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          MallowButton(
            label: 'Log another food',
            icon: Icons.add_rounded,
            ghost: true,
            onPressed: () => openLogSheet(context, kind: EventKind.food),
          ),
        ],
        const SizedBox(height: 18),
        const InlineNote(
          'For common allergens, offer one at a time in a small amount and '
          'wait a few days before the next. Ask your doctor first if your baby '
          'has severe eczema or a known allergy. Trouble breathing or swelling '
          'is an emergency.',
          icon: Icons.shield_outlined,
        ),
      ],
    );
  }
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final profile = store.profile;
    final agePhrase = store.ageText == 'newborn'
        ? '${profile.name} is a newborn.'
        : '${profile.name} is ${store.ageText}.';
    final inWindow = store.ageMonths >= 6;
    final body = inWindow
        ? '$agePhrase Most babies are ready around 6 months: they can sit up '
            'with support, hold their head steady, and swallow food instead of '
            'pushing it out. If your baby was born early, ask your doctor '
            'about adjusted timing.'
        : '$agePhrase Most babies are ready closer to 6 months, when they can '
            'sit up with support, hold their head steady, and swallow food '
            'instead of pushing it out. Ask your doctor before starting, '
            'especially if your baby was born early.';
    const signs = [
      'Sits up with support',
      'Holds head steady',
      'Swallows food instead of pushing it out',
    ];
    return MallowCard(
      radius: 24,
      color: MallowColors.surface.withValues(alpha: 0.78),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Eyebrow(
                      'Starting solids',
                      color: MallowColors.inkSoft,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Doodle('sprout', size: 46),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              inWindow
                  ? 'The starting-solids window is here'
                  : 'Starting solids usually comes around 6 months',
              style: MallowText.display(
                size: 23,
                weight: 600,
                tracking: -0.03,
                height: 1.12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: MallowText.body(
                size: 13.5,
                color: MallowColors.inkSoft,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'SIGNS TO LOOK FOR',
              style: MallowText.eyebrow(color: MallowColors.inkSoft),
            ),
            const SizedBox(height: 8),
            for (final sign in signs)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: MallowColors.action,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sign,
                        style: MallowText.body(
                          size: 13,
                          weight: 500,
                          color: MallowColors.ink,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Breast milk or formula stays the main source of nutrition '
              'through the first year.',
              style: MallowText.body(
                size: 12,
                color: MallowColors.inkFaint,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _reactionBackground(FoodReaction reaction) => switch (reaction) {
      FoodReaction.liked => MallowColors.action,
      FoodReaction.okay => MallowColors.accent,
      FoodReaction.unsure => MallowColors.paper,
      FoodReaction.reaction => MallowColors.danger.withValues(alpha: 0.12),
    };

Color _reactionForeground(FoodReaction reaction) => switch (reaction) {
      FoodReaction.liked => MallowColors.paper,
      FoodReaction.okay => MallowColors.ink,
      FoodReaction.unsure => MallowColors.inkSoft,
      FoodReaction.reaction => MallowColors.danger,
    };

class _FoodGroupCard extends StatelessWidget {
  const _FoodGroupCard({required this.group, required this.now});

  final FoodGroup group;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final reaction = group.reaction;
    final firstDate = dateShort(group.firstAt);
    final ago = timeAgo(group.lastAt, now);
    final lastPhrase = ago == 'just now'
        ? 'just now'
        : ago == 'Yesterday'
            ? 'last yesterday'
            : 'last $ago';
    final meta = group.times == 1
        ? 'First tried $firstDate'
        : 'First tried $firstDate · ${group.times} times · $lastPhrase';
    final hasReaction = reaction == FoodReaction.reaction;
    return MallowCard(
      radius: 22,
      semanticLabel: '${group.name}, ${reaction?.label ?? 'no reaction noted'}. '
          'Edit the latest log.',
      onTap: () => openLogSheet(
        context,
        kind: EventKind.food,
        existing: group.latest,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconDisc(icon: 'food', size: 38, iconSize: 19),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: MallowText.display(
                          size: 22,
                          weight: 600,
                          tracking: -0.025,
                          height: 1.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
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
                if (reaction != null) ...[
                  const SizedBox(width: 8),
                  TagPill(
                    reaction.label,
                    background: _reactionBackground(reaction),
                    foreground: _reactionForeground(reaction),
                  ),
                ],
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: MallowColors.inkFaint.withValues(alpha: 0.7),
                ),
              ],
            ),
            if (group.allergen || hasReaction) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (group.allergen)
                    TagPill(
                      'Common allergen',
                      background: MallowColors.sunken,
                      foreground: MallowColors.inkSoft,
                    ),
                  if (hasReaction) ...[
                    if (group.allergen) const SizedBox(width: 8),
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 15,
                      color: MallowColors.danger,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Reaction noted. Pause this food and check with your '
                        'doctor.',
                        style: MallowText.body(
                          size: 12,
                          weight: 500,
                          color: MallowColors.danger,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FoodEmpty extends StatelessWidget {
  const _FoodEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        color: MallowColors.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MallowColors.border),
      ),
      child: Column(
        children: [
          const Doodle('duck', size: 88),
          const SizedBox(height: 10),
          Text(
            'Nothing tried yet',
            style: MallowText.display(
              size: 22,
              weight: 600,
              tracking: -0.025,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'When you start solids, log each new food with how it went. If it '
            'is a common allergen, flag it so you can remember what to watch.',
            style: MallowText.body(
              size: 14,
              color: MallowColors.inkSoft,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          EmptyActionButton(
            label: 'Log first food',
            onPressed: () => openLogSheet(context, kind: EventKind.food),
          ),
        ],
      ),
    );
  }
}

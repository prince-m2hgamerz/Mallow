import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Mallow's original lemon mark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/mark.svg',
      width: size,
      height: size,
      semanticsLabel: 'Mallow',
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size * 1.24),
        const SizedBox(width: 6),
        Text(
          'mallow',
          style: MallowText.display(
            size: size,
            weight: 800,
            tracking: -0.045,
            height: 1,
          ),
        ),
      ],
    );
  }
}

/// Tiny 11px tracked label, optionally led by a 22px rule.
class Eyebrow extends StatelessWidget {
  const Eyebrow(
    this.text, {
    super.key,
    this.color = MallowColors.inkFaint,
    this.line = true,
  });

  final String text;
  final Color color;
  final bool line;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (line) ...[
          Container(
            width: 22,
            height: 1.2,
            color: color.withValues(alpha: 0.55),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            text.toUpperCase(),
            style: MallowText.eyebrow(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Standard header for History, Trends, Growth and Food.
class PageHeading extends StatelessWidget {
  const PageHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow),
        const SizedBox(height: 11),
        Text(
          title,
          style: MallowText.display(
            size: 36,
            weight: 600,
            tracking: -0.035,
            height: 1.0,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: MallowText.body(
              size: 14.5,
              color: MallowColors.inkSoft,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text.toUpperCase(), style: MallowText.eyebrow()),
    );
  }
}

/// A rounded surface card with optional tap handling, border and shadow.
class MallowCard extends StatelessWidget {
  const MallowCard({
    super.key,
    required this.child,
    this.color,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.border,
    this.shadow,
    this.semanticLabel,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final BoxBorder? border;
  final List<BoxShadow>? shadow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: shape,
        splashColor: MallowColors.ink.withValues(alpha: 0.06),
        highlightColor: MallowColors.ink.withValues(alpha: 0.035),
        child: content,
      );
    }
    Widget card = Material(
      color: color ?? MallowColors.surface,
      borderRadius: shape,
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    if (border != null) {
      card = DecoratedBox(
        decoration: BoxDecoration(borderRadius: shape, border: border),
        child: card,
      );
    }
    if (shadow != null) {
      card = DecoratedBox(
        decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow),
        child: card,
      );
    }
    return Semantics(
      button: onTap != null ? true : null,
      label: semanticLabel,
      child: card,
    );
  }
}

/// Round paper disc with one of Mallow's outline UI icons.
class IconDisc extends StatelessWidget {
  const IconDisc({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize,
    this.background,
    this.tint = MallowColors.ink,
  });

  final String icon;
  final double size;
  final double? iconSize;
  final Color? background;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? MallowColors.paper.withValues(alpha: 0.54),
        shape: BoxShape.circle,
      ),
      child: SvgPicture.asset(
        'assets/icons/$icon.svg',
        width: iconSize ?? size * 0.5,
        height: iconSize ?? size * 0.5,
        colorFilter: mallowTint(tint),
        excludeFromSemantics: true,
      ),
    );
  }
}

/// Full-colour original doodle used in empty states and info sheets.
class Doodle extends StatelessWidget {
  const Doodle(this.name, {super.key, this.size = 84});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/doodles/$name.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// Dark circular plus button for logging from a card.
class AddButton extends StatelessWidget {
  const AddButton({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    this.size = 40,
  });

  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: MallowColors.ink,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          splashColor: MallowColors.paper.withValues(alpha: 0.18),
          highlightColor: MallowColors.paper.withValues(alpha: 0.08),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/plus.svg',
                width: size * 0.46,
                height: size * 0.46,
                colorFilter: mallowTint(MallowColors.paper),
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped selectable chip used for filters, presets and reactions.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 40,
    this.horizontalPadding = 14,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double horizontalPadding;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? MallowColors.paper : MallowColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? MallowColors.ink : MallowColors.sunken,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? Colors.transparent : MallowColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          splashColor: (selected ? MallowColors.paper : MallowColors.ink)
              .withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          // No alignment here on purpose: inside a Wrap (sheets, Trends) the
          // pill must hug its label, not stretch to the full row width.
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MallowText.body(
                      size: 13.5,
                      weight: selected ? 600 : 500,
                      color: fg,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Filled ink pill (primary) or outlined ghost pill (secondary).
class MallowButton extends StatelessWidget {
  const MallowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.ghost = false,
    this.expand = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool ghost;
  final bool expand;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = ghost ? MallowColors.ink : MallowColors.paper;
    final shape = StadiumBorder(
      side: ghost
          ? BorderSide(color: MallowColors.ink.withValues(alpha: 0.2))
          : BorderSide.none,
    );
    final button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: ghost ? Colors.transparent : MallowColors.ink,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          splashColor: (ghost ? MallowColors.ink : MallowColors.paper)
              .withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MallowText.body(
                      size: 15.5,
                      weight: 600,
                      color: fg,
                      height: 1.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final wrapped = Semantics(
      button: true,
      enabled: enabled,
      child: button,
    );
    return expand ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}

/// Quiet text action, used for delete and tertiary actions.
class MallowTextButton extends StatelessWidget {
  const MallowTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = MallowColors.inkSoft,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        splashColor: MallowColors.ink.withValues(alpha: 0.06),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: MallowText.body(size: 14.5, weight: 600, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small bordered note for honest caveats and safety copy.
class InlineNote extends StatelessWidget {
  const InlineNote(this.text, {super.key, this.icon = Icons.info_outline_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: MallowColors.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MallowColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: MallowColors.inkSoft),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: MallowText.body(
                size: 12.5,
                color: MallowColors.inkSoft,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard scrolling page body: safe top, centred at 600px on tablets,
/// with room at the bottom for the floating tab bar.
class PageScroll extends StatelessWidget {
  const PageScroll({super.key, required this.children});

  final List<Widget> children;

  static const pagePadding = EdgeInsets.fromLTRB(20, 8, 20, 132);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: pagePadding,
            physics: const ClampingScrollPhysics(),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// A small non-interactive pill for food reactions and tags.
class TagPill extends StatelessWidget {
  const TagPill(
    this.label, {
    super.key,
    this.background = MallowColors.paper,
    this.foreground = MallowColors.ink,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: MallowText.body(
          size: 11.5,
          weight: 600,
          color: foreground,
          height: 1.1,
        ),
      ),
    );
  }
}

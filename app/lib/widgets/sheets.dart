import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';
import 'ui.dart';

// ---------------------------------------------------------------------------
// Modal sheet plumbing
// ---------------------------------------------------------------------------

Future<T?> showMallowSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x801D1D1B),
    elevation: 0,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => child,
  );
}

/// Paper sheet with rounded top corners, a grab handle, scroll support and
/// padding that lifts above the keyboard.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedPadding(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        decoration: const BoxDecoration(
          color: MallowColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MallowColors.ink.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.icon,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final String? icon;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          IconDisc(icon: icon!, size: 44),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: MallowText.display(size: 24, weight: 600, tracking: -0.03),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: MallowText.body(size: 13, color: MallowColors.inkSoft),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        _SheetCloseButton(
          key: const ValueKey('sheet-close'),
          onTap: onClose,
        ),
      ],
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      child: Material(
        color: MallowColors.sunken,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.close_rounded, size: 21, color: MallowColors.ink),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Snacks and confirmation dialogs
// ---------------------------------------------------------------------------

void showMallowSnackWith(
  ScaffoldMessengerState messenger,
  double bottomInset,
  String message,
) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, 100 + bottomInset),
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Shows a dry, short confirmation above the floating tab bar.
void showMallowSnack(BuildContext context, String message) {
  showMallowSnackWith(
    ScaffoldMessenger.of(context),
    MediaQuery.viewPaddingOf(context).bottom,
    message,
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      title: Text(
        title,
        style: MallowText.display(size: 22, weight: 600, tracking: -0.025),
      ),
      content: Text(
        body,
        style: MallowText.body(size: 15, color: MallowColors.inkSoft),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: MallowColors.inkSoft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            'Cancel',
            style: MallowText.body(
              size: 14.5,
              weight: 600,
              color: MallowColors.inkSoft,
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: MallowColors.ink,
            foregroundColor: MallowColors.paper,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          child: Text(
            confirmLabel,
            style: MallowText.body(
              size: 14.5,
              weight: 600,
              color: MallowColors.paper,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

// ---------------------------------------------------------------------------
// Controls used in sheets
// ---------------------------------------------------------------------------

class PresetOption<T> {
  const PresetOption(this.value, this.label);

  final T value;
  final String label;
}

/// Wrap of preset pills. Selected preset is filled ink.
class PresetPills<T> extends StatelessWidget {
  const PresetPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<PresetOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          PillChip(
            label: option.label,
            selected: option.value == selected,
            onTap: () => onSelected(option.value),
            height: 42,
            horizontalPadding: 15,
          ),
      ],
    );
  }
}

/// Big value with round minus / plus buttons.
class StepCounter extends StatelessWidget {
  const StepCounter({
    super.key,
    required this.valueText,
    required this.onDecrease,
    required this.onIncrease,
    this.unit,
    this.decreaseLabel = 'Decrease',
    this.increaseLabel = 'Increase',
  });

  final String valueText;
  final String? unit;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final String decreaseLabel;
  final String increaseLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          label: decreaseLabel,
          onTap: onDecrease,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  valueText,
                  style: MallowText.display(
                    size: 46,
                    weight: 600,
                    tracking: -0.04,
                    height: 1,
                  ),
                ),
                if (unit != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, bottom: 5),
                    child: Text(
                      unit!,
                      style: MallowText.body(
                        size: 15,
                        weight: 500,
                        color: MallowColors.inkSoft,
                        height: 1.1,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _StepButton(
          icon: Icons.add_rounded,
          label: increaseLabel,
          onTap: onIncrease,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: enabled
            ? MallowColors.ink
            : MallowColors.surface.withValues(alpha: 0.7),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          splashColor: MallowColors.paper.withValues(alpha: 0.16),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              icon,
              size: 26,
              color: enabled
                  ? MallowColors.paper
                  : MallowColors.ink.withValues(alpha: 0.28),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quick "Now / 15m / 30m / 1h ago" pills plus a custom date & time picker.
class WhenPicker extends StatelessWidget {
  const WhenPicker({
    super.key,
    required this.value,
    required this.now,
    required this.onChanged,
    this.label = 'When',
  });

  final DateTime value;
  final DateTime now;
  final ValueChanged<DateTime> onChanged;
  final String label;

  static const _presets = [
    ('Now', 0),
    ('15m ago', 15),
    ('30m ago', 30),
    ('1h ago', 60),
  ];

  bool _matches(DateTime base, Duration ago) {
    final target = base.subtract(ago);
    return value.difference(target).inSeconds.abs() < 90;
  }

  Future<void> _pickOther(BuildContext context) async {
    final picked = await pickDateTime(context, initial: value, now: now);
    if (picked != null) onChanged(picked);
  }

  String _customLabel() {
    if (isSameDay(value, now)) return clock12(value);
    return '${dateShort(value)}, ${clock12(value)}';
  }

  @override
  Widget build(BuildContext context) {
    final base = floorMinute(now);
    final matchesPreset = _presets.any(
      (p) => _matches(base, Duration(minutes: p.$2)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in _presets)
              PillChip(
                label: preset.$1,
                selected: _matches(base, Duration(minutes: preset.$2)),
                onTap: () => onChanged(base.subtract(Duration(minutes: preset.$2))),
                height: 42,
                horizontalPadding: 15,
              ),
            PillChip(
              label: matchesPreset ? 'Other time…' : _customLabel(),
              selected: !matchesPreset,
              onTap: () => _pickOther(context),
              height: 42,
              horizontalPadding: 15,
            ),
          ],
        ),
      ],
    );
  }
}

/// Date and time pickers back to back. Future times clamp to now.
Future<DateTime?> pickDateTime(
  BuildContext context, {
  required DateTime initial,
  required DateTime now,
}) async {
  final firstDay = DateTime(now.year - 3, now.month, now.day);
  final lastDay = dateOnly(now);
  var start = dateOnly(initial);
  if (start.isAfter(lastDay)) start = lastDay;
  if (start.isBefore(firstDay)) start = firstDay;
  final pickedDay = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: firstDay,
    lastDate: lastDay,
    helpText: 'Pick a day',
  );
  if (pickedDay == null || !context.mounted) return null;
  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    helpText: 'Pick a time',
  );
  if (pickedTime == null) return null;
  var result = DateTime(
    pickedDay.year,
    pickedDay.month,
    pickedDay.day,
    pickedTime.hour,
    pickedTime.minute,
  );
  if (result.isAfter(now)) result = floorMinute(now);
  return result;
}

/// Plain page-level button used inside empty states.
class EmptyActionButton extends StatelessWidget {
  const EmptyActionButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return MallowButton(
      label: label,
      onPressed: onPressed,
      expand: false,
      icon: Icons.add_rounded,
    );
  }
}

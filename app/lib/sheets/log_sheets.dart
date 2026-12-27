import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../insights.dart';
import '../models.dart';
import '../scope.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import '../widgets/ui.dart';

/// Opens the right logging sheet for [kind]. Pass [existing] to edit.
Future<void> openLogSheet(
  BuildContext context, {
  required EventKind kind,
  BabyEvent? existing,
}) {
  final store = MallowScope.read(context);
  final Widget sheet = switch (kind) {
    EventKind.feed => FeedSheet(store: store, existing: existing),
    EventKind.sleep => SleepSheet(store: store, existing: existing),
    EventKind.diaper => DiaperSheet(store: store, existing: existing),
    EventKind.pump => PumpSheet(store: store, existing: existing),
    EventKind.tummy => TummySheet(store: store, existing: existing),
    EventKind.growth => GrowthSheet(store: store, existing: existing),
    EventKind.food => FoodSheet(store: store, existing: existing),
  };
  return showMallowSheet<void>(context, sheet);
}

/// Shared delete flow: confirm, remove from the store, close the sheet and
/// confirm with a snack. Throws if the local save fails so the sheet can show
/// an inline error.
Future<void> _deleteEntry(
  BuildContext context,
  AppStore store,
  BabyEvent existing,
) async {
  final ok = await confirmAction(
    context,
    title: 'Delete this entry?',
    body: 'This removes the ${existing.kind.noun} logged at '
        '${clock12(existing.at)} from this phone. It can\'t be undone.',
    confirmLabel: 'Delete',
  );
  if (!ok || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final inset = MediaQuery.viewPaddingOf(context).bottom;
  await store.removeEvent(existing.id);
  if (!context.mounted) return;
  Navigator.of(context).pop();
  showMallowSnackWith(messenger, inset, 'Entry deleted.');
}

class _SheetError extends StatelessWidget {
  const _SheetError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MallowColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 16,
              color: MallowColors.danger,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: MallowText.body(
                size: 13,
                weight: 500,
                color: MallowColors.danger,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Feed
// ---------------------------------------------------------------------------

class FeedSheet extends StatefulWidget {
  const FeedSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<FeedSheet> createState() => _FeedSheetState();
}

class _FeedSheetState extends State<FeedSheet> {
  late int _amount;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final start = widget.existing?.amountMl ?? widget.store.lastFeed?.amountMl ?? 120;
    _amount = start.clamp(10, 400);
    _when = widget.existing?.at ?? floorMinute(widget.store.now);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.feed,
      at: at,
      amountMl: _amount,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing ? 'Feed updated.' : 'Feed logged: $_amount mL.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Couldn\'t delete. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'bottle',
            title: editing ? 'Edit feed' : 'Log a feed',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('Amount'),
          StepCounter(
            valueText: '$_amount',
            unit: 'mL',
            decreaseLabel: '10 mL less',
            increaseLabel: '10 mL more',
            onDecrease: _amount > 10 ? () => setState(() => _amount -= 10) : null,
            onIncrease: _amount < 400 ? () => setState(() => _amount += 10) : null,
          ),
          const SizedBox(height: 12),
          PresetPills<int>(
            options: const [
              PresetOption(60, '60 mL'),
              PresetOption(90, '90 mL'),
              PresetOption(120, '120 mL'),
              PresetOption(150, '150 mL'),
              PresetOption(180, '180 mL'),
            ],
            selected: _amount,
            onSelected: (v) => setState(() => _amount = v),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save feed',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sleep
// ---------------------------------------------------------------------------

class SleepSheet extends StatefulWidget {
  const SleepSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<SleepSheet> {
  late int _minutes;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  static const _presets = [20, 30, 45, 60, 90, 120, 180, 540];

  @override
  void initState() {
    super.initState();
    final start = widget.existing?.durationMin ?? 30;
    _minutes = start.clamp(5, 960);
    _when = widget.existing?.at ?? floorMinute(widget.store.now);
  }

  void _bump(int direction) {
    final current = _minutes;
    final step = direction > 0
        ? (current < 60 ? 5 : (current < 180 ? 15 : 30))
        : (current <= 60 ? 5 : (current <= 180 ? 15 : 30));
    setState(() => _minutes = (current + direction * step).clamp(5, 960));
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.sleep,
      at: at,
      durationMin: _minutes,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing ? 'Sleep updated.' : 'Sleep logged: ${durationShort(_minutes)}.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'sleep',
            title: editing ? 'Edit sleep' : 'Log sleep',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('How long?'),
          StepCounter(
            valueText: durationShort(_minutes),
            decreaseLabel: 'Shorter sleep',
            increaseLabel: 'Longer sleep',
            onDecrease: _minutes > 5 ? () => _bump(-1) : null,
            onIncrease: _minutes < 960 ? () => _bump(1) : null,
          ),
          const SizedBox(height: 12),
          PresetPills<int>(
            options: [
              for (final m in _presets) PresetOption(m, durationShort(m)),
            ],
            selected: _minutes,
            onSelected: (v) => setState(() => _minutes = v),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            label: 'Woke up',
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save sleep',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Diaper
// ---------------------------------------------------------------------------

class DiaperSheet extends StatefulWidget {
  const DiaperSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<DiaperSheet> createState() => _DiaperSheetState();
}

class _DiaperSheetState extends State<DiaperSheet> {
  late DiaperType _type;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _type = widget.existing?.diaperType ?? DiaperType.wet;
    _when = widget.existing?.at ?? floorMinute(widget.store.now);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.diaper,
      at: at,
      diaperType: _type,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing
            ? 'Diaper updated.'
            : 'Diaper logged: ${_type.label.toLowerCase()}.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    const names = {
      DiaperType.wet: 'Wet',
      DiaperType.soiled: 'Soiled',
      DiaperType.both: 'Both',
    };
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'diaper',
            title: editing ? 'Edit diaper' : 'Log a diaper',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('What was in it?'),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final type in DiaperType.values)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: type == DiaperType.values.last ? 0 : 8,
                      ),
                      child: _DiaperTile(
                        title: names[type]!,
                        hint: type.hint,
                        selected: _type == type,
                        onTap: () => setState(() => _type = type),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save diaper',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiaperTile extends StatelessWidget {
  const _DiaperTile({
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? MallowColors.paper : MallowColors.ink;
    final sub = selected
        ? MallowColors.paper.withValues(alpha: 0.7)
        : MallowColors.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? MallowColors.ink : MallowColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: (selected ? MallowColors.paper : MallowColors.ink)
              .withValues(alpha: 0.1),
          child: Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: selected
                        ? MallowColors.accent
                        : MallowColors.ink.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: MallowText.body(
                    size: 13.5,
                    weight: 600,
                    color: fg,
                    height: 1.15,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  hint,
                  style: MallowText.body(
                    size: 10.5,
                    weight: 450,
                    color: sub,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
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

// ---------------------------------------------------------------------------
// Pump
// ---------------------------------------------------------------------------

class PumpSheet extends StatefulWidget {
  const PumpSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<PumpSheet> createState() => _PumpSheetState();
}

class _PumpSheetState extends State<PumpSheet> {
  late int _amount;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final start = widget.existing?.amountMl ?? widget.store.lastPump?.amountMl ?? 90;
    _amount = start.clamp(10, 500);
    _when = widget.existing?.at ?? floorMinute(widget.store.now);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.pump,
      at: at,
      amountMl: _amount,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing ? 'Pump updated.' : 'Pump logged: $_amount mL.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'pump',
            title: editing ? 'Edit pump' : 'Log a pump',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('Amount'),
          StepCounter(
            valueText: '$_amount',
            unit: 'mL',
            decreaseLabel: '10 mL less',
            increaseLabel: '10 mL more',
            onDecrease: _amount > 10 ? () => setState(() => _amount -= 10) : null,
            onIncrease: _amount < 500 ? () => setState(() => _amount += 10) : null,
          ),
          const SizedBox(height: 12),
          PresetPills<int>(
            options: const [
              PresetOption(60, '60 mL'),
              PresetOption(90, '90 mL'),
              PresetOption(120, '120 mL'),
              PresetOption(150, '150 mL'),
              PresetOption(180, '180 mL'),
            ],
            selected: _amount,
            onSelected: (v) => setState(() => _amount = v),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save pump',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tummy time
// ---------------------------------------------------------------------------

class TummySheet extends StatefulWidget {
  const TummySheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<TummySheet> createState() => _TummySheetState();
}

class _TummySheetState extends State<TummySheet> {
  late int _minutes;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final start = widget.existing?.durationMin ?? widget.store.lastTummy?.durationMin ?? 10;
    _minutes = start.clamp(5, 240);
    _when = widget.existing?.at ?? floorMinute(widget.store.now);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.tummy,
      at: at,
      durationMin: _minutes,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing ? 'Tummy time updated.' : 'Tummy time logged: ${_minutes}m.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'tummy',
            title: editing ? 'Edit tummy time' : 'Log tummy time',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('How long?'),
          StepCounter(
            valueText: '$_minutes',
            unit: 'min',
            decreaseLabel: '5 minutes less',
            increaseLabel: '5 minutes more',
            onDecrease: _minutes > 5 ? () => setState(() => _minutes = (_minutes - 5).clamp(5, 240)) : null,
            onIncrease: _minutes < 240 ? () => setState(() => _minutes = (_minutes + 5).clamp(5, 240)) : null,
          ),
          const SizedBox(height: 12),
          PresetPills<int>(
            options: const [
              PresetOption(5, '5m'),
              PresetOption(10, '10m'),
              PresetOption(15, '15m'),
              PresetOption(20, '20m'),
              PresetOption(30, '30m'),
              PresetOption(45, '45m'),
            ],
            selected: _minutes,
            onSelected: (v) => setState(() => _minutes = v),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save tummy time',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Growth
// ---------------------------------------------------------------------------

class GrowthSheet extends StatefulWidget {
  const GrowthSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<GrowthSheet> createState() => _GrowthSheetState();
}

class _GrowthSheetState extends State<GrowthSheet> {
  late final TextEditingController _weight;
  late final TextEditingController _height;
  late final TextEditingController _head;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  static String _initial(double? value) => value == null ? '' : numberLabel(value);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _weight = TextEditingController(text: _initial(e?.weightKg));
    _height = TextEditingController(text: _initial(e?.heightCm));
    _head = TextEditingController(text: _initial(e?.headCm));
    _when = e?.at ?? floorMinute(widget.store.now);
  }

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    _head.dispose();
    super.dispose();
  }

  String? _latestHint(GrowthMetric metric) {
    final readings = widget.store.growthReadings(metric);
    if (readings.isEmpty) return null;
    return 'Last ${numberLabel(readings.last.value)}';
  }

  double? _parse(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  bool _hasBadNumber(TextEditingController c) {
    final text = c.text.trim();
    return text.isNotEmpty && double.tryParse(text) == null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final weight = _parse(_weight);
    final height = _parse(_height);
    final head = _parse(_head);
    String? error;
    if (_hasBadNumber(_weight) || _hasBadNumber(_height) || _hasBadNumber(_head)) {
      error = 'Use numbers only, like 6.4.';
    } else if (weight == null && height == null && head == null) {
      error = 'Add at least one measurement.';
    } else if (weight != null && (weight < 0.5 || weight > 40)) {
      error = 'Weight should be between 0.5 and 40 kg.';
    } else if (height != null && (height < 20 || height > 150)) {
      error = 'Height should be between 20 and 150 cm.';
    } else if (head != null && (head < 20 || head > 70)) {
      error = 'Head should be between 20 and 70 cm.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.growth,
      at: at,
      weightKg: weight,
      heightCm: height,
      headCm: head,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final parts = [
      if (weight != null) '${numberLabel(weight)} kg',
      if (height != null) '${numberLabel(height)} cm',
      if (head != null) 'head ${numberLabel(head)} cm',
    ].join(', ');
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        editing ? 'Measurement updated.' : 'Measurement saved: $parts.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'growth',
            title: editing ? 'Edit measurement' : 'Add measurement',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 14),
          Text(
            'Leave blank anything you didn\'t measure.',
            style: MallowText.body(size: 13, color: MallowColors.inkSoft),
          ),
          const SizedBox(height: 18),
          _NumberField(
            label: 'Weight',
            unit: 'kg',
            controller: _weight,
            hint: _latestHint(GrowthMetric.weight),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          _NumberField(
            label: 'Height',
            unit: 'cm',
            controller: _height,
            hint: _latestHint(GrowthMetric.height),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          _NumberField(
            label: 'Head',
            unit: 'cm',
            controller: _head,
            hint: _latestHint(GrowthMetric.head),
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save measurement',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.unit,
    required this.controller,
    required this.textInputAction,
    this.hint,
  });

  final String label;
  final String unit;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: textInputAction,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          style: MallowText.body(size: 17, weight: 500, color: MallowColors.ink),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          decoration: InputDecoration(
            hintText: hint,
            suffixText: unit,
            suffixStyle: MallowText.body(size: 13.5, weight: 500, color: MallowColors.inkFaint),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Food
// ---------------------------------------------------------------------------

class FoodSheet extends StatefulWidget {
  const FoodSheet({super.key, required this.store, this.existing});

  final AppStore store;
  final BabyEvent? existing;

  @override
  State<FoodSheet> createState() => _FoodSheetState();
}

class _FoodSheetState extends State<FoodSheet> {
  late final TextEditingController _name;
  late FoodReaction _reaction;
  late bool _allergen;
  late DateTime _when;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.foodName ?? '');
    _reaction = e?.foodReaction ?? FoodReaction.liked;
    _allergen = e?.foodAllergen ?? false;
    _when = e?.at ?? floorMinute(widget.store.now);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Add a food name.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final now = widget.store.now;
    final at = _when.isAfter(now) ? floorMinute(now) : _when;
    final draft = BabyEvent(
      id: widget.existing?.id ?? '',
      kind: EventKind.food,
      at: at,
      foodName: name,
      foodReaction: _reaction,
      foodAllergen: _allergen,
    );
    final editing = widget.existing != null;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final message = editing
        ? 'Food updated.'
        : _reaction == FoodReaction.reaction
            ? 'Food logged: $name. Reaction noted.'
            : 'Food logged: $name.';
    try {
      if (editing) {
        await widget.store.updateEvent(draft);
      } else {
        await widget.store.addEvent(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(messenger, inset, message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    try {
      await _deleteEntry(context, widget.store, existing);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn\'t delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final now = widget.store.now;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'food',
            title: editing ? 'Edit food' : 'Log a food',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('Food'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            maxLength: 40,
            style: MallowText.body(size: 17, weight: 500, color: MallowColors.ink),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: const InputDecoration(
              hintText: 'Pear, oats, peanut…',
              counterText: '',
            ),
          ),
          const SizedBox(height: 20),
          const FieldLabel('Reaction'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reaction in FoodReaction.values)
                PillChip(
                  label: reaction.label,
                  selected: _reaction == reaction,
                  onTap: () => setState(() => _reaction = reaction),
                  height: 42,
                  horizontalPadding: 15,
                ),
            ],
          ),
          AnimatedSize(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _reaction == FoodReaction.reaction
                ? const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: InlineNote(
                      'Reaction noted. Pause that food and check with your doctor. '
                      'Trouble breathing or swelling is an emergency.',
                      icon: Icons.error_outline_rounded,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 20),
          _AllergenToggle(
            key: const ValueKey('allergen-toggle'),
            value: _allergen,
            onChanged: (v) => setState(() => _allergen = v),
          ),
          const SizedBox(height: 22),
          WhenPicker(
            value: _when,
            now: now,
            onChanged: (v) => setState(() => _when = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _SheetError(_error!),
          ],
          const SizedBox(height: 22),
          MallowButton(
            label: editing ? 'Save changes' : 'Save food',
            onPressed: _saving ? null : _save,
          ),
          if (editing) ...[
            const SizedBox(height: 4),
            Center(
              child: MallowTextButton(
                label: 'Delete entry',
                onPressed: _saving ? null : _delete,
                color: MallowColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AllergenToggle extends StatelessWidget {
  const _AllergenToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MallowColors.surface.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onChanged(!value),
        splashColor: MallowColors.ink.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Common allergen',
                      style: MallowText.body(
                        size: 13.5,
                        weight: 600,
                        color: MallowColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Milk, egg, peanut, tree nuts, wheat, soy, sesame, fish, shellfish.',
                      style: MallowText.body(
                        size: 11.5,
                        color: MallowColors.inkSoft,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeTrackColor: MallowColors.ink,
                activeThumbColor: MallowColors.accent,
                inactiveThumbColor: MallowColors.paper,
                inactiveTrackColor: MallowColors.surface,
                trackOutlineColor: WidgetStateProperty.all(
                  MallowColors.ink.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

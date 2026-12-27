import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import '../widgets/ui.dart';

Future<void> showProfileSheet(BuildContext context, {bool setup = false}) {
  final store = MallowScope.read(context);
  return showMallowSheet<void>(
    context,
    ProfileSheet(store: store, startInSetup: setup),
  );
}

Future<void> showAiInfoSheet(BuildContext context) {
  final store = MallowScope.read(context);
  return showMallowSheet<void>(context, AiInfoSheet(store: store));
}

// ---------------------------------------------------------------------------
// Baby details + local data actions
// ---------------------------------------------------------------------------

class ProfileSheet extends StatefulWidget {
  const ProfileSheet({
    super.key,
    required this.store,
    this.startInSetup = false,
  });

  final AppStore store;
  final bool startInSetup;

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<ProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _initials;
  late DateTime _birthDate;
  late bool _setup;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = widget.store.profile;
    _setup = widget.startInSetup;
    _name = TextEditingController(text: _setup ? '' : profile.name);
    _initials = TextEditingController(text: _setup ? '' : profile.caregiver);
    _birthDate = profile.birthDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _initials.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = widget.store.now;
    final last = dateOnly(now);
    var initial = dateOnly(_birthDate);
    if (initial.isAfter(last)) initial = last;
    final first = DateTime(now.year - 18, now.month, now.day);
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Date of birth',
    );
    if (picked != null && mounted) setState(() => _birthDate = picked);
  }

  Future<void> _saveDetails() async {
    if (_busy) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Add your baby\'s name.');
      return;
    }
    final letters = _initials.text.replaceAll(RegExp('[^A-Za-z]'), '').toUpperCase();
    final caregiver = letters.isEmpty ? 'ME' : letters;
    setState(() {
      _busy = true;
      _error = null;
    });
    final store = widget.store;
    final wasSetup = _setup;
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final cleaned = BabyProfile(
      name: name,
      birthDate: _birthDate,
      caregiver: caregiver,
    );
    try {
      await store.updateProfile(cleaned);
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(
        messenger,
        inset,
        wasSetup
            ? 'All set. Tap + on any card to log something.'
            : 'Baby details saved.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Couldn\'t save on this phone. Try again.';
      });
      // updateProfile restores the previous profile if the local save fails.
    }
  }

  Future<void> _startFresh() async {
    if (_busy) return;
    final ok = await confirmAction(
      context,
      title: 'Start fresh?',
      body: 'This clears every feed, sleep, diaper, pump, tummy time, growth '
          'and food entry on this phone, plus your baby\'s details. It can\'t '
          'be undone.',
      confirmLabel: 'Start fresh',
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.startFresh();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _setup = true;
        _name.clear();
        _initials.clear();
        _birthDate = dateOnly(widget.store.now);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Couldn\'t clear data on this phone. Try again.';
      });
    }
  }

  Future<void> _resetSample() async {
    if (_busy) return;
    final ok = await confirmAction(
      context,
      title: 'Reset to sample data?',
      body: 'This replaces everything on this phone with Luz\'s demo week — '
          'feeds, sleep, diapers, pumping, tummy time and growth. Your own '
          'entries are removed.',
      confirmLabel: 'Reset sample',
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      await widget.store.resetToSample();
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(messenger, inset, 'Sample data restored.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Couldn\'t reset data on this phone. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final profile = store.profile;
    final subtitle = _setup
        ? 'Starting with a clean phone.'
        : '${profile.name} · ${ageLabel(profile.birthDate, store.now)}';
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            title: _setup ? 'Set up your baby' : 'Baby & data',
            subtitle: subtitle,
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 22),
          const FieldLabel('Baby\'s name'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            maxLength: 24,
            style: MallowText.body(size: 17, weight: 500, color: MallowColors.ink),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: const InputDecoration(
              hintText: 'e.g. Luz',
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Date of birth'),
          _TapField(
            text: dateMedium(_birthDate),
            icon: Icons.calendar_today_rounded,
            trailing: 'Change',
            semanticLabel: 'Date of birth, ${dateMedium(_birthDate)}. Change',
            onTap: _pickBirthDate,
          ),
          const SizedBox(height: 16),
          const FieldLabel('Your initials'),
          TextField(
            controller: _initials,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            maxLength: 2,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
              LengthLimitingTextInputFormatter(2),
            ],
            style: MallowText.body(size: 17, weight: 500, color: MallowColors.ink),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            onSubmitted: (_) => _saveDetails(),
            decoration: const InputDecoration(
              hintText: 'AP',
              helperText: 'Two letters for the home screen avatar.',
              helperMaxLines: 2,
              counterText: '',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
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
                      _error!,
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
            ),
          ],
          const SizedBox(height: 20),
          MallowButton(
            label: _setup ? 'Start tracking' : 'Save details',
            onPressed: _busy ? null : _saveDetails,
          ),
          if (!_setup) ...[
            const SizedBox(height: 26),
            const Eyebrow('On this phone'),
            const SizedBox(height: 12),
            const _LocalOnlyCard(),
            const SizedBox(height: 14),
            MallowButton(
              label: 'Start fresh',
              ghost: true,
              onPressed: _busy ? null : _startFresh,
            ),
            const SizedBox(height: 10),
            MallowButton(
              label: 'Reset to sample data',
              ghost: true,
              onPressed: _busy ? null : _resetSample,
            ),
          ] else ...[
            const SizedBox(height: 18),
            const _LocalOnlyCard(),
          ],
        ],
      ),
    );
  }
}

class _TapField extends StatelessWidget {
  const _TapField({
    required this.text,
    required this.icon,
    required this.trailing,
    required this.semanticLabel,
    required this.onTap,
  });

  final String text;
  final IconData icon;
  final String trailing;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: MallowColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: MallowColors.ink.withValues(alpha: 0.06),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 18, color: MallowColors.inkSoft),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: MallowText.body(
                      size: 16,
                      weight: 500,
                      color: MallowColors.ink,
                      height: 1.2,
                    ),
                  ),
                ),
                Text(
                  trailing,
                  style: MallowText.body(
                    size: 13,
                    weight: 600,
                    color: MallowColors.inkSoft,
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

class _LocalOnlyCard extends StatelessWidget {
  const _LocalOnlyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MallowColors.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MallowColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: MallowColors.paper.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.phone_iphone_rounded,
              size: 19,
              color: MallowColors.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stored locally',
                  style: MallowText.body(
                    size: 13.5,
                    weight: 600,
                    color: MallowColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Everything you log stays on this phone. No account, no cloud, no analytics.',
                  style: MallowText.body(
                    size: 12.5,
                    color: MallowColors.inkSoft,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AI card explainer
// ---------------------------------------------------------------------------

class AiInfoSheet extends StatefulWidget {
  const AiInfoSheet({super.key, required this.store});

  final AppStore store;

  @override
  State<AiInfoSheet> createState() => _AiInfoSheetState();
}

class _AiInfoSheetState extends State<AiInfoSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _dismissCard() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    try {
      await widget.store.setAiDismissed(true);
      if (!mounted) return;
      Navigator.of(context).pop();
      showMallowSnackWith(messenger, inset, 'Card dismissed.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Couldn\'t save that. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dismissed = widget.store.aiDismissed;
    return SheetBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            icon: 'spark',
            title: 'Mallow and your AI',
            onClose: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 18),
          Text(
            'On the Mallow site, the card at the top of the home screen is a '
            'preview of connecting your own AI assistant through MCP — ask '
            'questions about your baby using their real data, and you choose '
            'what it can see.',
            style: MallowText.body(
              size: 15,
              color: MallowColors.inkSoft,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'This Android build is the tracker on its own. The card is here so '
            'the home screen matches the one on the site. There is no AI '
            'connection, account, cloud sync or analytics — everything you log '
            'stays on this phone.',
            style: MallowText.body(
              size: 15,
              color: MallowColors.inkSoft,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          const InlineNote(
            'Dismiss the card to keep the home screen minimal. Reset to sample '
            'data in your profile brings it back.',
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: MallowText.body(
                size: 13,
                weight: 500,
                color: MallowColors.danger,
              ),
            ),
          ],
          const SizedBox(height: 22),
          if (!dismissed) ...[
            MallowButton(
              label: 'Dismiss the card',
              onPressed: _busy ? null : _dismissCard,
            ),
            const SizedBox(height: 10),
          ],
          MallowButton(
            label: 'Close',
            ghost: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

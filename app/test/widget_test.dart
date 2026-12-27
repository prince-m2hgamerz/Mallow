import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mallow/insights.dart';
import 'package:mallow/main.dart';
import 'package:mallow/models.dart';
import 'package:mallow/scope.dart';
import 'package:mallow/seed.dart';
import 'package:mallow/store.dart';
import 'package:mallow/theme.dart';
import 'package:mallow/widgets/home_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _fixed = DateTime(2026, 12, 27, 10, 40);

Future<void> _loadFonts() async {
  final figtree = FontLoader('Figtree')
    ..addFont(rootBundle.load('assets/fonts/figtree-variable.ttf'));
  await figtree.load();
  final inter = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/inter-variable.ttf'));
  await inter.load();
}

Future<AppStore> _pumpMallow(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  AppStore? store,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 96, bottom: 72);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);

  SharedPreferences.setMockInitialValues({});
  final s = store ?? await AppStore.load(clock: () => _fixed);
  await tester.pumpWidget(
    MallowScope(
      store: s,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildMallowTheme(),
        home: const HomeShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return s;
}

Future<void> _goToTab(WidgetTester tester, String tab) async {
  await tester.tap(find.byKey(ValueKey('tab-$tab')));
  await tester.pumpAndSettle();
}

Future<void> _clearSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view if needed, then taps it and settles.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('MallowApp opens on the sample home screen', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.padding = const FakeViewPadding(top: 96, bottom: 72);
    addTearDown(tester.view.resetPadding);
    SharedPreferences.setMockInitialValues({});
    final store = await AppStore.load(clock: () => _fixed);
    await tester.pumpWidget(MallowApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Luz'), findsOneWidget);
    expect(find.text('4 months old'), findsOneWidget);
    expect(find.text('Connect Mallow to your AI'), findsOneWidget);
    expect(find.text('Next nap likely 11:20–12:05'), findsOneWidget);
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Last feeding 2h 10m ago'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('mL'), findsOneWidget);

    // Grid meta lines.
    expect(find.text('1h 05m ago'), findsOneWidget);
    expect(find.text('wet'), findsOneWidget);
    expect(find.text('90 mL today'), findsOneWidget);
    expect(find.text('12m today'), findsOneWidget);

    // Floating tab bar.
    for (final label in ['Activity', 'History', 'Trends', 'Growth', 'Food']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabs switch between all five pages', (tester) async {
    await _pumpMallow(tester);

    await _goToTab(tester, 'history');
    expect(tester.takeException(), isNull);
    expect(find.text('History'), findsNWidgets(2)); // tab label + page title
    expect(
      find.text('Every feed, nap and change, newest first. Only on this phone.'),
      findsOneWidget,
    );
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Feeds'), findsOneWidget);
    expect(find.text('Diapers'), findsOneWidget);

    await _goToTab(tester, 'trends');
    expect(
      find.text('A plain look at the week, day by day. Nothing is sent anywhere.'),
      findsOneWidget,
    );
    expect(find.text('Feeds'), findsOneWidget);
    expect(find.text('THE LAST 7 DAYS'), findsOneWidget);

    await _goToTab(tester, 'growth');
    expect(find.text('SINCE DAY ONE'), findsOneWidget);
    expect(find.text('Weight over time'), findsOneWidget);

    await _goToTab(tester, 'food');
    expect(find.text('Starting solids usually comes around 6 months'), findsOneWidget);
    expect(find.text('Nothing tried yet'), findsOneWidget);

    await _goToTab(tester, 'activity');
    expect(find.text('Connect Mallow to your AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logging a feed from the hero updates the card and stores it', (tester) async {
    final store = await _pumpMallow(tester);
    final before = store.events.length;

    await tester.tap(find.byKey(const ValueKey('quick-add-feed')));
    await tester.pumpAndSettle();
    expect(find.text('Log a feed'), findsOneWidget);
    expect(find.text('Save feed'), findsOneWidget);

    await tester.tap(find.text('150 mL'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Save feed'));

    expect(store.events.length, before + 1);
    expect(store.lastFeed!.amountMl, 150);
    expect(store.lastFeed!.at, _fixed);
    expect(find.text('Log a feed'), findsNothing);
    expect(find.text('Feed logged: 150 mL.'), findsOneWidget);
    expect(find.text('150'), findsOneWidget);
    expect(find.text('Last feeding just now'), findsOneWidget);

    // Survives a fresh load from disk.
    final reloaded = await AppStore.load(clock: () => _fixed);
    expect(reloaded.lastFeed!.amountMl, 150);
    expect(reloaded.events.length, before + 1);
  });

  testWidgets('sleep, diaper, pump and tummy sheets log the right thing', (tester) async {
    final store = await _pumpMallow(tester);

    // Sleep: 45m preset, woke up now.
    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-sleep')));
    expect(find.text('Log sleep'), findsOneWidget);
    await _tapVisible(tester, find.text('45m'));
    await _tapVisible(tester, find.text('Save sleep'));
    expect(store.lastSleep!.durationMin, 45);
    expect(store.lastSleep!.at, _fixed);
    expect(find.text('Sleep logged: 45m.'), findsOneWidget);
    await _clearSnack(tester);
    expect(find.text('just now'), findsOneWidget);

    // Diaper: wet + soiled.
    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-diaper')));
    expect(find.text('Log a diaper'), findsOneWidget);
    await _tapVisible(tester, find.text('Both'));
    await _tapVisible(tester, find.text('Save diaper'));
    expect(store.lastDiaper!.diaperType, DiaperType.both);
    expect(store.lastDiaper!.at, _fixed);
    expect(find.text('both'), findsOneWidget);
    await _clearSnack(tester);

    // Pump: defaults to the last amount (90), so today's total doubles.
    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-pump')));
    expect(find.text('Log a pump'), findsOneWidget);
    await _tapVisible(tester, find.text('Save pump'));
    expect(store.todayPumpMl, 180);
    expect(find.text('180 mL today'), findsOneWidget);
    await _clearSnack(tester);

    // Tummy: pick 15m; today's total becomes 27m.
    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-tummy')));
    expect(find.text('Log tummy time'), findsOneWidget);
    await _tapVisible(tester, find.text('15m'));
    await _tapVisible(tester, find.text('Save tummy time'));
    expect(store.todayTummyMin, 27);
    expect(find.text('27m today'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nap pill can be dismissed, and a logged nap brings a fresh one back', (tester) async {
    final store = await _pumpMallow(tester);
    expect(find.text('Next nap likely 11:20–12:05'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dismiss-nap')));
    await tester.pumpAndSettle();
    expect(store.napDismissed, isTrue);
    expect(find.text('Next nap likely 11:20–12:05'), findsNothing);

    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-sleep')));
    await _tapVisible(tester, find.text('Save sleep'));
    expect(store.napDismissed, isFalse);
    // Waking now pushes the window 105–150 minutes past 10:40, rounded up.
    expect(find.text('Next nap likely 12:25–1:10'), findsOneWidget);
  });

  testWidgets('History filters, edits and deletes an entry', (tester) async {
    final store = await _pumpMallow(tester);
    await _goToTab(tester, 'history');

    await tester.tap(find.text('Feeds'));
    await tester.pumpAndSettle();
    expect(find.text('Feed'), findsWidgets);
    expect(find.text('Diaper'), findsNothing);
    expect(find.text('Tummy time'), findsNothing);

    final before = store.events.length;
    final originalFeed = store.lastFeed!;

    // Edit the newest feed: 120 → 180 mL.
    await _tapVisible(tester, find.text('Feed').first);
    expect(find.text('Edit feed'), findsOneWidget);
    expect(find.text('Delete entry'), findsOneWidget);
    await _tapVisible(tester, find.text('180 mL'));
    await _tapVisible(tester, find.text('Save changes'));
    expect(store.lastFeed!.id, originalFeed.id);
    expect(store.lastFeed!.amountMl, 180);
    expect(store.events.length, before);
    expect(find.text('Feed updated.'), findsOneWidget);
    expect(find.text('Edit feed'), findsNothing);
    await _clearSnack(tester);

    // Delete it.
    await _tapVisible(tester, find.text('Feed').first);
    await _tapVisible(tester, find.text('Delete entry'));
    expect(find.text('Delete this entry?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.events.length, before - 1);
    expect(store.events.any((e) => e.id == originalFeed.id), isFalse);
    expect(find.text('Entry deleted.'), findsOneWidget);
    expect(find.text('Edit feed'), findsNothing);

    final reloaded = await AppStore.load(clock: () => _fixed);
    expect(reloaded.events.length, before - 1);
    expect(reloaded.events.any((e) => e.id == originalFeed.id), isFalse);
  });

  testWidgets('AI card dismissal, baby details edit and reset to sample', (tester) async {
    final store = await _pumpMallow(tester);

    await tester.tap(find.byKey(const ValueKey('dismiss-ai')));
    await tester.pumpAndSettle();
    expect(store.aiDismissed, isTrue);
    expect(find.text('Connect Mallow to your AI'), findsNothing);

    // Edit baby name via the profile sheet.
    await tester.tap(find.byKey(const ValueKey('profile-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Baby & data'), findsOneWidget);
    expect(find.text('Save details'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Milo');
    await _tapVisible(tester, find.text('Save details'));
    expect(store.profile.name, 'Milo');
    expect(find.text('Milo'), findsOneWidget);
    expect(find.text('Baby details saved.'), findsOneWidget);
    expect(find.text('Connect Mallow to your AI'), findsNothing);
    await _clearSnack(tester);

    // Reset everything back to Luz's demo week.
    await tester.tap(find.byKey(const ValueKey('profile-avatar')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Reset to sample data'));
    expect(find.text('Reset to sample data?'), findsOneWidget);
    await tester.tap(find.text('Reset sample'));
    await tester.pumpAndSettle();
    expect(store.profile.name, sampleBabyName);
    expect(store.aiDismissed, isFalse);
    expect(store.events.length, seedSampleEvents(_fixed).length);
    expect(find.text('Luz'), findsOneWidget);
    expect(find.text('Connect Mallow to your AI'), findsOneWidget);
    expect(find.text('Sample data restored.'), findsOneWidget);
  });

  testWidgets('Start fresh clears data and walks through setup', (tester) async {
    final store = await _pumpMallow(tester);

    await tester.tap(find.byKey(const ValueKey('profile-avatar')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Start fresh'));
    expect(find.text('Start fresh?'), findsOneWidget);
    await tester.tap(find.text('Start fresh').last);
    await tester.pumpAndSettle();

    // The sheet flips into first-run setup mode.
    expect(store.events, isEmpty);
    expect(find.text('Set up your baby'), findsOneWidget);
    expect(find.text('Start tracking'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Ivy');
    await tester.enterText(find.byType(TextField).last, 'SAM');
    await _tapVisible(tester, find.text('Start tracking'));

    expect(store.profile.name, 'Ivy');
    expect(store.profile.initials, 'SA');
    expect(find.text('Ivy'), findsOneWidget);
    expect(find.text('newborn'), findsOneWidget);
    expect(find.text('All set. Tap + on any card to log something.'), findsOneWidget);
    expect(find.text('Nothing logged yet'), findsWidgets);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Next nap likely 11:20–12:05'), findsNothing);
    expect(tester.takeException(), isNull);

    final reloaded = await AppStore.load(clock: () => _fixed);
    expect(reloaded.profile.name, 'Ivy');
    expect(reloaded.events, isEmpty);
  });

  testWidgets('Growth switches chart metric and validates new measurements', (tester) async {
    final store = await _pumpMallow(tester);
    await _goToTab(tester, 'growth');

    expect(find.text('Weight over time'), findsOneWidget);
    expect(find.text('6.4'), findsOneWidget);
    expect(find.text('+0.7 kg'), findsOneWidget);
    expect(find.text('Up 0.7 kg since 27 Nov.'), findsOneWidget);

    await tester.tap(find.text('HEIGHT'));
    await tester.pumpAndSettle();
    expect(find.text('Height over time'), findsOneWidget);
    expect(find.text('62.1 cm'), findsOneWidget);
    expect(find.text('+2.8 cm'), findsOneWidget);
    expect(find.text('Up 2.8 cm since 27 Nov.'), findsOneWidget);

    await tester.tap(find.text('HEAD'));
    await tester.pumpAndSettle();
    expect(find.text('Head over time'), findsOneWidget);
    expect(find.text('40.8 cm'), findsOneWidget);
    expect(find.text('+1.2 cm'), findsOneWidget);

    // Add a weight-only measurement.
    await _tapVisible(tester, find.byKey(const ValueKey('add-measurement')));
    expect(find.text('Add measurement'), findsWidgets);
    expect(find.text('Leave blank anything you didn\'t measure.'), findsOneWidget);

    // Saving with nothing filled in shows an error and keeps the sheet open.
    await _tapVisible(tester, find.text('Save measurement'));
    expect(find.text('Add at least one measurement.'), findsOneWidget);
    expect(store.events.where((e) => e.kind == EventKind.growth).length, 5);

    // Out-of-range number.
    await tester.enterText(find.byType(TextField).first, '999');
    await _tapVisible(tester, find.text('Save measurement'));
    expect(find.text('Weight should be between 0.5 and 40 kg.'), findsOneWidget);

    // Non-numeric text isn't accepted by the field formatter.
    await tester.enterText(find.byType(TextField).first, '6.8');
    await _tapVisible(tester, find.text('Save measurement'));

    final growth = store.eventsOf(EventKind.growth);
    expect(growth.length, 6);
    expect(growth.first.weightKg, 6.8);
    expect(growth.first.heightCm, isNull);
    expect(growth.first.headCm, isNull);
    expect(growth.first.at, _fixed);
    expect(find.text('Measurement saved: 6.8 kg.'), findsOneWidget);

    // Back on the Growth tab the chart still shows head size. Scroll up to
    // the metric tiles, pick Weight, and the new reading is on the chart.
    await tester.scrollUntilVisible(find.text('WEIGHT'), -160);
    await tester.pumpAndSettle();
    expect(find.text('Head over time'), findsOneWidget);
    await _tapVisible(tester, find.text('WEIGHT'));
    expect(find.text('Weight over time'), findsOneWidget);
    expect(find.text('Up 0.4 kg since 25 Dec.'), findsOneWidget);
    expect(find.text('6.8'), findsOneWidget);

    final reloaded = await AppStore.load(clock: () => _fixed);
    expect(reloaded.growthReadings(GrowthMetric.weight).last.value, 6.8);
  });

  testWidgets('Food shows readiness, logs foods, flags allergens and reactions', (tester) async {
    final store = await _pumpMallow(tester);
    await _goToTab(tester, 'food');

    expect(find.text('Starting solids usually comes around 6 months'), findsOneWidget);
    expect(find.textContaining('Luz is 4 months old.'), findsOneWidget);
    expect(find.text('Nothing tried yet'), findsOneWidget);

    // First food: blank name is rejected.
    await _tapVisible(tester, find.text('Log first food'));
    expect(find.text('Log a food'), findsOneWidget);
    await _tapVisible(tester, find.text('Save food'));
    expect(find.text('Add a food name.'), findsOneWidget);
    expect(store.foodGroups, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'Pear');
    await tester.tap(find.text('Reaction'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Reaction noted. Pause that food and check with your doctor.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Liked'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Reaction noted. Pause that food and check with your doctor.'),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('allergen-toggle')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Save food'));

    expect(store.foodGroups.length, 1);
    expect(store.foodGroups.first.name, 'Pear');
    expect(store.foodGroups.first.reaction, FoodReaction.liked);
    expect(store.foodGroups.first.allergen, isTrue);
    expect(find.text('Food logged: Pear.'), findsOneWidget);
    await _clearSnack(tester);
    expect(find.text('FOODS TRIED'), findsOneWidget);
    await _tapVisible(tester, find.text('Pear'));
    expect(find.text('Edit food'), findsOneWidget);
    expect(find.text('Delete entry'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-close')));
    await tester.pumpAndSettle();

    // Log a second food with a reaction so both cards show.
    await _tapVisible(tester, find.byKey(const ValueKey('add-food')));
    await tester.enterText(find.byType(TextField).first, 'Peanut');
    await tester.tap(find.text('Reaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('allergen-toggle')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Save food'));

    expect(store.foodGroups.length, 2);
    final peanut = store.foodGroups.firstWhere((g) => g.name == 'Peanut');
    final pear = store.foodGroups.firstWhere((g) => g.name == 'Pear');
    expect(peanut.reaction, FoodReaction.reaction);
    expect(peanut.allergen, isTrue);
    expect(pear.reaction, FoodReaction.liked);
    expect(pear.allergen, isTrue);
    expect(find.text('Food logged: Peanut. Reaction noted.'), findsOneWidget);
    await _clearSnack(tester);
    expect(find.text('2 foods'), findsOneWidget);
    await _tapVisible(tester, find.text('Peanut'));
    expect(find.text('Edit food'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-close')));
    await tester.pumpAndSettle();
    expect(find.text('Common allergen'), findsNWidgets(2));
    expect(
      find.textContaining('Pause this food and check with your doctor.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Trends filters redraw the chart and summary', (tester) async {
    await _pumpMallow(tester);
    await _goToTab(tester, 'trends');

    expect(find.text('Feeds'), findsOneWidget);
    expect(find.text('DAILY AVERAGE'), findsOneWidget);
    expect(find.textContaining('feeds ·'), findsOneWidget);

    await tester.tap(find.text('Sleep'));
    await tester.pumpAndSettle();
    expect(find.text('Sleep'), findsNWidgets(2)); // filter pill + chart title
    expect(find.textContaining('total'), findsOneWidget);
    expect(find.text('DAILY AVERAGE'), findsOneWidget);

    await tester.tap(find.text('Diapers'));
    await tester.pumpAndSettle();
    expect(find.text('Diapers'), findsNWidgets(2));

    await tester.tap(find.text('Pump'));
    await tester.pumpAndSettle();
    expect(find.text('Pump'), findsNWidgets(2));

    await tester.tap(find.text('Tummy'));
    await tester.pumpAndSettle();
    expect(find.text('Tummy time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow phone smoke test across every tab and sheet', (tester) async {
    final store = await _pumpMallow(tester, size: const Size(320, 640));
    expect(find.text('Luz'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('quick-add-feed')));
    await tester.pumpAndSettle();
    expect(find.text('Save feed'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-close')));
    await tester.pumpAndSettle();

    for (final tab in ['history', 'trends', 'growth', 'food', 'activity']) {
      await _goToTab(tester, tab);
      expect(tester.takeException(), isNull, reason: 'unexpected exception on $tab');
    }

    // Sheets at 320px wide.
    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-diaper')));
    expect(find.text('Log a diaper'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-close')));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.byKey(const ValueKey('mini-add-sleep')));
    expect(find.text('Log sleep'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-close')));
    await tester.pumpAndSettle();

    expect(store.profile.name, 'Luz');
    expect(tester.takeException(), isNull);
  });
}

import 'dart:ui' show ImageFilter;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../pages/activity_page.dart';
import '../pages/food_page.dart';
import '../pages/growth_page.dart';
import '../pages/history_page.dart';
import '../pages/trends_page.dart';
import '../theme.dart';

enum MallowTab { activity, history, trends, growth, food }

extension MallowTabX on MallowTab {
  String get label => switch (this) {
        MallowTab.activity => 'Activity',
        MallowTab.history => 'History',
        MallowTab.trends => 'Trends',
        MallowTab.growth => 'Growth',
        MallowTab.food => 'Food',
      };

  String get icon => switch (this) {
        MallowTab.activity => 'sun',
        MallowTab.history => 'history',
        MallowTab.trends => 'trends',
        MallowTab.growth => 'growth',
        MallowTab.food => 'food',
      };
}

/// The app frame: five tabs behind a floating glass tab bar. Each tab keeps
/// its scroll position and filters while you move around.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = MallowTab.activity});

  final MallowTab initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialTab.index;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.14, 0.30, 0.45, 0.78, 1],
              colors: [
                Color(0xFFF6F7F4),
                Color(0xFFEDEFEC),
                Color(0xFFF0F1EC),
                Color(0xFFF3F2EB),
                Color(0xFFEEF0E4),
                Color(0xFFEBEEE1),
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              IndexedStack(
                index: _index,
                children: const [
                  ActivityPage(),
                  HistoryPage(),
                  TrendsPage(),
                  GrowthPage(),
                  FoodPage(),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: MallowTabBar(index: _index, onSelected: _select),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating pill tab bar. The active tab gets the single lemon halo.
class MallowTabBar extends StatelessWidget {
  const MallowTabBar({
    super.key,
    required this.index,
    required this.onSelected,
  });

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: MallowColors.paper.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: MallowColors.ink.withValues(alpha: 0.08),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x141D1D1B),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                      BoxShadow(
                        color: Color(0x0A1D1D1B),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      for (final tab in MallowTab.values)
                        Expanded(
                          child: _TabItem(
                            key: ValueKey('tab-${tab.name}'),
                            tab: tab,
                            selected: index == tab.index,
                            onTap: () => onSelected(tab.index),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final MallowTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? MallowColors.ink : MallowColors.inkFaint;
    return Semantics(
      button: true,
      selected: selected,
      label: '${tab.label} tab',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        customBorder: const StadiumBorder(),
        splashColor: MallowColors.ink.withValues(alpha: 0.06),
        highlightColor: MallowColors.ink.withValues(alpha: 0.03),
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? MallowColors.accent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: SvgPicture.asset(
                  'assets/icons/${tab.icon}.svg',
                  width: 18,
                  height: 18,
                  colorFilter: mallowTint(fg),
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tab.label,
                style: MallowText.body(
                  size: 10.5,
                  weight: selected ? 600 : 500,
                  color: fg,
                  height: 1.1,
                  tracking: 0,
                ),
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

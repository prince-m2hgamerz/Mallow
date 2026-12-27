import 'package:material_ui/material_ui.dart';

import '../scope.dart';
import '../sheets/profile_sheets.dart';
import '../theme.dart';
import 'ui.dart';

/// Brand on the left, caregiver avatar on the right. The avatar opens the
/// baby details and local data sheet from every tab.
class MallowTopBar extends StatelessWidget {
  const MallowTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MallowScope.of(context);
    final profile = store.profile;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const BrandWordmark(size: 22),
          const Spacer(),
          Semantics(
            button: true,
            label: 'Baby and data. ${profile.name}, ${store.ageText}.',
            excludeSemantics: true,
            child: Material(
              color: MallowColors.ink,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('profile-avatar'),
                onTap: () => showProfileSheet(context),
                customBorder: const CircleBorder(),
                splashColor: MallowColors.paper.withValues(alpha: 0.18),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Text(
                      profile.initials,
                      style: MallowText.body(
                        size: 11.5,
                        weight: 700,
                        color: MallowColors.paper,
                        tracking: 0.02,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'store.dart';

/// Makes the single [AppStore] available to every page and sheet and rebuilds
/// dependents when the store notifies.
class MallowScope extends InheritedNotifier<AppStore> {
  const MallowScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MallowScope>();
    assert(scope != null, 'MallowScope is missing above this widget');
    return scope!.notifier!;
  }

  /// Reads the store without subscribing to rebuilds (for callbacks).
  static AppStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<MallowScope>();
    assert(scope != null, 'MallowScope is missing above this widget');
    return scope!.notifier!;
  }
}

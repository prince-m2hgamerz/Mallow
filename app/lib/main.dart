import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'scope.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: MallowColors.paper,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  final store = await AppStore.load();
  runApp(MallowApp(store: store));
}

/// Mallow: a free, local-first baby tracker. Everything lives on this phone.
class MallowApp extends StatelessWidget {
  const MallowApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return MallowScope(
      store: store,
      child: MaterialApp(
        title: 'Mallow',
        debugShowCheckedModeBanner: false,
        theme: buildMallowTheme(),
        home: const HomeShell(),
      ),
    );
  }
}

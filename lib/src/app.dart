import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'state/app_store.dart';
import 'theme/app_theme.dart';
import 'ui/home_shell.dart';
import 'ui/onboarding/welcome_screen.dart';

class BrokercutApp extends StatelessWidget {
  const BrokercutApp({
    super.key,
    required this.store,
    this.themeMode = ThemeMode.system,
    this.initialTab = 0,
  });

  final AppStore store;
  final ThemeMode themeMode;

  /// Tab the home screen opens on.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppStore>.value(
      value: store,
      child: MaterialApp(
        title: 'Brokercut',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        home: _Root(initialTab: initialTab),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root({required this.initialTab});
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    if (!store.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return store.onboarded ? HomeShell(initialTab: initialTab) : const WelcomeScreen();
  }
}

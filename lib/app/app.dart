import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/core_providers.dart';
import '../features/auth/application/auth_providers.dart';
import 'router.dart';
import 'theme/theme.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key, this.demoMode = false});

  final bool demoMode;

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Quando app for pausado/fechado, limpar a sessão
    if (!widget.demoMode &&
        (state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      ref.read(loginControllerProvider).logout();
      ref
          .read(appLoggerProvider)
          .info('Application lifecycle cleared the session');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Imovato',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
// darkTheme: buildDarkTheme(),

      themeMode: ThemeMode.system,
      initialRoute: widget.demoMode ? Routes.buscar : Routes.welcome,
      routes: appRoutes,
      onGenerateRoute: onGenerateRoute,
    );
  }
}

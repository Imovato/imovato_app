import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;

import '../features/auth/application/auth_providers.dart';
import '../features/auth/presentation/controllers/login_controller.dart';
import '../features/auth/presentation/controllers/register_controller.dart';
import '../features/checkout/application/reservations_controller.dart';
import '../features/explore/application/explore_controller.dart';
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
      print('🔒 App fechado - sessão limpa');
    }
  }

  @override
  Widget build(BuildContext context) {
    return legacy_provider.MultiProvider(
      providers: [
        legacy_provider.ChangeNotifierProvider<ExploreController>(
          create: (_) => ExploreController(
            initialValor: 1000,
            useMockData: widget.demoMode,
          ),
        ),
        legacy_provider.ChangeNotifierProvider<LoginController>.value(
          value: ref.read(loginControllerProvider),
        ),
        legacy_provider.ChangeNotifierProvider<RegisterController>(
          create: (_) => RegisterController(),
        ),
        legacy_provider.ChangeNotifierProvider<ReservationsController>(
          create: (_) => ReservationsController(demoMode: widget.demoMode),
        ),
      ],
      child: MaterialApp(
        title: 'Imovato',
        debugShowCheckedModeBanner: false,
        theme: buildLightTheme(),
// darkTheme: buildDarkTheme(),

        themeMode: ThemeMode.system,
        initialRoute: widget.demoMode ? Routes.buscar : Routes.welcome,
        routes: appRoutes,
        onGenerateRoute: onGenerateRoute,
      ),
    );
  }
}

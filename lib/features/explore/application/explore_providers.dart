import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import 'explore_controller.dart';

/// App-scoped explore/search state.
final exploreControllerProvider =
    ChangeNotifierProvider<ExploreController>((ref) {
  return ExploreController(
    initialValor: 1000,
    useMockData: ref.watch(demoModeProvider),
  );
});

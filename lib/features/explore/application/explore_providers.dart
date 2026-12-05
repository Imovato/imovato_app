import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../auth/application/auth_providers.dart';
import '../../../core/providers/core_providers.dart';
import '../data/favorites_repository.dart';
import '../data/property_data_sources.dart';
import '../domain/property_repository.dart';
import 'explore_controller.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return const DemoPropertyRepository();
  }
  return RemotePropertyRepository(
    dataSource: RemotePropertyDataSource(
      apiClient: ref.watch(apiClientProvider),
    ),
    config: ref.watch(appConfigProvider),
  );
});

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => InMemoryFavoritesRepository(),
);

/// App-scoped explore/search state.
final exploreControllerProvider =
    ChangeNotifierProvider<ExploreController>((ref) {
  return ExploreController(
    initialValor: 1000,
    useMockData: ref.watch(demoModeProvider),
    propertyRepository: ref.watch(propertyRepositoryProvider),
    favoritesRepository: ref.watch(favoritesRepositoryProvider),
  );
});

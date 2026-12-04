import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imovato_app/features/auth/application/auth_providers.dart';
import 'package:imovato_app/features/explore/application/explore_controller.dart';
import 'package:imovato_app/features/explore/application/explore_providers.dart';

void main() {
  test('demo explore provider loads locations and properties', () async {
    final container = ProviderContainer(
      overrides: [demoModeProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);

    final controller = container.read(exploreControllerProvider);

    expect(controller.useMockData, isTrue);
    await controller.loadLocations();
    await controller.searchAccommodations();

    expect(controller.locations, isNotEmpty);
    expect(controller.results, isNotEmpty);
    expect(controller.isLoading, isFalse);
    expect(controller.error, isNull);
  });

  test('explore provider preserves filters and favorites across searches',
      () async {
    final container = ProviderContainer(
      overrides: [demoModeProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);

    final controller = container.read(exploreControllerProvider);
    controller.setFilters(
      const SearchFilters(
        priceMin: 500,
        accommodationType: 'APARTMENT',
        allowsPets: true,
      ),
    );
    await controller.searchAccommodations();

    final property = controller.results.first;
    controller.toggleFavoriteById(property.id, true);

    expect(controller.filters.toQueryParameters(), {
      'priceMin': '500.00',
      'accommodationType': 'APARTMENT',
      'allowsPets': 'true',
    });
    expect(controller.favorites.single.id, property.id);
    expect(controller.results.first.favorito, isTrue);

    controller.toggleFavoriteById(property.id, false);
    expect(controller.favorites, isEmpty);
  });

  test('changing region updates the selected label and search results',
      () async {
    final container = ProviderContainer(
      overrides: [demoModeProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);

    final controller = container.read(exploreControllerProvider);
    await controller.loadLocations();
    final selected = controller.locations.last;

    await controller.setLocation(selected);

    expect(controller.selectedLocationLabel, selected.label);
    expect(controller.filters.city, selected.city);
    expect(controller.filters.state, selected.state);
    expect(controller.results, isNotEmpty);
    expect(
      controller.results.every((property) => property.city == selected.city),
      isTrue,
    );
  });
}

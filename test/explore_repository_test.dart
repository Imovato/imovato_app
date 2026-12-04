import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:imovato_app/core/config/app_config.dart';
import 'package:imovato_app/core/logging/app_logger.dart';
import 'package:imovato_app/core/network/api_client.dart';
import 'package:imovato_app/features/explore/data/property_data_sources.dart';
import 'package:imovato_app/features/explore/data/property_dto.dart';
import 'package:imovato_app/features/explore/domain/search_filters.dart';

void main() {
  test('property DTO maps backend fields to the canonical domain model', () {
    final property = PropertyDto.fromJson({
      '_id': 'property-1',
      'title': 'Central apartment',
      'address': 'Main Street',
      'streetNumber': 10,
      'city': 'Porto Alegre',
      'state': 'RS',
      'price': 1850,
      'imagesUrls': ['/images/apartment.jpg'],
      'maxOccupancy': 2,
      'roomCount': 1,
      'bathroomCount': 1,
      'allowsPets': true,
      'isSharedHosting': false,
    }).toDomain(
      const AppConfig(apiBaseUrl: 'https://api.example.com/cadastral'),
    );

    expect(property.id, 'property-1');
    expect(property.price, 1850);
    expect(property.imagesUrls.single,
        'https://api.example.com/cadastral/images/apartment.jpg');
    expect(property.petFriendly, isTrue);
  });

  test('remote repository sends filter query parameters', () async {
    late Uri requestedUri;
    final repository = RemotePropertyRepository(
      dataSource: RemotePropertyDataSource(
        apiClient: ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
          httpClient: MockClient((request) async {
            requestedUri = request.url;
            return http.Response('[]', 200);
          }),
          logger: const NoopLogger(),
        ),
      ),
      config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
    );

    final properties = await repository.searchProperties(
      const SearchFilters(city: 'Porto Alegre', allowsPets: true),
    );

    expect(properties, isEmpty);
    expect(requestedUri.path, '/accommodations/search');
    expect(requestedUri.queryParameters, {
      'city': 'Porto Alegre',
      'allowsPets': 'true',
    });
  });

  test('location catalog falls back to the search endpoint', () async {
    final repository = RemotePropertyRepository(
      dataSource: RemotePropertyDataSource(
        apiClient: ApiClient(
          config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
          httpClient: MockClient((request) async {
            if (request.url.path == '/accommodations') {
              return http.Response('not found', 404);
            }
            return http.Response(
              '[{"id":"property-1","city":"Porto Alegre","state":"RS"}]',
              200,
            );
          }),
          logger: const NoopLogger(),
        ),
      ),
      config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
    );

    final locations = await repository.loadLocations();

    expect(locations.single.label, 'Porto Alegre, RS');
  });
}

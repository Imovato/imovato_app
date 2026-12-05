import 'dart:convert';

import 'package:imovato_app/core/config/app_config.dart';
import 'package:imovato_app/core/errors/api_exception.dart';
import 'package:imovato_app/core/network/api_client.dart';
import 'package:imovato_app/shared/models/location_option.dart';

import '../../search/domain/property.dart';
import '../domain/property_repository.dart';
import '../domain/search_filters.dart';
import 'mock_properties.dart';
import 'property_dto.dart';

class RemotePropertyDataSource {
  RemotePropertyDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<PropertyDto>> fetchProperties(SearchFilters filters) async {
    final query = filters.toQueryParameters();
    final path = query.isEmpty
        ? '/accommodations/search'
        : '/accommodations/search?${Uri(queryParameters: query).query}';
    final response = await _apiClient.get(path);
    return _decodeProperties(response.body);
  }

  Future<List<PropertyDto>> fetchCatalog() async {
    try {
      final response = await _apiClient.get('/accommodations?page=0&size=1000');
      return _decodeProperties(response.body);
    } on ApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != 405) rethrow;
      final response =
          await _apiClient.get('/accommodations/search?page=0&size=1000');
      return _decodeProperties(response.body);
    }
  }

  List<PropertyDto> _decodeProperties(String body) {
    final decoded = jsonDecode(body);
    final values = decoded is List
        ? decoded
        : decoded is Map && decoded['content'] is List
            ? decoded['content'] as List
            : const [];
    return values
        .whereType<Map>()
        .map((item) => PropertyDto.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }
}

class RemotePropertyRepository implements PropertyRepository {
  RemotePropertyRepository({
    required RemotePropertyDataSource dataSource,
    required AppConfig config,
  })  : _dataSource = dataSource,
        _config = config;

  final RemotePropertyDataSource _dataSource;
  final AppConfig _config;

  @override
  Future<List<LocationOption>> loadLocations() async {
    final properties = await _dataSource.fetchCatalog();
    return _locationsFrom(properties.map((item) => item.toDomain(_config)));
  }

  @override
  Future<List<Property>> searchProperties(SearchFilters filters) async {
    final properties = await _dataSource.fetchProperties(filters);
    return properties
        .map((item) => item.toDomain(_config))
        .toList(growable: false);
  }
}

class DemoPropertyRepository implements PropertyRepository {
  const DemoPropertyRepository();

  @override
  Future<List<LocationOption>> loadLocations() async {
    return _locationsFrom(demoProperties);
  }

  @override
  Future<List<Property>> searchProperties(SearchFilters filters) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return demoProperties
        .where(
            (property) => filters.city == null || property.city == filters.city)
        .toList(growable: false);
  }
}

List<LocationOption> _locationsFrom(Iterable<Property> properties) {
  final unique = <String, LocationOption>{};
  for (final property in properties) {
    final city = property.city.trim();
    final state = property.state.trim();
    if (city.isEmpty || state.isEmpty) continue;
    final location = LocationOption(city: city, state: state);
    unique[location.label] = location;
  }
  return unique.values.toList(growable: false);
}

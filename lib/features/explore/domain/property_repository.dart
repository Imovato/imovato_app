import 'package:imovato_app/shared/models/location_option.dart';

import '../../search/domain/property.dart';
import 'search_filters.dart';

abstract interface class PropertyRepository {
  Future<List<LocationOption>> loadLocations();

  Future<List<Property>> searchProperties(SearchFilters filters);
}

abstract interface class FavoritesRepository {
  List<Property> get favorites;

  Property? findById(String id);

  bool contains(String id);

  void setFavorite(Property property, bool favorite);
}

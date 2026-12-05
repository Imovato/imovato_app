import '../domain/property_repository.dart';
import '../../search/domain/property.dart';

class InMemoryFavoritesRepository implements FavoritesRepository {
  final Map<String, Property> _favoritesById = {};

  @override
  List<Property> get favorites => List.unmodifiable(_favoritesById.values);

  @override
  Property? findById(String id) => _favoritesById[id];

  @override
  bool contains(String id) => _favoritesById.containsKey(id);

  @override
  void setFavorite(Property property, bool favorite) {
    if (favorite) {
      _favoritesById[property.id] = property.copyWith(favorito: true);
    } else {
      _favoritesById.remove(property.id);
    }
  }
}

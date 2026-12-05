import 'package:flutter/foundation.dart';
import 'package:imovato_app/shared/models/location_option.dart';

import '../../search/domain/property.dart';
import '../data/favorites_repository.dart';
import '../data/property_data_sources.dart';
import '../domain/property_repository.dart';
import '../domain/search_filters.dart';

export '../domain/search_filters.dart';

class ExploreController extends ChangeNotifier {
  ExploreController({
    double initialValor = 500,
    String initialLocationLabel = '',
    this.useMockData = false,
    PropertyRepository? propertyRepository,
    FavoritesRepository? favoritesRepository,
  })  : _valorSelecionado = initialValor,
        _selectedLocationLabel = initialLocationLabel,
        _propertyRepository =
            propertyRepository ?? const DemoPropertyRepository(),
        _favoritesRepository =
            favoritesRepository ?? InMemoryFavoritesRepository(),
        _filters = const SearchFilters();

  final bool useMockData;
  final PropertyRepository _propertyRepository;
  final FavoritesRepository _favoritesRepository;

  double _valorSelecionado;
  double get valorSelecionado => _valorSelecionado;

  String _selectedLocationLabel;
  String get selectedLocationLabel => _selectedLocationLabel;

  List<LocationOption> _locations = const [];
  List<LocationOption> get locations => List.unmodifiable(_locations);
  bool _isLoadingLocations = false;
  bool get isLoadingLocations => _isLoadingLocations;
  String? _locationsError;
  String? get locationsError => _locationsError;

  String? _tipoMoradia;
  String? get tipoMoradia => _tipoMoradia;
  String get tipoMoradiaLabel => _tipoMoradia ?? 'Escolha uma opção';

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  String? _error;
  String? get error => _error;

  List<Property> _results = [];
  List<Property> get results => List.unmodifiable(_results);
  List<Property> get favorites => _favoritesRepository.favorites;

  SearchFilters _filters;
  SearchFilters get filters => _filters;

  void setValor(double value) {
    _valorSelecionado = value;
    notifyListeners();
  }

  Future<void> setLocation(LocationOption value) async {
    _selectedLocationLabel = value.label;
    _filters = _filters.copyWith(city: value.city, state: value.state);
    notifyListeners();
    await searchAccommodations();
  }

  Future<void> loadLocations() async {
    if (_isLoadingLocations || _locations.isNotEmpty) return;

    _isLoadingLocations = true;
    _locationsError = null;
    notifyListeners();
    try {
      _locations = await _propertyRepository.loadLocations();
    } catch (error) {
      _locationsError = error.toString().replaceFirst('Exception: ', '');
      _locations = const [];
    } finally {
      _isLoadingLocations = false;
      notifyListeners();
    }
  }

  void setTipoMoradia(String? value) {
    _tipoMoradia = value;
    notifyListeners();
  }

  void setFilters(SearchFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  void updateFilter({
    double? priceMin,
    double? priceMax,
    String? city,
    String? state,
    String? neighborhood,
    String? accommodationType,
    int? maxOccupancy,
    bool? allowsPets,
    bool? allowsChildren,
    bool? isSharedHosting,
  }) {
    _filters = _filters.copyWith(
      priceMin: priceMin,
      priceMax: priceMax,
      city: city,
      state: state,
      neighborhood: neighborhood,
      accommodationType: accommodationType,
      maxOccupancy: maxOccupancy,
      allowsPets: allowsPets,
      allowsChildren: allowsChildren,
      isSharedHosting: isSharedHosting,
    );
    notifyListeners();
  }

  void resetFilters() {
    _filters = SearchFilters(
      city: _filters.city,
      state: _filters.state,
      neighborhood: _filters.neighborhood,
    );
    notifyListeners();
  }

  Future<void> searchAccommodations() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final properties = await _propertyRepository.searchProperties(_filters);
      _results = properties
          .map(
            (property) => _favoritesRepository.contains(property.id)
                ? property.copyWith(favorito: true)
                : property,
          )
          .toList(growable: false);
    } catch (error) {
      _error = 'Erro: ${error.toString()}';
      _results = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleFavoriteById(String id, bool favorite) {
    final index = _results.indexWhere((property) => property.id == id);
    final property =
        index == -1 ? _favoritesRepository.findById(id) : _results[index];
    if (property == null) return;

    _favoritesRepository.setFavorite(property, favorite);
    if (index != -1) {
      _results = List<Property>.from(_results)
        ..[index] = property.copyWith(favorito: favorite);
    }
    notifyListeners();
  }
}

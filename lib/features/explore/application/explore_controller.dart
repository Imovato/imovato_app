import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:imovato_app/shared/models/location_option.dart';

import '../../search/domain/property.dart';
import '../data/mock_properties.dart';

/// Classe para armazenar os filtros de busca
class SearchFilters {
  final double? priceMin;
  final double? priceMax;
  final String? city;
  final String? state;
  final String? neighborhood;
  final String? accommodationType; // "APARTMENT", "HOUSE", etc
  final int? maxOccupancy;
  final bool? allowsPets;
  final bool? allowsChildren;
  final bool? isSharedHosting;

  const SearchFilters({
    this.priceMin,
    this.priceMax,
    this.city,
    this.state,
    this.neighborhood,
    this.accommodationType,
    this.maxOccupancy,
    this.allowsPets,
    this.allowsChildren,
    this.isSharedHosting,
  });

  /// Converte os filtros para query parameters da URL
  Map<String, String> toQueryParameters() {
    final params = <String, String>{};

    if (priceMin != null) params['priceMin'] = priceMin!.toStringAsFixed(2);
    if (priceMax != null) params['priceMax'] = priceMax!.toStringAsFixed(2);

    if (city != null && city!.isNotEmpty) params['city'] = city!;
    if (state != null && state!.isNotEmpty) params['state'] = state!;
    if (neighborhood != null && neighborhood!.isNotEmpty) {
      params['neighborhood'] = neighborhood!;
    }

    if (accommodationType != null && accommodationType!.isNotEmpty) {
      params['accommodationType'] = accommodationType!;
    }

    if (maxOccupancy != null) {
      params['maxOccupancyMin'] = maxOccupancy!.toString();
    }

    if (allowsPets != null) {
      params['allowsPets'] = allowsPets!.toString();
    }

    if (allowsChildren != null) {
      params['allowsChildren'] = allowsChildren!.toString();
    }

    if (isSharedHosting != null) {
      params['isSharedHosting'] = isSharedHosting!.toString();
    }

    return params;
  }

  /// Cria uma cópia com valores atualizados
  /// Usa um padrão que permite passar null explicitamente
  SearchFilters copyWith({
    Object? priceMin = const _Undefined(),
    Object? priceMax = const _Undefined(),
    Object? city = const _Undefined(),
    Object? state = const _Undefined(),
    Object? neighborhood = const _Undefined(),
    Object? accommodationType = const _Undefined(),
    Object? maxOccupancy = const _Undefined(),
    Object? allowsPets = const _Undefined(),
    Object? allowsChildren = const _Undefined(),
    Object? isSharedHosting = const _Undefined(),
  }) {
    return SearchFilters(
      priceMin: priceMin is _Undefined ? this.priceMin : priceMin as double?,
      priceMax: priceMax is _Undefined ? this.priceMax : priceMax as double?,
      city: city is _Undefined ? this.city : city as String?,
      state: state is _Undefined ? this.state : state as String?,
      neighborhood: neighborhood is _Undefined
          ? this.neighborhood
          : neighborhood as String?,
      accommodationType: accommodationType is _Undefined
          ? this.accommodationType
          : accommodationType as String?,
      maxOccupancy:
          maxOccupancy is _Undefined ? this.maxOccupancy : maxOccupancy as int?,
      allowsPets:
          allowsPets is _Undefined ? this.allowsPets : allowsPets as bool?,
      allowsChildren: allowsChildren is _Undefined
          ? this.allowsChildren
          : allowsChildren as bool?,
      isSharedHosting: isSharedHosting is _Undefined
          ? this.isSharedHosting
          : isSharedHosting as bool?,
    );
  }
}

// Classe auxiliar para detectar quando um parâmetro não foi fornecido
class _Undefined {
  const _Undefined();
}

class ExploreController extends ChangeNotifier {
  ExploreController(
      {double initialValor = 500,
      String initialLocationLabel = '',
      this.useMockData = false})
      : _valorSelecionado = initialValor,
        _selectedLocationLabel = initialLocationLabel,
        _filters = SearchFilters();

  final bool useMockData;

  // existing state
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

  // new state for search results
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<Property> _results = [];
  List<Property> get results => List.unmodifiable(_results);

  final Map<String, Property> _favoritesById = {};
  List<Property> get favorites => List.unmodifiable(_favoritesById.values);

  // Filtros de busca
  late SearchFilters _filters;
  SearchFilters get filters => _filters;

  static const _baseUrl = 'http://34.200.81.3/cadastral';

  void setValor(double v) {
    _valorSelecionado = v;
    notifyListeners();
  }

  Future<void> setLocation(LocationOption value) async {
    _selectedLocationLabel = value.label;

    _filters = _filters.copyWith(
      city: value.city,
      state: value.state,
    );

    notifyListeners();

    await searchAccommodations();
  }

  /// Carrega as regiões existentes nos imóveis publicados pelo backend.
  /// O endpoint de busca sem filtros é a fonte de verdade enquanto o backend
  /// não expõe um endpoint específico de regiões.
  Future<void> loadLocations() async {
    if (_isLoadingLocations || _locations.isNotEmpty) return;

    _isLoadingLocations = true;
    _locationsError = null;
    notifyListeners();

    try {
      if (useMockData) {
        _locations = _locationsFromProperties(demoProperties);
        return;
      }

      // A lista de regiões deve vir do catálogo completo de acomodações.
      // /search pode aplicar regras de busca e retornar somente um subconjunto.
      final listUrl = Uri.parse('$_baseUrl/accommodations')
          .replace(queryParameters: const {'page': '0', 'size': '1000'});
      var response = await http.get(listUrl);

      // Compatibilidade com versões do backend que ainda não expõem a lista
      // REST e só disponibilizam a rota de busca.
      if (response.statusCode == 404 || response.statusCode == 405) {
        final searchUrl = Uri.parse('$_baseUrl/accommodations/search')
            .replace(queryParameters: const {'page': '0', 'size': '1000'});
        response = await http.get(searchUrl);
      }
      if (response.statusCode != 200) {
        throw Exception('Erro ao carregar regiões (${response.statusCode})');
      }

      final decoded = json.decode(utf8.decode(response.bodyBytes));
      final data = decoded is List
          ? decoded
          : decoded is Map && decoded['content'] is List
              ? decoded['content'] as List<dynamic>
              : null;
      if (data == null) {
        throw const FormatException('Resposta de regiões inválida');
      }

      _locations = _locationsFromMaps(data);
    } catch (error) {
      _locationsError = error.toString().replaceFirst('Exception: ', '');
      _locations = const [];
    } finally {
      _isLoadingLocations = false;
      notifyListeners();
    }
  }

  List<LocationOption> _locationsFromProperties(Iterable<Property> properties) {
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

  List<LocationOption> _locationsFromMaps(Iterable<dynamic> data) {
    final unique = <String, LocationOption>{};
    for (final item in data) {
      if (item is! Map) continue;
      final city = item['city']?.toString().trim() ?? '';
      final state = item['state']?.toString().trim() ?? '';
      if (city.isEmpty || state.isEmpty) continue;
      final location = LocationOption(city: city, state: state);
      unique[location.label] = location;
    }
    return unique.values.toList(growable: false);
  }

  void setTipoMoradia(String? value) {
    _tipoMoradia = value;
    notifyListeners();
  }

  /// Atualiza os filtros de busca
  void setFilters(SearchFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  /// Atualiza um filtro específico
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

  /// Reseta todos os filtros mas mantém a localização
  void resetFilters() {
    _filters = SearchFilters(
      city: _filters.city,
      state: _filters.state,
      neighborhood: _filters.neighborhood,
    );
    notifyListeners();
  }

  /// Fetch accommodations from remote API com filtros aplicados
  Future<void> searchAccommodations() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (useMockData) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        _results = demoProperties
            .where((property) =>
                _filters.city == null || property.city == _filters.city)
            .map((property) =>
                _favoritesById[property.id]?.copyWith(favorito: true) ??
                property)
            .toList(growable: false);
        return;
      }

      // Construir URL com query parameters baseado nos filtros
      final queryParams = _filters.toQueryParameters();
      print('city: ${_filters.city}');
      print('state: ${_filters.state}');
      final url = Uri.parse('$_baseUrl/accommodations/search')
          .replace(queryParameters: queryParams);

      debugPrint('========== BUSCA DE IMÓVEIS ==========');
      debugPrint('URL: $url');
      debugPrint('Filtros aplicados:');
      queryParams.forEach((key, value) {
        debugPrint('  $key: $value');
      });
      debugPrint('======================================');

      final res = await http.get(url);
      if (res.statusCode != 200) {
        _error = 'Erro ao buscar imóveis (${res.statusCode})';
        _results = [];
        return;
      }

      final String decodedBody = utf8.decode(res.bodyBytes);

      print('\n🔍🔍🔍 === DEBUGGING RESPOSTA DA API === 🔍🔍🔍');
      print(
          'Body completo (primeiros 500 chars): ${decodedBody.substring(0, decodedBody.length > 500 ? 500 : decodedBody.length)}');

      final List<dynamic> data = json.decode(decodedBody) as List<dynamic>;

      print('📦 Total de imóveis: ${data.length}');

      if (data.isNotEmpty) {
        print('\n📋 === PRIMEIRO IMÓVEL COMPLETO ===');
        final first = data[0];
        print('Tipo: ${first.runtimeType}');
        if (first is Map) {
          print('Keys disponíveis: ${first.keys.toList()}');
          print('\nValores:');
          first.forEach((key, value) {
            if (key.toString().toLowerCase().contains('id')) {
              print('  ⭐ $key: $value (${value.runtimeType})');
            } else {
              print(
                  '  $key: ${value.toString().length > 50 ? value.toString().substring(0, 50) + "..." : value}');
            }
          });
        }
        print('=================================\n');
      }

      _results = data.map<Property>((e) {
        // Extrair ID - tentar TODAS as possibilidades
        String? realId;

        // Verificar cada campo possível
        if (e['_id'] != null) {
          realId = e['_id'].toString();
          print('✅ Usando _id: $realId');
        } else if (e['id'] != null) {
          realId = e['id'].toString();
          print('✅ Usando id: $realId');
        } else if (e['accommodationId'] != null) {
          realId = e['accommodationId'].toString();
          print('✅ Usando accommodationId: $realId');
        } else {
          // NENHUM ID ENCONTRADO - usar timestamp e avisar
          realId = DateTime.now().millisecondsSinceEpoch.toString();
          print(
              '⚠️⚠️⚠️ AVISO: Nenhum ID encontrado! Usando timestamp: $realId');
          print('⚠️ Keys disponíveis: ${(e as Map).keys.toList()}');
        }

        final id = realId;
        final title = e['title']?.toString() ?? '';
        final address = e['address']?.toString() ?? '';
        final streetNumber = e['streetNumber']?.toString() ?? '0';
        final neighborhood = e['neighborhood']?.toString() ?? '';
        final city = e['city']?.toString() ?? '';
        final state = e['state']?.toString() ?? '';
        final description = e['description']?.toString() ?? '';
        final price =
            (e['price'] is num) ? (e['price'] as num).toDouble() : 0.0;
        final maxOccupancy =
            (e['maxOccupancy'] is num) ? (e['maxOccupancy'] as num).toInt() : 1;
        final bedrooms =
            (e['roomCount'] is num) ? (e['roomCount'] as num).toInt() : 0;
        final bathrooms = (e['bathroomCount'] is num)
            ? (e['bathroomCount'] as num).toInt()
            : 0;
        final petFriendly =
            (e['allowsPets'] is bool) ? (e['allowsPets'] as bool) : false;
        final isSharedHosting = (e['isSharedHosting'] is bool)
            ? (e['isSharedHosting'] as bool)
            : false;
        final accommodationType =
            isSharedHosting ? 'coliving' : 'moradia individual';
        final images = <String>[];
        if (e['imagesUrls'] is List) {
          images.addAll(List<String>.from(e['imagesUrls']).map((url) {
            return Uri.parse(url).isAbsolute ? url : '$_baseUrl$url';
          }));
        }

        final property = Property(
          id: id,
          title: title,
          address: address,
          streetNumber: streetNumber,
          neighborhood: neighborhood,
          city: city,
          state: state,
          description: description,
          price: price,
          imagesUrls: images,
          maxOccupancy: maxOccupancy,
          bedrooms: bedrooms,
          bathrooms: bathrooms,
          accommodationType: accommodationType,
          petFriendly: petFriendly,
        );
        return _favoritesById[id]?.copyWith(favorito: true) ?? property;
      }).toList(growable: false);
    } catch (ex) {
      _error = 'Erro: ${ex.toString()}';
      _results = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Atualiza o favorito no resultado e o mantém disponível entre buscas.
  void toggleFavoriteById(String id, bool fav) {
    final idx = _results.indexWhere((r) => r.id == id);
    Property? property = idx == -1 ? _favoritesById[id] : _results[idx];
    if (property == null) return;

    property = property.copyWith(favorito: fav);
    if (fav) {
      _favoritesById[id] = property;
    } else {
      _favoritesById.remove(id);
    }

    if (idx != -1) {
      _results = List<Property>.from(_results)..[idx] = property;
    }
    notifyListeners();
  }
}

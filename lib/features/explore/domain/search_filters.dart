class SearchFilters {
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

  final double? priceMin;
  final double? priceMax;
  final String? city;
  final String? state;
  final String? neighborhood;
  final String? accommodationType;
  final int? maxOccupancy;
  final bool? allowsPets;
  final bool? allowsChildren;
  final bool? isSharedHosting;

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
    if (allowsPets != null) params['allowsPets'] = allowsPets.toString();
    if (allowsChildren != null) {
      params['allowsChildren'] = allowsChildren.toString();
    }
    if (isSharedHosting != null) {
      params['isSharedHosting'] = isSharedHosting.toString();
    }
    return params;
  }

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

class _Undefined {
  const _Undefined();
}

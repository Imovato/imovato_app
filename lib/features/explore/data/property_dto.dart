import 'package:imovato_app/core/config/app_config.dart';

import '../../search/domain/property.dart';

class PropertyDto {
  const PropertyDto({
    required this.id,
    required this.title,
    required this.address,
    required this.streetNumber,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.description,
    required this.price,
    required this.imagesUrls,
    required this.maxOccupancy,
    required this.bedrooms,
    required this.bathrooms,
    required this.allowsPets,
    required this.isSharedHosting,
  });

  factory PropertyDto.fromJson(Map<String, dynamic> json) {
    final rawId = json['_id'] ?? json['id'] ?? json['accommodationId'];
    final city = json['city']?.toString() ?? '';
    final address = json['address']?.toString() ?? '';
    return PropertyDto(
      id: rawId?.toString() ?? '${city}_$address',
      title: json['title']?.toString() ?? '',
      address: address,
      streetNumber: json['streetNumber']?.toString() ?? '0',
      neighborhood: json['neighborhood']?.toString() ?? '',
      city: city,
      state: json['state']?.toString() ?? '',
      description: json['description']?.toString(),
      price: _double(json['price']),
      imagesUrls: _strings(json['imagesUrls']),
      maxOccupancy: _integer(json['maxOccupancy'], fallback: 1),
      bedrooms: _integer(json['roomCount']),
      bathrooms: _integer(json['bathroomCount']),
      allowsPets: json['allowsPets'] is bool && json['allowsPets'] as bool,
      isSharedHosting:
          json['isSharedHosting'] is bool && json['isSharedHosting'] as bool,
    );
  }

  final String id;
  final String title;
  final String address;
  final String streetNumber;
  final String neighborhood;
  final String city;
  final String state;
  final String? description;
  final double price;
  final List<String> imagesUrls;
  final int maxOccupancy;
  final int bedrooms;
  final int bathrooms;
  final bool allowsPets;
  final bool isSharedHosting;

  Property toDomain(AppConfig config) {
    final baseUri = config.baseUri;
    return Property(
      id: id,
      title: title,
      address: address,
      streetNumber: streetNumber,
      neighborhood: neighborhood,
      city: city,
      state: state,
      description: description,
      price: price,
      imagesUrls: imagesUrls
          .map((url) => _resolveImageUrl(baseUri, url))
          .toList(growable: false),
      maxOccupancy: maxOccupancy,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      accommodationType: isSharedHosting ? 'coliving' : 'moradia individual',
      petFriendly: allowsPets,
    );
  }

  static double _double(Object? value) => value is num ? value.toDouble() : 0;

  static String _resolveImageUrl(Uri baseUri, String url) {
    final candidate = Uri.tryParse(url);
    if (candidate != null && candidate.hasScheme && candidate.hasAuthority) {
      return candidate.toString();
    }

    // The API returns paths such as `/accommodations/images/...`, where the
    // leading slash is relative to the deployed host but not the API context.
    final relativePath = url.startsWith('/') ? url.substring(1) : url;
    return baseUri.resolve(relativePath).toString();
  }

  static int _integer(Object? value, {int fallback = 0}) {
    return value is num ? value.toInt() : fallback;
  }

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }
}

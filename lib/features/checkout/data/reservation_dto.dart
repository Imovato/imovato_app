import '../domain/reservation.dart';

class ReservationDto {
  const ReservationDto({required this.raw});

  final Map<String, dynamic> raw;

  factory ReservationDto.fromJson(Map<String, dynamic> json) {
    return ReservationDto(raw: json);
  }

  Reservation toDomain() {
    final accommodation = raw['accommodationDetails'] as Map<String, dynamic>?;
    final checkInDate = _date(raw['initialDate']) ?? DateTime.now();
    final checkOutDate = _date(raw['endDate']) ?? checkInDate;
    final accommodationType = accommodation?['accommodationType']?.toString();
    final isSharedHosting = accommodation?['isSharedHosting'] == true;
    return Reservation(
      id: _firstString(['bookingId', 'id', 'bookingID']) ??
          'RES-${DateTime.now().millisecondsSinceEpoch}',
      propertyId: raw['accommodationId']?.toString() ??
          accommodation?['id']?.toString() ??
          '',
      propertyTitle: accommodation?['title']?.toString() ?? 'Imóvel',
      propertyAddress: _formatAddress(accommodation),
      totalPrice: _totalPrice(accommodation),
      createdAt: DateTime.now(),
      checkInDate: checkInDate,
      checkOutDate: checkOutDate,
      status: _status(raw['statusReservation']?.toString() ??
          raw['status']?.toString() ??
          raw['reservationStatus']?.toString()),
      isColiving: isSharedHosting ||
          (accommodationType?.toLowerCase().contains('coliving') ?? false),
      maxOccupancy: (accommodation?['maxOccupancy'] as num?)?.toInt() ?? 1,
    );
  }

  String? _firstString(List<String> keys) {
    for (final key in keys) {
      final value = raw[key];
      if (value != null) return value.toString();
    }
    return null;
  }

  DateTime? _date(Object? value) {
    return value == null ? null : DateTime.tryParse(value.toString());
  }

  double _totalPrice(Map<String, dynamic>? accommodation) {
    for (final key in const [
      'totalAmount',
      'totalPrice',
      'amount',
      'price',
      'value',
      'totalValue',
      'valorTotal',
      'total',
    ]) {
      final value = raw[key] ?? accommodation?[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.replaceAll(',', '.'));
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  String _formatAddress(Map<String, dynamic>? accommodation) {
    if (accommodation == null) return '';
    return [
      accommodation['address']?.toString(),
      accommodation['streetNumber']?.toString(),
      accommodation['city']?.toString(),
      accommodation['state']?.toString(),
    ].where((part) => part != null && part.isNotEmpty).join(', ');
  }

  ReservationStatus _status(String? value) {
    switch (value) {
      case 'WAITING_PAYMENT':
        return ReservationStatus.awaitingPayment;
      case 'PAYMENT_CONFIRMED':
        return ReservationStatus.paymentConfirmed;
      case 'AWAITING_OTHERS_PAYMENT':
        return ReservationStatus.awaitingOthersPayment;
      case 'CONFIRMED':
      case 'RESERVED':
        return ReservationStatus.reserved;
      case 'RENTED':
      case 'CHECKED_IN':
        return ReservationStatus.checkedIn;
      case 'COMPLETED':
        return ReservationStatus.completed;
      case 'CANCELLED':
        return ReservationStatus.cancelled;
      default:
        return ReservationStatus.awaitingPayment;
    }
  }
}

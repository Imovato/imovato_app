import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imovato_app/features/checkout/application/booking_service.dart';
import 'package:imovato_app/features/checkout/application/reservation_providers.dart';
import 'package:imovato_app/features/checkout/domain/reservation.dart';

class _FakeBookingService extends BookingService {
  _FakeBookingService({this.bookings = const [], this.shouldFail = false});

  final List<Map<String, dynamic>> bookings;
  final bool shouldFail;

  @override
  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId) async {
    if (shouldFail) throw Exception('network failure');
    return bookings;
  }
}

void main() {
  test('reservation provider maps bookings and updates status', () async {
    final container = ProviderContainer(
      overrides: [
        bookingServiceProvider.overrideWithValue(
          _FakeBookingService(
            bookings: [
              {
                'bookingId': 'booking-1',
                'accommodationId': 'property-1',
                'initialDate': '2026-01-10',
                'endDate': '2026-02-10',
                'status': 'CONFIRMED',
                'totalAmount': '1250.50',
                'accommodationDetails': {
                  'title': 'Apartamento Central',
                  'address': 'Rua A',
                  'streetNumber': '10',
                  'city': 'Porto Alegre',
                  'state': 'RS',
                  'accommodationType': 'coliving',
                  'maxOccupancy': 4,
                },
              },
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(reservationsControllerProvider);
    await controller.loadReservationsByUserId('user-1');

    final reservation = controller.getReservationById('booking-1');
    expect(reservation, isNotNull);
    expect(reservation!.status, ReservationStatus.reserved);
    expect(reservation.totalPrice, 1250.50);
    expect(reservation.propertyAddress, 'Rua A, 10, Porto Alegre, RS');
    expect(reservation.isColiving, isTrue);
    expect(reservation.maxOccupancy, 4);
    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, isNull);

    controller.updateReservationStatus(
      'booking-1',
      ReservationStatus.completed,
    );
    expect(controller.getPastReservations(), hasLength(1));
  });

  test('reservation provider exposes loading errors and mutators', () async {
    final container = ProviderContainer(
      overrides: [
        bookingServiceProvider.overrideWithValue(
          _FakeBookingService(shouldFail: true),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(reservationsControllerProvider);
    await controller.loadReservationsByUserId('user-1');

    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, 'Não foi possível carregar suas reservas.');

    final reservation = Reservation(
      id: 'local-1',
      propertyId: 'property-1',
      propertyTitle: 'Local',
      propertyAddress: 'Address',
      totalPrice: 100,
      createdAt: DateTime(2026, 1, 1),
      checkInDate: DateTime(2026, 2, 1),
      checkOutDate: DateTime(2026, 3, 1),
      status: ReservationStatus.awaitingPayment,
    );
    controller.addReservation(reservation);
    expect(controller.hasReservations, isTrue);
    controller.removeReservation('local-1');
    expect(controller.reservations, isEmpty);
  });
}

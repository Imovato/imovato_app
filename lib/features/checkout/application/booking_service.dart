import '../domain/booking_repository.dart';
import '../domain/reservation.dart';

/// Compatibility facade for checkout presentation code.
///
/// Transport, authentication headers, response decoding, and failures now
/// belong to [BookingRepository]. This facade remains while screens migrate to
/// application actions in a later slice.
class BookingService {
  BookingService({BookingRepository? repository})
      : _repository = repository ?? const _UnconfiguredBookingRepository();

  final BookingRepository _repository;

  Future<Map<String, dynamic>?> createBooking({
    required String accommodationId,
    required List<String> guestIds,
    required int rentalMonths,
  }) {
    return _repository.createBooking(
      accommodationId: accommodationId,
      guestIds: guestIds,
      rentalMonths: rentalMonths,
    );
  }

  Future<bool> checkInBooking(String bookingId) {
    return _repository.checkInBooking(bookingId);
  }

  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId) {
    return _repository.getBookingsByUserId(userId);
  }

  Future<List<Map<String, dynamic>>> getMyBookings() {
    return _repository.getMyBookings();
  }

  Future<ReservationStatus> cancelBookingById(String bookingId) {
    return _repository.cancelBookingById(bookingId);
  }

  Future<bool> cancelBooking(String bookingId) {
    return _repository.cancelBooking(bookingId);
  }

  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  }) {
    return _repository.confirmPayment(bookingId: bookingId, userId: userId);
  }

  Future<int?> getGuestCount(String bookingId) {
    return _repository.getGuestCount(bookingId);
  }
}

class _UnconfiguredBookingRepository implements BookingRepository {
  const _UnconfiguredBookingRepository();

  Never _error() {
    throw StateError('BookingService must be created through Riverpod.');
  }

  @override
  Future<Map<String, dynamic>?> createBooking({
    required String accommodationId,
    required List<String> guestIds,
    required int rentalMonths,
  }) async =>
      _error();

  @override
  Future<bool> checkInBooking(String bookingId) async => _error();

  @override
  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId) async =>
      _error();

  @override
  Future<List<Map<String, dynamic>>> getMyBookings() async => _error();

  @override
  Future<ReservationStatus> cancelBookingById(String bookingId) async =>
      _error();

  @override
  Future<bool> cancelBooking(String bookingId) async => _error();

  @override
  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  }) async =>
      _error();

  @override
  Future<int?> getGuestCount(String bookingId) async => _error();
}

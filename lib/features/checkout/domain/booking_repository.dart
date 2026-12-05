import 'booking_invite.dart';
import 'reservation.dart';

abstract interface class BookingRepository {
  Future<Map<String, dynamic>?> createBooking({
    required String accommodationId,
    required List<String> guestIds,
    required int rentalMonths,
  });

  Future<bool> checkInBooking(String bookingId);
  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId);
  Future<List<Map<String, dynamic>>> getMyBookings();
  Future<ReservationStatus> cancelBookingById(String bookingId);
  Future<bool> cancelBooking(String bookingId);

  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  });

  Future<int?> getGuestCount(String bookingId);
}

abstract interface class InviteRepository {
  Future<Map<String, dynamic>> sendInvite({
    required String bookingId,
    required String guestId,
  });

  Future<Map<String, dynamic>> respondToInvite({
    required String inviteId,
    required InviteStatus action,
  });
  Future<void> cancelInvite(String inviteId);

  Future<Map<String, dynamic>?> findUserByEmail(String email);
  Future<List<Map<String, dynamic>>> getPendingInvites();
  Future<List<BookingInvite>> getInvites(String bookingId);
}

import '../domain/booking_repository.dart';
import '../domain/booking_invite.dart';
import '../domain/reservation.dart';

/// Application-level orchestration for booking workflows.
///
/// UI code depends on this action surface instead of knowing which repository
/// or transport implementation performs the work.
class CheckoutActions {
  const CheckoutActions(this._repository);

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

  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  }) {
    return _repository.confirmPayment(bookingId: bookingId, userId: userId);
  }

  Future<bool> checkIn(String bookingId) {
    return _repository.checkInBooking(bookingId);
  }

  Future<ReservationStatus> cancel(String bookingId) {
    return _repository.cancelBookingById(bookingId);
  }

  Future<int?> loadGuestCount(String bookingId) {
    return _repository.getGuestCount(bookingId);
  }
}

class InvitationActions {
  const InvitationActions(this._repository);

  final InviteRepository _repository;

  Future<Map<String, dynamic>?> findUserByEmail(String email) {
    return _repository.findUserByEmail(email);
  }

  Future<List<Map<String, dynamic>>> loadPending() {
    return _repository.getPendingInvites();
  }

  Future<void> send(
      {required String bookingId, required String guestId}) async {
    await _repository.sendInvite(bookingId: bookingId, guestId: guestId);
  }

  Future<void> respond({
    required String inviteId,
    required InviteStatus action,
  }) async {
    await _repository.respondToInvite(inviteId: inviteId, action: action);
  }

  Future<dynamic> loadForBooking(String bookingId) {
    return _repository.getInvites(bookingId);
  }
}

import 'package:flutter_test/flutter_test.dart';

import 'package:imovato_app/features/checkout/application/checkout_actions.dart';
import 'package:imovato_app/features/checkout/domain/booking_invite.dart';
import 'package:imovato_app/features/checkout/domain/booking_repository.dart';
import 'package:imovato_app/features/checkout/domain/reservation.dart';

class _FakeBookingRepository implements BookingRepository {
  String? lastBookingId;
  String? lastUserId;

  @override
  Future<Map<String, dynamic>?> createBooking({
    required String accommodationId,
    required List<String> guestIds,
    required int rentalMonths,
  }) async {
    return {'id': 'booking-1'};
  }

  @override
  Future<bool> checkInBooking(String bookingId) async {
    lastBookingId = bookingId;
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId) async =>
      [];

  @override
  Future<List<Map<String, dynamic>>> getMyBookings() async => [];

  @override
  Future<ReservationStatus> cancelBookingById(String bookingId) async {
    lastBookingId = bookingId;
    return ReservationStatus.cancelled;
  }

  @override
  Future<bool> cancelBooking(String bookingId) async => true;

  @override
  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  }) async {
    lastBookingId = bookingId;
    lastUserId = userId;
    return true;
  }

  @override
  Future<int?> getGuestCount(String bookingId) async => 2;
}

class _FakeInviteRepository implements InviteRepository {
  @override
  Future<Map<String, dynamic>> sendInvite({
    required String bookingId,
    required String guestId,
  }) async =>
      {'success': true};

  @override
  Future<Map<String, dynamic>> respondToInvite({
    required String inviteId,
    required InviteStatus action,
  }) async =>
      {
        'inviteId': inviteId,
        'status': action.name.toUpperCase(),
      };

  @override
  Future<void> cancelInvite(String inviteId) async {}

  @override
  Future<Map<String, dynamic>?> findUserByEmail(String email) async => {
        'id': 'guest-1',
        'email': email,
      };

  @override
  Future<List<Map<String, dynamic>>> getPendingInvites() async => [
        {'id': 'invite-1'},
      ];

  @override
  Future<List<BookingInvite>> getInvites(String bookingId) async => [
        const BookingInvite(guestEmail: 'guest@example.com'),
      ];
}

void main() {
  test('checkout actions orchestrate booking workflows', () async {
    final repository = _FakeBookingRepository();
    final actions = CheckoutActions(repository);

    expect(
      await actions.createBooking(
        accommodationId: 'property-1',
        guestIds: const ['user-1'],
        rentalMonths: 1,
      ),
      {'id': 'booking-1'},
    );
    expect(
        await actions.confirmPayment(bookingId: 'booking-1', userId: 'user-1'),
        true);
    expect(
      await actions.cancel('booking-1'),
      ReservationStatus.cancelled,
    );
    expect(await actions.loadGuestCount('booking-1'), 2);
    expect(repository.lastBookingId, 'booking-1');
  });

  test('invitation actions expose typed workflow operations', () async {
    final actions = InvitationActions(_FakeInviteRepository());

    expect(
        (await actions.findUserByEmail('guest@example.com'))?['id'], 'guest-1');
    expect((await actions.loadPending()).single['id'], 'invite-1');
    expect((await actions.loadForBooking('booking-1')).single.guestEmail,
        'guest@example.com');
    await actions.send(bookingId: 'booking-1', guestId: 'guest-1');
    await actions.respond(
      inviteId: 'invite-1',
      action: InviteStatus.accepted,
    );
  });
}

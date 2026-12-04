import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imovato_app/features/checkout/application/invite_service.dart';
import 'package:imovato_app/features/checkout/application/reservation_providers.dart';
import 'package:imovato_app/features/checkout/application/shared_booking_controller.dart';
import 'package:imovato_app/features/checkout/domain/booking_invite.dart';

class _FakeInviteService extends InviteService {
  _FakeInviteService({this.userData});

  final Map<String, dynamic>? userData;

  @override
  Future<Map<String, dynamic>?> findUserByEmail(String email) async {
    return userData;
  }

  @override
  Future<List<BookingInvite>> getInvites(String bookingId) async {
    return [
      const BookingInvite(
        guestEmail: 'loaded@example.com',
        guestId: 'loaded-user',
      ),
      const BookingInvite(
        guestEmail: 'loaded@example.com',
        guestId: 'loaded-user',
      ),
    ];
  }
}

void main() {
  test('shared booking enforces invite rules and calculates shares', () async {
    const scope = SharedBookingScope(bookingId: 'booking-1', maxGuests: 2);
    final container = ProviderContainer(
      overrides: [
        inviteServiceProvider.overrideWithValue(
          _FakeInviteService(
            userData: {
              'id': 'guest-1',
              'name': 'Guest One',
            },
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(sharedBookingControllerProvider(scope));
    controller.setOwnerEmail('owner@example.com');

    expect(
      await controller.addGuestByEmail('owner@example.com'),
      AddGuestResult.selfInvite,
    );
    expect(
      await controller.addGuestByEmail('guest@example.com'),
      AddGuestResult.success,
    );
    expect(
      await controller.addGuestByEmail('GUEST@example.com'),
      AddGuestResult.alreadyAdded,
    );

    expect(controller.totalParticipants, 2);
    expect(controller.perPersonAmount(100), 50);
    expect(controller.ownerAmount(100), 50);

    controller.setParticipantsOverride(3);
    expect(controller.totalParticipants, 3);
    expect(controller.perPersonAmount(100), 33.33);
    expect(controller.ownerAmount(100), 33.34);
  });

  test('shared booking loads invites and reports missing users', () async {
    const scope = SharedBookingScope(bookingId: 'booking-2', maxGuests: 1);
    final container = ProviderContainer(
      overrides: [
        inviteServiceProvider.overrideWithValue(_FakeInviteService()),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(sharedBookingControllerProvider(scope));
    expect(
      await controller.addGuestByEmail('missing@example.com'),
      AddGuestResult.userNotFound,
    );
    expect(controller.error, contains('Nenhum usuário encontrado'));

    await controller.loadInvites('booking-2');
    expect(controller.guests.single.guestId, 'loaded-user');
    expect(controller.guests, hasLength(1));
    expect(controller.isLoading, isFalse);
  });
}

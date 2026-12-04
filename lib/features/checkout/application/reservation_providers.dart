import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import 'booking_service.dart';
import 'invite_service.dart';
import 'reservations_controller.dart';
import 'shared_booking_controller.dart';

final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService();
});

final reservationsControllerProvider =
    ChangeNotifierProvider<ReservationsController>((ref) {
  return ReservationsController(
    demoMode: ref.watch(demoModeProvider),
    bookingService: ref.watch(bookingServiceProvider),
  );
});

final inviteServiceProvider = Provider<InviteService>((ref) {
  return InviteService();
});

class SharedBookingScope {
  const SharedBookingScope({required this.bookingId, required this.maxGuests});

  final String bookingId;
  final int maxGuests;

  @override
  bool operator ==(Object other) {
    return other is SharedBookingScope &&
        other.bookingId == bookingId &&
        other.maxGuests == maxGuests;
  }

  @override
  int get hashCode => Object.hash(bookingId, maxGuests);
}

final sharedBookingControllerProvider =
    ChangeNotifierProvider.family<SharedBookingController, SharedBookingScope>(
        (ref, scope) {
  return SharedBookingController(
    maxGuests: scope.maxGuests,
    inviteService: ref.watch(inviteServiceProvider),
  );
});

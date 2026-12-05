import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/providers/core_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../data/booking_repository_impl.dart';
import '../data/invite_repository_impl.dart';
import '../domain/booking_repository.dart';
import 'checkout_actions.dart';
import 'booking_service.dart';
import 'invite_service.dart';
import 'reservations_controller.dart';
import 'shared_booking_controller.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepositoryImpl(
    apiClient: ref.watch(transactionApiClientProvider),
    authRepository: ref.watch(authRepositoryProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(repository: ref.watch(bookingRepositoryProvider));
});

final checkoutActionsProvider = Provider<CheckoutActions>(
  (ref) => CheckoutActions(ref.watch(bookingRepositoryProvider)),
);

final reservationsControllerProvider =
    ChangeNotifierProvider<ReservationsController>((ref) {
  return ReservationsController(
    demoMode: ref.watch(demoModeProvider),
    bookingService: ref.watch(bookingServiceProvider),
    inviteService: ref.watch(inviteServiceProvider),
  );
});

final inviteRepositoryProvider = Provider<InviteRepository>((ref) {
  return InviteRepositoryImpl(
    transactionClient: ref.watch(transactionApiClientProvider),
    identityClient: ref.watch(apiClientProvider),
    authRepository: ref.watch(authRepositoryProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final inviteServiceProvider = Provider<InviteService>((ref) {
  return InviteService(repository: ref.watch(inviteRepositoryProvider));
});

final invitationActionsProvider = Provider<InvitationActions>(
  (ref) => InvitationActions(ref.watch(inviteRepositoryProvider)),
);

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
    logger: ref.watch(appLoggerProvider),
  );
});

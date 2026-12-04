import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import 'booking_service.dart';
import 'reservations_controller.dart';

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

import 'package:material_ui/material_ui.dart';

import '../data/reservation_dto.dart';
import '../domain/reservation.dart';
import 'booking_service.dart';
import 'invite_service.dart';

class ReservationsController extends ChangeNotifier {
  ReservationsController({
    this.demoMode = false,
    BookingService? bookingService,
    InviteService? inviteService,
  })  : _bookingService = bookingService ?? BookingService(),
        _inviteService = inviteService;

  final bool demoMode;
  final List<Reservation> _reservations = [];
  final BookingService _bookingService;
  final InviteService? _inviteService;

  bool _loading = false;
  String? _errorMessage;

  List<Reservation> get reservations => List.unmodifiable(_reservations);
  bool get hasReservations => _reservations.isNotEmpty;
  bool get isLoading => _loading;
  String? get errorMessage => _errorMessage;

  Future<void> loadReservationsByUserId(String userId) async {
    if (demoMode) return;
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final bookings = await _bookingService.getBookingsByUserId(userId);
      final pendingBookingIds = _inviteService == null
          ? const <String>{}
          : (await _inviteService.getPendingInvites())
              .map(_bookingIdFromInvite)
              .whereType<String>()
              .toSet();
      final incoming = bookings
          .where((booking) =>
              !pendingBookingIds.contains(_bookingIdFromBooking(booking)))
          .map((booking) => ReservationDto.fromJson(booking).toDomain())
          .toList();
      final merged = incoming.map((reservation) {
        final existing = _find(reservation.id);
        if (existing == null) return reservation;
        return reservation.copyWith(
          status: _maxStatus(existing.status, reservation.status),
          paymentMethod: reservation.paymentMethod ?? existing.paymentMethod,
          pixCode: reservation.pixCode ?? existing.pixCode,
          paymentDeadline:
              reservation.paymentDeadline ?? existing.paymentDeadline,
          isColiving: reservation.isColiving || existing.isColiving,
          maxOccupancy: reservation.maxOccupancy != 1
              ? reservation.maxOccupancy
              : existing.maxOccupancy,
        );
      }).toList();
      _reservations
        ..clear()
        ..addAll(merged);
    } catch (_) {
      _errorMessage = 'Não foi possível carregar suas reservas.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String? _bookingIdFromInvite(Map<String, dynamic> invite) {
    return invite['bookingId']?.toString() ?? invite['booking_id']?.toString();
  }

  String? _bookingIdFromBooking(Map<String, dynamic> booking) {
    return booking['bookingId']?.toString() ??
        booking['booking_id']?.toString() ??
        booking['id']?.toString();
  }

  Reservation? _find(String id) {
    for (final reservation in _reservations) {
      if (reservation.id == id) return reservation;
    }
    return null;
  }

  ReservationStatus _maxStatus(
      ReservationStatus first, ReservationStatus second) {
    return _statusRank(first) >= _statusRank(second) ? first : second;
  }

  int _statusRank(ReservationStatus status) {
    return switch (status) {
      ReservationStatus.awaitingPayment => 0,
      ReservationStatus.paymentConfirmed => 1,
      ReservationStatus.awaitingOthersPayment => 2,
      ReservationStatus.reserved => 3,
      ReservationStatus.checkedIn => 4,
      ReservationStatus.completed => 5,
      ReservationStatus.cancellationPending => -1,
      ReservationStatus.cancellationFailed => -1,
      ReservationStatus.cancelled => -1,
    };
  }

  void addReservation(Reservation reservation) {
    _reservations.insert(0, reservation);
    notifyListeners();
  }

  void updateReservationStatus(String id, ReservationStatus newStatus) {
    final index = _reservations.indexWhere((r) => r.id == id);
    if (index == -1) return;
    _reservations[index] = _reservations[index].copyWith(status: newStatus);
    notifyListeners();
  }

  void removeReservation(String id) {
    _reservations.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  Reservation? getReservationById(String id) => _find(id);

  List<Reservation> getActiveReservations() {
    return _reservations
        .where((r) =>
            r.status != ReservationStatus.completed &&
            r.status != ReservationStatus.cancelled)
        .toList();
  }

  List<Reservation> getPastReservations() {
    return _reservations
        .where((r) =>
            r.status == ReservationStatus.completed ||
            r.status == ReservationStatus.cancelled)
        .toList();
  }
}

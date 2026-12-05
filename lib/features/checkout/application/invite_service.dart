import '../domain/booking_invite.dart';
import '../domain/booking_repository.dart';

/// Compatibility facade for invitation presentation code.
class InviteService {
  InviteService({InviteRepository? repository})
      : _repository = repository ?? const _UnconfiguredInviteRepository();

  final InviteRepository _repository;

  Future<Map<String, dynamic>> sendInvite({
    required String bookingId,
    required String guestId,
  }) {
    return _repository.sendInvite(bookingId: bookingId, guestId: guestId);
  }

  Future<Map<String, dynamic>> respondToInvite({
    required String inviteId,
    required InviteStatus action,
  }) {
    return _repository.respondToInvite(inviteId: inviteId, action: action);
  }

  Future<void> cancelInvite(String inviteId) {
    return _repository.cancelInvite(inviteId);
  }

  Future<Map<String, dynamic>?> findUserByEmail(String email) {
    return _repository.findUserByEmail(email);
  }

  Future<List<Map<String, dynamic>>> getPendingInvites() {
    return _repository.getPendingInvites();
  }

  Future<List<BookingInvite>> getInvites(String bookingId) {
    return _repository.getInvites(bookingId);
  }
}

class _UnconfiguredInviteRepository implements InviteRepository {
  const _UnconfiguredInviteRepository();

  Never _error() {
    throw StateError('InviteService must be created through Riverpod.');
  }

  @override
  Future<Map<String, dynamic>> sendInvite({
    required String bookingId,
    required String guestId,
  }) async =>
      _error();

  @override
  Future<Map<String, dynamic>> respondToInvite({
    required String inviteId,
    required InviteStatus action,
  }) async =>
      _error();

  @override
  Future<void> cancelInvite(String inviteId) async => _error();

  @override
  Future<Map<String, dynamic>?> findUserByEmail(String email) async => _error();

  @override
  Future<List<Map<String, dynamic>>> getPendingInvites() async => _error();

  @override
  Future<List<BookingInvite>> getInvites(String bookingId) async => _error();
}

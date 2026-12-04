import 'dart:convert';

import '../../../core/errors/api_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/booking_invite.dart';
import '../domain/booking_repository.dart';

class InviteRepositoryImpl implements InviteRepository {
  InviteRepositoryImpl({
    required ApiClient transactionClient,
    required ApiClient identityClient,
    required AuthRepository authRepository,
    required AppLogger logger,
  })  : _transactionClient = transactionClient,
        _identityClient = identityClient,
        _authRepository = authRepository,
        _logger = logger;

  final ApiClient _transactionClient;
  final ApiClient _identityClient;
  final AuthRepository _authRepository;
  final AppLogger _logger;

  @override
  Future<Map<String, dynamic>> sendInvite({
    required String bookingId,
    required String guestId,
  }) async {
    final response = await _sendTransaction(
      'POST',
      '/bookings/$bookingId/invites',
      body: jsonEncode({'guestId': guestId}),
    );
    if (response.body.isEmpty) return {'success': true};
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> respondToInvite({
    required String inviteId,
    required InviteStatus action,
  }) async {
    final response = await _sendTransaction(
      'PATCH',
      '/invites/$inviteId/respond',
      body: jsonEncode({'action': action.name.toUpperCase()}),
    );
    if (response.body.isEmpty) return {'success': true};
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>?> findUserByEmail(String email) async {
    try {
      final response = await _sendIdentity(
        'GET',
        '/users/email/${Uri.encodeComponent(email)}',
      );
      if (response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        return Map<String, dynamic>.from(decoded.first as Map);
      }
      return null;
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getPendingInvites() async {
    final response = await _sendTransaction('GET', '/invites/pending');
    return _decodeList(response.body);
  }

  @override
  Future<List<BookingInvite>> getInvites(String bookingId) async {
    try {
      final response = await _sendTransaction(
        'GET',
        '/bookings/$bookingId/invites',
      );
      return _decodeList(response.body)
          .map(BookingInvite.fromJson)
          .toList(growable: false);
    } on ApiException catch (error) {
      // The backend currently exposes pending invites and invite responses,
      // but not a booking-level invite listing endpoint. Treat that absence
      // as an empty guest list instead of showing a false error in the UI.
      if (error.statusCode == 404 || error.statusCode == 405) return [];
      rethrow;
    }
  }

  Future<dynamic> _sendTransaction(
    String method,
    String path, {
    Object? body,
  }) async {
    final token = await _authRepository.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Usuário não autenticado.');
    }
    return _transactionClient.request(
      method,
      path,
      headers: {'Authorization': 'Bearer $token'},
      body: body,
    );
  }

  Future<dynamic> _sendIdentity(String method, String path) async {
    final token = await _authRepository.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Usuário não autenticado.');
    }
    return _identityClient.request(
      method,
      path,
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  List<Map<String, dynamic>> _decodeList(String body) {
    if (body.isEmpty) return [];
    try {
      final decoded = jsonDecode(body);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    } catch (error, stackTrace) {
      _logger.error('Invalid invitation response',
          error: error, stackTrace: stackTrace);
      rethrow;
    }
  }
}

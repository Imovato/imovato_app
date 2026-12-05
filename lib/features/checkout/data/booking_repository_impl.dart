import 'dart:convert';

import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/booking_repository.dart';
import '../domain/reservation.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl({
    required ApiClient apiClient,
    required AuthRepository authRepository,
    required AppLogger logger,
  })  : _apiClient = apiClient,
        _authRepository = authRepository,
        _logger = logger;

  final ApiClient _apiClient;
  final AuthRepository _authRepository;
  final AppLogger _logger;

  @override
  Future<Map<String, dynamic>?> createBooking({
    required String accommodationId,
    required List<String> guestIds,
    required int rentalMonths,
  }) async {
    final response = await _send(
      'POST',
      '/bookings',
      body: jsonEncode({
        'accommodationId': accommodationId,
        'guestIds': guestIds,
        'rentalMonths': rentalMonths,
      }),
    );
    return _decodeMap(response.body);
  }

  @override
  Future<bool> checkInBooking(String bookingId) async {
    await _send('POST', '/bookings/checkin/$bookingId');
    return true;
  }

  @override
  Future<List<Map<String, dynamic>>> getBookingsByUserId(String userId) async {
    final response = await _send('GET', '/bookings/user/$userId');
    return _decodeList(response.body);
  }

  @override
  Future<List<Map<String, dynamic>>> getMyBookings() async {
    final response = await _send('GET', '/bookings/my');
    return _decodeList(response.body);
  }

  @override
  Future<ReservationStatus> cancelBookingById(String bookingId) async {
    final response = await _send('PATCH', '/bookings/$bookingId/cancel');
    final body = _decodeMap(response.body) ?? const <String, dynamic>{};
    return reservationStatusFromApi(body['status']?.toString());
  }

  @override
  Future<bool> cancelBooking(String bookingId) async {
    try {
      await _send('DELETE', '/bookings/$bookingId');
      return true;
    } catch (error, stackTrace) {
      _logger.error(
        'Could not cancel booking',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<bool> confirmPayment({
    required String bookingId,
    required String userId,
  }) async {
    await _send('PATCH', '/bookings/$bookingId/pay/$userId');
    return true;
  }

  @override
  Future<int?> getGuestCount(String bookingId) async {
    final response = await _send('GET', '/bookings/$bookingId/guests/count');
    if (response.body.isEmpty) return null;
    final decoded = jsonDecode(response.body);
    if (decoded is num) return decoded.toInt();
    if (decoded is List) return decoded.length;
    if (decoded is Map) {
      for (final key in const [
        'guestCount',
        'guestsCount',
        'totalGuests',
        'count',
        'totalParticipants',
        'total',
      ]) {
        final value = decoded[key];
        if (value is num) return value.toInt();
        if (value is String) return int.tryParse(value);
      }
    }
    return null;
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
  }) async {
    final token = await _authRepository.getToken();
    if (token == null || token.isEmpty) {
      throw Exception(
          'Token de autenticação não encontrado. Faça login novamente.');
    }
    return _apiClient.request(
      method,
      path,
      headers: {'Authorization': 'Bearer $token'},
      body: body,
    );
  }

  Map<String, dynamic>? _decodeMap(String body) {
    if (body.isEmpty) return null;
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('Booking response must be an object');
  }

  List<Map<String, dynamic>> _decodeList(String body) {
    if (body.isEmpty) return [];
    final decoded = jsonDecode(body);
    if (decoded is! List) {
      throw const FormatException('Booking response must be a list');
    }
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:imovato_app/core/config/app_config.dart';
import 'package:imovato_app/core/logging/app_logger.dart';
import 'package:imovato_app/core/network/api_client.dart';
import 'package:imovato_app/features/auth/domain/auth_repository.dart';
import 'package:imovato_app/features/auth/domain/auth_session.dart';
import 'package:imovato_app/features/checkout/data/booking_repository_impl.dart';
import 'package:imovato_app/features/checkout/data/invite_repository_impl.dart';
import 'package:imovato_app/features/checkout/data/reservation_dto.dart';
import 'package:imovato_app/features/checkout/domain/booking_invite.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<String?> getToken() async => 'token-123';

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> signUp({
    String? id,
    required String userName,
    required String password,
    required String cpf,
    required String email,
    required String name,
    required String type,
  }) async =>
      throw UnimplementedError();
}

void main() {
  test('reservation DTO maps booking data outside the controller', () {
    final reservation = ReservationDto.fromJson({
      'bookingId': 'booking-1',
      'accommodationId': 'property-1',
      'initialDate': '2026-01-10',
      'endDate': '2026-02-10',
      'status': 'CONFIRMED',
      'totalAmount': '1250.50',
      'accommodationDetails': {
        'title': 'Central apartment',
        'address': 'Main Street',
        'streetNumber': '10',
        'city': 'Porto Alegre',
        'state': 'RS',
        'accommodationType': 'coliving',
        'maxOccupancy': 4,
      },
    }).toDomain();

    expect(reservation.id, 'booking-1');
    expect(reservation.totalPrice, 1250.50);
    expect(reservation.propertyAddress, 'Main Street, 10, Porto Alegre, RS');
    expect(reservation.isColiving, isTrue);
  });

  test('booking repository sends authorization and decodes responses',
      () async {
    late http.Request request;
    final repository = BookingRepositoryImpl(
      apiClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((incoming) async {
          request = incoming;
          return http.Response('[{"bookingId":"booking-1"}]', 200);
        }),
        logger: const NoopLogger(),
      ),
      authRepository: _FakeAuthRepository(),
      logger: const NoopLogger(),
    );

    final bookings = await repository.getMyBookings();

    expect(bookings.single['bookingId'], 'booking-1');
    expect(request.url.path, '/bookings/my');
    expect(request.headers['authorization'], 'Bearer token-123');
  });

  test('invite repository maps invitations and user lookup', () async {
    late http.Request identityRequest;
    final repository = InviteRepositoryImpl(
      transactionClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((request) async {
          expect(request.url.path, '/bookings/booking-1/invites');
          return http.Response(
            '[{"id":"invite-1","guestEmail":"guest@example.com","status":"ACCEPTED","paid":true,"owner":false}]',
            200,
          );
        }),
        logger: const NoopLogger(),
      ),
      identityClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://identity.example.com'),
        httpClient: MockClient((request) async {
          identityRequest = request;
          return http.Response(
              '{"id":"guest-1","email":"guest@example.com"}', 200);
        }),
        logger: const NoopLogger(),
      ),
      authRepository: _FakeAuthRepository(),
      logger: const NoopLogger(),
    );

    final invites = await repository.getInvites('booking-1');
    final user = await repository.findUserByEmail('guest@example.com');

    expect(invites.single.status, InviteStatus.accepted);
    expect(invites.single.isPaid, isTrue);
    expect(invites.single.isOwner, isFalse);
    expect(user?['id'], 'guest-1');
    expect(identityRequest.url.pathSegments,
        ['users', 'email', 'guest@example.com']);
  });

  test('invite repository responds to an invitation', () async {
    late http.Request request;
    final repository = InviteRepositoryImpl(
      transactionClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((incoming) async {
          request = incoming;
          return http.Response(
            '{"inviteId":"invite-1","status":"ACCEPTED"}',
            200,
          );
        }),
        logger: const NoopLogger(),
      ),
      identityClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://identity.example.com'),
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        logger: const NoopLogger(),
      ),
      authRepository: _FakeAuthRepository(),
      logger: const NoopLogger(),
    );

    final result = await repository.respondToInvite(
      inviteId: 'invite-1',
      action: InviteStatus.accepted,
    );

    expect(result['status'], 'ACCEPTED');
    expect(request.method, 'PATCH');
    expect(request.url.path, '/invites/invite-1/respond');
    expect(request.body, '{"action":"ACCEPTED"}');
    expect(request.headers['authorization'], 'Bearer token-123');
  });

  test('invite repository cancels an invitation', () async {
    late http.Request request;
    final repository = InviteRepositoryImpl(
      transactionClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((incoming) async {
          request = incoming;
          return http.Response('', 204);
        }),
        logger: const NoopLogger(),
      ),
      identityClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://identity.example.com'),
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        logger: const NoopLogger(),
      ),
      authRepository: _FakeAuthRepository(),
      logger: const NoopLogger(),
    );

    await repository.cancelInvite('invite-1');

    expect(request.method, 'DELETE');
    expect(request.url.path, '/invites/invite-1');
    expect(request.headers['authorization'], 'Bearer token-123');
  });

  test('booking invite listing supports an empty guest list', () async {
    final repository = InviteRepositoryImpl(
      transactionClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((_) async => http.Response('[]', 200)),
        logger: const NoopLogger(),
      ),
      identityClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://identity.example.com'),
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        logger: const NoopLogger(),
      ),
      authRepository: _FakeAuthRepository(),
      logger: const NoopLogger(),
    );

    expect(await repository.getInvites('booking-without-invites'), isEmpty);
  });
}

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:imovato_app/features/auth/application/auth_providers.dart';
import 'package:imovato_app/features/auth/presentation/controllers/register_controller.dart';
import 'package:imovato_app/features/auth/presentation/pages/register_page.dart';

class _FakeClient extends http.BaseClient {
  _FakeClient(this.statusCode);

  final int statusCode;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.value(utf8.encode('{}')),
      statusCode,
      request: request,
    );
  }
}

void main() {
  test('registration provider creates an idle controller', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(registerControllerProvider).loading, isFalse);
  });

  test('registration succeeds for a successful API response', () async {
    final controller = RegisterController(client: _FakeClient(201));

    final result = await controller.signUp(
      userName: 'marina',
      password: 'secret123',
      cpf: '12345678901',
      email: 'marina@example.com',
      name: 'Marina',
      type: 'ROLE_GUEST',
    );

    expect(result, isTrue);
    expect(controller.loading, isFalse);
  });

  test('registration fails for an unsuccessful API response', () async {
    final controller = RegisterController(client: _FakeClient(400));

    final result = await controller.signUp(
      userName: 'marina',
      password: 'secret123',
      cpf: '12345678901',
      email: 'marina@example.com',
      name: 'Marina',
      type: 'ROLE_GUEST',
    );

    expect(result, isFalse);
    expect(controller.loading, isFalse);
  });

  testWidgets('registration page reads loading state from Riverpod',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: RegisterPage()),
      ),
    );

    expect(find.byIcon(Icons.person_add), findsOneWidget);
    expect(find.text('Criando conta...'), findsNothing);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imovato_app/features/auth/application/auth_providers.dart';
import 'package:imovato_app/features/auth/presentation/pages/login_page.dart';

void main() {
  test('login provider initializes demo session from configuration', () {
    final container = ProviderContainer(
      overrides: [demoModeProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);

    final controller = container.read(loginControllerProvider);

    expect(controller.isLoggedIn, isTrue);
    expect(controller.userEmail, 'demo@imovato.app');
    expect(controller.userId, 'demo-user');
  });

  testWidgets('login page reads loading state from Riverpod', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginPage()),
      ),
    );

    expect(find.byIcon(Icons.login_rounded), findsOneWidget);
    expect(find.text('Entrando...'), findsNothing);
  });
}

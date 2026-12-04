import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/features/auth/presentation/pages/register_page.dart';
import 'package:imovato_app/features/checkout/presentation/pages/checkout_page.dart';
import 'package:imovato_app/features/checkout/presentation/pages/reservation_status_page.dart';
import 'package:imovato_app/features/checkout/presentation/pages/my_reservations_page.dart';
import 'package:imovato_app/features/checkout/presentation/pages/pending_invites_page.dart';
import 'package:imovato_app/features/checkout/domain/reservation.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/application/auth_providers.dart';
import '../features/onboarding/presentation/pages/welcome_page.dart';
import '../features/search/domain/property.dart';
import '../features/search/presentation/pages/property_details_page.dart';
import 'app_shell.dart';

class Routes {
  static const welcome = '/';
  static const loginMorador = '/login';
  static const alugar = '/alugar';
  static const cadastro = '/cadastro';
  static const buscar = '/buscar';
  static const propertyDetails = '/imovel-detalhes';
  static const checkout = '/checkout';
  static const reservationStatus = '/reserva-status';
  static const myReservations = '/minhas-reservas';
  static const pendingInvites = '/convites-pendentes';
  static const profile = '/perfil';
}

final Map<String, WidgetBuilder> appRoutes = {
  Routes.welcome: (_) => const WelcomePage(),
  Routes.alugar: (_) => const AppShell(),
  Routes.buscar: (_) => const AppShell(initialIndex: 1),
  Routes.profile: (_) => const AppShell(initialIndex: 3),
  Routes.myReservations: (_) => const MyReservationsPage(),
  Routes.pendingInvites: (_) => const PendingInvitesPage(),
};

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  // Proteção de rotas de autenticação
  if (settings.name == Routes.loginMorador ||
      settings.name == Routes.cadastro) {
    return MaterialPageRoute(
      builder: (context) {
        return Consumer(
          builder: (context, ref, child) {
            final isLoggedIn = ref.read(loginControllerProvider).isLoggedIn;
            if (isLoggedIn) {
              return const AppShell();
            }
            return settings.name == Routes.loginMorador
                ? const LoginPage()
                : const RegisterPage();
          },
        );
      },
    );
  }

  if (settings.name == Routes.propertyDetails) {
    final prop = settings.arguments as Property;
    return MaterialPageRoute(
        builder: (_) => PropertyDetailsPage(property: prop));
  }

  if (settings.name == Routes.checkout) {
    final prop = settings.arguments as Property;
    return MaterialPageRoute(builder: (_) => CheckoutPage(property: prop));
  }

  if (settings.name == Routes.reservationStatus) {
    final reservation = settings.arguments as Reservation;
    return MaterialPageRoute(
        builder: (_) => ReservationStatusPage(reservation: reservation));
  }

  return null;
}

class _StubPage extends StatelessWidget {
  final String title;
  const _StubPage({required this.title, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text('Em construção')),
    );
  }
}

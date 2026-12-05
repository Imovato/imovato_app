import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';
import 'package:intl/intl.dart';
import '../../../../app/router.dart';
import '../../domain/reservation.dart';
import '../../application/reservation_providers.dart';
import '../../../auth/application/auth_providers.dart';

class MyReservationsPage extends ConsumerStatefulWidget {
  const MyReservationsPage({super.key});

  @override
  ConsumerState<MyReservationsPage> createState() => _MyReservationsPageState();
}

class _MyReservationsPageState extends ConsumerState<MyReservationsPage> {
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_loadedOnce) return;

    final loginController = ref.read(loginControllerProvider);
    final userId = loginController.userId;
    if (loginController.isLoggedIn && userId != null && userId.isNotEmpty) {
      ref.read(reservationsControllerProvider).loadReservationsByUserId(userId);
      _loadedOnce = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final loginController = ref.watch(loginControllerProvider);

    // Se não estiver logado, mostra tela pedindo login
    if (!loginController.isLoggedIn) {
      return Scaffold(
        backgroundColor: scheme.surface,
        appBar: AppBar(
          title: const Text('Minhas Reservas'),
          centerTitle: true,
          backgroundColor: scheme.surface,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.login,
                  size: 80,
                  color: scheme.primary,
                ),
                const SizedBox(height: ImovatoSpacing.md),
                Text(
                  'Faça login para ver suas reservas',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Você precisa estar logado para acessar suas reservas.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: ImovatoSpacing.lg),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, Routes.loginMorador);
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Fazer Login'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(200, 48),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text('Minhas Reservas'),
        centerTitle: true,
        backgroundColor: scheme.surface,
        elevation: 0,
      ),
      body: Builder(
        builder: (context) {
          final controller = ref.watch(reservationsControllerProvider);
          final reservations = controller.reservations;

          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.errorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  controller.errorMessage!,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (reservations.isEmpty) {
            return _buildEmptyState(scheme, textTheme);
          }

          return _buildReservationsList(reservations, scheme, textTheme);
        },
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme scheme, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.4),
                borderRadius:
                    ImovatoBorderRadius.circular(ImovatoBorderRadius.xl),
              ),
              child: Icon(
                Icons.calendar_today_outlined,
                size: 42,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: ImovatoSpacing.md),
            Text(
              'Nenhuma reserva ainda',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Suas reservas aparecerão aqui assim que você realizar uma',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: ImovatoSpacing.lg),
            FilledButton.icon(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  Routes.alugar,
                  (route) => false,
                );
              },
              icon: const Icon(Icons.search),
              label: const Text('Buscar Imóveis'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(200, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReservationsList(
    List<Reservation> reservations,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: reservations.length,
      itemBuilder: (context, index) {
        final reservation = reservations[index];
        return _buildReservationCard(reservation, scheme, textTheme);
      },
    );
  }

  Widget _buildReservationCard(
    Reservation reservation,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: ImovatoSpacing.sm),
      elevation: 0,
      color: scheme.onPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ImovatoSpacing.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () async {
          await Navigator.pushNamed(
            context,
            Routes.reservationStatus,
            arguments: reservation,
          );
          // Recarrega ao voltar para refletir status atualizado
          if (mounted) {
            final loginCtrl = ref.read(loginControllerProvider);
            final userId = loginCtrl.userId;
            if (userId != null && userId.isNotEmpty) {
              ref
                  .read(reservationsControllerProvider)
                  .loadReservationsByUserId(userId);
            }
          }
        },
        borderRadius: BorderRadius.circular(ImovatoSpacing.sm),
        child: Padding(
          padding: const EdgeInsets.all(ImovatoSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título + status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      reservation.propertyTitle,
                      style: textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(reservation.status, scheme, textTheme),
                ],
              ),
              const SizedBox(height: ImovatoSpacing.xs),
              // Endereço
              Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 16, color: scheme.onSurface.withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      reservation.propertyAddress,
                      style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: 0.6)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: ImovatoSpacing.xs),
              // Datas
              Row(
                children: [
                  Icon(Icons.calendar_today,
                      size: 16, color: scheme.onSurface.withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Text(
                    '${DateFormat('dd/MM/yyyy').format(reservation.checkInDate)}'
                    ' - ${DateFormat('dd/MM/yyyy').format(reservation.checkOutDate)}',
                    style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.6)),
                  ),
                ],
              ),
              const SizedBox(height: ImovatoSpacing.sm),
              const Divider(height: 1),
              const SizedBox(height: ImovatoSpacing.sm),
              // Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total',
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  Text(
                    'R\$ ${reservation.totalPrice.toStringAsFixed(2).replaceAll('.', ',')}',
                    style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold, color: scheme.primary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(
    ReservationStatus status,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (status) {
      case ReservationStatus.awaitingPayment:
        backgroundColor = scheme.errorContainer;
        textColor = scheme.onErrorContainer;
        icon = Icons.payment;
        break;
      case ReservationStatus.paymentConfirmed:
        backgroundColor = scheme.primaryContainer;
        textColor = scheme.onPrimaryContainer;
        icon = Icons.check_circle;
        break;
      case ReservationStatus.awaitingOthersPayment:
        backgroundColor = Colors.orange.shade100;
        textColor = Colors.orange.shade800;
        icon = Icons.hourglass_top;
        break;
      case ReservationStatus.reserved:
        backgroundColor = scheme.primaryContainer;
        textColor = scheme.onPrimaryContainer;
        icon = Icons.home;
        break;
      case ReservationStatus.checkedIn:
        backgroundColor = scheme.secondaryContainer;
        textColor = scheme.onSecondaryContainer;
        icon = Icons.login;
        break;
      case ReservationStatus.cancelled:
        backgroundColor = scheme.surfaceContainerHighest;
        textColor = scheme.onSurface;
        icon = Icons.cancel;
        break;
      case ReservationStatus.cancellationPending:
        backgroundColor = Colors.orange.shade100;
        textColor = Colors.orange.shade800;
        icon = Icons.hourglass_top;
        break;
      case ReservationStatus.cancellationFailed:
        backgroundColor = scheme.errorContainer;
        textColor = scheme.onErrorContainer;
        icon = Icons.error;
        break;
      default:
        backgroundColor = scheme.primaryContainer;
        textColor = scheme.onPrimaryContainer;
        icon = Icons.home;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.xl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            _getStatusLabel(status),
            style: textTheme.bodySmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusLabel(ReservationStatus status) {
    switch (status) {
      case ReservationStatus.awaitingPayment:
        return 'Aguardando';
      case ReservationStatus.paymentConfirmed:
        return 'Confirmado';
      case ReservationStatus.awaitingOthersPayment:
        return 'Aguard. outros';
      case ReservationStatus.reserved:
        return 'Reservado';
      case ReservationStatus.checkedIn:
        return 'Alugado';
      case ReservationStatus.cancelled:
        return 'Cancelado';
      case ReservationStatus.cancellationPending:
        return 'Cancelando';
      case ReservationStatus.cancellationFailed:
        return 'Falha no cancelamento';
      default:
        return 'Reservado';
    }
  }
}

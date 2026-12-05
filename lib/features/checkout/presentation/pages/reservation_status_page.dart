import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/core/logging/app_logger.dart';
import 'package:imovato_app/core/providers/core_providers.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:intl/intl.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';
import '../../../../app/utils/br_currency.dart';
import '../../domain/reservation.dart';
import '../../../auth/application/auth_providers.dart';
import '../../application/reservation_providers.dart';
import '../../application/shared_booking_controller.dart';
import '../../application/checkout_actions.dart';
import '../../domain/booking_invite.dart';
import '../../../auth/domain/auth_repository.dart';

class ReservationStatusPage extends ConsumerStatefulWidget {
  final Reservation reservation;

  const ReservationStatusPage({
    super.key,
    required this.reservation,
  });

  @override
  ConsumerState<ReservationStatusPage> createState() =>
      _ReservationStatusPageState();
}

class _ReservationStatusPageState extends ConsumerState<ReservationStatusPage> {
  late final CheckoutActions _checkoutActions;
  late final AppLogger _logger;
  late final AuthStorage _authStorage;
  late final InvitationActions _invitationActions;
  bool _isProcessingPayment = false;
  final bool _isProcessingCheckIn = false;
  bool _paymentDone = false;
  static const bool _forceEnableCheckInForTest = false;
  static const String _wifiPassword = 'WIFI-1234';
  static const String _doorPassword = 'PORTA-5678';

  late final SharedBookingController _sharedBookingCtrl;
  late final SharedBookingScope _sharedBookingScope;
  String? _currentUserId;
  String? _currentUserEmail;
  List<Map<String, dynamic>> _pendingInvites = [];
  int? _guestCount;

  bool get _isDemoReservation => widget.reservation.id.startsWith('DEMO-');

  @override
  void initState() {
    super.initState();
    _checkoutActions = ref.read(checkoutActionsProvider);
    _invitationActions = ref.read(invitationActionsProvider);
    _logger = ref.read(appLoggerProvider);
    _authStorage = ref.read(authStorageProvider);
    final maxGuests = (widget.reservation.maxOccupancy - 1).clamp(0, 99);
    _sharedBookingScope = SharedBookingScope(
      bookingId: widget.reservation.id,
      maxGuests: maxGuests,
    );
    _sharedBookingCtrl = ref.read(
      sharedBookingControllerProvider(_sharedBookingScope),
    );
    // Carrega o email do dono para bloquear auto-convite
    if (!_isDemoReservation) {
      _authStorage.getUserEmail().then((email) {
        _sharedBookingCtrl.setOwnerEmail(email);
        if (!mounted) return;
        setState(() => _currentUserEmail = email?.toLowerCase());
      });
      _authStorage.getUserId().then((id) {
        if (!mounted) return;
        setState(() => _currentUserId = id);
      });
      _loadCurrentUserFromToken();
    }

    if (widget.reservation.isColiving && !_isDemoReservation) {
      _sharedBookingCtrl.loadInvites(widget.reservation.id);
    }
    if (!_isDemoReservation) {
      _loadPendingInvites();
      _loadGuestCount();
    }

    // Garante que a reserva está no controller para que as atualizações de
    // status reflitam na tela via Riverpod.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = ref.read(reservationsControllerProvider);
      if (controller.getReservationById(widget.reservation.id) == null) {
        controller.addReservation(widget.reservation);
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _cancelReservation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar Reserva'),
        content: const Text(
          'Tem certeza que deseja cancelar esta reserva?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Não'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);

              try {
                final status = await _checkoutActions.cancel(
                  widget.reservation.id,
                );

                if (!mounted) return;

                if (status == ReservationStatus.cancelled) {
                  final controller = ref.read(reservationsControllerProvider);
                  controller.removeReservation(widget.reservation.id);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Reserva cancelada com sucesso'),
                    ),
                  );
                } else {
                  final controller = ref.read(reservationsControllerProvider);
                  controller.updateReservationStatus(
                      widget.reservation.id, status);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          status == ReservationStatus.cancellationPending
                              ? 'O cancelamento está sendo processado.'
                              : 'O cancelamento falhou. Tente novamente.'),
                    ),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Não foi possível cancelar a reserva.'),
                  ),
                );
              }
            },
            child: Text(
              'Sim, cancelar',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  void _processPayment() async {
    if (_isProcessingPayment) return;

    try {
      setState(() => _isProcessingPayment = true);

      final userId = await _authStorage.getUserId();
      if (userId == null || userId.isEmpty) {
        throw Exception('Usuário não identificado. Faça login novamente.');
      }

      _logger.info('Starting payment flow');
      _logger.debug(
        'Payment details: booking=${widget.reservation.id}, userId=$userId',
      );

      final success = await _checkoutActions.confirmPayment(
        bookingId: widget.reservation.id,
        userId: userId,
      );

      if (!mounted) return;

      if (success) {
        setState(() => _paymentDone = true);

        final controller = ref.read(reservationsControllerProvider);
        final currentInvite = _findCurrentUserInvite();
        final isSharedFlow = widget.reservation.isColiving ||
            currentInvite != null ||
            _guestCount != null;

        // Atualiza status localmente com o valor correto
        final newStatus = isSharedFlow
            ? ReservationStatus.awaitingOthersPayment
            : ReservationStatus.paymentConfirmed;

        controller.updateReservationStatus(widget.reservation.id, newStatus);
        setState(() {});

        if (isSharedFlow) {
          _sharedBookingCtrl.loadInvites(widget.reservation.id);
          _loadGuestCount();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isSharedFlow
                  ? 'Seu pagamento foi confirmado! Aguardando os demais participantes.'
                  : 'Pagamento confirmado com sucesso!',
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );

        // Reserva individual: avança para reserved após confirmação
        if (!isSharedFlow) {
          Future.delayed(const Duration(seconds: 2), () {
            if (!mounted) return;
            controller.updateReservationStatus(
              widget.reservation.id,
              ReservationStatus.reserved,
            );
            setState(() {});
            // Recarrega do backend após avançar o status localmente
            Future.delayed(const Duration(seconds: 3), () {
              if (!mounted) return;
              controller.loadReservationsByUserId(userId);
            });
          });
        } else {
          // Coliving: recarrega após um delay para o backend processar
          Future.delayed(const Duration(seconds: 5), () {
            if (!mounted) return;
            controller.loadReservationsByUserId(userId);
          });
        }
      }
    } catch (e) {
      _logger.error('Payment flow failed', error: e);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao processar pagamento. Tente novamente.'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingPayment = false);
    }
  }

  void _showAccessInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Informacoes de acesso'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Senha do Wi-Fi:'),
            SizedBox(height: ImovatoSpacing.xxs),
            Text(
              _wifiPassword,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 12),
            Text('Senha eletronica da porta:'),
            SizedBox(height: ImovatoSpacing.xxs),
            Text(
              _doorPassword,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  void _performCheckIn() {
    _showAccessInfo();
  }

  bool _isCheckInAvailable(Reservation reservation) {
    if (_forceEnableCheckInForTest) return true;

    // Check-in disponível APENAS quando a reserva está confirmada
    // (status == reserved, que é o estado "Reserva Confirmada")
    return reservation.status == ReservationStatus.reserved;
  }

  Future<void> _loadPendingInvites() async {
    try {
      final data = await _invitationActions.loadPending();
      if (!mounted) return;
      setState(() => _pendingInvites = data);
    } catch (_) {
      if (!mounted) return;
    }
  }

  Future<void> _loadGuestCount() async {
    try {
      final count =
          await _checkoutActions.loadGuestCount(widget.reservation.id);
      if (!mounted) return;
      final normalized = (count != null && count > 0) ? count : null;
      setState(() => _guestCount = normalized);
      if (normalized != null) {
        _sharedBookingCtrl.setParticipantsOverride(normalized);
      }
    } catch (_) {
      // A missing guest count does not prevent the reservation view from
      // rendering; local participant state remains authoritative.
    }
  }

  Future<void> _loadCurrentUserFromToken() async {
    if (_currentUserId != null && _currentUserEmail != null) return;
    final token = await _authStorage.getToken();
    if (token == null || token.isEmpty) return;

    Map<String, dynamic> decoded;
    try {
      decoded = JwtDecoder.decode(token);
    } catch (_) {
      return;
    }

    String? tokenEmail;
    final emailRaw = decoded['email'] ??
        decoded['userEmail'] ??
        decoded['mail'] ??
        decoded['username'];
    if (emailRaw is String && emailRaw.contains('@')) {
      tokenEmail = emailRaw;
    }

    String? tokenId;
    final idRaw =
        decoded['userId'] ?? decoded['id'] ?? decoded['_id'] ?? decoded['sub'];
    if (idRaw != null) {
      tokenId = idRaw.toString();
      if (tokenId.contains('@')) tokenId = null;
    }

    if (!mounted) return;
    setState(() {
      _currentUserEmail ??= tokenEmail?.toLowerCase();
      _currentUserId ??= tokenId;
    });
  }

  String? _normalizeEmail(String? email) {
    if (email == null) return null;
    final trimmed = email.trim().toLowerCase();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _extractBookingId(Map<String, dynamic> invite) {
    final booking = invite['booking'] as Map<String, dynamic>?;
    final bookingValue = invite['booking'];
    if (bookingValue is String) return bookingValue;
    return invite['bookingId']?.toString() ??
        invite['booking_id']?.toString() ??
        invite['reservationId']?.toString() ??
        booking?['id']?.toString() ??
        booking?['bookingId']?.toString();
  }

  String? _extractAccommodationId(Map<String, dynamic> invite) {
    final booking = invite['booking'] as Map<String, dynamic>?;
    return invite['accommodationId']?.toString() ??
        invite['propertyId']?.toString() ??
        booking?['accommodationId']?.toString();
  }

  BookingInvite? _inviteFromPending(Map<String, dynamic> invite) {
    final normalized = Map<String, dynamic>.from(invite);
    if (normalized['status'] == null && normalized['statusInvite'] != null) {
      normalized['status'] = normalized['statusInvite'];
    }
    if (normalized['amountDue'] == null && normalized['shareAmount'] != null) {
      normalized['amountDue'] = normalized['shareAmount'];
    }
    return BookingInvite.fromJson(normalized);
  }

  double? _extractShareAmount(Map<String, dynamic> invite) {
    final raw = invite['shareAmount'] ??
        invite['share_amount'] ??
        invite['amountDue'] ??
        invite['valueDue'] ??
        invite['amount_due'];
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.replaceAll(',', '.'));
    return null;
  }

  BookingInvite? _findCurrentUserInvite() {
    final email = _normalizeEmail(_currentUserEmail);
    for (final invite in _sharedBookingCtrl.guests) {
      final inviteEmail = _normalizeEmail(invite.guestEmail);
      final sameId = _currentUserId != null && invite.guestId == _currentUserId;
      final sameEmail = email != null && inviteEmail == email;
      if (sameId || sameEmail) return invite;
    }

    for (final pending in _pendingInvites) {
      final bookingId = _extractBookingId(pending);
      final accommodationId = _extractAccommodationId(pending);
      final matchesBooking =
          bookingId != null && bookingId == widget.reservation.id;
      final matchesAccommodation = accommodationId != null &&
          accommodationId == widget.reservation.propertyId;
      if (!matchesBooking && !matchesAccommodation) continue;
      final invite = _inviteFromPending(pending);
      if (invite == null) continue;
      final inviteEmail = _normalizeEmail(invite.guestEmail);
      final sameId = _currentUserId != null && invite.guestId == _currentUserId;
      final sameEmail = email != null && inviteEmail == email;
      final noInviteIdentity = invite.guestId == null && inviteEmail == null;
      final noUserIdentity = _currentUserId == null && email == null;
      if (sameId || sameEmail || noInviteIdentity || noUserIdentity) {
        return invite;
      }
      // Endpoint /invites/pending retorna convites do usuario logado.
      return invite;
    }

    return null;
  }

  bool _canGuestPay(Reservation reservation, BookingInvite invite) {
    final statusOk = reservation.status == ReservationStatus.awaitingPayment ||
        reservation.status == ReservationStatus.awaitingOthersPayment;
    final inviteOk = invite.status == InviteStatus.pending ||
        invite.status == InviteStatus.accepted;
    return statusOk && inviteOk && !invite.isPaid;
  }

  double _resolveGuestAmount(Reservation reservation,
      BookingInvite? currentInvite, double? pendingShare) {
    final inviteAmount = currentInvite?.amountDue;
    if (inviteAmount != null && inviteAmount > 0) return inviteAmount;
    if (pendingShare != null && pendingShare > 0) return pendingShare;
    return _sharedBookingCtrl.perPersonAmount(reservation.totalPrice);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Buscar a reserva atualizada do controller
    final controller = ref.watch(reservationsControllerProvider);
    ref.watch(sharedBookingControllerProvider(_sharedBookingScope));
    final reservation = controller.getReservationById(widget.reservation.id) ??
        widget.reservation;

    final currentInvite = _findCurrentUserInvite();
    final isGuestView = currentInvite != null && !currentInvite.isOwner;
    final pendingMatch = _pendingInvites.firstWhere(
      (invite) {
        final bookingId = _extractBookingId(invite);
        final accommodationId = _extractAccommodationId(invite);
        return (bookingId != null && bookingId == reservation.id) ||
            (accommodationId != null &&
                accommodationId == reservation.propertyId);
      },
      orElse: () => {},
    );
    final pendingShare =
        pendingMatch.isNotEmpty ? _extractShareAmount(pendingMatch) : null;
    final guestAmount =
        _resolveGuestAmount(reservation, currentInvite, pendingShare);
    final isSharedReservation = reservation.isColiving ||
        pendingMatch.isNotEmpty ||
        _guestCount != null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Status da Reserva'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header com informações do imóvel
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(ImovatoSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                border: Border(
                  bottom: BorderSide(color: scheme.outlineVariant),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reservation.propertyTitle,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: ImovatoSpacing.xxs),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: ImovatoSpacing.xxs),
                      Expanded(
                        child: Text(
                          reservation.propertyAddress,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ImovatoSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Check-in',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onPrimaryContainer
                                  .withValues(alpha: 0.72),
                            ),
                          ),
                          const SizedBox(height: ImovatoSpacing.xxs),
                          Text(
                            DateFormat('dd/MM/yyyy')
                                .format(reservation.checkInDate),
                            style: textTheme.bodyLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        Icons.arrow_forward,
                        color: scheme.onSurfaceVariant,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Check-out',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onPrimaryContainer
                                  .withValues(alpha: 0.72),
                            ),
                          ),
                          const SizedBox(height: ImovatoSpacing.xxs),
                          Text(
                            DateFormat('dd/MM/yyyy')
                                .format(reservation.checkOutDate),
                            style: textTheme.bodyLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Status Timeline
            Padding(
              padding: const EdgeInsets.all(ImovatoSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Acompanhe a sua reserva',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: ImovatoSpacing.md),
                  _buildTimeline(scheme, textTheme, reservation),
                ],
              ),
            ),

            // Total
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: ImovatoSpacing.md),
              child: Container(
                padding: const EdgeInsets.all(ImovatoSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(ImovatoSpacing.md),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Valor Total',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      formatBRL0(reservation.totalPrice),
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: ImovatoSpacing.md),

            // ── Seção de convidados coliving ──────────────────────────
            if (reservation.isColiving &&
                reservation.status != ReservationStatus.cancelled)
              _ColivingInviteSection(
                reservation: reservation,
                scope: _sharedBookingScope,
                readOnly: isGuestView,
                currentUserId: _currentUserId,
                currentUserEmail: _currentUserEmail,
              ),

            // Pagamento do convidado
            if (isGuestView &&
                reservation.status != ReservationStatus.cancelled)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: ImovatoSpacing.md),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(ImovatoSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(ImovatoSpacing.md),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sua parte',
                        style: textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: ImovatoSpacing.xs),
                      Text(
                        formatBRL0(guestAmount),
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: ImovatoSpacing.xs),
                      Text(
                        'Convidado',
                        style: textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),

            if (!isGuestView && isSharedReservation)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: ImovatoSpacing.md),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(ImovatoSpacing.sm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(ImovatoSpacing.md),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Valor por pessoa',
                        style: textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: ImovatoSpacing.xs),
                      Text(
                        formatBRL0(_sharedBookingCtrl
                            .perPersonAmount(reservation.totalPrice)),
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: ImovatoSpacing.xs),
                      // Text(
                      //   'Divisao: $participantsLabel',
                      //   style: textTheme.bodySmall?.copyWith(color: scheme.onSurface.withOpacity(0.7)),
                      // ),
                      const SizedBox(height: ImovatoSpacing.xxs),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: ImovatoSpacing.sm),

            // Botões de ação
            if (reservation.status != ReservationStatus.cancelled &&
                reservation.status != ReservationStatus.cancellationPending)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: ImovatoSpacing.md),
                child: Column(
                  children: [
                    // Botão Pagar (dono aguardando pagamento ou convidado)
                    if ((reservation.status ==
                            ReservationStatus.awaitingPayment) ||
                        (isGuestView &&
                            _canGuestPay(reservation, currentInvite))) ...[
                      FilledButton(
                        onPressed: (_isProcessingPayment || _paymentDone)
                            ? null
                            : _processPayment,
                        child: _isProcessingPayment
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.onPrimary,
                                ),
                              )
                            : const Text('Pagar'),
                      ),
                      const SizedBox(height: ImovatoSpacing.sm),
                    ],

                    // Botões Check-in e Cancelar (lado a lado)
                    Row(
                      children: [
                        // Botão Check-in
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: _isCheckInAvailable(reservation)
                                ? _performCheckIn
                                : null,
                            child: _isProcessingCheckIn
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.login,
                                        size: 18,
                                        color: _isCheckInAvailable(reservation)
                                            ? scheme.onPrimary
                                            : scheme.onSurface
                                                .withValues(alpha: 0.38),
                                      ),
                                      const SizedBox(width: ImovatoSpacing.xs),
                                      Text('Check-in'),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(width: ImovatoSpacing.sm),
                        // Botão Cancelar
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isProcessingPayment
                                ? null
                                : _cancelReservation,
                            child: const Text('Cancelar'),
                          ),
                        ),
                      ],
                    ),
                    if (reservation.status == ReservationStatus.checkedIn) ...[
                      const SizedBox(height: ImovatoSpacing.sm),
                      FilledButton.tonal(
                        onPressed: _showAccessInfo,
                        child: const Text('Ver informacoes de acesso'),
                      ),
                    ],

                    // Mensagem informativa sobre check-in
                    // if (!_isCheckInAvailable(reservation)) ...[
                    //   const SizedBox(height: 12),
                    //   Container(
                    //     padding: const EdgeInsets.all(12),
                    //     decoration: BoxDecoration(
                    //       color: scheme.surfaceContainerHighest,
                    //       borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.sm),
                    //     ),
                    //     child: Row(
                    //       children: [
                    //         Icon(
                    //           Icons.info_outline,
                    //           size: 16,
                    //           color: scheme.onSurface.withOpacity(0.6),
                    //         ),
                    //         const SizedBox(width: 8),
                    //         Expanded(
                    //           child: Text(
                    //             'Check-in disponível a partir de ${DateFormat('dd/MM/yyyy').format(reservation.checkInDate)}',
                    //             style: textTheme.bodySmall?.copyWith(
                    //               color: scheme.onSurface.withOpacity(0.6),
                    //             ),
                    //           ),
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ],
                  ],
                ),
              ),

            const SizedBox(height: ImovatoSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline(
      ColorScheme scheme, TextTheme textTheme, Reservation reservation) {
    final steps = [
      _TimelineStep(
        title: 'Aguardando Pagamento',
        description: 'Confirme o pagamento para prosseguir',
        icon: Icons.payment,
        status: ReservationStatus.awaitingPayment,
      ),
      _TimelineStep(
        title: 'Pagamento Confirmado',
        description: reservation.isColiving
            ? 'Seu pagamento foi aprovado'
            : 'Seu pagamento foi aprovado',
        icon: Icons.check_circle,
        status: ReservationStatus.paymentConfirmed,
      ),
      if (reservation.isColiving)
        _TimelineStep(
          title: 'Aguardando outros pagamentos',
          description: 'Reserva confirmada quando todos pagarem',
          icon: Icons.hourglass_top,
          status: ReservationStatus.awaitingOthersPayment,
        ),
      _TimelineStep(
        title: 'Reserva Confirmada',
        description: 'Sua vaga está garantida',
        icon: Icons.home,
        status: ReservationStatus.reserved,
      ),
    ];

    return Column(
      children: List.generate(steps.length, (index) {
        final step = steps[index];
        final isLast = index == steps.length - 1;
        final currentStep = reservation.currentStep;
        // Usa o índice da lista (posição), não o índice do enum
        final stepIndex = index;

        final isCompleted = currentStep > stepIndex;
        final isCurrent = currentStep == stepIndex;
        final isCancelled = reservation.status == ReservationStatus.cancelled;

        return _buildTimelineItem(
          scheme: scheme,
          textTheme: textTheme,
          step: step,
          isCompleted: isCompleted && !isCancelled,
          isCurrent: isCurrent && !isCancelled,
          isLast: isLast,
          reservation: reservation,
        );
      }),
    );
  }

  Widget _buildTimelineItem({
    required ColorScheme scheme,
    required TextTheme textTheme,
    required _TimelineStep step,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLast,
    required Reservation reservation,
  }) {
    final iconColor =
        isCompleted || isCurrent ? scheme.primary : scheme.onSurfaceVariant;
    final lineColor = isCompleted ? scheme.primary : scheme.outlineVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline indicator
        SizedBox(
          width: 40,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCompleted || isCurrent
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: iconColor,
                    width: 2,
                  ),
                ),
                child: Icon(
                  isCompleted ? Icons.check : step.icon,
                  size: 20,
                  color: iconColor,
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 60,
                  color: lineColor,
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        // Content
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                    color: isCompleted || isCurrent
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ImovatoSpacing.xxs),
                Text(
                  step.description,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (isCurrent && reservation.paymentDeadline != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: ImovatoBorderRadius.circular(
                            ImovatoBorderRadius.xl),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 14,
                            color: scheme.onErrorContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Expira em ${_getTimeRemaining(reservation.paymentDeadline!)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _getTimeRemaining(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);

    if (difference.isNegative) return 'Expirado';
    if (difference.inHours > 24) {
      return '${difference.inDays}d ${difference.inHours % 24}h';
    }
    if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m';
    }
    return '${difference.inMinutes}m';
  }
}

class _TimelineStep {
  final String title;
  final String description;
  final IconData icon;
  final ReservationStatus status;

  const _TimelineStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.status,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Painel de convidados coliving
// ─────────────────────────────────────────────────────────────────────────────

class _ColivingInviteSection extends ConsumerStatefulWidget {
  final Reservation reservation;
  final SharedBookingScope scope;
  final bool readOnly;
  final String? currentUserId;
  final String? currentUserEmail;

  const _ColivingInviteSection({
    required this.reservation,
    required this.scope,
    this.readOnly = false,
    this.currentUserId,
    this.currentUserEmail,
  });

  @override
  ConsumerState<_ColivingInviteSection> createState() =>
      _ColivingInviteSectionState();
}

class _ColivingInviteSectionState
    extends ConsumerState<_ColivingInviteSection> {
  final _emailCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final ctrl = ref.watch(sharedBookingControllerProvider(widget.scope));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.people_alt_outlined, color: scheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Participantes da hospedagem',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: ImovatoSpacing.xxs),
          Text(
            widget.readOnly
                ? 'Veja quem participa da reserva'
                : 'Convide até ${ctrl.maxGuests} pessoas para dividir o custo',
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),

          // Lista de convidados já adicionados
          if (ctrl.guests.isNotEmpty) ...[
            ...ctrl.guests.map((g) => _GuestTile(
                  guest: g,
                  // perPersonAmount: ctrl.perPersonAmount(widget.reservation.totalPrice),
                  onRemove: () => _removeGuest(ctrl, g),
                  scheme: scheme,
                  text: text,
                  canRemove: _canRemove(g),
                  actionLabel: _isCurrentUser(g)
                      ? 'Sair da hospedagem'
                      : 'Cancelar convite',
                )),
            const SizedBox(height: ImovatoSpacing.xs),

            // Resumo da divisão (apenas para o dono)
            // if (!widget.readOnly) ...[
            //   Container(
            //     padding: const EdgeInsets.all(12),
            //     decoration: BoxDecoration(
            //       color: scheme.primaryContainer.withOpacity(0.4),
            //       borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.md),
            //     ),
            //     child: Row(
            //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
            //       children: [
            //         Expanded(
            //           child: Column(
            //             crossAxisAlignment: CrossAxisAlignment.start,
            //             children: [
            //               Text(
            //                 'Sua parte (${ctrl.totalParticipants} pessoas)',
            //                 style: text.bodySmall,
            //                 overflow: TextOverflow.ellipsis,
            //               ),
            //               Text(
            //                 formatBRL0(ctrl.ownerAmount(widget.reservation.totalPrice)),
            //                 style: text.titleMedium?.copyWith(
            //                     fontWeight: FontWeight.bold,
            //                     color: scheme.primary),
            //               ),
            //             ],
            //           ),
            //         ),
            //         const SizedBox(width: 8),
            //         Text(
            //           'Total:\n${formatBRL0(widget.reservation.totalPrice)}',
            //           textAlign: TextAlign.right,
            //           style: text.bodySmall?.copyWith(
            //             color: Colors.black45,
            //             decoration: TextDecoration.lineThrough,
            //           ),
            //         ),
            //       ],
            //     ),
            //   ),
            //   const SizedBox(height: 12),
            // ],
          ],

          // Erro
          if (ctrl.error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.45),
                borderRadius:
                    ImovatoBorderRadius.circular(ImovatoBorderRadius.sm),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: scheme.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(ctrl.error!,
                        style: text.bodySmall
                            ?.copyWith(color: scheme.onErrorContainer)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Campo de e-mail + botão (apenas dono)
          if (!widget.readOnly && ctrl.guests.length < ctrl.maxGuests)
            Form(
              key: _formKey,
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: 'E-mail do convidado',
                        prefixIcon: const Icon(Icons.email_outlined, size: 20),
                        border: OutlineInputBorder(
                            borderRadius: ImovatoBorderRadius.circular(
                                ImovatoBorderRadius.md)),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Informe o e-mail';
                        }
                        if (!v.contains('@')) return 'E-mail inválido';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: ctrl.isLoading ? null : () => _addGuest(ctrl),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero),
                    child: ctrl.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.person_add_alt_1_outlined),
                  ),
                ],
              ),
            )
          else if (!widget.readOnly)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius:
                    ImovatoBorderRadius.circular(ImovatoBorderRadius.sm),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 16, color: scheme.primary),
                  const SizedBox(width: 8),
                  Text('Limite de convidados atingido', style: text.bodySmall),
                ],
              ),
            ),

          const SizedBox(height: 20),
          const Divider(),
        ],
      ),
    );
  }

  Future<void> _addGuest(SharedBookingController ctrl) async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim();

    // Passo 1: valida o e-mail e adiciona o convidado à lista
    final result = await ctrl.addGuestByEmail(email);

    if (!mounted) return;

    if (result != AddGuestResult.success) {
      // Trata erros de validação
      switch (result) {
        case AddGuestResult.selfInvite:
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Você não pode convidar a si mesmo.'),
            backgroundColor: Colors.orange,
          ));
          break;
        case AddGuestResult.userNotFound:
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Usuário não encontrado nesta plataforma.'),
            backgroundColor: Colors.red,
          ));
          break;
        case AddGuestResult.alreadyAdded:
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Este e-mail já foi adicionado.'),
            backgroundColor: Colors.orange,
          ));
          break;
        case AddGuestResult.error:
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ctrl.error ?? 'Erro ao validar usuário.'),
            backgroundColor: Colors.red,
          ));
          break;
        default:
          break;
      }
      return;
    }

    // Passo 2: envia o convite via endpoint POST /bookings/{id}/invites
    _emailCtrl.clear();
    try {
      await ctrl.sendInviteForGuest(
        bookingId: widget.reservation.id,
        guestEmail: email,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Convite enviado para $email'),
        backgroundColor: Colors.green,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Usuário adicionado, mas falha ao enviar convite: ${e.toString().replaceAll('Exception: ', '')}',
        ),
        backgroundColor: Colors.orange,
      ));
    }
  }

  bool _isCurrentUser(BookingInvite guest) {
    final currentEmail = widget.currentUserEmail?.trim().toLowerCase();
    final guestEmail = guest.guestEmail.trim().toLowerCase();
    return (widget.currentUserId != null &&
            widget.currentUserId!.isNotEmpty &&
            guest.guestId == widget.currentUserId) ||
        (currentEmail != null &&
            currentEmail.isNotEmpty &&
            guestEmail == currentEmail);
  }

  bool _canRemove(BookingInvite guest) {
    // A guest can only leave their own entry. The owner can only cancel an
    // invitation while it is still waiting for a response.
    if (widget.readOnly) return _isCurrentUser(guest);
    return guest.status == InviteStatus.pending;
  }

  Future<void> _removeGuest(
    SharedBookingController ctrl,
    BookingInvite guest,
  ) async {
    if (!_canRemove(guest)) return;

    try {
      await ctrl.cancelInvite(guest);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isCurrentUser(guest)
                ? 'Você saiu da hospedagem.'
                : 'Convite cancelado.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível ${_isCurrentUser(guest) ? 'sair' : 'cancelar o convite'}: '
            '${error.toString().replaceAll('Exception: ', '')}',
          ),
        ),
      );
    }
  }
}

class _GuestTile extends StatelessWidget {
  final BookingInvite guest;
  // final double perPersonAmount;
  final VoidCallback onRemove;
  final ColorScheme scheme;
  final TextTheme text;
  final bool canRemove;
  final String actionLabel;

  const _GuestTile({
    required this.guest,
    // required this.perPersonAmount,
    required this.onRemove,
    required this.scheme,
    required this.text,
    required this.canRemove,
    required this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final guestName = guest.guestName?.toString().trim() ?? '';
    final guestEmail = guest.guestEmail.toString().trim();
    final displayName = guestName.isNotEmpty
        ? guestName
        : guestEmail.isNotEmpty
            ? guestEmail
            : 'Convidado';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.md),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              displayName[0].toUpperCase(),
              style: TextStyle(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  guest.isPaid ? 'Pagamento confirmado' : 'Pagamento pendente',
                  style: text.bodySmall?.copyWith(
                    color:
                        guest.isPaid ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                // Text(
                //   // formatBRL0(perPersonAmount),
                //   // style: text.bodySmall?.copyWith(color: scheme.primary),
                // ),
              ],
            ),
          ),
          if (canRemove)
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: onRemove,
              tooltip: actionLabel,
              color: scheme.onSurfaceVariant,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}

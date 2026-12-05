import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';
import '../../application/checkout_actions.dart';
import '../../application/reservation_providers.dart';
import '../../domain/booking_invite.dart';

class PendingInvitesPage extends ConsumerStatefulWidget {
  const PendingInvitesPage({super.key});

  @override
  ConsumerState<PendingInvitesPage> createState() => _PendingInvitesPageState();
}

class _PendingInvitesPageState extends ConsumerState<PendingInvitesPage> {
  late final InvitationActions _invitationActions;

  List<Map<String, dynamic>> _invites = [];
  bool _isLoading = true;
  String? _error;
  String? _respondingInviteId;

  @override
  void initState() {
    super.initState();
    _invitationActions = ref.read(invitationActionsProvider);
    _loadInvites();
  }

  Future<void> _loadInvites() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final invites = await _invitationActions.loadPending();
      setState(() => _invites = invites);
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _respondToInvite(
    String inviteId,
    InviteStatus action,
  ) async {
    setState(() => _respondingInviteId = inviteId);
    try {
      await _invitationActions.respond(inviteId: inviteId, action: action);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == InviteStatus.accepted
                ? 'Convite aceito com sucesso.'
                : 'Convite recusado.',
          ),
        ),
      );
      await _loadInvites();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não foi possível responder ao convite: '
            '${error.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _respondingInviteId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text('Convites Pendentes'),
        centerTitle: true,
        backgroundColor: scheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadInvites,
            tooltip: 'Atualizar',
          ),
        ],
      ),
      body: _buildBody(scheme, text),
    );
  }

  Widget _buildBody(ColorScheme scheme, TextTheme text) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: scheme.error),
              const SizedBox(height: ImovatoSpacing.sm),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: scheme.error),
              ),
              const SizedBox(height: ImovatoSpacing.md),
              FilledButton.icon(
                onPressed: _loadInvites,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_invites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mail_outline,
                size: 72, color: scheme.onSurface.withValues(alpha: 0.3)),
            const SizedBox(height: ImovatoSpacing.sm),
            Text(
              'Nenhum convite pendente',
              style: text.titleMedium?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: ImovatoSpacing.xs),
            Text(
              'Quando alguém te convidar para uma reserva,\naparecerá aqui.',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInvites,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _invites.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _InviteCard(
            invite: _invites[index],
            scheme: scheme,
            text: text,
            isResponding: _respondingInviteId == _inviteId(_invites[index]),
            onRespond: _respondToInvite,
          );
        },
      ),
    );
  }

  String? _inviteId(Map<String, dynamic> invite) {
    return invite['inviteId']?.toString() ?? invite['id']?.toString();
  }
}

class _InviteCard extends StatelessWidget {
  final Map<String, dynamic> invite;
  final ColorScheme scheme;
  final TextTheme text;
  final bool isResponding;
  final Future<void> Function(String inviteId, InviteStatus action) onRespond;

  const _InviteCard({
    required this.invite,
    required this.scheme,
    required this.text,
    required this.isResponding,
    required this.onRespond,
  });

  @override
  Widget build(BuildContext context) {
    final bookingId = invite['bookingId']?.toString() ??
        invite['booking_id']?.toString() ??
        invite['id']?.toString() ??
        '—';
    final inviteId = invite['inviteId']?.toString() ?? invite['id']?.toString();
    final propertyTitle = invite['propertyTitle']?.toString() ??
        invite['property_title']?.toString() ??
        'Reserva #$bookingId';
    final propertyAddress = invite['propertyAddress']?.toString() ??
        invite['property_address']?.toString();
    final hostName =
        invite['hostName']?.toString() ?? invite['host_name']?.toString();
    final shareAmount = invite['shareAmount'] ?? invite['share_amount'];
    final status = invite['status']?.toString() ?? 'PENDING';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
          borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.md)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Reserva + status chip
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius:
                        ImovatoBorderRadius.circular(ImovatoBorderRadius.sm),
                  ),
                  child: Icon(Icons.home_outlined,
                      size: 20, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        propertyTitle,
                        style: text.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Reserva #$bookingId',
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: status, scheme: scheme, text: text),
              ],
            ),

            const Divider(height: 24),

            if (propertyAddress != null) Text(propertyAddress),
            if (hostName != null)
              Text(
                'Anfitrião: $hostName',
                style: text.bodySmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            if (shareAmount != null)
              Text(
                'Sua parte: R\$ ${_formatAmount(shareAmount)}',
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            if (status.toUpperCase() == 'PENDING' && inviteId != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isResponding
                          ? null
                          : () => onRespond(inviteId, InviteStatus.declined),
                      child: const Text('Recusar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: isResponding
                          ? null
                          : () => onRespond(inviteId, InviteStatus.accepted),
                      child: isResponding
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Aceitar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatAmount(Object value) {
    final amount = double.tryParse(value.toString());
    if (amount == null) return value.toString();
    return amount.toStringAsFixed(2).replaceAll('.', ',');
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  final ColorScheme scheme;
  final TextTheme text;

  const _StatusChip(
      {required this.status, required this.scheme, required this.text});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;

    switch (status.toUpperCase()) {
      case 'PENDING':
        color = Colors.orange;
        label = 'Pendente';
        break;
      case 'ACCEPTED':
        color = Colors.green;
        label = 'Aceito';
        break;
      case 'REJECTED':
        color = Colors.red;
        label = 'Recusado';
        break;
      default:
        color = Colors.grey;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: ImovatoBorderRadius.circular(ImovatoBorderRadius.xl),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: text.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

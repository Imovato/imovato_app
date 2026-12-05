import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';
import 'package:imovato_app/shared/models/location_option.dart';

import '../../../../app/router.dart';
import '../../../../shared/widgets/app_bar.dart';
import '../../application/explore_controller.dart';
import '../../application/explore_providers.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/location_picker_sheet.dart';

/// Página inicial de descoberta. Os filtros e resultados vivem na aba Buscar.
class ExplorePage extends ConsumerWidget {
  const ExplorePage({super.key});

  Future<void> _openLocation(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(exploreControllerProvider);
    await controller.loadLocations();
    if (!context.mounted) return;
    if (controller.locations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.locationsError ??
              'Nenhuma região disponível no momento.'),
        ),
      );
      return;
    }

    final selected = await showModalBottomSheet<LocationOption>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LocationPickerSheet(
        locations: controller.locations,
        initialValue: LocationPickerSheet.findLocation(
          controller.locations,
          controller.selectedLocationLabel,
        ),
      ),
    );

    if (selected != null && context.mounted) {
      await controller.setLocation(selected);
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, Routes.buscar);
    }
  }

  Future<void> _openFilters(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(exploreControllerProvider);
    final filters = controller.filters;
    final result = await showModalBottomSheet<SearchFilterResult>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => SearchFilterSheet(
              initial: SearchFilterResult(
                priceMin: filters.priceMin,
                priceMax: filters.priceMax,
                accommodationType: filters.accommodationType,
                maxOccupancy: filters.maxOccupancy,
                allowsPets: filters.allowsPets,
                allowsChildren: filters.allowsChildren,
                isSharedHosting: filters.isSharedHosting,
              ),
            ));

    if (result != null && context.mounted) {
      controller.setFilters(SearchFilters(
        priceMin: result.priceMin,
        priceMax: result.priceMax,
        city: controller.filters.city,
        state: controller.filters.state,
        neighborhood: controller.filters.neighborhood,
        accommodationType: result.accommodationType,
        maxOccupancy: result.maxOccupancy,
        allowsPets: result.allowsPets,
        allowsChildren: result.allowsChildren,
        isSharedHosting: result.isSharedHosting,
      ));
      await controller.searchAccommodations();
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, Routes.buscar);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: ImovatoAppBar(
        title: 'Início',
        showBack: false,
        action: IconButton(
          tooltip: 'Ir para o perfil',
          onPressed: () {
            Navigator.pushNamed(context, Routes.profile);
          },
          icon: const Icon(Icons.person_outline),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(ImovatoSpacing.sm),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.secondary,
                borderRadius:
                    ImovatoBorderRadius.circular(ImovatoBorderRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seu próximo lar começa aqui.',
                    style: textTheme.headlineLarge?.copyWith(
                      color: scheme.onSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Encontre moradias pensadas para a sua rotina universitária.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: scheme.onSecondary.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(height: ImovatoSpacing.md),
                  FilledButton.icon(
                    onPressed: () => Navigator.pushReplacementNamed(
                      context,
                      Routes.buscar,
                    ),
                    icon: const Icon(Icons.search),
                    label: const Text('Explorar imóveis'),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text('Comece por aqui', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _QuickAction(
              icon: Icons.location_on_outlined,
              title: 'Escolha sua região',
              subtitle: 'Veja imóveis perto de onde você estuda',
              onTap: () => _openLocation(context, ref),
            ),
            _QuickAction(
              icon: Icons.tune_outlined,
              title: 'Defina suas preferências',
              subtitle: 'Preço, tipo de moradia e mais filtros',
              onTap: () => _openFilters(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: scheme.primary),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

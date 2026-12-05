import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/core/providers/core_providers.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';
import 'package:imovato_app/features/explore/presentation/widgets/location_picker_sheet.dart';
import 'package:imovato_app/shared/models/location_option.dart';

import '../../../../app/router.dart';
import '../../../../shared/widgets/app_bar.dart';
import '../../../explore/application/explore_controller.dart';
import '../../../explore/application/explore_providers.dart';
import '../../../explore/presentation/widgets/search_filter_sheet.dart';
import '../widgets/property_card.dart';

class ListingsPage extends ConsumerStatefulWidget {
  const ListingsPage({super.key});
  @override
  ConsumerState<ListingsPage> createState() => _ListingsPageState();
}

class _ListingsPageState extends ConsumerState<ListingsPage> {
  Future<void> _openLocation(BuildContext context) async {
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
    }
  }

  Future<void> _openFiltroModal(BuildContext context) async {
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
      // Verifica se todos os filtros estão vazios (usuário clicou em Limpar)
      final isCleared = result.priceMin == null &&
          result.priceMax == null &&
          result.accommodationType == null &&
          result.maxOccupancy == null &&
          result.allowsPets == null &&
          result.allowsChildren == null &&
          result.isSharedHosting == null;

      if (isCleared) {
        // Se limpo, reseta os filtros no controller
        controller.resetFilters();
      } else {
        // Caso contrário, substitui os filtros com os valores selecionados
        final currentCity = controller.filters.city;
        final currentState = controller.filters.state;
        final currentNeighborhood = controller.filters.neighborhood;

        controller.setFilters(SearchFilters(
          priceMin: result.priceMin,
          priceMax: result.priceMax,
          city: currentCity,
          state: currentState,
          neighborhood: currentNeighborhood,
          accommodationType: result.accommodationType,
          maxOccupancy: result.maxOccupancy,
          allowsPets: result.allowsPets,
          allowsChildren: result.allowsChildren,
          isSharedHosting: result.isSharedHosting,
        ));
      }

      // Realizar a busca com os novos filtros
      await controller.searchAccommodations();

      ref.read(appLoggerProvider).debug(
            'FILTROS -> ${isCleared ? "LIMPO" : "priceMin=${result.priceMin} | priceMax=${result.priceMax} | accommodationType=${result.accommodationType} | maxOccupancy=${result.maxOccupancy} | allowsPets=${result.allowsPets} | allowsChildren=${result.allowsChildren} | isSharedHosting=${result.isSharedHosting}"}',
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(exploreControllerProvider);

    return Scaffold(
      appBar: ImovatoAppBar(
        title: 'Buscar imóveis',
        showBack: false,
        action: IconButton(
          tooltip: 'Filtros',
          onPressed: () => _openFiltroModal(context),
          icon: const Icon(Icons.tune_outlined),
        ),
        location: controller.selectedLocationLabel.isEmpty
            ? null
            : controller.selectedLocationLabel,
        onLocationTap: () => _openLocation(context),
      ),
      body: Builder(
        builder: (context) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.error != null) {
            return Center(child: Text('Erro: ${controller.error}'));
          }

          final items = controller.results;

          if (items.isEmpty) {
            return const Center(child: Text('Nenhum imóvel encontrado'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(ImovatoSpacing.sm),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: ImovatoSpacing.sm),
                child: InkWell(
                  onTap: () => Navigator.pushNamed(
                      context, Routes.propertyDetails,
                      arguments: item),
                  child: PropertyCard(
                    data: item,
                    onToggleFavorite: (fav) {
                      ref
                          .read(exploreControllerProvider)
                          .toggleFavoriteById(item.id, fav);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

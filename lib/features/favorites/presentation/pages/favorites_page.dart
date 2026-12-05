import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';

import '../../../../app/router.dart';
import '../../../explore/application/explore_providers.dart';
import '../../../search/presentation/widgets/property_card.dart';
import '../../../../shared/widgets/app_bar.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const ImovatoAppBar(title: 'Favoritos', showBack: false),
      body: Builder(
        builder: (context) {
          final controller = ref.watch(exploreControllerProvider);
          final favorites = controller.favorites;
          if (favorites.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: ImovatoBorderRadius.circular(
                            ImovatoBorderRadius.xl),
                      ),
                      child: Icon(Icons.favorite_border,
                          size: 40, color: scheme.primary),
                    ),
                    const SizedBox(height: 20),
                    Text('Nenhum favorito ainda',
                        style: textTheme.titleLarge,
                        textAlign: TextAlign.center),
                    const SizedBox(height: ImovatoSpacing.xs),
                    Text(
                      'Salve os imóveis que combinam com você para encontrá-los aqui.',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final property = favorites[index];
              return InkWell(
                onTap: () => Navigator.pushNamed(
                  context,
                  Routes.propertyDetails,
                  arguments: property,
                ),
                child: PropertyCard(
                  data: property,
                  onToggleFavorite: (isFavorite) =>
                      controller.toggleFavoriteById(property.id, isFavorite),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

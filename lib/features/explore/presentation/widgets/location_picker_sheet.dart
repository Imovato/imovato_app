import 'package:material_ui/material_ui.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/shared/models/location_option.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';

class LocationPickerSheet extends StatefulWidget {
  final LocationOption? initialValue;

  final List<LocationOption> locations;

  static LocationOption? findLocation(
      List<LocationOption> locations, String label) {
    for (final location in locations) {
      if (location.label == label) return location;
    }
    return null;
  }

  const LocationPickerSheet({
    super.key,
    required this.locations,
    this.initialValue,
  });

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  LocationOption? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue ??
        (widget.locations.isEmpty ? null : widget.locations.first);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      minChildSize: 0.45,
      maxChildSize: 0.8,
      builder: (ctx, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: ImovatoBorderRadius.circular(
                              ImovatoBorderRadius.xs),
                        ),
                      ),
                    ),
                    const SizedBox(height: ImovatoSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Localização',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                          tooltip: 'Fechar',
                        ),
                      ],
                    ),
                    const SizedBox(height: ImovatoSpacing.xs),
                    if (widget.locations.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Nenhuma região disponível.'),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: ImovatoBorderRadius.circular(
                              ImovatoBorderRadius.xl),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: RadioGroup<LocationOption>(
                          groupValue: _selected,
                          onChanged: (value) =>
                              setState(() => _selected = value),
                          child: Column(
                            children: widget.locations.map((location) {
                              final selected = location == _selected;
                              return Material(
                                color: Colors.transparent,
                                child: RadioListTile<LocationOption>(
                                  value: location,
                                  activeColor: scheme.primary,
                                  title: Text(
                                    location.label,
                                    style: textTheme.bodyLarge?.copyWith(
                                      color: selected
                                          ? scheme.primary
                                          : scheme.onSurface,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _selected == null
                          ? null
                          : () => Navigator.pop(context, _selected),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: ImovatoBorderRadius.circular(
                            ImovatoBorderRadius.lg,
                          ),
                        ),
                      ),
                      child: const Text('Aplicar'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

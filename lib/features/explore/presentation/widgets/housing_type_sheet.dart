import 'package:material_ui/material_ui.dart';
import 'package:imovato_app/app/theme/tokens/imovato_radius.dart';
import 'package:imovato_app/app/theme/tokens/imovato_spacing.dart';

class HousingTypeSheet extends StatefulWidget {
  final String? initialValue;
  const HousingTypeSheet({super.key, this.initialValue});

  @override
  State<HousingTypeSheet> createState() => _HousingTypeSheetState();
}

class _HousingTypeSheetState extends State<HousingTypeSheet> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.45,
      minChildSize: 0.35,
      maxChildSize: 0.7,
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
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius:
                        ImovatoBorderRadius.circular(ImovatoBorderRadius.xs),
                  ),
                ),
              ),
              const SizedBox(height: ImovatoSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tipo de Moradia',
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
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius:
                      ImovatoBorderRadius.circular(ImovatoBorderRadius.xl),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: RadioGroup<String>(
                  groupValue: _selected,
                  onChanged: (value) => setState(() => _selected = value),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'Apartamento Inteiro',
                        activeColor: scheme.primary,
                        title: Text('Apartamento Inteiro'),
                        subtitle: Text('Individual, Casal ou Família'),
                      ),
                      RadioListTile<String>(
                        value: 'Compartilhado',
                        activeColor: scheme.primary,
                        title: Text('Compartilhado'),
                      ),
                      RadioListTile<String>(
                        value: 'Tanto Faz',
                        activeColor: scheme.primary,
                        title: Text('Tanto Faz'),
                        subtitle: Text('Inteiro e compartilhado'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ImovatoSpacing.sm),
              FilledButton(
                onPressed: () => Navigator.pop(context, _selected),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        ImovatoBorderRadius.circular(ImovatoBorderRadius.lg),
                  ),
                ),
                child: const Text('Aplicar'),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:imovato_app/features/explore/presentation/widgets/location_picker_sheet.dart';
import 'package:imovato_app/shared/models/location_option.dart';

void main() {
  testWidgets('location picker applies the selected location without scrolling',
      (tester) async {
    LocationOption? result;
    const locations = [
      LocationOption(city: 'Porto Alegre', state: 'RS'),
      LocationOption(city: 'São Paulo', state: 'SP'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                result = await showModalBottomSheet<LocationOption>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => const LocationPickerSheet(
                    locations: locations,
                  ),
                );
              },
              child: const Text('Open location picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open location picker'));
    await tester.pumpAndSettle();
    expect(find.text('Aplicar'), findsOneWidget);

    await tester.tap(find.text('São Paulo, SP'));
    await tester.pump();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(result, locations[1]);
  });
}

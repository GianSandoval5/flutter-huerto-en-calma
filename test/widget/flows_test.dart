import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:huerto_en_calma/features/garden/domain/plant.dart';
import 'package:huerto_en_calma/features/garden/presentation/app.dart';
import 'package:huerto_en_calma/features/garden/presentation/garden_store.dart';

import '../support/memory_repository.dart';

void main() {
  testWidgets('valida y crea una planta', (tester) async {
    final store = GardenStore(MemoryRepository());
    await tester.pumpWidget(HuertoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Tu huerto empieza con una planta'), findsOneWidget);
    await tester.tap(find.text('Agregar planta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar planta'));
    await tester.pump();
    expect(find.text('Este campo es obligatorio'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre de la planta'),
      'Romero',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Ubicación y luz'),
      'Ventana',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Fecha de registro'),
      '2026-11-27',
    );
    await tester.tap(find.text('Guardar planta'));
    await tester.pumpAndSettle();
    expect(find.text('Romero'), findsOneWidget);
  });
  testWidgets('riego húmedo se omite y queda pendiente', (tester) async {
    final plant = Plant(
      id: 'p',
      name: 'Albahaca',
      location: 'Balcón',
      plantedAt: DateTime(2026),
      routines: const [
        CareRoutine(
          id: 'r',
          name: 'Revisar riego',
          kind: CareKind.watering,
          intervalDays: 2,
          enabled: true,
          requiresMoistureCheck: true,
        ),
      ],
    );
    final store = GardenStore(MemoryRepository([plant]));
    await tester.pumpWidget(HuertoApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Albahaca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir cuidados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar riego'));
    await tester.pump();
    await tester.tap(find.text('Húmedo'));
    await tester.pump();
    await tester.tap(find.text('Guardar observación'));
    await tester.pumpAndSettle();
    expect(store.byId('p')!.logs.single.outcome, CareOutcome.skipped);
    expect(store.byId('p')!.routines.single.lastDoneAt, isNull);
    expect(find.text('Humedad registrada; riego omitido'), findsOneWidget);
  });
  testWidgets('muestra error y permite reintentar', (tester) async {
    final repository = MemoryRepository()
      ..failure = Exception('servicio detenido');
    final store = GardenStore(repository);
    await tester.pumpWidget(HuertoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos abrir tu huerto'), findsOneWidget);
    repository.failure = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Tu huerto empieza con una planta'), findsOneWidget);
  });
}

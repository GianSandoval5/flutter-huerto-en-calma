import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:huerto_en_calma/features/garden/data/mobilelab_repository.dart';
import 'package:huerto_en_calma/features/garden/domain/plant.dart';

void main() {
  const url = String.fromEnvironment('MOBILELAB_TEST_URL');
  const phase = String.fromEnvironment('MOBILELAB_TEST_PHASE');
  final client = http.Client();
  final repo = MobileLabPlantRepository(baseUrl: url, client: client);
  tearDownAll(client.close);
  test('conserva planta, rutina y observación · $phase', () async {
    const id = 'integracion-huerto';
    Future<Plant> read() async =>
        (await repo.getAll()).singleWhere((item) => item.id == id);
    if (phase == 'create') {
      expect(
        (await repo.getAll()).any((item) => item.id == 'demo-albahaca'),
        isTrue,
      );
      final plant =
          Plant(
            id: id,
            name: 'Planta sintética',
            location: 'CI',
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
          ).recordCare(
            routineId: 'r',
            now: DateTime.utc(2026, 11, 27, 13),
            soilState: SoilState.moist,
            note: 'Dato sintético',
          );
      await repo.save(plant);
      expect((await read()).logs.single.outcome, CareOutcome.skipped);
    } else {
      expect(phase, 'restart');
      final plant = await read();
      expect(plant.name, 'Planta sintética');
      expect(plant.routines.single.name, 'Revisar riego');
      expect(plant.logs.single.soilState, SoilState.moist);
      await repo.remove(id);
      expect((await repo.getAll()).any((item) => item.id == id), isFalse);
      expect(
        (await repo.getAll()).any((item) => item.id == 'demo-albahaca'),
        isTrue,
      );
    }
  });
}

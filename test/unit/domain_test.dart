import 'package:flutter_test/flutter_test.dart';
import 'package:huerto_en_calma/features/garden/domain/plant.dart';

CareRoutine routine({
  CareKind kind = CareKind.watering,
  DateTime? last,
  bool moisture = true,
}) => CareRoutine(
  id: 'r',
  name: 'Revisar',
  kind: kind,
  intervalDays: 3,
  lastDoneAt: last,
  enabled: true,
  requiresMoistureCheck: moisture,
);
Plant plant({List<CareRoutine>? routines}) => Plant(
  id: 'p',
  name: 'Albahaca',
  location: 'Balcón',
  plantedAt: DateTime(2026),
  routines: routines ?? [routine()],
);
void main() {
  group('reglas de cuidado', () {
    test('una rutina sin historial está pendiente', () {
      expect(plant().due(DateTime.utc(2026, 11, 27)), hasLength(1));
    });
    test('calcula vencimiento desde el último cuidado', () {
      final value = plant(
        routines: [routine(last: DateTime.utc(2026, 11, 25))],
      );
      expect(value.due(DateTime.utc(2026, 11, 27)), isEmpty);
      expect(value.due(DateTime.utc(2026, 11, 28)), hasLength(1));
    });
    test('riego húmedo registra omisión y no adelanta rutina', () {
      final before = plant();
      final after = before.recordCare(
        routineId: 'r',
        now: DateTime.utc(2026, 11, 27),
        soilState: SoilState.moist,
        note: 'Aún húmedo',
      );
      expect(after.logs.single.outcome, CareOutcome.skipped);
      expect(after.routines.single.lastDoneAt, isNull);
      expect(before.logs, isEmpty);
    });
    test('riego seco completa y conserva snapshot', () {
      final after = plant().recordCare(
        routineId: 'r',
        now: DateTime.utc(2026, 11, 27),
        soilState: SoilState.dry,
        note: '',
      );
      expect(after.logs.single.outcome, CareOutcome.completed);
      expect(after.routines.single.lastDoneAt, DateTime.utc(2026, 11, 27));
    });
    test('exige humedad cuando la rutina lo declara', () {
      expect(
        () => plant().recordCare(
          routineId: 'r',
          now: DateTime.now(),
          soilState: SoilState.notChecked,
          note: '',
        ),
        throwsFormatException,
      );
    });
    test('administra rutinas y valida duplicados', () {
      final base = plant(routines: []);
      final added = base.upsert(routine());
      expect(base.routines, isEmpty);
      expect(added.toggleRoutine('r').routines.single.enabled, isFalse);
      expect(added.removeRoutine('r').routines, isEmpty);
      expect(
        () => plant(routines: [routine(), routine()]).validated(),
        throwsFormatException,
      );
    });
  });
}

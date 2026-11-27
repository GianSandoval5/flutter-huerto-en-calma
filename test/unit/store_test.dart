import 'package:flutter_test/flutter_test.dart';
import 'package:huerto_en_calma/features/garden/domain/plant.dart';
import 'package:huerto_en_calma/features/garden/presentation/garden_store.dart';

import '../support/memory_repository.dart';

final value = Plant(
  id: 'p',
  name: 'Menta',
  location: 'Cocina',
  plantedAt: DateTime(2026),
);
void main() {
  test('carga, guarda y elimina', () async {
    final repository = MemoryRepository([value]);
    final store = GardenStore(repository);
    await store.refresh();
    expect(store.plants, [value]);
    expect(await store.save(value.copyWith(name: 'Menta fresca')), isTrue);
    expect(store.byId('p')!.name, 'Menta fresca');
    expect(await store.remove('p'), isTrue);
    expect(store.plants, isEmpty);
  });
  test('conserva datos y se recupera de un error', () async {
    final repository = MemoryRepository([value]);
    final store = GardenStore(repository);
    await store.refresh();
    repository.failure = Exception('sin servicio');
    await store.refresh();
    expect(store.plants, [value]);
    expect(store.error, contains('sin servicio'));
    repository.failure = null;
    await store.refresh();
    expect(store.error, isNull);
  });
  test('evita operaciones solapadas', () async {
    final repository = MemoryRepository([value])
      ..delay = const Duration(milliseconds: 20);
    final store = GardenStore(repository);
    final first = store.refresh();
    expect(await store.save(value.copyWith(name: 'No')), isFalse);
    await first;
    expect(store.byId('p')!.name, 'Menta');
  });
}

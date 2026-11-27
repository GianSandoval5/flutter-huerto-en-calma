import 'package:huerto_en_calma/features/garden/domain/plant.dart';

class MemoryRepository implements PlantRepository {
  MemoryRepository([Iterable<Plant> seed = const []])
    : values = {for (final item in seed) item.id: item};
  final Map<String, Plant> values;
  Object? failure;
  Duration delay = Duration.zero;
  @override
  Future<List<Plant>> getAll() async {
    await Future<void>.delayed(delay);
    if (failure case final error?) {
      throw error;
    }
    return values.values.toList();
  }

  @override
  Future<Plant> save(Plant plant) async {
    await Future<void>.delayed(delay);
    if (failure case final error?) {
      throw error;
    }
    values[plant.id] = plant;
    return plant;
  }

  @override
  Future<void> remove(String id) async {
    await Future<void>.delayed(delay);
    if (failure case final error?) {
      throw error;
    }
    values.remove(id);
  }
}

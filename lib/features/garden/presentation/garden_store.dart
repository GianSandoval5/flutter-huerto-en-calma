import 'package:flutter/foundation.dart';

import '../domain/plant.dart';

class GardenStore extends ChangeNotifier {
  GardenStore(this._repository);
  final PlantRepository _repository;
  List<Plant> plants = const [];
  bool busy = false;
  String? error;
  Plant? byId(String id) {
    for (final plant in plants) {
      if (plant.id == id) {
        return plant;
      }
    }
    return null;
  }

  Future<void> refresh() => _run(() async {
    plants = await _repository.getAll();
  });
  Future<bool> save(Plant plant) async {
    var ok = false;
    await _run(() async {
      final saved = await _repository.save(plant);
      final next = [...plants];
      final index = next.indexWhere((item) => item.id == saved.id);
      if (index < 0) {
        next.add(saved);
      } else {
        next[index] = saved;
      }
      plants = next;
      ok = true;
    });
    return ok;
  }

  Future<bool> remove(String id) async {
    var ok = false;
    await _run(() async {
      await _repository.remove(id);
      plants = plants.where((item) => item.id != id).toList();
      ok = true;
    });
    return ok;
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (busy) {
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
    } catch (exception) {
      error = exception.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}

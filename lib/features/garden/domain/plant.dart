enum CareKind { watering, feeding, pruning, rotating }

enum SoilState { dry, moist, wet, notChecked }

enum CareOutcome { completed, skipped }

String kindText(CareKind value) => switch (value) {
  CareKind.watering => 'Riego',
  CareKind.feeding => 'Nutrición',
  CareKind.pruning => 'Poda',
  CareKind.rotating => 'Rotación',
};

String soilText(SoilState value) => switch (value) {
  SoilState.dry => 'Seco',
  SoilState.moist => 'Húmedo',
  SoilState.wet => 'Muy húmedo',
  SoilState.notChecked => 'No aplica',
};

class CareRoutine {
  const CareRoutine({
    required this.id,
    required this.name,
    required this.kind,
    required this.intervalDays,
    required this.enabled,
    required this.requiresMoistureCheck,
    this.lastDoneAt,
  });
  final String id;
  final String name;
  final CareKind kind;
  final int intervalDays;
  final DateTime? lastDoneAt;
  final bool enabled;
  final bool requiresMoistureCheck;

  CareRoutine validated() {
    if (id.trim().isEmpty ||
        name.trim().isEmpty ||
        intervalDays < 1 ||
        intervalDays > 365) {
      throw const FormatException('Rutina inválida');
    }
    if (requiresMoistureCheck && kind != CareKind.watering) {
      throw const FormatException('La humedad solo aplica al riego');
    }
    return this;
  }

  DateTime? nextAt() => lastDoneAt?.add(Duration(days: intervalDays));
  bool isDue(DateTime now) =>
      enabled && (nextAt() == null || !nextAt()!.isAfter(now));
  CareRoutine copyWith({
    String? id,
    String? name,
    CareKind? kind,
    int? intervalDays,
    DateTime? lastDoneAt,
    bool clearLastDone = false,
    bool? enabled,
    bool? requiresMoistureCheck,
  }) => CareRoutine(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    intervalDays: intervalDays ?? this.intervalDays,
    lastDoneAt: clearLastDone ? null : lastDoneAt ?? this.lastDoneAt,
    enabled: enabled ?? this.enabled,
    requiresMoistureCheck: requiresMoistureCheck ?? this.requiresMoistureCheck,
  );
}

class CareLog {
  const CareLog({
    required this.id,
    required this.at,
    required this.routineId,
    required this.routineName,
    required this.kind,
    required this.outcome,
    required this.soilState,
    required this.note,
  });
  final String id;
  final DateTime at;
  final String routineId;
  final String routineName;
  final CareKind kind;
  final CareOutcome outcome;
  final SoilState soilState;
  final String note;
}

class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.location,
    required this.plantedAt,
    this.routines = const [],
    this.logs = const [],
  });
  final String id;
  final String name;
  final String location;
  final DateTime plantedAt;
  final List<CareRoutine> routines;
  final List<CareLog> logs;

  Plant validated() {
    if (id.trim().isEmpty || name.trim().isEmpty || location.trim().isEmpty) {
      throw const FormatException('Planta inválida');
    }
    for (final routine in routines) {
      routine.validated();
    }
    if (routines.map((item) => item.id).toSet().length != routines.length) {
      throw const FormatException('Rutinas duplicadas');
    }
    return this;
  }

  List<CareRoutine> due(DateTime now) =>
      routines.where((item) => item.isDue(now)).toList(growable: false);
  Plant upsert(CareRoutine routine) {
    routine.validated();
    final next = [...routines];
    final index = next.indexWhere((item) => item.id == routine.id);
    if (index < 0) {
      next.add(routine);
    } else {
      next[index] = routine;
    }
    return copyWith(routines: next).validated();
  }

  Plant removeRoutine(String id) =>
      copyWith(routines: routines.where((item) => item.id != id).toList())
          .validated();
  Plant toggleRoutine(String id) {
    if (!routines.any((item) => item.id == id)) {
      throw StateError('La rutina ya no existe');
    }
    return copyWith(
      routines: routines
          .map(
            (item) =>
                item.id == id ? item.copyWith(enabled: !item.enabled) : item,
          )
          .toList(),
    ).validated();
  }

  Plant recordCare({
    required String routineId,
    required DateTime now,
    required SoilState soilState,
    required String note,
  }) {
    final index = routines.indexWhere((item) => item.id == routineId);
    if (index < 0) {
      throw StateError('La rutina ya no existe');
    }
    final routine = routines[index];
    if (routine.requiresMoistureCheck && soilState == SoilState.notChecked) {
      throw const FormatException('Comprueba la humedad');
    }
    final shouldSkip =
        routine.kind == CareKind.watering &&
        routine.requiresMoistureCheck &&
        soilState != SoilState.dry;
    final outcome = shouldSkip ? CareOutcome.skipped : CareOutcome.completed;
    final log = CareLog(
      id: now.microsecondsSinceEpoch.toString(),
      at: now.toUtc(),
      routineId: routine.id,
      routineName: routine.name,
      kind: routine.kind,
      outcome: outcome,
      soilState: soilState,
      note: note.trim(),
    );
    final next = [...routines];
    if (outcome == CareOutcome.completed) {
      next[index] = routine.copyWith(lastDoneAt: now.toUtc());
    }
    return copyWith(routines: next, logs: [log, ...logs]).validated();
  }

  Plant copyWith({
    String? id,
    String? name,
    String? location,
    DateTime? plantedAt,
    List<CareRoutine>? routines,
    List<CareLog>? logs,
  }) => Plant(
    id: id ?? this.id,
    name: name ?? this.name,
    location: location ?? this.location,
    plantedAt: plantedAt ?? this.plantedAt,
    routines: routines ?? this.routines,
    logs: logs ?? this.logs,
  );
}

abstract interface class PlantRepository {
  Future<List<Plant>> getAll();
  Future<Plant> save(Plant plant);
  Future<void> remove(String id);
}

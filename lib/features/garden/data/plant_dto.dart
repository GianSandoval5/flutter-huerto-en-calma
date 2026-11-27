import '../domain/plant.dart';

class PlantDto {
  const PlantDto(this.plant);
  final Plant plant;
  factory PlantDto.fromJson(Map<String, dynamic> json) {
    final routines = (json['routines'] as List<dynamic>? ?? const []).map((
      raw,
    ) {
      final value = raw as Map<String, dynamic>;
      return CareRoutine(
        id: value['id'] as String,
        name: value['name'] as String,
        kind: CareKind.values
            .where((item) => item.name == value['kind'])
            .single,
        intervalDays: (value['intervalDays'] as num).toInt(),
        lastDoneAt: value['lastDoneAt'] == null
            ? null
            : DateTime.parse(value['lastDoneAt'] as String),
        enabled: value['enabled'] as bool,
        requiresMoistureCheck: value['requiresMoistureCheck'] as bool,
      );
    }).toList();
    final logs = (json['logs'] as List<dynamic>? ?? const []).map((raw) {
      final value = raw as Map<String, dynamic>;
      return CareLog(
        id: value['id'] as String,
        at: DateTime.parse(value['at'] as String),
        routineId: value['routineId'] as String,
        routineName: value['routineName'] as String,
        kind: CareKind.values
            .where((item) => item.name == value['kind'])
            .single,
        outcome: CareOutcome.values
            .where((item) => item.name == value['outcome'])
            .single,
        soilState: SoilState.values
            .where((item) => item.name == value['soilState'])
            .single,
        note: value['note'] as String? ?? '',
      );
    }).toList();
    return PlantDto(
      Plant(
        id: json['id'] as String,
        name: json['name'] as String,
        location: json['location'] as String,
        plantedAt: DateTime.parse(json['plantedAt'] as String),
        routines: routines,
        logs: logs,
      ).validated(),
    );
  }
  Map<String, dynamic> toJson() => {
    'id': plant.id,
    'name': plant.name,
    'location': plant.location,
    'plantedAt': plant.plantedAt.toIso8601String().split('T').first,
    'routines': plant.routines
        .map(
          (item) => {
            'id': item.id,
            'name': item.name,
            'kind': item.kind.name,
            'intervalDays': item.intervalDays,
            'lastDoneAt': item.lastDoneAt?.toUtc().toIso8601String(),
            'enabled': item.enabled,
            'requiresMoistureCheck': item.requiresMoistureCheck,
          },
        )
        .toList(),
    'logs': plant.logs
        .map(
          (item) => {
            'id': item.id,
            'at': item.at.toUtc().toIso8601String(),
            'routineId': item.routineId,
            'routineName': item.routineName,
            'kind': item.kind.name,
            'outcome': item.outcome.name,
            'soilState': item.soilState.name,
            'note': item.note,
          },
        )
        .toList(),
  };
}

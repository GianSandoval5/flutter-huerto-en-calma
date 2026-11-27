import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huerto_en_calma/features/garden/data/mobilelab_repository.dart';
import 'package:huerto_en_calma/features/garden/data/plant_dto.dart';
import 'package:huerto_en_calma/features/garden/domain/plant.dart';

const jsonPlant =
    '{"id":"p","name":"Menta","location":"Cocina","plantedAt":"2026-11-01","routines":[],"logs":[]}';
Plant sample() => Plant(
  id: 'p',
  name: 'Menta',
  location: 'Cocina',
  plantedAt: DateTime(2026, 11),
);
void main() {
  test('serializa y recupera documentos anteriores', () {
    final map = PlantDto(sample()).toJson()
      ..remove('logs')
      ..remove('routines');
    final value = PlantDto.fromJson(map).plant;
    expect(value.logs, isEmpty);
    expect(value.routines, isEmpty);
    expect(PlantDto(value).toJson()['name'], 'Menta');
  });
  test('rechaza enums históricos desconocidos', () {
    final map = PlantDto(
      sample().upsert(
        const CareRoutine(
          id: 'r',
          name: 'X',
          kind: CareKind.watering,
          intervalDays: 2,
          enabled: true,
          requiresMoistureCheck: true,
        ),
      ),
    ).toJson();
    ((map['routines'] as List).first as Map)['kind'] = 'other';
    expect(() => PlantDto.fromJson(map), throwsStateError);
  });
  test('GET usa la ruta declarada', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/plants');
      return http.Response('[$jsonPlant]', 200);
    });
    expect(
      (await MobileLabPlantRepository(
        baseUrl: 'http://local',
        client: client,
      ).getAll()).single.name,
      'Menta',
    );
  });
  test('PUT y DELETE usan id y JSON', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (request.method == 'PUT') {
        expect(request.url.path, '/api/plants/p');
        expect(request.headers['content-type'], 'application/json');
        return http.Response(jsonPlant, 200);
      }
      expect(request.method, 'DELETE');
      return http.Response('', 204);
    });
    final repo = MobileLabPlantRepository(
      baseUrl: 'http://local',
      client: client,
    );
    await repo.save(sample());
    await repo.remove('p');
    expect(calls, 2);
  });
  test('traduce HTTP, JSON, red y timeout', () async {
    Future<DataFailure> failure(http.Client client, {Duration? timeout}) async {
      try {
        await MobileLabPlantRepository(
          baseUrl: 'http://local',
          client: client,
          timeout: timeout ?? const Duration(seconds: 1),
        ).getAll();
        fail('expected');
      } on DataFailure catch (error) {
        return error;
      }
    }

    expect(
      (await failure(MockClient((_) async => http.Response('', 503)))).message,
      contains('503'),
    );
    expect(
      (await failure(MockClient((_) async => http.Response('{}', 200))))
          .message,
      contains('no válidos'),
    );
    expect(
      (await failure(
        MockClient((_) async => throw const SocketException('off')),
      )).message,
      contains('conectar'),
    );
    final slow = MockClient((_) async {
      await Completer<void>().future;
      return http.Response('', 200);
    });
    expect(
      (await failure(slow, timeout: const Duration(milliseconds: 1))).message,
      contains('tardó'),
    );
  });
}

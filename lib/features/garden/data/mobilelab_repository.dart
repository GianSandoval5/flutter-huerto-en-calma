import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/plant.dart';
import 'plant_dto.dart';

class DataFailure implements Exception {
  const DataFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class MobileLabPlantRepository implements PlantRepository {
  MobileLabPlantRepository({
    required this.baseUrl,
    required this.client,
    this.timeout = const Duration(seconds: 5),
  });
  final String baseUrl;
  final http.Client client;
  final Duration timeout;
  Uri _uri([String? id]) => Uri.parse(
    '$baseUrl/api/plants${id == null ? '' : '/${Uri.encodeComponent(id)}'}',
  );
  @override
  Future<List<Plant>> getAll() async {
    final response = await _send(() => client.get(_uri()));
    _ensure(response, 200);
    try {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((item) => PlantDto.fromJson(item as Map<String, dynamic>).plant)
          .toList();
    } catch (_) {
      throw const DataFailure('MobileLab devolvió datos no válidos.');
    }
  }

  @override
  Future<Plant> save(Plant plant) async {
    plant.validated();
    final response = await _send(
      () => client.put(
        _uri(plant.id),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(PlantDto(plant).toJson()),
      ),
    );
    _ensure(response, 200, also: 201);
    try {
      return PlantDto.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      ).plant;
    } catch (_) {
      throw const DataFailure('MobileLab no confirmó la planta.');
    }
  }

  @override
  Future<void> remove(String id) async {
    final response = await _send(() => client.delete(_uri(id)));
    _ensure(response, 200, also: 204);
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(timeout);
    } on TimeoutException {
      throw const DataFailure('MobileLab tardó demasiado en responder.');
    } on SocketException {
      throw const DataFailure('No se pudo conectar con MobileLab.');
    } on http.ClientException {
      throw const DataFailure('No se pudo conectar con MobileLab.');
    }
  }

  void _ensure(http.Response response, int expected, {int? also}) {
    if (response.statusCode != expected && response.statusCode != also) {
      throw DataFailure('MobileLab respondió ${response.statusCode}.');
    }
  }
}

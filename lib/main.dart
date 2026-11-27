import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'features/garden/data/mobilelab_repository.dart';
import 'features/garden/presentation/app.dart';
import 'features/garden/presentation/garden_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const configured = String.fromEnvironment('MOBILELAB_URL');
  final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  final baseUrl = configured.isNotEmpty ? configured : 'http://$host:4566';
  runApp(
    HuertoApp(
      store: GardenStore(
        MobileLabPlantRepository(baseUrl: baseUrl, client: http.Client()),
      ),
    ),
  );
}

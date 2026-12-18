import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/network/device_id.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final id = await loadDeviceId();
  runApp(ProviderScope(
    overrides: [deviceIdProvider.overrideWithValue(id)],
    child: const VertApp(),
  ));
}

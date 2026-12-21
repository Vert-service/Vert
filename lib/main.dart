import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/network/auth_token.dart';
import 'core/network/device_id.dart';
import 'core/services/push_service.dart';
import 'core/theme/theme_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final id = await loadDeviceId();
  final token = await loadAuthToken();
  final light = await loadLightMode();
  await PushService.init();
  runApp(ProviderScope(
    overrides: [
      deviceIdProvider.overrideWithValue(id),
      initialTokenProvider.overrideWithValue(token),
      initialLightModeProvider.overrideWithValue(light),
    ],
    child: const VertApp(),
  ));
}

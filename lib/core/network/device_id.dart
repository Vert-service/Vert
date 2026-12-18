import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// main()에서 [loadDeviceId] 결과로 override 한다.
final deviceIdProvider = Provider<String>((ref) => throw UnimplementedError('deviceIdProvider override 필요'));

Future<String> loadDeviceId() async {
  final prefs = await SharedPreferences.getInstance();
  var id = prefs.getString('device_id');
  if (id == null) {
    final r = Random.secure();
    id = List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
    await prefs.setString('device_id', id);
  }
  return id;
}

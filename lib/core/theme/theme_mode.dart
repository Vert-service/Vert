import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'light_mode';

/// main()에서 저장된 값으로 override 한다.
final initialLightModeProvider = Provider<bool>((ref) => false);

class LightMode extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialLightModeProvider);

  Future<void> set(bool light) async {
    state = light;
    (await SharedPreferences.getInstance()).setBool(_key, light);
  }
}

final lightModeProvider = NotifierProvider<LightMode, bool>(LightMode.new);

Future<bool> loadLightMode() async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;

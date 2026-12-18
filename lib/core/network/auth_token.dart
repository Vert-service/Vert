import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'auth_token';

/// main()에서 저장된 토큰으로 override 한다.
final initialTokenProvider = Provider<String?>((ref) => null);

class AuthToken extends Notifier<String?> {
  @override
  String? build() => ref.watch(initialTokenProvider);

  Future<void> set(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    token == null ? await prefs.remove(_key) : await prefs.setString(_key, token);
    state = token;
  }
}

final authTokenProvider = NotifierProvider<AuthToken, String?>(AuthToken.new);

Future<String?> loadAuthToken() async => (await SharedPreferences.getInstance()).getString(_key);

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'auth_token.dart';
import 'device_id.dart';

final dioProvider = Provider<Dio>((ref) {
  final token = ref.watch(authTokenProvider);
  return Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 60),
    headers: {
      'X-Device-Id': ref.watch(deviceIdProvider),
      if (token != null) 'Authorization': 'Token $token',
    },
  ));
});

/// DRF 오류 응답에서 사용자에게 보여 줄 문장을 꺼낸다.
String apiError(Object error) {
  if (error is! DioException) return '알 수 없는 오류가 발생했습니다';
  final data = error.response?.data;
  if (data is Map && data.isNotEmpty) {
    final value = data['detail'] ?? data.values.first;
    return value is List ? value.join(' ') : '$value';
  }
  if (data is List && data.isNotEmpty) return data.join(' ');
  return '서버에 연결할 수 없습니다';
}

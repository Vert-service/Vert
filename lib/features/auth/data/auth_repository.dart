import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/auth_token.dart';
import 'account.dart';

typedef CatalogPage = ({List<Map<String, dynamic>> items, bool hasMore});

class AuthRepository {
  final Dio _dio;
  AuthRepository(this._dio);

  Future<void> requestCode(String email) => _dio.post('/auth/email/request/', data: {'email': email});

  Future<String> verifyCode(String email, String code) async =>
      (await _dio.post('/auth/email/verify/', data: {'email': email, 'code': code})).data['verification_token'];

  Future<void> requestPasswordCode(String email) => _dio.post('/auth/password/request/', data: {'email': email});

  Future<void> resetPassword(String email, String token, String password) => _dio.post('/auth/password/reset/',
      data: {'email': email, 'verification_token': token, 'password': password});

  Future<void> requestPhoneCode(String phone) => _dio.post('/auth/phone/request/', data: {'phone': phone});

  Future<String> verifyPhoneCode(String phone, String code) async =>
      (await _dio.post('/auth/phone/verify/', data: {'phone': phone, 'code': code})).data['verification_token'];

  Future<String> signup(Map<String, dynamic> body) async => (await _dio.post('/auth/signup/', data: body)).data['token'];

  Future<String> login(String email, String password) async =>
      (await _dio.post('/auth/login/', data: {'email': email, 'password': password})).data['token'];

  Future<void> logout() => _dio.post('/auth/logout/');

  Future<Account> me() async => Account.fromJson((await _dio.get('/auth/me/')).data);

  Future<void> update(Map<String, dynamic> body) => _dio.patch('/auth/me/', data: body);

  /// [token] 은 가입 직후처럼 아직 저장 전인 경우에만 넘긴다.
  Future<void> uploadPhoto(List<int> bytes, String filename, {String? token}) => _dio.patch(
        '/auth/me/',
        data: FormData.fromMap({'photo': MultipartFile.fromBytes(bytes, filename: filename)}),
        options: token == null ? null : Options(headers: {'Authorization': 'Token $token'}),
      );

  Future<CatalogPage> _page(String path, String query, int page, [Map<String, dynamic>? extra]) async {
    final r = await _dio.get(path, queryParameters: {'q': query, 'page': page, ...?extra});
    return (items: (r.data['results'] as List).cast<Map<String, dynamic>>(), hasMore: r.data['has_more'] as bool);
  }

  Future<CatalogPage> leagues(String sport, String query, int page) =>
      _page('/catalog/leagues/', query, page, {'sport': sport});
  Future<CatalogPage> clubs(int leagueId, String query, int page) => _page('/catalog/leagues/$leagueId/clubs/', query, page);
  Future<CatalogPage> players(int clubId, String query, int page) => _page('/catalog/clubs/$clubId/players/', query, page);
}

final authRepositoryProvider = Provider((ref) => AuthRepository(ref.watch(dioProvider)));

/// 로그인한 계정. 토큰이 없으면 null. 토큰이 만료됐으면 로그아웃 처리.
final accountProvider = FutureProvider<Account?>((ref) async {
  if (ref.watch(authTokenProvider) == null) return null;
  try {
    return await ref.watch(authRepositoryProvider).me();
  } on DioException catch (e) {
    final status = e.response?.statusCode;
    if (status == 401 || status == 403) await ref.read(authTokenProvider.notifier).set(null);
    rethrow;
  }
});

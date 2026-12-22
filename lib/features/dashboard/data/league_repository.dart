import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/data/auth_repository.dart';
import 'league_models.dart';

class LeagueRepository {
  final Dio _dio;
  LeagueRepository(this._dio);

  Future<List<League>> leagues() async {
    final r = await _dio.get('/leagues/');
    return (r.data as List).map((e) => League.fromJson(e)).toList();
  }

  Future<List<Map<String, dynamic>>> standings(int leagueId) async =>
      ((await _dio.get('/leagues/$leagueId/standings/')).data as List).cast<Map<String, dynamic>>();

  Future<List<TeamProb>> probabilities(int leagueId) async {
    final r = await _dio.get('/leagues/$leagueId/probabilities/');
    return (r.data as List).map((e) => TeamProb.fromJson(e)).toList();
  }

  Future<List<Fixture>> fixtures(int leagueId, {int limit = 30}) async {
    final r = await _dio.get('/leagues/$leagueId/fixtures/', queryParameters: {'limit': limit});
    return (r.data as List).map((e) => Fixture.fromJson(e)).toList();
  }

  Future<Map<String, dynamic>> rooting(int leagueId, int teamId) async => Map<String, dynamic>.from(
      (await _dio.get('/leagues/$leagueId/rooting/', queryParameters: {'team': teamId})).data);

  Future<List<Scenario>> scenarios(int leagueId) async {
    final r = await _dio.get('/leagues/$leagueId/scenarios/');
    return (r.data as List).map((e) => Scenario.fromJson(e)).toList();
  }

  Future<List<TeamProb>> simulate(int leagueId,
      {required Map<int, String> overrides, required List<String> modifiers}) async {
    final r = await _dio.post('/leagues/$leagueId/simulate/', data: {
      'overrides': overrides.map((k, v) => MapEntry('$k', v)),
      'modifiers': modifiers,
      'simulations': 10000,
    });
    return (r.data['teams'] as List).map((e) => TeamProb.fromJson(e)).toList();
  }

  Future<Map<String, dynamic>> timeline(int leagueId, int teamId) async =>
      Map<String, dynamic>.from((await _dio.get('/leagues/$leagueId/timeline/', queryParameters: {'team': teamId})).data);

  Future<Map<String, dynamic>> timelineCommentary(int leagueId, int teamId, int round) async => Map<String, dynamic>.from(
      (await _dio.get('/leagues/$leagueId/timeline/$round/commentary/', queryParameters: {'team': teamId})).data);

  Future<List<KeyMatch>> keyMatches(int leagueId, int teamId) async {
    final r = await _dio.get('/leagues/$leagueId/key-matches/', queryParameters: {'team': teamId});
    return (r.data['matches'] as List).map((e) => KeyMatch.fromJson(e)).toList();
  }
}

final leagueRepositoryProvider = Provider((ref) => LeagueRepository(ref.watch(dioProvider)));

final leaguesProvider = FutureProvider<List<League>>((ref) => ref.watch(leagueRepositoryProvider).leagues());

class SelectedLeagueId extends Notifier<int?> {
  @override
  int? build() {
    ref.watch(accountProvider.select((a) => a.value?.simCode)); // 선호 리그를 바꾸면 다시 따른다
    return null;
  }

  void select(int id) => state = id;
}

/// 유저가 고른 리그 id (null 이면 선호 리그)
final selectedLeagueIdProvider = NotifierProvider<SelectedLeagueId, int?>(SelectedLeagueId.new);

/// 관심 종목 (선택이 없으면 축구)
final sportsProvider = Provider<List<String>>((ref) => ref.watch(accountProvider).value?.sports ?? const ['football']);

class SelectedSport extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(accountProvider.select((a) => a.value?.sport));
    return null;
  }

  void select(String sport) => state = sport;
}

final selectedSportProvider = NotifierProvider<SelectedSport, String?>(SelectedSport.new);

/// 직접 고르기 전에는 선호 리그의 종목
final currentSportProvider = Provider<String>((ref) {
  final sports = ref.watch(sportsProvider);
  final picked = ref.watch(selectedSportProvider) ?? ref.watch(accountProvider).value?.sport;
  return picked != null && sports.contains(picked) ? picked : sports.first;
});

final currentLeagueProvider = FutureProvider<League>((ref) async {
  final leagues = await ref.watch(leaguesProvider.future);
  final id = ref.watch(selectedLeagueIdProvider);
  if (id != null) return leagues.firstWhere((l) => l.id == id, orElse: () => leagues.first);
  // 선호 리그, 없거나 확률을 지원하지 않으면 EPL
  String favorite = '';
  try {
    favorite = (await ref.watch(accountProvider.future))?.simCode ?? '';
  } catch (_) {
    // 계정 조회 실패는 리그 표시를 막지 않는다
  }
  League? find(String code) => leagues.where((l) => l.code == code).firstOrNull;
  return find(favorite) ?? find('EPL') ?? leagues.first;
});

final standingsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).standings(league.id);
});

final probabilitiesProvider = FutureProvider<List<TeamProb>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).probabilities(league.id);
});

final rootingProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, teamId) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).rooting(league.id, teamId);
});

final keyMatchesProvider = FutureProvider.family<List<KeyMatch>, int>((ref, teamId) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).keyMatches(league.id, teamId);
});

final timelineProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, teamId) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).timeline(league.id, teamId);
});

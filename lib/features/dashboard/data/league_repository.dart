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

  Future<List<TeamProb>> probabilities(int leagueId) async {
    final r = await _dio.get('/leagues/$leagueId/probabilities/');
    return (r.data as List).map((e) => TeamProb.fromJson(e)).toList();
  }

  Future<List<Fixture>> fixtures(int leagueId, {int limit = 30}) async {
    final r = await _dio.get('/leagues/$leagueId/fixtures/', queryParameters: {'limit': limit});
    return (r.data as List).map((e) => Fixture.fromJson(e)).toList();
  }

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

  Future<List<KeyMatch>> keyMatches(int leagueId, int teamId) async {
    final r = await _dio.get('/leagues/$leagueId/key-matches/', queryParameters: {'team': teamId});
    return (r.data['matches'] as List).map((e) => KeyMatch.fromJson(e)).toList();
  }
}

final leagueRepositoryProvider = Provider((ref) => LeagueRepository(ref.watch(dioProvider)));

final leaguesProvider = FutureProvider<List<League>>((ref) => ref.watch(leagueRepositoryProvider).leagues());

class SelectedLeagueId extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int id) => state = id;
}

/// 유저가 고른 리그 id (null 이면 첫 번째 리그)
final selectedLeagueIdProvider = NotifierProvider<SelectedLeagueId, int?>(SelectedLeagueId.new);

final currentLeagueProvider = FutureProvider<League>((ref) async {
  final leagues = await ref.watch(leaguesProvider.future);
  final id = ref.watch(selectedLeagueIdProvider);
  if (id != null) return leagues.firstWhere((l) => l.id == id, orElse: () => leagues.first);
  // 직접 고르기 전에는 가입할 때 선택한 선호 리그 (확률을 지원하지 않으면 첫 번째 리그)
  String favorite = '';
  try {
    favorite = (await ref.watch(accountProvider.future))?.simCode ?? '';
  } catch (_) {
    // 계정 조회 실패는 리그 표시를 막지 않는다
  }
  return leagues.firstWhere((l) => l.code == favorite, orElse: () => leagues.first);
});

final probabilitiesProvider = FutureProvider<List<TeamProb>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).probabilities(league.id);
});

final keyMatchesProvider = FutureProvider.family<List<KeyMatch>, int>((ref, teamId) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).keyMatches(league.id, teamId);
});

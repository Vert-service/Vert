import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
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

/// 첫 번째 리그를 현재 리그로 사용 (멀티 리그 확장 전 단계)
final currentLeagueProvider = FutureProvider<League>((ref) async {
  final leagues = await ref.watch(leagueRepositoryProvider).leagues();
  return leagues.first;
});

final probabilitiesProvider = FutureProvider<List<TeamProb>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).probabilities(league.id);
});

final keyMatchesProvider = FutureProvider.family<List<KeyMatch>, int>((ref, teamId) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).keyMatches(league.id, teamId);
});

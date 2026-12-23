import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../dashboard/data/league_repository.dart';

typedef Json = Map<String, dynamic>;

class CommunityRepository {
  final Dio _dio;
  CommunityRepository(this._dio);

  Future<Json> me() async => Map<String, dynamic>.from((await _dio.get('/me/')).data);

  Future<Json> updateMe({String? nickname, int? favoriteTeamId}) async => Map<String, dynamic>.from((await _dio.patch('/me/', data: {
        'nickname': ?nickname,
        'favorite_team_id': ?favoriteTeamId,
      })).data);

  Future<List<Json>> _list(String path) async => ((await _dio.get(path)).data as List).cast<Json>();

  Future<List<Json>> predictions(int leagueId) => _list('/leagues/$leagueId/predictions/');
  Future<void> predict(int leagueId, {required int team, required String kind, required int confidence, required int stake}) =>
      _dio.post('/leagues/$leagueId/predictions/', data: {'team': team, 'kind': kind, 'confidence': confidence, 'stake': stake});
  Future<Json> crowd(int leagueId) async => Map<String, dynamic>.from((await _dio.get('/leagues/$leagueId/crowd/')).data);
  Future<List<Json>> overconfidence(int leagueId) => _list('/leagues/$leagueId/overconfidence/');
  Future<List<Json>> leaderboard() => _list('/leaderboard/');

  Future<Json> alertPreferences() async => Map<String, dynamic>.from((await _dio.get('/alerts/preferences/')).data);
  Future<void> updateAlertPreferences(Json body) => _dio.patch('/alerts/preferences/', data: body);
  Future<List<Json>> matchPredictions(int leagueId) => _list('/leagues/$leagueId/match-predictions/');
  Future<void> predictMatch(int leagueId, int match, String pick) =>
      _dio.post('/leagues/$leagueId/match-predictions/', data: {'match': match, 'pick': pick});

  Future<List<Json>> rules() => _list('/alerts/rules/');
  Future<void> addRule(int leagueId, String kind, double threshold, {int? team}) =>
      _dio.post('/alerts/rules/', data: {'league': leagueId, 'kind': kind, 'threshold': threshold, 'team': team});
  Future<void> deleteRule(int id) => _dio.delete('/alerts/rules/', queryParameters: {'id': id});
  Future<List<Json>> notifications() => _list('/notifications/');
  Future<void> markRead() => _dio.post('/notifications/');
  Future<int> checkAlerts() async => (await _dio.post('/alerts/check/')).data['created'] as int;
  Future<Json> _json(String path) async => Map<String, dynamic>.from((await _dio.get(path)).data);
  Future<Json> pathCalc(int leagueId, {required int team, required String goal, required int target, required int games}) async =>
      Map<String, dynamic>.from((await _dio.post('/leagues/$leagueId/path/', data: {
        'team': team,
        'goal': goal,
        'target': target,
        'games': games,
      })).data);
  Future<Json> savedPaths() => _json('/paths/');
  Future<void> savePath(int leagueId, Json calc) => _dio.post('/paths/', data: {
        'league': leagueId,
        'team': calc['team'],
        'goal': calc['goal'],
        'target': calc['target'],
        'games': calc['games'],
        'result': {'base': calc['base'], 'min_wins': calc['min_wins'], 'rows': calc['rows']},
      });
  Future<void> deletePath(int id) => _dio.delete('/paths/', queryParameters: {'id': id});
  Future<Json> membership() => _json('/membership/');
  Future<void> syncMembership() => _dio.post('/membership/sync/');
  Future<void> updateChannelName(String name) => _dio.patch('/creator/', data: {'channel_name': name});
  Future<Json> points() => _json('/points/');
  Future<Json> checkIn() async => Map<String, dynamic>.from((await _dio.post('/points/checkin/')).data);
  Future<void> redeem(String item) => _dio.post('/points/redeem/', data: {'item': item});
}

final communityRepositoryProvider = Provider((ref) => CommunityRepository(ref.watch(dioProvider)));

final meProvider = FutureProvider.autoDispose<Json>((ref) => ref.watch(communityRepositoryProvider).me());

Future<int> _leagueId(Ref ref) async => (await ref.watch(currentLeagueProvider.future)).id;

final myPredictionsProvider = FutureProvider.autoDispose<List<Json>>(
    (ref) async => ref.watch(communityRepositoryProvider).predictions(await _leagueId(ref)));
final crowdProvider =
    FutureProvider.autoDispose<Json>((ref) async => ref.watch(communityRepositoryProvider).crowd(await _leagueId(ref)));
final overconfidenceProvider = FutureProvider.autoDispose<List<Json>>(
    (ref) async => ref.watch(communityRepositoryProvider).overconfidence(await _leagueId(ref)));
final leaderboardProvider =
    FutureProvider.autoDispose<List<Json>>((ref) => ref.watch(communityRepositoryProvider).leaderboard());
final alertPreferencesProvider =
    FutureProvider.autoDispose<Json>((ref) => ref.watch(communityRepositoryProvider).alertPreferences());
final matchPredictionsProvider = FutureProvider.autoDispose<List<Json>>(
    (ref) async => ref.watch(communityRepositoryProvider).matchPredictions(await _leagueId(ref)));
final rulesProvider = FutureProvider.autoDispose<List<Json>>((ref) => ref.watch(communityRepositoryProvider).rules());
final notificationsProvider =
    FutureProvider.autoDispose<List<Json>>((ref) => ref.watch(communityRepositoryProvider).notifications());
final membershipProvider = FutureProvider.autoDispose<Json>((ref) => ref.watch(communityRepositoryProvider).membership());
final savedPathsProvider = FutureProvider.autoDispose<Json>((ref) => ref.watch(communityRepositoryProvider).savedPaths());
final pointsProvider = FutureProvider.autoDispose<Json>((ref) => ref.watch(communityRepositoryProvider).points());

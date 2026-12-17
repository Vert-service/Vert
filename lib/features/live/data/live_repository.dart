import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../dashboard/data/league_repository.dart';

typedef Json = Map<String, dynamic>;

/// 5초마다 갱신되는 라이브 현황 (Matchday Live)
final liveProvider = StreamProvider.autoDispose<Json>((ref) async* {
  final league = await ref.watch(currentLeagueProvider.future);
  final dio = ref.watch(dioProvider);
  while (true) {
    final r = await dio.get('/leagues/${league.id}/live/');
    yield Map<String, dynamic>.from(r.data);
    await Future.delayed(const Duration(seconds: 5));
  }
});

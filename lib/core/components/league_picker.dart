import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/dashboard/data/league_repository.dart';

/// AppBar 우측 리그 선택 (멀티 리그)
class LeaguePicker extends ConsumerWidget {
  const LeaguePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leagues = ref.watch(leaguesProvider).value ?? const [];
    if (leagues.length < 2) return const SizedBox.shrink();
    return PopupMenuButton<int>(
      icon: const Icon(Icons.public),
      tooltip: '리그 선택',
      onSelected: ref.read(selectedLeagueIdProvider.notifier).select,
      itemBuilder: (_) => [for (final l in leagues) PopupMenuItem(value: l.id, child: Text(l.name))],
    );
  }
}

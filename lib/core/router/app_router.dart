import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../components/sport_scaffold.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/live/presentation/live_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/predict/presentation/predict_screen.dart';
import '../../features/simulator/presentation/simulator_screen.dart';

final appRouter = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => Scaffold(
        // 마지막 탭(더보기)은 종목과 무관하다
        body: SportScaffold(enabled: shell.currentIndex < 4, child: shell),
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.show_chart), label: '확률'),
            NavigationDestination(icon: Icon(Icons.tune), label: '시뮬레이터'),
            NavigationDestination(icon: Icon(Icons.sensors), label: '라이브'),
            NavigationDestination(icon: Icon(Icons.how_to_vote), label: '예측'),
            NavigationDestination(icon: Icon(Icons.more_horiz), label: '더보기'),
          ],
        ),
      ),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const DashboardScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/simulator', builder: (_, _) => const SimulatorScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/live', builder: (_, _) => const LiveScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/predict', builder: (_, _) => const PredictScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/more', builder: (_, _) => const MoreScreen())]),
      ],
    ),
  ],
);

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/text_style.dart';
import '../../../core/components/bottom_action_view.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_token.dart';
import '../data/account.dart';
import '../data/auth_repository.dart';
import 'fields.dart';
import 'profile_edit_screen.dart';
import 'widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('내 프로필')),
      body: account.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(apiError(e), style: AppTextStyle.body)),
        data: (a) => a == null ? const SizedBox.shrink() : _Profile(account: a),
      ),
    );
  }
}

class _Profile extends ConsumerStatefulWidget {
  final Account account;
  const _Profile({required this.account});

  @override
  ConsumerState<_Profile> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<_Profile> {
  late Preferences _preferences = Preferences(
    sport: widget.account.sport,
    league: widget.account.league,
    club: widget.account.club,
    player: widget.account.player,
    sports: widget.account.sports.toSet(),
  );

  Future<void> _save(Future<void> Function() action, String done) async {
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await action();
      container.invalidate(accountProvider);
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, apiError(e));
    }
  }

  Future<void> _logout() async {
    final session = ref.read(authTokenProvider.notifier);
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {
      // 서버에 닿지 않아도 이 기기에서는 로그아웃
    }
    await session.set(null);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final repo = ref.read(authRepositoryProvider);
    return SafeArea(
      child: BottomActionView(
        actions: [
          FilledButton(
            onPressed: () => _save(() => repo.update(_preferences.toJson()), '저장했습니다'),
            child: const Text('선호 정보 저장'),
          ),
          TextButton(onPressed: _logout, child: const Text('로그아웃')),
        ],
        children: [
          ProfilePhoto(
            url: a.photoUrl,
            onPicked: (p) => _save(() => repo.uploadPhoto(p.bytes, p.name), '프로필 사진을 바꿨습니다'),
          ),
          const SizedBox(height: 12),
          Text(a.nickname, textAlign: TextAlign.center, style: AppTextStyle.title),
          Text('${a.name} · ${a.email} · ${formatPhone(a.phone)}', textAlign: TextAlign.center, style: AppTextStyle.caption),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileEditScreen(account: a))),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('계정 정보 수정'),
            ),
          ),
          const SizedBox(height: 16),
          PreferenceFields(value: _preferences, onChanged: (v) => setState(() => _preferences = v)),
        ],
      ),
    );
  }
}

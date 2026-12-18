import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../constants/color.dart';
import '../../../constants/sports.dart';
import '../../../constants/text_style.dart';
import '../../../core/network/api_client.dart';
import '../data/account.dart';
import '../data/auth_repository.dart';

const logoAsset = 'assets/images/VertLogo.png';

typedef PickedPhoto = ({Uint8List bytes, String name});

/// 프로필 사진. 선택하지 않으면 앱 로고. 누르면 갤러리에서 선택.
class ProfilePhoto extends StatelessWidget {
  final Uint8List? bytes;
  final String? url;
  final ValueChanged<PickedPhoto> onPicked;
  const ProfilePhoto({super.key, this.bytes, this.url, required this.onPicked});

  Future<void> _pick(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
      if (file != null) onPicked((bytes: await file.readAsBytes(), name: file.name));
    } catch (_) {
      if (context.mounted) showMessage(context, '갤러리를 열 수 없습니다. 사진 접근 권한을 확인해 주세요');
    }
  }

  @override
  Widget build(BuildContext context) {
    const logo = AssetImage(logoAsset);
    final ImageProvider image = bytes != null ? MemoryImage(bytes!) : (url != null ? NetworkImage(url!) : logo);
    return Center(
      child: GestureDetector(
        onTap: () => _pick(context),
        child: Stack(children: [
          CircleAvatar(radius: 48, backgroundColor: AppColor.surface, backgroundImage: image),
          Positioned(
            right: 0,
            bottom: 0,
            child: CircleAvatar(
              radius: 15,
              backgroundColor: AppColor.primary,
              child: Icon(Icons.photo_camera, size: 16, color: AppColor.background),
            ),
          ),
        ]),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class Preferences {
  final String sport;
  final CatalogRef? league, club, player;
  final Set<String> sports;
  const Preferences({this.sport = 'football', this.league, this.club, this.player, this.sports = const {}});

  Map<String, dynamic> toJson() => {
        'favorite_league_id': league?.id,
        'favorite_club_id': club?.id,
        'favorite_player_id': player?.id,
        'sports': sports.toList(),
      };
}

/// 종목 → 리그 → 구단 → 선수 선택 (모두 선택사항)
class PreferenceFields extends ConsumerWidget {
  final Preferences value;
  final ValueChanged<Preferences> onChanged;
  const PreferenceFields({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(authRepositoryProvider);
    Future<void> pick(String title, Future<CatalogPage> Function(String, int) fetch, ValueChanged<CatalogRef> onPick) async {
      final picked = await showModalBottomSheet<CatalogRef>(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (_) => _SearchSheet(title: title, fetch: fetch),
      );
      if (picked != null) onPick(picked);
    }

    final league = value.league, club = value.club;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('관심 종목 (여러 개 선택 가능)', style: AppTextStyle.caption),
      Wrap(spacing: 8, children: [
        for (final s in sportNames.entries)
          FilterChip(
            label: Text(s.value),
            selected: value.sports.contains(s.key),
            onSelected: (on) => onChanged(Preferences(
              sport: value.sport,
              league: league,
              club: club,
              player: value.player,
              sports: on ? {...value.sports, s.key} : ({...value.sports}..remove(s.key)),
            )),
          ),
      ]),
      const SizedBox(height: 12),
      Text('선호 리그의 종목', style: AppTextStyle.caption),
      const SizedBox(height: 6),
      SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [for (final s in sportNames.entries) ButtonSegment(value: s.key, label: Text(s.value))],
        selected: {value.sport},
        onSelectionChanged: (s) => onChanged(Preferences(sport: s.first, sports: value.sports)),
      ),
      const SizedBox(height: 12),
      _Field(
        label: '선호 리그',
        value: league?.name,
        onTap: () => pick('리그 선택', (q, p) => repo.leagues(value.sport, q, p),
            (v) => onChanged(Preferences(sport: value.sport, league: v, sports: value.sports))),
      ),
      _Field(
        label: '선호 구단',
        value: club?.name,
        onTap: league == null
            ? null
            : () => pick('구단 선택', (q, p) => repo.clubs(league.id, q, p),
                (v) => onChanged(Preferences(sport: value.sport, league: league, club: v, sports: value.sports))),
      ),
      _Field(
        label: '선호 선수',
        value: value.player?.name,
        onTap: club == null
            ? null
            : () => pick('선수 선택', (q, p) => repo.players(club.id, q, p),
                (v) => onChanged(Preferences(sport: value.sport, league: league, club: club, player: v, sports: value.sports))),
      ),
    ]);
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback? onTap;
  const _Field({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          enabled: onTap != null,
          onTap: onTap,
          tileColor: AppColor.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(label, style: AppTextStyle.caption),
          subtitle: Text(value ?? '선택 안 함', style: AppTextStyle.body),
          trailing: const Icon(Icons.keyboard_arrow_down),
        ),
      );
}

class _SearchSheet extends StatefulWidget {
  final String title;
  final Future<CatalogPage> Function(String query, int page) fetch;
  const _SearchSheet({required this.title, required this.fetch});

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final _items = <Map<String, dynamic>>[];
  Timer? _debounce;
  String _query = '';
  int _page = 1;
  int _request = 0; // 늦게 도착한 이전 검색 결과는 버린다
  bool _loading = true, _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    final id = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 1;
        _items.clear();
      }
    });
    try {
      final result = await widget.fetch(_query, _page);
      if (!mounted || id != _request) return;
      setState(() {
        _items.addAll(result.items);
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _request) return;
      setState(() {
        _error = apiError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(children: [
          Text(widget.title, style: AppTextStyle.title),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(hintText: '검색', prefixIcon: Icon(Icons.search)),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), () {
                  _query = v.trim();
                  _load(reset: true);
                });
              },
            ),
          ),
          Expanded(
            child: _error != null
                ? Center(child: TextButton(onPressed: () => _load(reset: true), child: Text('$_error\n다시 시도')))
                : !_loading && _items.isEmpty
                    ? Center(child: Text('결과가 없습니다', style: AppTextStyle.caption))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: _items.length + (_loading || _hasMore ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i == _items.length) {
                            return _loading
                                ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                                : TextButton(
                                    onPressed: () {
                                      _page++;
                                      _load();
                                    },
                                    child: const Text('더 보기'),
                                  );
                          }
                          final item = _items[i];
                          final country = item['country'] as String?;
                          return ListTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            title: Text(item['name'], style: AppTextStyle.body),
                            subtitle: country == null || country.isEmpty ? null : Text(country, style: AppTextStyle.caption),
                            onTap: () => Navigator.pop(context, CatalogRef(item['id'], item['name'])),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

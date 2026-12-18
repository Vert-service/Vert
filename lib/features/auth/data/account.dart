class CatalogRef {
  final int id;
  final String name;
  const CatalogRef(this.id, this.name);

  static CatalogRef? fromJson(Map<String, dynamic>? j) => j == null ? null : CatalogRef(j['id'], j['name']);
}

class Account {
  final String email, name, nickname, phone;
  final String? photoUrl;
  final CatalogRef? league, club, player;
  final String sport, simCode;

  Account.fromJson(Map<String, dynamic> j)
      : email = j['email'],
        name = j['name'],
        nickname = j['nickname'],
        phone = j['phone'],
        photoUrl = j['photo_url'],
        league = CatalogRef.fromJson(j['favorite_league']),
        club = CatalogRef.fromJson(j['favorite_club']),
        player = CatalogRef.fromJson(j['favorite_player']),
        sport = j['favorite_league']?['sport'] ?? 'football',
        simCode = j['favorite_league']?['sim_code'] ?? '';
}

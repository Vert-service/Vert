class League {
  final int id;
  final String name;
  final String season;
  final String code;
  final bool live; // 실제 순위를 받고 있는지
  League({required this.id, required this.name, required this.season, this.code = '', this.live = false});
  factory League.fromJson(Map<String, dynamic> j) =>
      League(id: j['id'], name: j['name'], season: j['season'], code: j['code'] ?? '', live: j['synced_at'] != null);
}

class TeamProb {
  final int id;
  final String name;
  final String shortName;
  final double title, top, relegation, avgPoints, avgRank;
  TeamProb.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name_ko'] ?? j['name'],
        shortName = j['short_name'],
        title = (j['title'] as num).toDouble(),
        top = (j['top'] as num).toDouble(),
        relegation = (j['relegation'] as num).toDouble(),
        avgPoints = (j['avg_points'] as num).toDouble(),
        avgRank = (j['avg_rank'] as num).toDouble();
}

class TeamRef {
  final int id;
  final String shortName; // 화면에 보이는 짧은 이름 (한글 이름이 있으면 우선)
  TeamRef.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        shortName = j['name_ko'] ?? j['short_name'];
}

class Fixture {
  final int id, round, homeDifficulty, awayDifficulty;
  final TeamRef home, away;
  Fixture.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        round = j['round'],
        homeDifficulty = j['home_difficulty'],
        awayDifficulty = j['away_difficulty'],
        home = TeamRef.fromJson(j['home']),
        away = TeamRef.fromJson(j['away']);
}

class Scenario {
  final String key, label;
  Scenario.fromJson(Map<String, dynamic> j)
      : key = j['key'],
        label = j['label'];
}

class KeyMatch {
  final int round;
  final String home, away;
  final double swing, titleIfWin, titleIfLose;
  KeyMatch.fromJson(Map<String, dynamic> j)
      : round = j['round'],
        home = j['home_ko'] ?? j['home'],
        away = j['away_ko'] ?? j['away'],
        swing = (j['swing'] as num).toDouble(),
        titleIfWin = (j['title_if_win'] as num).toDouble(),
        titleIfLose = (j['title_if_lose'] as num).toDouble();
}

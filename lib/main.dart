import 'dart:async';
import 'alert_helper.dart';
import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

void main() {
  runApp(const ScoreLiveApp());
}


class ApiService {
  static const String _baseUrl = 'https://' + 'v3.football.api-sports.io';
  static const String _apiKey = '19f7a88a9a9a32951dc8693ecc19ad8e'; // <-- الصق مفتاحك هنا
static const String _fdToken = '1cab4beaf6c2414e804fc905d1245562';

    Future<List<MatchModel>> fetchTodayMatches() async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    // الدوريات الكبرى + الدوري السعودي
       const Map<int, Map<String, String>> leagues = {
      2: {'slug': 'uefa.champions', 'name': 'دوري أبطال أوروبا', 'country': 'أوروبا'},
      39: {'slug': 'eng.1', 'name': 'الدوري الإنجليزي الممتاز', 'country': 'إنجلترا'},
      140: {'slug': 'esp.1', 'name': 'الدوري الإسباني', 'country': 'إسبانيا'},
      135: {'slug': 'ita.1', 'name': 'الدوري الإيطالي', 'country': 'إيطاليا'},
      78: {'slug': 'ger.1', 'name': 'الدوري الألماني', 'country': 'ألمانيا'},
      61: {'slug': 'fra.1', 'name': 'الدوري الفرنسي', 'country': 'فرنسا'},
      307: {'slug': 'ksa.1', 'name': 'دوري روشن السعودي', 'country': 'السعودية'},
      233: {'slug': 'egy.1', 'name': 'الدوري المصري الممتاز', 'country': 'مصر'},
      200: {'slug': 'mar.1', 'name': 'الدوري المغربي', 'country': 'المغرب'},
      301: {'slug': 'uae.1', 'name': 'الدوري الإماراتي', 'country': 'الإمارات'},
      305: {'slug': 'qat.1', 'name': 'دوري نجوم قطر', 'country': 'قطر'},
      17: {'slug': 'afc.champions', 'name': 'دوري أبطال آسيا', 'country': 'آسيا'},
      12: {'slug': 'caf.champions', 'name': 'دوري أبطال أفريقيا', 'country': 'أفريقيا'},
    };

      


    final List<MatchModel> allMatches = [];
    final host = ['site', 'api', 'espn', 'com'].join('.');

    for (final entry in leagues.entries) {
      final leagueId = entry.key;
      final info = entry.value;
      final path = ['', 'apis', 'site', 'v2', 'sports', 'soccer', info['slug']!, 'scoreboard'].join('/');
      final uri = Uri.https(host, path, {'dates': dateStr});

      try {
        final response = await http.get(uri);
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final List events = data['events'] ?? [];
          final String leagueLogo = '';

          for (final ev in events) {
            final comp = (ev['competitions'] as List).first;
            final List competitors = comp['competitors'] ?? [];
            final home = competitors.firstWhere((c) => c['homeAway'] == 'home', orElse: () => {});
            final away = competitors.firstWhere((c) => c['homeAway'] == 'away', orElse: () => {});

            final statusType = ev['status']?['type']?['name'] ?? 'STATUS_SCHEDULED';
            String shortStatus = 'NS';
            if (statusType == 'STATUS_FINAL') shortStatus = 'FT';
            if (statusType == 'STATUS_IN_PROGRESS' || statusType == 'STATUS_HALFTIME') shortStatus = 'LIVE';

            String formattedTime = '--:--';
            String formattedDate = '';
            if (ev['date'] != null) {
              final dt = DateTime.parse(ev['date']).toLocal();
              formattedTime = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
              formattedDate = '${dt.day}/${dt.month}/${dt.year}';
            }

            allMatches.add(MatchModel(
              fixtureId: int.tryParse(ev['id']?.toString() ?? '0') ?? 0,
              leagueId: leagueId,
              homeTeamId: int.tryParse(home['team']?['id']?.toString() ?? '0') ?? 0,
              awayTeamId: int.tryParse(away['team']?['id']?.toString() ?? '0') ?? 0,
              leagueName: info['name']!,
              leagueCountry: info['country']!,
              leagueLogo: leagueLogo,
              leagueRound: ev['season']?['slug'] ?? '',
              venueName: comp['venue']?['fullName'] ?? 'غير محدد',
              venueCity: comp['venue']?['address']?['city'] ?? '',
              referee: 'غير معلن',
              homeTeam: home['team']?['shortDisplayName'] ?? home['team']?['displayName'] ?? '',
              awayTeam: away['team']?['shortDisplayName'] ?? away['team']?['displayName'] ?? '',
              homeLogo: home['team']?['logo'] ?? '',
              awayLogo: away['team']?['logo'] ?? '',
              homeGoals: int.tryParse(home['score']?.toString() ?? ''),
              awayGoals: int.tryParse(away['score']?.toString() ?? ''),
              status: shortStatus,
              elapsed: int.tryParse(ev['status']?['displayClock']?.toString().replaceAll("'", '') ?? ''),
              matchTime: formattedTime,
              matchDate: formattedDate,
            ));
          }
        }
      } catch (_) {}
    }
    return allMatches;
  }

  Future<Map<String, dynamic>> fetchMatchFullDetails(int fixtureId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/fixtures?id=$fixtureId'),
      headers: {'x-apisports-key': _apiKey},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List list = data['response'];
      if (list.isNotEmpty) {
        return list.first as Map<String, dynamic>;
      }
      throw Exception('لا توجد تفاصيل إضافية لهذه المباراة');
    } else {
      throw Exception('فشل جلب التفاصيل (${response.statusCode})');
    }
  }

     Future<List<dynamic>> fetchStandings(int leagueId) async {
    const Map<int, String> espnLeagues = {
      2: 'uefa.champions',
      39: 'eng.1',
      140: 'esp.1',
      135: 'ita.1',
      78: 'ger.1',
      61: 'fra.1',
      307: 'ksa.1',
      233: 'egy.1',
      200: 'mar.1',
      301: 'uae.1',
      305: 'qat.1',
      17:  'afc.champions',
      12:  'caf.champions',
    };

    final slug = espnLeagues[leagueId];
    if (slug == null) {
      throw Exception('الترتيب غير متاح لهذه البطولة');
    }

    final host = ['site', 'api', 'espn', 'com'].join('.');
    final path = ['', 'apis', 'v2', 'sports', 'soccer', slug, 'standings'].join('/');
    final uri = Uri.https(host, path);

    final response = await http.get(uri);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List children = data['children'] ?? [];
      if (children.isNotEmpty) {
        final List entries = children.first['standings']?['entries'] ?? [];
        return entries.map((entry) {
          final team = entry['team'] ?? {};
          final List stats = entry['stats'] ?? [];

          int getStat(String name) {
            final s = stats.firstWhere(
              (item) => item['name'] == name,
              orElse: () => {'value': 0},
            );
            return (s['value'] as num?)?.toInt() ?? 0;
          }

          final logos = team['logos'] as List?;
          final logoUrl = (logos != null && logos.isNotEmpty)
              ? logos.first['href'] ?? ''
              : '';

          return {
            'rank': getStat('rank'),
            'points': getStat('points'),
            'team': {
              'id': int.tryParse(team['id']?.toString() ?? '0') ?? 0,
              'name': team['shortDisplayName'] ?? team['displayName'] ?? '',
              'logo': logoUrl,
            },
            'all': {
              'played': getStat('gamesPlayed'),
              'win': getStat('wins'),
              'lose': getStat('losses'),
            },
          };
        }).toList();
      }
      return [];
    } else {
      throw Exception('خطأ الاتصال (${response.statusCode})');
    }
  }

    Future<List<MatchModel>> fetchTeamFixtures(int teamId) async {
    final host = ['site', 'api', 'espn', 'com'].join('.');
    final path = ['', 'apis', 'site', 'v2', 'sports', 'soccer', 'all', 'teams', '$teamId', 'schedule'].join('/');
    final uri = Uri.https(host, path);

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List events = data['events'] ?? [];
      final List<MatchModel> matches = [];

      for (final ev in events) {
        final comp = (ev['competitions'] as List).first;
        final List competitors = comp['competitors'] ?? [];
        final home = competitors.firstWhere((c) => c['homeAway'] == 'home', orElse: () => {});
        final away = competitors.firstWhere((c) => c['homeAway'] == 'away', orElse: () => {});

        final statusType = ev['status']?['type']?['name'] ?? 'STATUS_SCHEDULED';
        String shortStatus = 'NS';
        if (statusType == 'STATUS_FINAL') shortStatus = 'FT';
        if (statusType == 'STATUS_IN_PROGRESS' || statusType == 'STATUS_HALFTIME') shortStatus = 'LIVE';

        String formattedTime = '--:--';
        String formattedDate = '';
        if (ev['date'] != null) {
          final dt = DateTime.parse(ev['date']).toLocal();
          formattedTime = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
          formattedDate = '${dt.day}/${dt.month}/${dt.year}';
        }

        final homeScoreRaw = home['score'];
        final awayScoreRaw = away['score'];
        final int? homeGoals = homeScoreRaw is Map
            ? (homeScoreRaw['value'] as num?)?.toInt()
            : int.tryParse(homeScoreRaw?.toString() ?? '');
        final int? awayGoals = awayScoreRaw is Map
            ? (awayScoreRaw['value'] as num?)?.toInt()
            : int.tryParse(awayScoreRaw?.toString() ?? '');

        matches.add(MatchModel(
          fixtureId: int.tryParse(ev['id']?.toString() ?? '0') ?? 0,
          leagueId: 0,
          homeTeamId: int.tryParse(home['team']?['id']?.toString() ?? '0') ?? 0,
          awayTeamId: int.tryParse(away['team']?['id']?.toString() ?? '0') ?? 0,
          leagueName: ev['league']?['name'] ?? 'مباراة رسمية',
          leagueCountry: '',
          leagueLogo: '',
          leagueRound: '',
          venueName: comp['venue']?['fullName'] ?? 'غير محدد',
          venueCity: comp['venue']?['address']?['city'] ?? '',
          referee: 'غير معلن',
          homeTeam: home['team']?['shortDisplayName'] ?? home['team']?['displayName'] ?? '',
          awayTeam: away['team']?['shortDisplayName'] ?? away['team']?['displayName'] ?? '',
          homeLogo: (home['team']?['logos'] as List?)?.firstOrNull?['href'] ?? '',
          awayLogo: (away['team']?['logos'] as List?)?.firstOrNull?['href'] ?? '',
          homeGoals: homeGoals,
          awayGoals: awayGoals,
          status: shortStatus,
          elapsed: null,
          matchTime: formattedTime,
          matchDate: formattedDate,
        ));
      }
      return matches;
    }
    return [];
  }


    Future<List<dynamic>> fetchLeagueTeams(int leagueId) async {
    const Map<int, String> espnLeagues = {
      2: 'uefa.champions',
      39: 'eng.1',
      140: 'esp.1',
      135: 'ita.1',
      78: 'ger.1',
      61: 'fra.1',
      307: 'ksa.1',
    };

    final slug = espnLeagues[leagueId];
    if (slug == null) return [];

    final host = ['site', 'api', 'espn', 'com'].join('.');
    final path = ['', 'apis', 'site', 'v2', 'sports', 'soccer', slug, 'teams'].join('/');
    final uri = Uri.https(host, path);

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List sports = data['sports'] ?? [];
      if (sports.isNotEmpty) {
        final List leagues = sports.first['leagues'] ?? [];
        if (leagues.isNotEmpty) {
          final List teams = leagues.first['teams'] ?? [];
          return teams.map((item) {
            final t = item['team'] ?? {};
            final logos = t['logos'] as List?;
            final logoUrl = (logos != null && logos.isNotEmpty)
                ? logos.first['href'] ?? ''
                : '';
            return {
              'team': {
                'id': int.tryParse(t['id']?.toString() ?? '0') ?? 0,
                'name': t['shortDisplayName'] ?? t['displayName'] ?? '',
                'logo': logoUrl,
              }
            };
          }).toList();
        }
      }
    }
    return [];
  }

  Future<List<String>> fetchGoalScorers(int fixtureId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/fixtures/events?fixture=$fixtureId&type=Goal'),
      headers: {'x-apisports-key': _apiKey},
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List events = data['response'] ?? [];
      return events.map((ev) {
        final player = ev['player']?['name'] ?? '';
        final time = ev['time']?['elapsed'] ?? 0;
        return "⚽ $player ($time')";
      }).toList();
    }
    return [];
  }
    Future<List<Map<String, dynamic>>> fetchLeagueTopScorers(int leagueId) async {
    const Map<int, String> espnLeagues = {
      2: 'uefa.champions',
      39: 'eng.1',
      140: 'esp.1',
      135: 'ita.1',
      78: 'ger.1',
      61: 'fra.1',
      307: 'ksa.1',
      233: 'egy.1',
      200: 'mar.1',
      301: 'uae.1',
      305: 'qat.1',
      17: 'afc.champions',
      12: 'caf.champions',
    };

    final slug = espnLeagues[leagueId];
    if (slug == null) return [];

    final host = ['site', 'api', 'espn', 'com'].join('.');
    final path = ['', 'apis', 'site', 'v2', 'sports', 'soccer', slug, 'statistics'].join('/');
    final uri = Uri.https(host, path);

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List statsList = data['stats'] ?? [];
      final goalsCat = statsList.firstWhere(
        (c) => (c['name']?.toString().toLowerCase().contains('goal') ?? false),
        orElse: () => statsList.isNotEmpty ? statsList.first : {},
      );
      final List leaders = goalsCat['leaders'] ?? [];
      return leaders.map((item) {
        final athlete = item['athlete'] ?? {};
        final team = athlete['team'] ?? {};
        return {
          'name': athlete['displayName'] ?? athlete['shortName'] ?? '',
          'photo': athlete['headshot']?['href'] ?? '',
          'team': team['shortDisplayName'] ?? team['displayName'] ?? '',
          'goals': (item['value'] as num?)?.toInt() ?? 0,
        };
      }).toList();
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchTeamTopScorers(int teamId) async {
    final host = ['site', 'api', 'espn', 'com'].join('.');
    final path = ['', 'apis', 'site', 'v2', 'sports', 'soccer', 'all', 'teams', '$teamId', 'roster'].join('/');
    final uri = Uri.https(host, path, {'enable': 'stats'});

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List athletes = data['athletes'] ?? [];
      final List<Map<String, dynamic>> scorers = [];

      for (final p in athletes) {
        int goals = 0;
        final List cats = p['statistics']?['splits']?['categories'] ?? [];
        for (final cat in cats) {
          final List st = cat['stats'] ?? [];
          for (final s in st) {
            if (s['name'] == 'totalGoals' || s['name'] == 'goals') {
              goals = (s['value'] as num?)?.toInt() ?? 0;
            }
          }
        }
        if (goals > 0) {
          scorers.add({
            'name': p['displayName'] ?? p['shortName'] ?? '',
            'photo': p['headshot']?['href'] ?? '',
            'team': p['position']?['displayName'] ?? 'لاعب',
            'goals': goals,
          });
        }
      }
      scorers.sort((a, b) => (b['goals'] as int).compareTo(a['goals'] as int));
      return scorers;
    }
    return [];
  }

}

class MatchModel {
  final int fixtureId;
  final int leagueId;
  final int homeTeamId;
  final int awayTeamId;
  final String leagueName;
  final String leagueCountry;
  final String leagueLogo;
  final String leagueRound;
  final String venueName;
  final String venueCity;
  final String referee;
  final String homeTeam;
  final String awayTeam;
  final String homeLogo;
  final String awayLogo;
  final int? homeGoals;
  final int? awayGoals;
  final int? halftimeHome;
  final int? halftimeAway;
  final String status;
  final int? elapsed;
  final String matchTime;
  final String matchDate;

  MatchModel({
    required this.fixtureId,
    required this.leagueId,
    required this.homeTeamId,
    required this.awayTeamId,
    required this.leagueName,
    required this.leagueCountry,
    required this.leagueLogo,
    required this.leagueRound,
    required this.venueName,
    required this.venueCity,
    required this.referee,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeLogo,
    required this.awayLogo,
    this.homeGoals,
    this.awayGoals,
    this.halftimeHome,
    this.halftimeAway,
    required this.status,
    this.elapsed,
    required this.matchTime,
    required this.matchDate,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    String formattedTime = '--:--';
    String formattedDate = '';
    if (json['fixture']['date'] != null) {
      final dateTime = DateTime.parse(json['fixture']['date']).toLocal();
      formattedTime =
          '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
      formattedDate = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }

    return MatchModel(
      fixtureId: json['fixture']['id'] ?? 0,
      leagueId: json['league']['id'] ?? 0,
      homeTeamId: json['teams']['home']['id'] ?? 0,
      awayTeamId: json['teams']['away']['id'] ?? 0,
      leagueName: json['league']['name'] ?? 'بطولة',
      leagueCountry: json['league']['country'] ?? '',
      leagueLogo: json['league']['logo'] ?? '',
      leagueRound: json['league']['round'] ?? '',
      venueName: json['fixture']['venue']?['name'] ?? 'غير محدد',
      venueCity: json['fixture']['venue']?['city'] ?? '',
      referee: json['fixture']['referee'] ?? 'غير معلن',
      homeTeam: json['teams']['home']['name'] ?? 'فريق غير معروف',
      awayTeam: json['teams']['away']['name'] ?? 'فريق غير معروف',
      homeLogo: json['teams']['home']['logo'] ?? '',
      awayLogo: json['teams']['away']['logo'] ?? '',
      homeGoals: json['goals']['home'],
      awayGoals: json['goals']['away'],
      halftimeHome: json['score']?['halftime']?['home'],
      halftimeAway: json['score']?['halftime']?['away'],
      status: json['fixture']['status']['short'] ?? 'NS',
      elapsed: json['fixture']['status']['elapsed'],
      matchTime: formattedTime,
      matchDate: formattedDate,
    );
  }
}

class ScoreLiveApp extends StatelessWidget {
  const ScoreLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData.dark();
    return MaterialApp(
      title: 'Score Live',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.mouse,
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.trackpad,
        },
      ),
      theme: baseTheme.copyWith(
        scaffoldBackgroundColor: const Color(0xff054239),
        textTheme: GoogleFonts.readexProTextTheme(baseTheme.textTheme),
        appBarTheme: AppBarTheme(
           backgroundColor: const Color(0xFF054239),

          centerTitle: true,
          titleTextStyle: GoogleFonts.readexPro(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MatchesScheduleScreen(),
      ),
    );
  }
}
class MatchesScheduleScreen extends StatefulWidget {
  const MatchesScheduleScreen({super.key});

  @override
  State<MatchesScheduleScreen> createState() => _MatchesScheduleScreenState();
}

class _MatchesScheduleScreenState extends State<MatchesScheduleScreen> {
  final ApiService _apiService = ApiService();
   late Future<List<MatchModel>> _matchesFuture;
  Timer? _liveTimer;
  final Map<int, String> _lastStatusMap = {};
  final Map<int, String> _lastScoreMap = {};

  static const List<int> _topLeagueIds = [
    2, 39, 140, 135, 78, 61, 307,
  ];

  @override
  void initState() {
    super.initState();
    _matchesFuture = _apiService.fetchTodayMatches();
    _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (MatchAlertService.alertsEnabled) {
        _checkLiveUpdates();
      }
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkLiveUpdates() async {
    try {
      final latest = await _apiService.fetchTodayMatches();
      for (final m in latest) {
        final prevStatus = _lastStatusMap[m.fixtureId];
        final prevScore = _lastScoreMap[m.fixtureId];
        final currScore = '${m.homeGoals ?? 0}-${m.awayGoals ?? 0}';

        if (prevStatus == 'NS' && m.status == 'LIVE') {
          MatchAlertService.showNotification(
            '⏱️ بدأت المباراة الآن!',
            '${m.homeTeam} ضد ${m.awayTeam} (${m.leagueName})',
            isGoal: false,
          );
        }

        if (prevScore != null && prevScore != currScore && m.status == 'LIVE') {
          MatchAlertService.showNotification(
            '⚽ جوووول! هدف جديد',
            '${m.homeTeam} (${m.homeGoals ?? 0}) - (${m.awayGoals ?? 0}) ${m.awayTeam}',
            isGoal: true,
          );
        }

        _lastStatusMap[m.fixtureId] = m.status;
        _lastScoreMap[m.fixtureId] = currScore;
      }
      if (mounted) {
        setState(() {
          _matchesFuture = Future.value(latest);
        });
      }
    } catch (_) {}
  }



  Future<void> _refreshMatches() async {
    setState(() {
      _matchesFuture = _apiService.fetchTodayMatches();
    });
  }

  List<MapEntry<String, List<MatchModel>>> _getOrderedLeagues(
      List<MatchModel> matches) {
    final Map<int, List<MatchModel>> byId = {};
    for (var m in matches) {
      byId.putIfAbsent(m.leagueId, () => []).add(m);
    }

    final sortedIds = byId.keys.toList()
      ..sort((a, b) {
        int idxA = _topLeagueIds.indexOf(a);
        int idxB = _topLeagueIds.indexOf(b);
        if (idxA != -1 && idxB != -1) return idxA.compareTo(idxB);
        if (idxA != -1) return -1;
        if (idxB != -1) return 1;
        return byId[a]!
            .first
            .leagueCountry
            .compareTo(byId[b]!.first.leagueCountry);
      });

    return sortedIds.map((id) {
      final list = byId[id]!;
      final first = list.first;
      final title = _topLeagueIds.contains(id)
          ? '⭐ ${first.leagueName}'
          : '${first.leagueName} (${first.leagueCountry})';
      return MapEntry(title, list);
    }).toList();
  }
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MatchModel>>(
      future: _matchesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Score Live ⚽')),
            body: const Center(child: CircularProgressIndicator()),
          );
        } else if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Score Live ⚽')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${snapshot.error}',
                      style: const TextStyle(color: Colors.redAccent)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _refreshMatches,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Score Live ⚽')),
            body:
                const Center(child: Text('لا توجد مباريات مجدولة لهذا اليوم')),
          );
        }

        final orderedLeagues = _getOrderedLeagues(snapshot.data!);

        return DefaultTabController(
          length: orderedLeagues.length,
          child: Scaffold(
            drawer: const LeaguesAndTeamsDrawer(),
            appBar: AppBar(
              title: const Text('Score Live ⚽'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'تحديث الجدول',
                  onPressed: _refreshMatches,
                ),
                IconButton(
  icon: Icon(
    MatchAlertService.alertsEnabled
        ? Icons.notifications_active
        : Icons.notifications_none,
    color: MatchAlertService.alertsEnabled
        ? const Color(0xFF33A87E)
        : Colors.white,
  ),
  tooltip: 'تفعيل/إيقاف الإشعارات والرنة',
  onPressed: () async {
    await MatchAlertService.toggleAlerts(context);
    setState(() {});
  },
),

              ],
              bottom: TabBar(
                isScrollable: true,
                indicatorColor: const Color(0xFF33A87E),
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                tabAlignment: TabAlignment.start,
                tabs: orderedLeagues.map((entry) {
                  final logo = entry.value.first.leagueLogo;
                  return Tab(
                    child: Row(
                      children: [
                        if (logo.isNotEmpty)
                          Image.network(
                            logo,
                            width: 18,
                            height: 18,
                            errorBuilder: (c, e, s) =>
                                const Icon(Icons.emoji_events, size: 16),
                          ),
                        const SizedBox(width: 6),
                        Text(entry.key, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            body: TabBarView(
              children: orderedLeagues.map((entry) {
                final leagueMatches = entry.value;
                final firstMatch = leagueMatches.first;
                return RefreshIndicator(
                  onRefresh: _refreshMatches,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: leagueMatches.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                     child: Row(   
  children: [
    Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF054239),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
        icon: const Icon(Icons.leaderboard, color: Color(0xFF33A87E), size: 18),
        label: const Text('جدول الترتيب', style: TextStyle(fontSize: 13)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Directionality(
                textDirection: TextDirection.rtl,
                child: StandingsScreen(
                  leagueId: firstMatch.leagueId,
                  leagueName: firstMatch.leagueName,
                ),
              ),
            ),
          );
        },
      ),
    ),
    const SizedBox(width: 8),
    Expanded(
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E1E1E),
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFF33A87E)),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
        icon: const Icon(Icons.sports_soccer, color: Color(0xFFB9A779), size: 18),
        label: const Text('ترتيب الهدافين', style: TextStyle(fontSize: 13)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Directionality(
                textDirection: TextDirection.rtl,
                child: TopScorersScreen(
                  title: firstMatch.leagueName,
                  leagueId: firstMatch.leagueId,
                ),
              ),
            ),
          );
        },
      ),
            ), // Expanded
        ],
      ), // Row
    ); // Padding
  }

                     
                      return _buildMatchCard(leagueMatches[index - 1]);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
  Widget _buildMatchCard(MatchModel match) {
    final bool isNotStarted = match.status == 'NS' || match.status == 'TBD';
    final bool isFinished =
        match.status == 'FT' || match.status == 'AET' || match.status == 'PEN';
    final bool hasGoals = (match.homeGoals ?? 0) + (match.awayGoals ?? 0) > 0;

    return Card(
      color: const Color(0xFF1E1E1E),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white10),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Directionality(
                textDirection: TextDirection.rtl,
                child: MatchDetailsScreen(match: match),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(
            children: [
              Row(
                children: [
                  // الفريق المضيف
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            match.homeTeam,
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (match.homeLogo.isNotEmpty)
                          Image.network(
                            match.homeLogo,
                            width: 28,
                            height: 28,
                            errorBuilder: (c, e, s) =>
                                const Icon(Icons.shield, size: 26),
                          ),
                      ],
                    ),
                  ),
                  // النتيجة والتوقيت والتاريخ
                  Container(
                    width: 95,
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Text(
                          isNotStarted
                              ? match.matchTime
                              : '${match.homeGoals ?? 0} - ${match.awayGoals ?? 0}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF33A87E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isNotStarted
                              ? 'لم تبدأ'
                              : (isFinished
                                  ? 'انتهت'
                                  : (match.elapsed != null
                                      ? "${match.elapsed}'"
                                      : match.status)),
                          style: TextStyle(
                            fontSize: 11,
                            color: isNotStarted
                                ? const Color(0xFF428177)
                                : (isFinished ? Colors.grey : Colors.redAccent),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          match.matchDate,
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  // الفريق الضيف
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        if (match.awayLogo.isNotEmpty)
                          Image.network(
                            match.awayLogo,
                            width: 28,
                            height: 28,
                            errorBuilder: (c, e, s) =>
                                const Icon(Icons.shield, size: 26),
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            match.awayTeam,
                            textAlign: TextAlign.start,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // إظهار مسجلي الأهداف تحت النتيجة مباشرة عند وجود أهداف
              if (hasGoals)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FutureBuilder<List<String>>(
                    future: _apiService.fetchGoalScorers(match.fixtureId),
                    builder: (context, snap) {
                      if (!snap.hasData || snap.data!.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 4,
                        children: snap.data!
                            .map((scorer) => Text(
                                  scorer,
                                  style: const TextStyle(
                                    color: Color(0xFF33A87E),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ))
                            .toList(),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
class MatchDetailsScreen extends StatefulWidget {
  final MatchModel match;
  const MatchDetailsScreen({super.key, required this.match});

  @override
  State<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends State<MatchDetailsScreen> {
  final ApiService _apiService = ApiService();
  late Future<Map<String, dynamic>> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _detailsFuture = _apiService.fetchMatchFullDetails(widget.match.fixtureId);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final bool isNotStarted = m.status == 'NS' || m.status == 'TBD';

    return Scaffold(
      appBar: AppBar(
        title: Text(m.leagueName, style: const TextStyle(fontSize: 16)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF428177), width: 1),
              ),
              child: Column(
                children: [
                  Text('${m.leagueRound} • ${m.matchDate}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // الفريق المضيف (يمين)
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Directionality(
                                textDirection: TextDirection.rtl,
                                child: TeamMatchesScreen(
                                  teamId: m.homeTeamId,
                                  teamName: m.homeTeam,
                                  teamLogo: m.homeLogo,
                                ),
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              if (m.homeLogo.isNotEmpty)
                                Image.network(m.homeLogo,
                                    width: 55, height: 55),
                              const SizedBox(height: 10),
                              Text(m.homeTeam,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              const SizedBox(height: 4),
                              const Text('مباريات الفريق ▸',
                                  style: TextStyle(
                                      color: Color(0xFF33A87E), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                      // النتيجة والوقت
                      Column(
                        children: [
                          Text(
                            isNotStarted
                                ? m.matchTime
                                : '${m.homeGoals ?? 0} - ${m.awayGoals ?? 0}',
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF33A87E)),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF054239),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isNotStarted
                                  ? 'موعد المباراة'
                                  : (m.elapsed != null
                                      ? "الدقيقة ${m.elapsed}'"
                                      : 'انتهت المباراة'),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ),
                          if (m.halftimeHome != null && m.halftimeAway != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'الشوط الأول: ${m.halftimeHome} - ${m.halftimeAway}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                      // الفريق الضيف (يسار)
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Directionality(
                                textDirection: TextDirection.rtl,
                                child: TeamMatchesScreen(
                                  teamId: m.awayTeamId,
                                  teamName: m.awayTeam,
                                  teamLogo: m.awayLogo,
                                ),
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              if (m.awayLogo.isNotEmpty)
                                Image.network(m.awayLogo,
                                    width: 55, height: 55),
                              const SizedBox(height: 10),
                              Text(m.awayTeam,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              const SizedBox(height: 4),
                              const Text('مباريات الفريق ▸',
                                  style: TextStyle(
                                      color: Color(0xFF33A87E), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('بطاقة المباراة',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF33A87E))),
                  const Divider(color: Colors.white12, height: 20),
                  _infoTile(Icons.calendar_today, 'تاريخ المباراة', m.matchDate),
                  _infoTile(Icons.access_time, 'التوقيت المحلي', m.matchTime),
                  _infoTile(Icons.stadium, 'الملعب',
                      '${m.venueName}${m.venueCity.isNotEmpty ? " (${m.venueCity})" : ""}'),
                  _infoTile(Icons.sports, 'حكم اللقاء', m.referee),
                  _infoTile(Icons.flag, 'البطولة',
                      '${m.leagueCountry} - ${m.leagueName}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<Map<String, dynamic>>(
              future: _detailsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Text('${snapshot.error}',
                      style: const TextStyle(color: Colors.grey));
                }

                final data = snapshot.data!;
                final List lineups = data['lineups'] ?? [];
                final List events = data['events'] ?? [];
                final List statistics = data['statistics'] ?? [];

                return Column(
                  children: [
                    // تقسيم التشكيلة إلى يمين (المضيف) ويسار (الضيف)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('خطة اللعب والتشكيلة',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Color(0xFF33A87E))),
                          const Divider(color: Colors.white12, height: 20),
                          if (lineups.isEmpty)
                            const Text(
                              'لم تُعلن التشكيلة الرسمية بعد (تتوفر قبل المباراة بساعة)',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 12),
                            )
                          else if (lineups.length == 2)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: _buildTeamLineupSection(
                                        lineups.elementAt(0))),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: _buildTeamLineupSection(
                                        lineups.elementAt(1))),
                              ],
                            )
                          else
                            ...lineups.map((teamLineup) =>
                                _buildTeamLineupSection(teamLineup)),
                        ],
                      ),
                    ),
                    // تقسيم أحداث المباراة بين اليمين واليسار
                    if (events.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('أحداث المباراة',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xFF33A87E))),
                            const Divider(color: Colors.white12, height: 20),
                            ...events.map((ev) {
                              final time = ev['time']?['elapsed'] ?? 0;
                              final eventTeamId = ev['team']?['id'] ?? 0;
                              final bool isHomeEvent =
                                  eventTeamId == m.homeTeamId;
                              final player = ev['player']?['name'] ?? '';
                              final type = ev['type'] ?? '';
                              final detail = ev['detail'] ?? '';
                              IconData icon = Icons.info_outline;
                              Color iconColor = Colors.white;
                              if (type == 'Goal') {
                                icon = Icons.sports_soccer;
                                iconColor = const Color(0xFF33A87E);
                              } else if (type == 'Card') {
                                icon = Icons.style;
                                iconColor = detail.contains('Red')
                                    ? Colors.redAccent
                                    : Colors.amber;
                              } else if (type == 'subst') {
                                icon = Icons.swap_horiz;
                                iconColor = Colors.lightBlueAccent;
                              }
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  mainAxisAlignment: isHomeEvent
                                      ? MainAxisAlignment.start
                                      : MainAxisAlignment.end,
                                  children: [
                                    if (!isHomeEvent) ...[
                                      Flexible(
                                        child: Text('$player ($detail)',
                                            textAlign: TextAlign.end,
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(icon, size: 16, color: iconColor),
                                      const SizedBox(width: 6),
                                      Text("$time'",
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF33A87E))),
                                    ] else ...[
                                      Text("$time'",
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF33A87E))),
                                      const SizedBox(width: 6),
                                      Icon(icon, size: 16, color: iconColor),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text('$player ($detail)',
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    if (statistics.length == 2)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('إحصائيات المباراة',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Color(0xFF33A87E))),
                            const Divider(color: Colors.white12, height: 20),
                            ...List.generate(
                              (statistics.elementAt(0)['statistics'] as List)
                                  .length,
(i) {
final statHome = (statistics
.elementAt(0)['statistics'] as List)
.elementAt(i);
final statAway = (statistics
.elementAt(1)['statistics'] as List)
.elementAt(i);
return Padding(
padding:
const EdgeInsets.symmetric(vertical: 6),
child: Row(
mainAxisAlignment:
MainAxisAlignment.spaceBetween,
children: [
Text('${statHome['value'] ?? 0}',
style: const TextStyle(
fontWeight: FontWeight.bold,
color: Color(0xFF33A87E))),
Text('${statHome['type']}',
style: const TextStyle(
color: Colors.grey,
fontSize: 12)),
Text('${statAway['value'] ?? 0}',
style: const TextStyle(
fontWeight: FontWeight.bold,
color: Color(0xFF33A87E))),
],
),
);
},
),
],
),
),
],
);
},
),
],
),
),
);
}  Widget _buildTeamLineupSection(Map<String, dynamic> teamLineup) {
    final teamName = teamLineup['team']?['name'] ?? '';
    final formation = teamLineup['formation'] ?? 'غير محددة';
    final coachName = teamLineup['coach']?['name'] ?? 'غير محدد';
    final List startXI = teamLineup['startXI'] ?? [];
    final List substitutes = teamLineup['substitutes'] ?? [];

    final Map<int, List<Map<String, dynamic>>> rowsMap = {};
    for (var item in startXI) {
      final player = item['player'] ?? {};
      final String grid = player['grid']?.toString() ?? '1:1';
      final int row = int.tryParse(grid.split(':').first) ?? 1;
      rowsMap.putIfAbsent(row, () => []).add(Map<String, dynamic>.from(player));
    }

    final sortedRows = rowsMap.keys.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF252525),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(teamName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: const Color(0xFF054239),
                borderRadius: BorderRadius.circular(6)),
            child: Text('الخطة: $formation',
                style: const TextStyle(
                    color: Color(0xFF33A87E),
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
          const SizedBox(height: 4),
          Text('المدرب: $coachName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0B4F3E),
                  Color(0xFF0F6852),
                  Color(0xFF0B4F3E),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white30, width: 1),
            ),
            child: Column(
              children: sortedRows.map((rowNum) {
                final playersInRow = rowsMap[rowNum]!;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: playersInRow.map((player) {
                      final String fullName = player['name'] ?? '';
                      final String shortName = fullName.contains(' ')
                          ? fullName.split(' ').last
                          : fullName;

                      return Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: rowNum == 1
                                    ? const Color(0xFFB9A779)
                                    : const Color(0xFF054239),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 1.2),
                              ),
                              child: Text(
                                '${player['number'] ?? '-'}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 3, vertical: 1),
                              decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(3)),
                              child: Text(
                                shortName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 9),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                );
              }).toList(),
            ),
          ),
          if (substitutes.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('دكة البدلاء:',
                style: TextStyle(
                    color: Color(0xFF33A87E),
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            ...substitutes.map((item) {
              final player = item['player'] ?? {};
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${player['number'] ?? '-'} • ${player['name'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF428177)),
          const SizedBox(width: 10),
          Text('$title: ',
              style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
class StandingsScreen extends StatelessWidget {
  final int leagueId;
  final String leagueName;

  const StandingsScreen({
    super.key,
    required this.leagueId,
    required this.leagueName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('ترتيب $leagueName')),
      body: FutureBuilder<List<dynamic>>(
        future: ApiService().fetchStandings(leagueId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
                child: Text('جدول الترتيب غير متوفر لهذه البطولة حالياً'));
          }

          final standings = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(10),
            child: Card(
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      child: Row(
                        children: [
                          SizedBox(
                              width: 28,
                              child: Text('#',
                                  style: TextStyle(color: Colors.grey))),
                          Expanded(
                              child: Text('الفريق',
                                  style: TextStyle(color: Colors.grey))),
                          SizedBox(
                              width: 32,
                              child: Text('لعب',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12))),
                          SizedBox(
                              width: 32,
                              child: Text('فاز',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12))),
                          SizedBox(
                              width: 32,
                              child: Text('خسر',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 12))),
                          SizedBox(
                              width: 38,
                              child: Text('نقاط',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Color(0xFF33A87E),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12))),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    ...standings.map((row) {
                      final rank = row['rank'] ?? 0;
                      final team = row['team'] ?? {};
                      final all = row['all'] ?? {};
                      final points = row['points'] ?? 0;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 8),
                        decoration: const BoxDecoration(
                          border:
                              Border(top: BorderSide(color: Colors.white10)),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text('$rank',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: rank <= 4
                                          ? const Color(0xFF33A87E)
                                          : Colors.white)),
                            ),
                            if (team['logo'] != null &&
                                team['logo'].toString().isNotEmpty)
                              Image.network(team['logo'],
                                  width: 22, height: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                team['name'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            SizedBox(
                                width: 32,
                                child: Text('${all['played'] ?? 0}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 32,
                                child: Text('${all['win'] ?? 0}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 32,
                                child: Text('${all['lose'] ?? 0}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                              width: 38,
                              child: Text('$points',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Color(0xFF33A87E),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class TeamMatchesScreen extends StatelessWidget {
  final int teamId;
  final String teamName;
  final String teamLogo;

  const TeamMatchesScreen({
    super.key,
    required this.teamId,
    required this.teamName,
    required this.teamLogo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (teamLogo.isNotEmpty)
              Image.network(teamLogo, width: 24, height: 24),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                teamName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.sports_soccer,
                color: Color(0xFFB9A779), size: 18),
            label: const Text(
              'الهدافون',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: TopScorersScreen(
                      title: teamName,
                      teamId: teamId,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<MatchModel>>(
        future: ApiService().fetchTeamFixtures(teamId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text(
                '${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('لا توجد مباريات مسجلة لهذا الفريق'));
          }

          final matches = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final m = matches[index];
              final bool isNotStarted = m.status == 'NS' || m.status == 'TBD';

              Color boxBgColor = const Color(0xFF054239);
              Color boxTextColor = const Color(0xFF33A87E);

              if (!isNotStarted && m.homeGoals != null && m.awayGoals != null) {
                final bool isHome = m.homeTeamId == teamId;
                final int myGoals = isHome ? m.homeGoals! : m.awayGoals!;
                final int oppGoals = isHome ? m.awayGoals! : m.homeGoals!;

                if (myGoals > oppGoals) {
                  boxBgColor = const Color(0xFF1B5E20);
                  boxTextColor = const Color(0xFF69F0AE);
                } else if (myGoals == oppGoals) {
                  boxBgColor = const Color(0xFF424242);
                  boxTextColor = const Color(0xFFE0E0E0);
                } else {
                  boxBgColor = const Color(0xFF7F1D1D);
                  boxTextColor = const Color(0xFFFF8A80);
                }
              }

              return Card(
                color: const Color(0xFF1E1E1E),
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Directionality(
                        textDirection: TextDirection.rtl,
                        child: MatchDetailsScreen(match: m),
                      ),
                    ),
                  ),
                  subtitle: Text(
                    '${m.leagueName} • ${m.matchDate}${isNotStarted ? " (قادمة)" : ""}',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          m.homeTeam,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: boxBgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isNotStarted
                              ? m.matchTime
                              : '${m.homeGoals ?? 0} - ${m.awayGoals ?? 0}',
                          style: TextStyle(
                            color: boxTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          m.awayTeam,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}


class LeaguesAndTeamsDrawer extends StatelessWidget {
  const LeaguesAndTeamsDrawer({super.key});

  static const List<Map<String, dynamic>> _leagues = [
    {'id': 2, 'name': 'دوري أبطال أوروبا', 'icon': '🏆'},
    {'id': 39, 'name': 'الدوري الإنجليزي الممتاز', 'icon': '🏴󠁧󠁢󠁥󠁮󠁧󠁿'},
    {'id': 140, 'name': 'الدوري الإسباني (الليغا)', 'icon': '🇪🇸'},
    {'id': 135, 'name': 'الدوري الإيطالي (السيري آ)', 'icon': '🇮🇹'},
    {'id': 78, 'name': 'الدوري الألماني (البوندسليغا)', 'icon': '🇩🇪'},
    {'id': 61, 'name': 'الدوري الفرنسي (الليغ 1)', 'icon': '🇫🇷'},
    {'id': 307, 'name': 'دوري روشن السعودي', 'icon': '🇸🇦'},
        {'id': 233, 'name': 'الدوري المصري الممتاز', 'icon': '🇪🇬'},
    {'id': 200, 'name': 'الدوري المغربي', 'icon': '🇲🇦'},
    {'id': 301, 'name': 'الدوري الإماراتي', 'icon': '🇦🇪'},
    {'id': 305, 'name': 'دوري نجوم قطر', 'icon': '🇶🇦'},
    {'id': 17,  'name': 'دوري أبطال آسيا', 'icon': '🏆'},
    {'id': 12,  'name': 'دوري أبطال أفريقيا', 'icon': '🏆'},

  ];


   @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF1A1A1A),
      child: Column(
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFF054239)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.sports_soccer, size: 42, color: Color(0xFF33A87E)),
                  SizedBox(height: 10),
                  Text(
                    'الدوريات والفرق',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: _leagues.length,
              itemBuilder: (context, index) {
                final league = _leagues[index];
                return ExpansionTile(
                  leading: Text(league['icon'],
                      style: const TextStyle(fontSize: 20)),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          league['name'],
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.leaderboard,
                            color: Color(0xFF33A87E), size: 20),
                        tooltip: 'جدول الترتيب',
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Directionality(
                                textDirection: TextDirection.rtl,
                                child: StandingsScreen(
                                  leagueId: league['id'],
                                  leagueName: league['name'],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  iconColor: const Color(0xFF33A87E),
                  children: [
                    _LeagueTeamsList(leagueId: league['id']),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class _LeagueTeamsList extends StatefulWidget {
  final int leagueId;
  const _LeagueTeamsList({required this.leagueId});

  @override
  State<_LeagueTeamsList> createState() => _LeagueTeamsListState();
}

class _LeagueTeamsListState extends State<_LeagueTeamsList> {
  late Future<List<dynamic>> _teamsFuture;

  @override
  void initState() {
    super.initState();
    _teamsFuture = ApiService().fetchLeagueTeams(widget.leagueId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _teamsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        } else if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text('خطأ: ${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text('لا توجد فرق متاحة', style: TextStyle(fontSize: 12)),
          );
        }

        final teams = snapshot.data!;
        return Column(
          children: teams.map((item) {
            final team = item['team'] ?? {};
            return ListTile(
              contentPadding: const EdgeInsets.only(right: 28, left: 16),
              leading: team['logo'] != null
                  ? Image.network(team['logo'], width: 24, height: 24)
                  : const Icon(Icons.shield, size: 22),
              title: Text(team['name'] ?? '',
                  style: const TextStyle(fontSize: 13)),
              trailing: const Icon(Icons.arrow_forward_ios,
                  size: 12, color: Color(0xFF33A87E)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: TeamMatchesScreen(
                        teamId: team['id'] ?? 0,
                        teamName: team['name'] ?? '',
teamLogo: team['logo'] ?? '',
),
),
),
);
},
);
}).toList(),
);
},
);
}
}

class TopScorersScreen extends StatelessWidget {
  final String title;
  final int? leagueId;
  final int? teamId;

  const TopScorersScreen({
    super.key,
    required this.title,
    this.leagueId,
    this.teamId,
  });

  @override
  Widget build(BuildContext context) {
    final future = leagueId != null
        ? ApiService().fetchLeagueTopScorers(leagueId!)
        : ApiService().fetchTeamTopScorers(teamId!);

    return Scaffold(
      appBar: AppBar(title: Text('هدافو $title ⚽')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
                child: Text('لا تتوفر إحصائيات هدافين مسجلة حالياً'));
          }

          final scorers = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: scorers.length,
            itemBuilder: (context, index) {
              final player = scorers[index];
              final rank = index + 1;
              return Card(
                color: const Color(0xFF1E1E1E),
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: rank == 1
                        ? const Color(0xFFB9A779)
                        : const Color(0xFF054239),
                    backgroundImage: (player['photo'] as String).isNotEmpty
                        ? NetworkImage(player['photo'])
                        : null,
                    child: (player['photo'] as String).isEmpty
                        ? Text('$rank',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))
                        : null,
                  ),
                  title: Text(
                    '$rank. ${player['name']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  subtitle: Text(
                    player['team'] ?? '',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF054239),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${player['goals']} ⚽',
                      style: const TextStyle(
                          color: Color(0xFF33A87E),
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
} 

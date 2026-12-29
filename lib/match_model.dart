class MatchModel {
  final String homeTeam;
  final String awayTeam;
  final String homeLogo;
  final String awayLogo;
  final int? homeGoals;
  final int? awayGoals;
  final String status;
  final int? elapsed;

  MatchModel({
    required this.homeTeam,
    required this.awayTeam,
    required this.homeLogo,
    required this.awayLogo,
    this.homeGoals,
    this.awayGoals,
    required this.status,
    this.elapsed,
  });

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    return MatchModel(
      homeTeam: json['teams']['home']['name'] ?? 'فريق غير معروف',
      awayTeam: json['teams']['away']['name'] ?? 'فريق غير معروف',
      homeLogo: json['teams']['home']['logo'] ?? '',
      awayLogo: json['teams']['away']['logo'] ?? '',
      homeGoals: json['goals']['home'],
      awayGoals: json['goals']['away'],
      status: json['fixture']['status']['short'] ?? '',
      elapsed: json['fixture']['status']['elapsed'],
    );
  }
}

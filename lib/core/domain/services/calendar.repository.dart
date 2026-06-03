/// Jeton + URL webcal du flux d'anniversaires (BRIEF §5.6).
class CalendarFeed {
  final String token;
  final String url;
  final String webcalUrl;
  const CalendarFeed({required this.token, required this.url, required this.webcalUrl});

  factory CalendarFeed.fromJson(Map<String, dynamic> json) => CalendarFeed(
    token: json['token'] as String,
    url: json['url'] as String,
    webcalUrl: json['webcal_url'] as String,
  );
}

abstract interface class CalendarRepository {
  Future<CalendarFeed> fetchFeed();
  Future<CalendarFeed> rotateFeed();
}

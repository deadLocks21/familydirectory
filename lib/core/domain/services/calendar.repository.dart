/// Jeton + URL webcal du flux d'anniversaires (BRIEF §5.6).
class CalendarFeed {
  final String token;
  final String url;
  final String webcalUrl;

  /// Page d'aide personnalisée, servie par l'API (BRIEF §6.6).
  final String pageUrl;

  const CalendarFeed({
    required this.token,
    required this.url,
    required this.webcalUrl,
    required this.pageUrl,
  });

  factory CalendarFeed.fromJson(Map<String, dynamic> json) => CalendarFeed(
    token: json['token'] as String,
    url: json['url'] as String,
    webcalUrl: json['webcal_url'] as String,
    pageUrl: json['page_url'] as String,
  );
}

abstract interface class CalendarRepository {
  Future<CalendarFeed> fetchFeed();
  Future<CalendarFeed> rotateFeed();

  /// Envoie les instructions d'abonnement à [email]. L'adresse n'est pas
  /// conservée côté serveur : elle ne sert qu'à cet envoi (BRIEF §6.6).
  Future<void> emailInstructions(String email);
}

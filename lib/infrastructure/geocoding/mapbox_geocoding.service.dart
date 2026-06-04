import 'package:dio/dio.dart';

/// Une suggestion d'adresse Mapbox, déjà décomposée en composants + coordonnées.
class AddressSuggestion {
  final String placeName; // libellé complet affiché
  final String addressLine1; // n° + rue (ou texte principal)
  final String postalCode;
  final String city;
  final String country;
  final double latitude;
  final double longitude;

  const AddressSuggestion({
    required this.placeName,
    required this.addressLine1,
    required this.postalCode,
    required this.city,
    required this.country,
    required this.latitude,
    required this.longitude,
  });
}

/// Autocomplétion d'adresses via l'API Mapbox Geocoding (forward).
/// Renvoie des suggestions avec lat/long déjà résolues (Option A : on capture
/// les coordonnées de la sélection côté app).
class MapboxGeocodingService {
  final Dio _dio;
  final String _token;

  MapboxGeocodingService(this._token) : _dio = Dio();

  Future<List<AddressSuggestion>> suggest(String query) async {
    final q = query.trim();
    if (_token.isEmpty || q.length < 3) return const [];
    final res = await _dio.get<Map<String, dynamic>>(
      'https://api.mapbox.com/geocoding/v5/mapbox.places/${Uri.encodeComponent(q)}.json',
      queryParameters: {
        'access_token': _token,
        'autocomplete': 'true',
        'limit': 5,
        'language': 'fr',
        'types': 'address,place,postcode',
      },
    );
    final features = (res.data?['features'] as List?) ?? const [];
    return features
        .whereType<Map<String, dynamic>>()
        .map(_parseFeature)
        .whereType<AddressSuggestion>()
        .toList();
  }

  AddressSuggestion? _parseFeature(Map<String, dynamic> f) {
    final center = f['center'] as List?;
    if (center == null || center.length < 2) return null;
    final context = (f['context'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? const [];

    String ctx(String idPrefix) {
      for (final c in context) {
        final id = c['id'] as String? ?? '';
        if (id.startsWith(idPrefix)) return c['text'] as String? ?? '';
      }
      return '';
    }

    final text = f['text'] as String? ?? '';
    final number = f['address'] as String?; // n° de rue (type address)
    final addressLine1 = number != null && number.isNotEmpty ? '$number $text' : text;

    return AddressSuggestion(
      placeName: f['place_name'] as String? ?? text,
      addressLine1: addressLine1,
      postalCode: ctx('postcode'),
      city: ctx('place').isNotEmpty ? ctx('place') : text,
      country: ctx('country').isNotEmpty ? ctx('country') : 'France',
      longitude: (center[0] as num).toDouble(),
      latitude: (center[1] as num).toDouble(),
    );
  }
}

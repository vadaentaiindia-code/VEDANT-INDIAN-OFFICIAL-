import 'dart:convert';
import 'package:http/http.dart' as http;

/// Open-Meteo se mausam (API key nahi chahiye).
class WeatherService {
  static Future<Map<String, dynamic>> _get(
      String host, String path, Map<String, String> query) async {
    final res = await http
        .get(Uri.https(host, path, query))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception(res.statusCode);
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  static Future<String> read(String city) async {
    if (city.isEmpty) return 'Kis shehar ka mausam bataun?';
    try {
      final g = await _get('geocoding-api.open-meteo.com', '/v1/search',
          {'name': city, 'count': '1'});
      final hits = g['results'] as List?;
      if (hits == null || hits.isEmpty) return '$city naam ka shehar nahi mila.';
      final p = hits.first;
      final d = await _get('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${p['latitude']}',
        'longitude': '${p['longitude']}',
        'current': 'temperature_2m,relative_humidity_2m',
        'daily':
            'temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'timezone': 'auto',
        'forecast_days': '1',
      });
      final now = d['current'], day = d['daily'];
      return '${p['name']} me abhi ${now['temperature_2m']}°C hai, nami ${now['relative_humidity_2m']}%. '
          'Aaj ${day['temperature_2m_min'][0]} se ${day['temperature_2m_max'][0]}°C, '
          'baarish ka chance ${day['precipitation_probability_max'][0]}%.';
    } catch (_) {
      return 'Mausam abhi nahi mil paya. Internet check kijiye.';
    }
  }
}

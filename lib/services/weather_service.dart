import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class _Spot {
  final double lat, lon;
  final String name;
  const _Spot(this.lat, this.lon, this.name);
}

/// Mausam aur jagah. Mausam Open-Meteo se aata hai (bina key, gair-vyapaari
/// istemal ke liye muft). Jagah phone ki andaazan location se.
class WeatherService {
  static const _ch = MethodChannel('vedant/accessibility');

  static const _names = {
    'vedant', 'jarvis', 'friday', 'meera', 'वेदांत', 'जार्विस', 'मीरा',
  };
  static const _weatherWords = {
    'mausam', 'mosam', 'weather', 'मौसम', 'temperature', 'tapman', 'taapman',
    'तापमान', 'टेम्परेचर', 'barish', 'baarish', 'बारिश', 'बरसात',
  };
  // Vakya sirf inhi shabdon se bana ho tabhi "yahan ka mausam" maano.
  // Sheher ka naam ho to AI samajhta hai.
  static const _filler = {
    'aaj', 'आज', 'kal', 'कल', 'abhi', 'अभी', 'ka', 'का', 'ki', 'की', 'ke',
    'के', 'kya', 'क्या', 'kaisa', 'कैसा', 'kaisi', 'कैसी', 'hai', 'है',
    'hain', 'हैं', 'batao', 'बताओ', 'bataiye', 'बताइए', 'sunao', 'सुनाओ',
    'yahan', 'यहां', 'यहाँ', 'mera', 'मेरा', 'mere', 'मेरे', 'me', 'mein',
    'में', 'kitna', 'कितना', 'kitni', 'कितनी', 'hoga', 'होगा', 'hogi', 'होगी',
    'rahega', 'रहेगा', 'rahegi', 'रहेगी', 'hone', 'होने', 'wali', 'वाली',
    'wala', 'वाला', 'kaisaa', 'today', 'tomorrow', 'the', 'is', 'what', 'how',
    'will', 'it', 'rain', 'check', 'karo', 'करो', 'please', 'zara', 'जरा',
    'ज़रा', 'bahar', 'बाहर', 'area', 'jagah', 'जगह', 'update', 'अपडेट',
  };

  static List<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[\s,.!?।]+'))
      .where((w) => w.isNotEmpty && !_names.contains(w))
      .toList();

  /// 'today', 'tomorrow', 'where' ya null.
  static String? match(String text) {
    final w = _words(text);
    if (w.isEmpty || w.length > 9) return null;

    // "main kahan hoon", "meri location batao"
    const me = {'main', 'mai', 'hum', 'मैं', 'हम'};
    const where = {'kahan', 'kaha', 'कहां', 'कहाँ'};
    const am = {'hoon', 'hu', 'hun', 'hain', 'hai', 'हूं', 'हूँ', 'हैं', 'है'};
    const rest = {'abhi', 'अभी', 'batao', 'बताओ', 'par', 'पर', 'is', 'इस', 'waqt', 'वक्त'};
    if (w.any(me.contains) &&
        w.any(where.contains) &&
        w.every((x) =>
            me.contains(x) || where.contains(x) || am.contains(x) || rest.contains(x))) {
      return 'where';
    }
    const location = {'location', 'लोकेशन'};
    const ask = {'meri', 'मेरी', 'batao', 'बताओ', 'kya', 'क्या', 'my'};
    if (w.any(location.contains) &&
        w.any(ask.contains) &&
        w.every((x) =>
            location.contains(x) || ask.contains(x) || am.contains(x) || rest.contains(x))) {
      return 'where';
    }

    if (!w.any(_weatherWords.contains) && !w.contains('rain')) return null;
    if (!w.every((x) => _weatherWords.contains(x) || _filler.contains(x))) {
      return null;
    }
    const tomorrow = {'kal', 'कल', 'tomorrow'};
    return w.any(tomorrow.contains) ? 'tomorrow' : 'today';
  }

  static Future<Map<String, dynamic>?> _native(bool ask) async {
    try {
      return await _ch
          .invokeMapMethod<String, dynamic>('location', {'ask': ask})
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      return null;
    }
  }

  static Future<_Spot?> _saved() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getStringList('spot');
      if (s == null || s.length < 3) return null;
      return _Spot(double.parse(s[0]), double.parse(s[1]), s[2]);
    } catch (_) {
      return null;
    }
  }

  static String _problem(String? status) {
    switch (status) {
      case 'permission':
        return 'Location ki permission dijiye, phir dobara poochiye. Ya sheher ka naam boliye.';
      case 'off':
        return 'Phone ki location band hai. Use chalu kijiye ya sheher ka naam boliye.';
    }
    return 'Aapki jagah pata nahi chal payi. Sheher ka naam boliye.';
  }

  // (jagah, dikkat); dikkat me pichli jagah se kaam chalate hain
  static Future<(_Spot?, String?)> _here(bool ask) async {
    final r = await _native(ask);
    final lat = (r?['lat'] as num?)?.toDouble();
    final lon = (r?['lon'] as num?)?.toDouble();
    if (r?['status'] == 'ok' && lat != null && lon != null) {
      final name = '${r?['name'] ?? ''}'.trim();
      try {
        final p = await SharedPreferences.getInstance();
        await p.setStringList('spot', ['$lat', '$lon', name]);
      } catch (_) {}
      return (_Spot(lat, lon, name), null);
    }
    final status = r?['status'] as String?;
    // permission hatayi gayi ho to purani jagah istemal na karo
    if (status != 'permission') {
      final last = await _saved();
      if (last != null) return (last, null);
    }
    return (null, _problem(status));
  }

  static Future<Map<String, dynamic>?> _get(Uri uri) async {
    try {
      final r = await http.get(uri).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<_Spot?> _city(String city) async {
    final m = await _get(Uri.https('geocoding-api.open-meteo.com', '/v1/search',
        {'name': city, 'count': '1', 'language': 'en', 'format': 'json'}));
    final list = m?['results'];
    if (list is! List || list.isEmpty) return null;
    final c = list.first;
    final lat = (c['latitude'] as num?)?.toDouble();
    final lon = (c['longitude'] as num?)?.toDouble();
    if (lat == null || lon == null) return null;
    return _Spot(lat, lon, '${c['name'] ?? city}');
  }

  static String sky(int code) {
    if (code == 0) return 'aasman saaf hai';
    if (code <= 2) return 'halke baadal hain';
    if (code == 3) return 'baadal chhaye hain';
    if (code <= 48) return 'dhundh hai';
    if (code <= 57) return 'boonda-baandi hai';
    if (code <= 67) return 'baarish hai';
    if (code <= 77) return 'barf gir rahi hai';
    if (code <= 82) return 'tez bauchharein hain';
    if (code <= 86) return 'barf gir rahi hai';
    return 'aandhi-toofan hai';
  }

  static int? _round(dynamic v) => v is num ? v.round() : null;

  static dynamic _day(Map? daily, String key, int i) {
    final list = daily?[key];
    return list is List && list.length > i ? list[i] : null;
  }

  static Future<String?> _forecast(_Spot s, bool tomorrow) async {
    final m = await _get(Uri.https('api.open-meteo.com', '/v1/forecast', {
      // do decimal (lagbhag 1 km) kaafi hai; poori sahi jagah bhejne ki zaroorat nahi
      'latitude': s.lat.toStringAsFixed(2),
      'longitude': s.lon.toStringAsFixed(2),
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,weather_code',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '2',
    }));
    if (m == null) return null;
    final now = m['current'] as Map?;
    final daily = m['daily'] as Map?;
    final i = tomorrow ? 1 : 0;
    final max = _round(_day(daily, 'temperature_2m_max', i));
    final min = _round(_day(daily, 'temperature_2m_min', i));
    final rain = _round(_day(daily, 'precipitation_probability_max', i));
    if (max == null || min == null) return null;
    final place = s.name.isEmpty ? 'Aapke yahan' : '${s.name} me';
    final rainPart = rain == null ? '' : ' Baarish ka chance $rain percent.';
    final advice =
        rain != null && rain >= 50 ? ' Chhata saath rakhiye.' : '';
    if (tomorrow) {
      final code = _round(_day(daily, 'weather_code', 1)) ?? 0;
      return 'Open-Meteo ke mutabik $place kal ${sky(code)}. Zyada se zyada $max aur kam se kam $min degree.$rainPart$advice';
    }
    final temp = _round(now?['temperature_2m']);
    if (temp == null) return null;
    final feels = _round(now?['apparent_temperature']);
    final wet = _round(now?['relative_humidity_2m']);
    final code = _round(now?['weather_code']) ?? 0;
    return 'Open-Meteo ke mutabik $place abhi $temp degree hai, ${sky(code)}.'
        '${feels == null || (feels - temp).abs() < 2 ? '' : ' Mehsoos $feels degree hota hai.'}'
        '${wet == null ? '' : ' Nami $wet percent.'}'
        ' Aaj $min se $max degree tak.$rainPart$advice';
  }

  /// Bolne layak mausam. [city] khaali ho to jahan phone hai wahan ka.
  static Future<String> report(
      {String city = '', bool tomorrow = false, bool ask = true}) async {
    _Spot? spot;
    if (city.trim().isEmpty) {
      final (found, problem) = await _here(ask);
      if (found == null) return problem!;
      spot = found;
    } else {
      spot = await _city(city.trim());
      if (spot == null) {
        return '$city ki jagah nahi mili, ya internet nahi chal raha.';
      }
    }
    return await _forecast(spot, tomorrow) ??
        'Mausam abhi nahi mil paya. Internet check karke dobara poochiye.';
  }

  static Future<String> read(String city) => report(city: city);

  static Future<String> where() async {
    final r = await _native(true);
    if (r?['status'] != 'ok') return _problem(r?['status'] as String?);
    final name = '${r?['name'] ?? ''}'.trim();
    if (name.isNotEmpty) return 'Aap abhi $name ke aas-paas hain.';
    final lat = (r?['lat'] as num).toDouble().toStringAsFixed(2);
    final lon = (r?['lon'] as num).toDouble().toStringAsFixed(2);
    return 'Jagah ka naam nahi mila. Latitude $lat, longitude $lon.';
  }

  /// Good morning ke liye: permission pehle se ho tabhi, warna chup.
  static Future<String> brief() async {
    try {
      final (spot, _) = await _here(false);
      if (spot == null) return '';
      return await _forecast(spot, false)
              .timeout(const Duration(seconds: 8)) ??
          '';
    } catch (_) {
      return '';
    }
  }
}

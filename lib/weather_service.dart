// lib/weather_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Weather {
  final String city;
  final double temp;
  final String description;

  Weather({required this.city, required this.temp, required this.description});

  factory Weather.fromJson(Map<String, dynamic> json, String city) {
    final main = json['main'];
    final weatherList = json['weather'] as List<dynamic>;
    final desc = (weatherList.isNotEmpty) ? weatherList[0]['description'] as String : '';
    return Weather(
      city: city,
      temp: (main['temp'] as num).toDouble(),
      description: desc,
    );
  }
}

class WeatherService {
  final http.Client client;
  final String apiKey;
  final _cache = <String, Map<String, dynamic>>{}; // cache sencilla

  WeatherService({required this.apiKey, http.Client? client})
      : client = client ?? http.Client();

  void dispose() {
    client.close();
  }

  Future<Weather> fetchWeather(String city) async {
    final sanitizedCity = _sanitizeCity(city);
    if (sanitizedCity.isEmpty) {
      throw ArgumentError('Ciudad inválida');
    }

    // Cache de 5 minutos
    final cacheEntry = _cache[sanitizedCity.toLowerCase()];
    if (cacheEntry != null) {
      final age = DateTime.now().difference(cacheEntry['ts'] as DateTime);
      if (age.inMinutes < 5) {
        return cacheEntry['data'] as Weather;
      }
    }

    final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'q': sanitizedCity,
      'appid': apiKey,
      'units': 'metric',
      'lang': 'es'
    });

    final maxRetries = 3;
    var attempt = 0;

    while (true) {
      attempt++;
      try {
        final resp = await client.get(uri).timeout(const Duration(seconds: 8));

        if (resp.statusCode == 200) {
          final jsonMap = json.decode(resp.body) as Map<String, dynamic>;
          final weather = Weather.fromJson(jsonMap, sanitizedCity);
          _cache[sanitizedCity.toLowerCase()] = {
            'data': weather,
            'ts': DateTime.now()
          };
          return weather;
        } else if (resp.statusCode == 404) {
          throw Exception('Ciudad no encontrada (404).');
        } else if (resp.statusCode == 429) {
          if (attempt >= maxRetries) {
            throw Exception('Límite de peticiones alcanzado. Intenta más tarde.');
          }
          await Future.delayed(Duration(seconds: 2 * attempt));
        } else {
          throw Exception('Error en la respuesta: ${resp.statusCode}');
        }
      } on TimeoutException {
        if (attempt >= maxRetries) rethrow;
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      } on http.ClientException {
        if (attempt >= maxRetries) rethrow;
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
  }

  String _sanitizeCity(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ \-]'), '');
    return cleaned.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

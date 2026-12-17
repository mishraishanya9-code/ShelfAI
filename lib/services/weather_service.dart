
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherData {
  final double temperature;
  final int humidity;

  WeatherData({
    required this.temperature,
    required this.humidity,
  });
}

class WeatherService {
  static Future<WeatherData> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude'
      '&longitude=$longitude'
      '&current=temperature_2m,relative_humidity_2m',
    );

    try {
      final response = await http.get(url).timeout(
        const Duration(seconds: 15),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Weather API error: ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic> ||
          data['current'] is! Map<String, dynamic>) {
        throw const FormatException('Invalid weather data');
      }

      final current = data['current'];

      final temperature = current['temperature_2m'];
      final humidity = current['relative_humidity_2m'];

      if (temperature is! num || humidity is! num) {
        throw const FormatException('Missing weather values');
      }

      return WeatherData(
        temperature: temperature.toDouble(),
        humidity: humidity.toInt(),
      );

    } on TimeoutException {
      throw Exception('Weather request timed out. Try again.');

    } on FormatException {
      throw Exception('Invalid weather data received.');

    } on http.ClientException {
      throw Exception('Unable to connect to weather service.');
    }
  }
}


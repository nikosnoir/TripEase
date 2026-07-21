import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class TravelInfoService {
  // Ideally, get a free key from https://openweathermap.org/
  static const String _weatherApiKey = 'YOUR_WEATHER_API_KEY';

  static Future<Map<String, dynamic>> getDestinationInsights(String destination, DateTime tripDate) async {
    final cityName = destination.split(',')[0].trim();
    
    // 1. Fetch Weather (Current or Forecast)
    // Note: Free OpenWeatherMap usually gives current or 5-day forecast.
    // We'll fetch current weather as a proxy for the region's current climate.
    Map<String, dynamic>? weatherData;
    if (_weatherApiKey != 'YOUR_WEATHER_API_KEY') {
      try {
        final weatherUrl = Uri.parse('https://api.openweathermap.org/data/2.5/weather?q=$cityName&units=metric&appid=$_weatherApiKey');
        final response = await http.get(weatherUrl);
        if (response.statusCode == 200) {
          weatherData = json.decode(response.body);
        }
      } catch (e) {
        debugPrint("Weather Error: $e");
      }
    }

    // 2. Seasonal Insight Logic (Rule-based for now)
    final month = tripDate.month;
    String seasonalAdvice = _getSeasonalAdvice(cityName, month);
    String suitability = _getSuitability(cityName, month, weatherData);

    return {
      'temp': weatherData?['main']?['temp'],
      'condition': weatherData?['weather']?[0]?['description'],
      'advice': seasonalAdvice,
      'suitability': suitability,
    };
  }

  static String _getSeasonalAdvice(String city, int month) {
    // Simple logic for popular destinations
    if (month >= 3 && month <= 5) return "Spring season! Perfect for outdoor sightseeing and flower festivals.";
    if (month >= 6 && month <= 8) return "Summer peak! Great for beaches, but expect crowds and higher temperatures.";
    if (month >= 9 && month <= 11) return "Autumn/Fall. Beautiful foliage and pleasant weather for city walks.";
    return "Winter season. Good for museums and indoor activities. Check for snow festivals!";
  }

  static String _getSuitability(String city, int month, Map<String, dynamic>? weather) {
    // High level suitability check
    if (weather != null) {
      final condition = weather['weather']?[0]?['main']?.toString().toLowerCase() ?? '';
      if (condition.contains('storm') || condition.contains('extreme')) {
        return "Caution: Weather warnings in the area.";
      }
    }
    
    // Regional climate generalizations
    if (city.contains("Bangkok") || city.contains("Phuket") || city.contains("Bali")) {
      if (month >= 6 && month <= 10) return "Monsoon season. Carry an umbrella, but tropical rains usually pass quickly.";
    }
    
    return "Great time to visit! Destination is currently in a favorable travel window.";
  }
}

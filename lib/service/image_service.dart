import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ImageService {
  // Use a public Unsplash source or a placeholder service if no API key is provided.
  // Ideally, the user should provide their own Unsplash Access Key.
  static const String _unsplashAccessKey = 'YOUR_UNSPLASH_ACCESS_KEY'; 

  static Future<String?> fetchDestinationImage(String destination) async {
    try {
      // Clean the destination string (e.g., "London, UK" -> "London")
      final cityName = destination.split(',')[0].trim();
      final query = "$cityName landmark architecture"; // Added architecture for better results
      
      if (_unsplashAccessKey == 'YOUR_UNSPLASH_ACCESS_KEY') {
        // Fallback to a public image service if no key is provided.
        // We use specific keywords to ensure we get iconic landmarks.
        return 'https://loremflickr.com/800/600/$cityName,landmark,architecture/all';
      }

      final url = Uri.parse('https://api.unsplash.com/search/photos?query=$query&orientation=landscape&per_page=1&client_id=$_unsplashAccessKey');
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          return data['results'][0]['urls']['regular'];
        }
      } else {
        debugPrint("ImageService Error: ${response.statusCode} ${response.body}");
      }
    } catch (e) {
      debugPrint("ImageService Exception: $e");
    }
    return null;
  }
}

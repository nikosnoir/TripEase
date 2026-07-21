import 'dart:convert';
import 'package:http/http.dart' as http;

class MLService {

  static Future<int?> predictCluster({
    required double budget,
    required int days,
    required int activityLevel,
  }) async {

    final url = Uri.parse(
      'http://10.0.2.2:5000/predict',
    );

    try {
      // Convert MYR to EUR because the ML model was trained on Euro dataset
      // Average conversion: 1 EUR = 4.75 MYR
      final double budgetInEuro = budget / 4.75;

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'budget': budgetInEuro,
          'days': days,
          'activity_level': activityLevel,
        }),
      ).timeout(const Duration(seconds: 3)); // Add timeout so it doesn't hang

      if (response.statusCode == 200) {

        final data = jsonDecode(response.body);

        return data['cluster'];
      }

    } catch (e) {
      print(e);
    }

    return null;
  }
}
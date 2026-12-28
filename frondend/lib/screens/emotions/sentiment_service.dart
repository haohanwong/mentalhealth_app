import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/screens/emotions/sentiment_model.dart';
import 'package:frondend/config.dart';

class SentimentService {

  static String get baseUrl => AppConfig.baseUrl;

  static Future<MoodSummaryResponse> getDailyMoodSummary({int days = 14}) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');
      final token = await user.getIdToken();

      final response = await http.get(
        Uri.parse('$baseUrl/mood/daily-summary?days=$days'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return MoodSummaryResponse.fromJson(responseData);
      } else {
        throw Exception('Failed to load mood summary: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  static Future<int> getUserStreak() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return 0;
      final token = await user.getIdToken();

      final response = await http.get(
        Uri.parse('$baseUrl/mood/streak'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['streak'] ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  static Future<SentimentAnalysisResponse> analyzeSentiment(List<DiaryEntry> entries) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze-sentiment'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'diary_entries': entries.map((entry) => entry.toJson()).toList(),
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return SentimentAnalysisResponse.fromJson(responseData);
      } else {
        throw Exception('Analysis failed: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  static Future<bool> checkBackendHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

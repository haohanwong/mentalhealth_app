import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:frondend/config.dart';

class AuthService {
  static String get baseUrl => AppConfig.baseUrl;

  static Future<void> deleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final token = await user.getIdToken();

    // 1. Delete from PostgreSQL
    final response = await http.delete(
      Uri.parse('$baseUrl/users/me'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete backend data: ${response.body}');
    }

    // 2. Delete from Firebase
    await user.delete();
  }
}

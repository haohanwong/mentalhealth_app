import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:frondend/config.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static final String baseUrl = AppConfig.baseUrl;
  static const Duration _timeout = Duration(seconds: 60);

  /// Gets auth headers. [forceRefresh] forces Firebase to issue a fresh token
  /// (useful after a 401 response to avoid silent auth failures).
  static Future<Map<String, String>> _getHeaders({bool forceRefresh = false}) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken(forceRefresh);
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- User Sync ---
  static Future<void> syncUser(String uid, String email, String? name) async {
    final url = Uri.parse('$baseUrl/users');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'firebase_uid': uid,
        'email': email,
        'name': name,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to sync user: ${response.statusCode}');
    }
  }

  static String? getFullUrl(String? path) {
    if (path == null) return null;
    if (path.startsWith('http')) return path;
    return '$baseUrl$path';
  }

  static Future<String> uploadAvatar(File imageFile) async {
    final url = Uri.parse('$baseUrl/users/me/avatar');
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    
    var request = http.MultipartRequest('POST', url);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    
    request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));
    
    final response = await request.send().timeout(_timeout);
    final responseBody = await response.stream.bytesToString();
    
    if (response.statusCode == 200) {
      final data = jsonDecode(responseBody);
      return data['photoURL'];
    } else {
      throw Exception('Failed to upload avatar: $responseBody');
    }
  }

  // --- Diary Operations ---
  static Future<List<Map<String, dynamic>>> getDiaries(String uid) async {
    final url = Uri.parse('$baseUrl/diaries');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load diaries: ${response.statusCode}');
  }

  static Future<Map<String, dynamic>> createDiary(String uid, Map<String, dynamic> diaryData) async {
    final url = Uri.parse('$baseUrl/diaries');
    
    // Convert DateTime to ISO string for Pydantic
    final data = Map<String, dynamic>.from(diaryData);
    if (data['date'] is DateTime) {
      data['date'] = (data['date'] as DateTime).toIso8601String();
    }

    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(_timeout);
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to create diary: ${response.body}');
  }

  static Future<Map<String, dynamic>> updateDiary(int diaryId, String uid, Map<String, dynamic> diaryData) async {
    final url = Uri.parse('$baseUrl/diaries/$diaryId');
    
    final data = Map<String, dynamic>.from(diaryData);
    if (data['date'] is DateTime) {
      data['date'] = (data['date'] as DateTime).toIso8601String();
    }

    final response = await http.put(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(_timeout);
    
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to update diary: ${response.body}');
  }

  static Future<void> deleteDiary(int diaryId, String uid) async {
    final url = Uri.parse('$baseUrl/diaries/$diaryId');
    final response = await http.delete(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete diary: ${response.body}');
    }
  }

  // --- Chat Operations ---

  /// Creates a brand-new empty chat session on the backend and returns its ID.
  static Future<int> createChatSession() async {
    final url = Uri.parse('$baseUrl/chat/sessions');
    final response = await http.post(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['id'] as int;
    }
    throw Exception('Failed to create chat session: ${response.statusCode}');
  }

  static Future<void> saveChatMessage({
    required String sender,
    required String text,
    required DateTime timestamp,
    required int sessionId,
    bool isWelcome = false,
    bool isError = false,
  }) async {
    final url = Uri.parse('$baseUrl/chat/save?session_id=$sessionId');

    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'sender': sender,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'is_welcome': isWelcome,
        'is_error': isError,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to save chat message: ${response.statusCode}');
    }
  }

  static Future<List<Map<String, dynamic>>> getChatHistory(int sessionId, {int offset = 0, int limit = 30}) async {
    final url = Uri.parse('$baseUrl/chat/history?session_id=$sessionId&offset=$offset&limit=$limit');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load chat history: ${response.statusCode}');
  }

  // Get all chat sessions for the current user
  static Future<List<Map<String, dynamic>>> getChatSessions() async {
    final url = Uri.parse('$baseUrl/chat/sessions');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load chat sessions: ${response.statusCode}');
  }

  // Delete chat session
  static Future<void> deleteChatSession(int sessionId) async {
    final url = Uri.parse('$baseUrl/chat/sessions/$sessionId');
    final response = await http.delete(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete chat session: ${response.body}');
    }
  }

  // Get messages for a specific session
  static Future<List<Map<String, dynamic>>> getSessionMessages(int sessionId) async {
    final url = Uri.parse('$baseUrl/chat/messages/$sessionId');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);
    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load session messages: ${response.statusCode}');
  }

  // --- Assessment Operations ---
  static Future<Map<String, dynamic>> submitWHO5(int score, List<int> answers) async {
    final url = Uri.parse('$baseUrl/assessments/who5');
    final response = await http.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode({
        'score': score,
        'answers': answers,
      }),
    ).timeout(_timeout);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to submit assessment: ${response.body}');
  }

  static Future<Map<String, dynamic>?> getLatestWHO5() async {
    final url = Uri.parse('$baseUrl/assessments/who5/latest');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);

    if (response.statusCode == 200) {
      final body = response.body;
      if (body == 'null' || body.isEmpty) return null;
      return jsonDecode(body);
    }
    throw Exception('Failed to get latest assessment: ${response.statusCode}');
  }

  static Future<List<Map<String, dynamic>>> getWHO5History() async {
    final url = Uri.parse('$baseUrl/assessments/who5/history');
    final response = await http.get(url, headers: await _getHeaders()).timeout(_timeout);

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Failed to load assessment history: ${response.statusCode}');
  }
}

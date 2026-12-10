import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class PatientApi {
  PatientApi._();

  static final PatientApi instance = PatientApi._();
  static const String _configuredBaseUrl = String.fromEnvironment(
    'REHAB_API_URL',
  );
  static final String baseUrl = _configuredBaseUrl.isNotEmpty
      ? _configuredBaseUrl
      : kIsWeb
          ? 'http://localhost:8000/api'
          : 'http://10.0.2.2:8000/api';
  static String? _accessToken;

  void setAccessToken(String? token) => _accessToken = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  static String normalizePatientCode(String value) => value
      .trim()
      .replaceFirst(RegExp(r'[\s.,،؛:]+$'), '')
      .toUpperCase();

  Future<Map<String, dynamic>> registerAccount({required String patientCode, required String email, required String password}) =>
      _post('/patient-auth/register', {'patientCode': normalizePatientCode(patientCode), 'email': email.trim(), 'password': password});

  Future<Map<String, dynamic>> verifyEmail({required String email, required String code}) =>
      _post('/patient-auth/verify-email', {'email': email.trim(), 'code': code.trim()});

  Future<Map<String, dynamic>> resendVerification(String email) =>
      _post('/patient-auth/resend-verification', {'email': email.trim()});

  Future<Map<String, dynamic>> login({required String email, required String password}) =>
      _post('/patient-auth/login', {'email': email.trim(), 'password': password});

  Future<Map<String, dynamic>> requestPasswordReset(String email) =>
      _post('/patient-auth/password-reset/request', {'email': email.trim()});

  Future<Map<String, dynamic>> resetPassword({required String email, required String code, required String newPassword}) =>
      _post('/patient-auth/password-reset/confirm', {'email': email.trim(), 'code': code.trim(), 'newPassword': newPassword});

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final response = await http
        .post(Uri.parse('$baseUrl$path'), headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    return _decode(response);
  }

  Future<void> logout() async {
    try {
      await _post('/patient-auth/logout', const {});
    } finally {
      _accessToken = null;
    }
  }

  Future<Map<String, dynamic>> getHome(String patientCode) async {
    final response = await http
        .get(Uri.parse('$baseUrl/therapist/patient-app/${Uri.encodeComponent(normalizePatientCode(patientCode))}/home'), headers: _headers)
        .timeout(const Duration(seconds: 8));
    return _decode(response);
  }

  Future<List<Map<String, dynamic>>> getTherapistPatients() async {
    final response = await http.get(Uri.parse('$baseUrl/therapist/patients'), headers: _headers).timeout(const Duration(seconds: 10));
    return List<Map<String, dynamic>>.from(_decode(response)['items'] as List);
  }

  Future<List<Map<String, dynamic>>> getTherapistSessions() async {
    final response = await http.get(Uri.parse('$baseUrl/therapist/sessions'), headers: _headers).timeout(const Duration(seconds: 10));
    return List<Map<String, dynamic>>.from(_decode(response)['items'] as List);
  }

  Future<Map<String, dynamic>> createTherapistSession({required int patientId, required DateTime scheduledAt, String type = 'جلسة متابعة', int durationMinutes = 30}) =>
      _post('/therapist/sessions', {'patientId': patientId, 'type': type, 'scheduledAt': scheduledAt.toUtc().toIso8601String(), 'durationMinutes': durationMinutes});

  Future<List<Map<String, dynamic>>> getPatientNotifications() async {
    final response = await http.get(Uri.parse('$baseUrl/therapist/patient-app/notifications'), headers: _headers).timeout(const Duration(seconds: 8));
    return List<Map<String, dynamic>>.from(_decode(response)['items'] as List);
  }

  Future<void> markPatientNotificationsRead() async {
    final response = await http
        .patch(
          Uri.parse('$baseUrl/therapist/patient-app/notifications/read-all'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 8));
    _decode(response);
  }

  Future<Map<String, dynamic>> submitAssessment({required String patientCode, required Map<String, int> scores}) async {
    final response = await http
        .post(Uri.parse('$baseUrl/therapist/patient-app/initial-assessment'), headers: _headers,
            body: jsonEncode({'patientCode': normalizePatientCode(patientCode), 'domainScores': scores, 'durationMinutes': 2}))
        .timeout(const Duration(seconds: 8));
    return _decode(response);
  }

  Future<Map<String, dynamic>> submitExerciseResult({required String patientCode, required String exerciseSlug,
      required String domain, required int level, required int score, required double durationSeconds,
      double? responseTimeMs}) async {
    final response = await http
        .post(Uri.parse('$baseUrl/therapist/patient-app/results'), headers: _headers,
            body: jsonEncode({'resultKey': '${normalizePatientCode(patientCode)}_${DateTime.now().microsecondsSinceEpoch}',
              'patientCode': normalizePatientCode(patientCode), 'exerciseSlug': exerciseSlug, 'domain': domain,
              'level': level, 'score': score, 'durationSeconds': durationSeconds,
              'responseTimeMs': responseTimeMs, 'completedAt': DateTime.now().toUtc().toIso8601String()}))
        .timeout(const Duration(seconds: 8));
    return _decode(response);
  }

  Future<Map<String, dynamic>> sendContactRequest({required String patientCode, required String kind, required String message}) async {
    final response = await http
        .post(Uri.parse('$baseUrl/therapist/patient-app/contact'), headers: _headers,
            body: jsonEncode({'patientCode': normalizePatientCode(patientCode), 'kind': kind, 'message': message}))
        .timeout(const Duration(seconds: 8));
    return _decode(response);
  }

  Future<Map<String, dynamic>> updatePatientProfile({required String patientCode, required Map<String, dynamic> profile}) async {
    final response = await http
        .put(Uri.parse('$baseUrl/therapist/patient-app/${Uri.encodeComponent(normalizePatientCode(patientCode))}/profile'),
            headers: _headers, body: jsonEncode(profile))
        .timeout(const Duration(seconds: 8));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final data = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data is Map ? data['detail'] ?? 'تعذر الاتصال بالخادم' : 'تعذر الاتصال بالخادم');
    }
    return Map<String, dynamic>.from(data as Map);
  }
}

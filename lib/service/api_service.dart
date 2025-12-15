import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl =
      "http://localhost/siks_backend/auth";
  // atau "http://127.0.0.1/siks_backend/auth"

  // LOGIN
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final response = await http.post(
      Uri.parse("$baseUrl/login.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Server error ${response.statusCode}");
    }

    return jsonDecode(response.body);
  }

  // REGISTER
  static Future<Map<String, dynamic>> register({
    required String nama,
    required String nik,
    required String gender,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/register.php"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "nama": nama,
        "nik": nik,
        "gender": gender,
        "email": email,
        "password": password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception("Server error ${response.statusCode}");
    }

    return jsonDecode(response.body);
  }
}

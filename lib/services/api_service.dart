import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // REEMPLAZAR CON TU URL DE RENDER.COM
  static const String _baseUrl = 'https://fis-rz-aprx-api.onrender.com/api/evaluar';

  Future<Map<String, dynamic>> evaluarSesion(Map<String, dynamic> payload) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Fallo de conexión con el motor difuso: $e');
    }
  }
}
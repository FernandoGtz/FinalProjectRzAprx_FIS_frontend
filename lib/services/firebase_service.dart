import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ID dinámico para permitir pruebas multiusuario
  static String currentUserId = "usuario_01";

  // 1. Carga la rutina ordenada por ID
  Future<List<Map<String, dynamic>>> obtenerRutina(String idRutina) async {
    final doc = await _db.collection('rutinas_base').doc(idRutina).get();
    if (!doc.exists) throw Exception("Rutina no encontrada");

    final data = doc.data() as Map<String, dynamic>;
    List<Map<String, dynamic>> rutinaParseada = data.entries
        .map(
          (e) => {
            "id_ejercicio": e.key,
            "nombre": e.value[0],
            "musculo": e.value[1],
            "tier": e.value[2],
          },
        )
        .toList();

    rutinaParseada.sort(
      (a, b) => a['id_ejercicio'].compareTo(b['id_ejercicio']),
    );
    return rutinaParseada;
  }

  // 2. Obtiene el último peso y reps registrados para referencia
  Future<List<Map<String, dynamic>>> obtenerUltimoHistorico(
    String idRutina,
  ) async {
    final snapshot = await _db
        .collection('usuarios/$currentUserId/sesiones')
        .where('id_rutina', isEqualTo: idRutina)
        .orderBy('fecha', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return [];
    final data = snapshot.docs.first.data();
    return List<Map<String, dynamic>>.from(data['ejercicios'] ?? []);
  }

  // 3. Guarda la sesión fusionando cálculos de la API con los inputs del usuario
  Future<void> guardarResultadoSesion(
    Map<String, dynamic> apiResponse,
    List<Map<String, dynamic>> inputsActuales,
    String idRutina,
  ) async {
    List<Map<String, dynamic>> ejerciciosParaGuardar = [];

    for (var detalle in apiResponse['detalle_ejercicios']) {
      final input = inputsActuales.firstWhere(
        (i) => i['id_ejercicio'] == detalle['id_ejercicio'],
        orElse: () => {},
      );

      ejerciciosParaGuardar.add({
        ...detalle,
        'peso': input['peso'],
        'reps': input['reps'],
      });
    }

    await _db.collection('usuarios/$currentUserId/sesiones').add({
      "fecha": FieldValue.serverTimestamp(),
      "id_rutina": idRutina,
      "calificacion_final": apiResponse['calificacion_final'],
      "ejercicios": ejerciciosParaGuardar,
    });
  }

  // 4. Métodos para Estadísticas
  Future<List<Map<String, dynamic>>> obtenerHistorialCompleto() async {
    final snapshot = await _db
        .collection('usuarios/$currentUserId/sesiones')
        .orderBy('fecha', descending: false)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        "fecha": (data['fecha'] as Timestamp).toDate(),
        "ics": (data['calificacion_final'] ?? 0.0).toDouble(),
      };
    }).toList();
  }

  Future<Map<String, double>> obtenerPromediosPorMusculo() async {
    final snapshot = await _db
        .collection('usuarios/$currentUserId/sesiones')
        .get();
    Map<String, List<double>> sumas = {};

    for (var doc in snapshot.docs) {
      final List<dynamic> ejercicios = doc.data()['ejercicios'] ?? [];
      for (var ej in ejercicios) {
        String m = ej['musculo'] ?? 'Otros';
        double s = (ej['ics_score'] ?? 0.0).toDouble();
        sumas.putIfAbsent(m, () => []).add(s);
      }
    }
    return sumas.map(
      (m, l) => MapEntry(m, l.reduce((a, b) => a + b) / l.length),
    );
  }

  Future<String?> obtenerUltimaRutinaUtilizada() async {
    final snapshot = await _db
        .collection('usuarios/$currentUserId/sesiones')
        .orderBy('fecha', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    // Extraemos el campo id_rutina del documento de la sesión
    return snapshot.docs.first.data()['id_rutina'] as String?;
  }
}

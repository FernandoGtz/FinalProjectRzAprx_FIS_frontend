import 'package:flutter/material.dart';

class ResultadosScreen extends StatelessWidget {
  final Map<String, dynamic> apiResponse;
  final List<Map<String, dynamic>> rutinaBase;

  const ResultadosScreen({
    super.key,
    required this.apiResponse,
    required this.rutinaBase,
  });

  // Determina la etiqueta de estado basada en el score
  String _obtenerEstado(double score) {
    if (score >= 80) return "Excelente";
    if (score >= 60) return "Muy Productivo";
    if (score >= 40) return "Productivo";
    return "Ajuste Necesario";
  }

  // Determina el color del estado según el rendimiento
  Color _obtenerColorEstado(double score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.blue;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    // Extracción segura de datos del JSON de respuesta de FastAPI
    final double calificacionFinal = (apiResponse['calificacion_final'] ?? 0.0)
        .toDouble();
    final Map<String, dynamic> musculos =
        apiResponse['calificaciones_por_musculo'] ?? {};
    final List<dynamic> ejercicios = apiResponse['detalle_ejercicios'] ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          "Resultados de la Sesión",
          style: TextStyle(color: Colors.black87),
        ),
        backgroundColor: const Color(
          0xFFD1C4E9,
        ), // Tono lila suave de tu mockup
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SECCIÓN 1: Tarjeta Principal de Calificación
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: const Color(
                    0xFFE5D1B8,
                  ), // Color beige/tan de la imagen
                ),
                child: Column(
                  children: [
                    const Text(
                      "Calificación Final de la Sesión",
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      calificacionFinal.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 80,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _obtenerEstado(calificacionFinal),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _obtenerColorEstado(calificacionFinal),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // SECCIÓN 2: Desglose por Músculo
            const Text(
              "Por músculo",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: musculos.entries.map((entry) {
                  return ListTile(
                    title: Text(
                      entry.key[0].toUpperCase() + entry.key.substring(1),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        entry.value.toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // SECCIÓN 3: Detalle Individual por Ejercicio
            const Text(
              "Detalle por ejercicio",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ListView.builder(
              shrinkWrap:
                  true, // Crucial para funcionar dentro de SingleChildScrollView
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ejercicios.length,
              itemBuilder: (context, index) {
                final ej = ejercicios[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                ej['nombre'] ?? "Ejercicio",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                ej['musculo'] ?? "",
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Tier ${ej['tier']} • Δ1RM: ${ej['delta_1rm']}%",
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        const Divider(height: 30),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildMetricItem(
                              "RM Score",
                              ej['rm_score'],
                              Colors.redAccent,
                            ),
                            _buildMetricItem(
                              "CE Score",
                              ej['ce_score'],
                              Colors.green,
                            ),
                            _buildMetricItem(
                              "ICS Score",
                              ej['ics_score'],
                              Colors.orange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Widget auxiliar para las columnas de métricas de la tarjeta de ejercicio
  Widget _buildMetricItem(String label, dynamic value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 6),
        Text(
          (value ?? 0.0).toStringAsFixed(1),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import 'package:intl/intl.dart'; // Asegúrate de tener intl en pubspec.yaml

class EstadisticasScreen extends StatelessWidget {
  const EstadisticasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Análisis de Progreso")),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: FirebaseService().obtenerHistorialCompleto(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text("Aún no hay sesiones registradas."),
            );
          }

          final historial = snapshot.data!;

          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  "Evolución del ICS (Índice de Calidad de Sesión)",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              // Gráfico de Barras Simple
              Container(
                height: 200,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: historial.map((sesion) {
                    double altura =
                        (sesion['ics'] / 100) * 150; // Normalizar a 150px máx
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          sesion['ics'].toStringAsFixed(0),
                          style: const TextStyle(fontSize: 10),
                        ),
                        Container(
                          width: 30,
                          height: altura > 0 ? altura : 5,
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          DateFormat('dd/MM').format(sesion['fecha']),
                          style: const TextStyle(fontSize: 8),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
              const Divider(height: 40),
              Expanded(
                child: ListView.builder(
                  itemCount: historial.reversed.length,
                  itemBuilder: (context, index) {
                    final sesion = historial.reversed.toList()[index];
                    return ListTile(
                      leading: const Icon(Icons.history, color: Colors.grey),
                      title: Text(
                        "Sesión: ${DateFormat('dd MMMM yyyy').format(sesion['fecha'])}",
                      ),
                      trailing: Text(
                        sesion['ics'].toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class LineChartPainter extends CustomPainter {
  final List<double> scores;
  LineChartPainter(this.scores);

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.length < 2) return;

    final paint = Paint()
      ..color = Colors.deepPurple
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    double dx = size.width / (scores.length - 1);

    for (int i = 0; i < scores.length; i++) {
      double x = i * dx;
      double y = size.height - (scores[i] / 100 * size.height);
      if (i == 0)
        path.moveTo(x, y);
      else
        path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

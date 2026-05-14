import 'package:flutter/material.dart';
import '../services/firebase_service.dart';

class RutinaScreen extends StatefulWidget {
  const RutinaScreen({super.key});

  @override
  State<RutinaScreen> createState() => _RutinaScreenState();
}

class _RutinaScreenState extends State<RutinaScreen> {
  final FirebaseService _fbService = FirebaseService();

  bool _isLoading = true;
  String _idRutinaActual = "";
  List<Map<String, dynamic>> _ejercicios = [];

  @override
  void initState() {
    super.initState();
    _cargarRutinaDinamica();
  }

  Future<void> _cargarRutinaDinamica() async {
    try {
      // 1. Buscamos el ID de la última rutina en el historial del usuario
      String? idDescubierto = await _fbService.obtenerUltimaRutinaUtilizada();

      // 2. Fallback por si es un usuario nuevo
      idDescubierto ??= 'rutina_hipertrofia_01';

      // 3. Obtenemos los ejercicios de esa rutina específica
      final lista = await _fbService.obtenerRutina(idDescubierto);

      if (!mounted) return;

      setState(() {
        _idRutinaActual = idDescubierto!;
        _ejercicios = lista;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error al cargar rutina: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Mi Rutina Actual",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (!_isLoading)
              Text(
                _idRutinaActual.replaceAll('_', ' ').toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  color:
                      Colors.black54, // O Colors.white70 si tu AppBar es oscuro
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _ejercicios.isEmpty
          ? const Center(child: Text("No se encontró una rutina activa."))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _ejercicios.length,
              separatorBuilder: (c, i) => const Divider(),
              itemBuilder: (context, index) {
                final ej = _ejercicios[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.shade100,
                    child: Text(
                      "${index + 1}",
                      style: const TextStyle(
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    ej['nombre'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      "${ej['musculo'].toString().toUpperCase()} • Tier ${ej['tier']}",
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.fitness_center_outlined,
                    color: Colors.deepPurple,
                  ),
                );
              },
            ),
    );
  }
}

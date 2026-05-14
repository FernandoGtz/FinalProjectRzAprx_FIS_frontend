import 'package:fis_rz_aprx_project/screens/estadisticas_screen.dart';
import 'package:fis_rz_aprx_project/screens/rutina_screen.dart';
import 'package:flutter/material.dart';
import 'entrenamiento_screen.dart';
import '../services/firebase_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _userController = TextEditingController(
    text: FirebaseService.currentUserId,
  );

  void _cambiarUsuario() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Configurar Usuario"),
        content: TextField(
          controller: _userController,
          decoration: const InputDecoration(
            labelText: "ID de Usuario (ej: usuario_02)",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                FirebaseService.currentUserId = _userController.text;
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Cargando datos de: ${FirebaseService.currentUserId}",
                  ),
                ),
              );
            },
            child: const Text("GUARDAR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text("Menú de opciones"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: _cambiarUsuario,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fitness_center,
              size: 80,
              color: Colors.deepPurple,
            ),
            const SizedBox(height: 10),
            Text(
              "Usuario actual: ${FirebaseService.currentUserId}",
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),

            _menuButton(
              context,
              "NUEVO REGISTRO",
              Icons.add_circle_outline,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const EntrenamientoScreen()),
              ),
            ),

            const SizedBox(height: 20),
            _menuButton(
              context,
              "VER MI RUTINA",
              Icons.list_alt,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const RutinaScreen()),
              ),
            ),

            const SizedBox(height: 20),
            _menuButton(
              context,
              "ESTADÍSTICAS",
              Icons.bar_chart,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const EstadisticasScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback? action,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 70,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.deepPurple,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        onPressed: action,
        icon: Icon(icon, size: 28),
        label: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

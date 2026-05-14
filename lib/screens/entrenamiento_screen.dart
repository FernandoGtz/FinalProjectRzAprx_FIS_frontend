import 'package:fis_rz_aprx_project/screens/resultados_screen.dart';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../services/api_service.dart';

class EntrenamientoScreen extends StatefulWidget {
  const EntrenamientoScreen({super.key});

  @override
  State<EntrenamientoScreen> createState() => _EntrenamientoScreenState();
}

class _EntrenamientoScreenState extends State<EntrenamientoScreen> {
  String _idRutinaActual = ""; // Se llenará al cargar
  final FirebaseService _fbService = FirebaseService();
  final ApiService _apiService = ApiService();

  bool _isInitialLoading = true;
  bool _isSending = false;

  List<Map<String, dynamic>> _ejerciciosRutina = [];
  List<Map<String, dynamic>> _historicoPrevio = [];
  final Map<String, Map<String, dynamic>> _borradores = {};

  // NUEVO: Índice para controlar qué ejercicio estamos viendo
  int _indiceActual = 0;

  final TextEditingController _pesoController = TextEditingController();
  final TextEditingController _repsController = TextEditingController();
  double _rpe = 1.0, _ct = 1.0, _fa = 1.0;

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();
  }

  void _guardarEstadoLocal() {
    if (_ejerciciosRutina.isEmpty) return;

    final idActual = _ejerciciosRutina[_indiceActual]['id_ejercicio'];
    _borradores[idActual] = {
      'peso': _pesoController.text,
      'reps': _repsController.text,
      'rpe': _rpe,
      'ct': _ct,
      'fa': _fa,
    };
  }

  Future<void> _cargarDatosIniciales() async {
    try {
      // 1. Buscamos qué rutina le toca al usuario según su última sesión
      String? idDescubierto = await _fbService.obtenerUltimaRutinaUtilizada();

      // 2. Fallback: Si es un usuario nuevo sin sesiones, asignamos una por defecto
      idDescubierto ??= 'rutina_hipertrofia_01';

      // 3. Cargamos los datos usando el ID dinámico
      final rutina = await _fbService.obtenerRutina(idDescubierto);
      final hist = await _fbService.obtenerUltimoHistorico(idDescubierto);

      if (!mounted) return;

      setState(() {
        _idRutinaActual = idDescubierto!;
        _ejerciciosRutina = rutina;
        _historicoPrevio = hist;
        _isInitialLoading = false;
      });

      _actualizarFormularioConHistorico();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error de configuración: $e"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isInitialLoading = false);
      }
    }
  }

  // NUEVO: Método para pre-llenar los datos según el ejercicio actual
  void _actualizarFormularioConHistorico() {
    if (_ejerciciosRutina.isEmpty) return;

    final idActual = _ejerciciosRutina[_indiceActual]['id_ejercicio'];
    _pesoController.clear();
    _repsController.clear();

    // Prioridad 1: Revisar si hay un borrador guardado en esta sesión
    if (_borradores.containsKey(idActual)) {
      final draft = _borradores[idActual]!;
      _pesoController.text = draft['peso'];
      _repsController.text = draft['reps'];
      setState(() {
        _rpe = draft['rpe'];
        _ct = draft['ct'];
        _fa = draft['fa'];
      });
      return; // Salimos de la función, ya cargamos el borrador
    }

    // Prioridad 2: Si no hay borrador, cargar histórico
    setState(() {
      _rpe = 1.0;
      _ct = 1.0;
      _fa = 1.0; // Reset a valores por defecto
    });

    if (_historicoPrevio.isNotEmpty) {
      try {
        final h = _historicoPrevio.firstWhere(
          (e) => e['id_ejercicio'] == idActual,
        );
        _pesoController.text = h['peso'].toString();
        _repsController.text = h['reps'].toString();
      } catch (e) {
        // No hay histórico, los campos se quedan vacíos
      }
    }
  }

  // NUEVO: Método para navegar entre ejercicios
  void _cambiarEjercicio(int direccion) {
    _guardarEstadoLocal(); // 1. Guardar lo que el usuario escribió

    setState(() {
      _indiceActual += direccion; // 2. Moverse al siguiente/anterior
    });

    _actualizarFormularioConHistorico(); // 3. Cargar los datos del nuevo índice
  }

  Future<void> _procesarEvaluacion() async {
    // 1. Forzar el guardado del ejercicio actual antes de procesar todo
    _guardarEstadoLocal();

    if (_borradores.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No hay ejercicios registrados para evaluar."),
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      // 2. AGREGACIÓN: Convertir el mapa de borradores en la lista 'actual' para el API
      List<Map<String, dynamic>> listaActualParaApi = _borradores.entries.map((
        entry,
      ) {
        final id = entry.key;
        final datos = entry.value;

        // Sanitización y conversión de tipos en el mapeo
        return {
          "id_ejercicio": id,
          "peso":
              double.tryParse(datos['peso'].toString().replaceAll(',', '.')) ??
              0.0,
          "reps": double.tryParse(datos['reps'].toString())?.toInt() ?? 0,
          "rpe": datos['rpe'],
          "ct": datos['ct'],
          "fa": datos['fa'],
        };
      }).toList();

      // 3. Construcción del Payload Completo
      final payload = {
        "perfil": "hipertrofia",
        "actual":
            listaActualParaApi, // Ahora enviamos todos los ejercicios tocados
        "historico": _historicoPrevio,
        "rutina": _ejerciciosRutina,
      };

      // 4. Petición al microservicio
      final response = await _apiService.evaluarSesion(payload);

      // 5. Persistencia en Firestore de la sesión completa
      // Y cámbiala por esta:
      await _fbService.guardarResultadoSesion(
        response,
        listaActualParaApi, // Pasamos los borradores actuales para que se guarden peso y reps
        _idRutinaActual, // Aseguramos guardar con el ID correcto de la rutina',
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultadosScreen(
            apiResponse: response, // El JSON de FastAPI
            rutinaBase:
                _ejerciciosRutina, // Para extraer los nombres de los ejercicios
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error en la evaluación: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (_ejerciciosRutina.isEmpty) {
      return const Scaffold(body: Center(child: Text("La rutina está vacía.")));
    }

    final ejercicioActual = _ejerciciosRutina[_indiceActual];

    return Scaffold(
      appBar: AppBar(title: const Text("BMG System")),
      body: _isSending
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  Text("\nEl motor difuso está evaluando..."),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // NUEVO: Navegador de Ejercicios
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios),
                      onPressed: _indiceActual > 0
                          ? () => _cambiarEjercicio(-1)
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        "${_indiceActual + 1}. ${ejercicioActual['nombre']}",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios),
                      onPressed: _indiceActual < _ejerciciosRutina.length - 1
                          ? () => _cambiarEjercicio(1)
                          : null,
                    ),
                  ],
                ),
                const Divider(height: 30),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pesoController,
                        decoration: const InputDecoration(
                          labelText: "Peso (kg)",
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: TextField(
                        controller: _repsController,
                        decoration: const InputDecoration(
                          labelText: "Reps",
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                Text(
                  "Esfuerzo Percibido (RPE): ${_rpe.toString()}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Slider(
                  value: _rpe,
                  min: 1,
                  max: 10,
                  divisions: 18,
                  label: _rpe.toString(),
                  onChanged: (v) => setState(() => _rpe = v),
                ),

                Text(
                  "Calidad Técnica (CT): ${_ct.toString()}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Slider(
                  value: _ct,
                  min: 1,
                  max: 5,
                  divisions: 8,
                  label: _ct.toString(),
                  onChanged: (v) => setState(() => _ct = v),
                ),

                Text(
                  "Fatiga Acumulada (FA): ${_fa.toString()}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Slider(
                  value: _fa,
                  min: 1,
                  max: 10,
                  divisions: 18,
                  label: _fa.toString(),
                  onChanged: (v) => setState(() => _fa = v),
                ),

                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                    // Lógica dinámica: Siguiente o Finalizar
                    onPressed: () {
                      if (_indiceActual < _ejerciciosRutina.length - 1) {
                        // Validación opcional: Verificar que el usuario ingresó datos antes de pasar
                        if (_pesoController.text.isNotEmpty &&
                            _repsController.text.isNotEmpty) {
                          _cambiarEjercicio(1);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Ingresa los datos para este ejercicio",
                              ),
                            ),
                          );
                        }
                      } else {
                        // Solo en el último ejercicio se dispara la lógica de evaluación y guardado
                        _procesarEvaluacion();
                      }
                    },
                    child: Text(
                      _indiceActual < _ejerciciosRutina.length - 1
                          ? "SIGUIENTE EJERCICIO" // Texto para pasos intermedios
                          : "FINALIZAR Y EVALUAR RUTINA", // Texto para el cierre
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

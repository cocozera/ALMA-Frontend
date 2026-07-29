import 'package:flutter/material.dart';

import 'servicios/api.dart';

void main() {
  runApp(const AlmaApp());
}

class AlmaApp extends StatelessWidget {
  const AlmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALMA',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PantallaSalud(),
    );
  }
}

/// Pantalla minima de arranque: verifica la conectividad con el backend.
///
/// Es el primer avance del frontend: confirma que la aplicacion alcanza la API
/// (GET /salud). Las pantallas de captura de la caja, identificacion por voz y
/// cuenta de usuario se construyen sobre esta base.
class PantallaSalud extends StatefulWidget {
  const PantallaSalud({super.key});

  @override
  State<PantallaSalud> createState() => _PantallaSaludState();
}

class _PantallaSaludState extends State<PantallaSalud> {
  final AlmaApi _api = AlmaApi();
  bool _cargando = false;
  bool _ok = false;
  String? _mensaje;

  Future<void> _probar() async {
    setState(() {
      _cargando = true;
      _mensaje = null;
    });
    try {
      final salud = await _api.salud();
      setState(() {
        _ok = true;
        _mensaje = 'Servicio ${salud.estado}: '
            '${salud.clasesClasificador} clases, '
            'umbral ${salud.umbralDefault}.';
      });
    } catch (e) {
      setState(() {
        _ok = false;
        _mensaje = 'No se pudo conectar con el backend.\n$e';
      });
    } finally {
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ALMA')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Asistente de Lectura de Medicamentos Accesible',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _cargando ? null : _probar,
                child: Text(_cargando ? 'Probando...' : 'Probar conexion'),
              ),
              const SizedBox(height: 24),
              if (_mensaje != null)
                Text(
                  _mensaje!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ok ? colores.primary : colores.error,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../modelos/identificacion.dart';
import '../servicios/api.dart';
import 'resultado.dart';

/// Pantalla de captura: muestra la camara y toma la foto de la caja.
///
/// Al capturar, envia la foto al backend (POST /identificar) y navega al
/// resultado. La camara es real: funciona en el celu y, en desarrollo, con la
/// webcam via Chrome.
class PantallaCaptura extends StatefulWidget {
  const PantallaCaptura({super.key});

  @override
  State<PantallaCaptura> createState() => _PantallaCapturaState();
}

class _PantallaCapturaState extends State<PantallaCaptura> {
  final AlmaApi _api = AlmaApi();
  CameraController? _camara;
  String? _error;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _iniciarCamara();
  }

  Future<void> _iniciarCamara() async {
    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) {
        setState(() => _error = 'No se encontro ninguna camara en el dispositivo.');
        return;
      }
      final controlador = CameraController(
        camaras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controlador.initialize();
      if (!mounted) {
        await controlador.dispose();
        return;
      }
      setState(() => _camara = controlador);
    } catch (e) {
      setState(() => _error = 'No se pudo acceder a la camara.\n$e');
    }
  }

  Future<void> _capturar() async {
    final camara = _camara;
    if (camara == null || _procesando) return;
    setState(() => _procesando = true);
    try {
      final foto = await camara.takePicture();
      final bytes = await foto.readAsBytes();
      final Identificacion resultado = await _api.identificar(
        bytes,
        nombreArchivo: foto.name.isNotEmpty ? foto.name : 'captura.jpg',
        tipo: foto.mimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PantallaResultado(identificacion: resultado),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo procesar. Verifica que el servicio este disponible.\n$e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  void dispose() {
    _camara?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _vistaCamara()),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Semantics(
                button: true,
                enabled: _camara != null && !_procesando,
                label: 'Capturar. Toma la foto de la caja del medicamento.',
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        _camara != null && !_procesando ? _capturar : null,
                    icon: const Icon(Icons.camera),
                    label: Text(
                      _procesando ? 'Procesando...' : 'Capturar',
                      style: const TextStyle(fontSize: 24),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vistaCamara() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      );
    }
    final camara = _camara;
    if (camara == null) {
      return const Center(child: CircularProgressIndicator());
    }
    // La vista previa es decorativa para el lector de pantalla; la accion util
    // es el boton Capturar de abajo.
    return Semantics(
      label: 'Vista de la camara. Encuadra el frente de la caja.',
      child: ExcludeSemantics(child: CameraPreview(camara)),
    );
  }
}

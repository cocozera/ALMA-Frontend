import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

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
  // La camara frontal/webcam entrega la imagen espejada; hay que corregirla.
  bool _debeDesespejar = false;
  // Foto tomada: mientras se procesa se muestra congelada en vez del video.
  Uint8List? _fotoCapturada;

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
      // Para escanear conviene la camara trasera; si no hay (ej. webcam), la primera.
      final elegida = camaras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => camaras.first,
      );
      // En web la webcam viene espejada (aunque se reporte como "external"): se
      // corrige salvo que sea trasera. En movil, solo la frontal.
      _debeDesespejar = kIsWeb
          ? elegida.lensDirection != CameraLensDirection.back
          : elegida.lensDirection == CameraLensDirection.front;
      final controlador = CameraController(
        elegida,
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
      var bytes = await foto.readAsBytes();
      var nombre = foto.name.isNotEmpty ? foto.name : 'captura.jpg';
      var tipo = foto.mimeType ?? 'image/jpeg';
      if (_debeDesespejar) {
        // La webcam/camara frontal espeja la imagen: el texto queda al reves y el
        // OCR no puede leerlo. Se des-espeja antes de enviar (el preview queda igual).
        bytes = _desespejar(bytes);
        nombre = 'captura.jpg';
        tipo = 'image/jpeg';
      }
      // Congela la imagen (ya corregida) mientras el backend la procesa.
      if (mounted) setState(() => _fotoCapturada = bytes);
      final Identificacion resultado = await _api.identificar(
        bytes,
        nombreArchivo: nombre,
        tipo: tipo,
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
      // Al volver, descongela para permitir un nuevo escaneo.
      if (mounted) {
        setState(() {
          _procesando = false;
          _fotoCapturada = null;
        });
      }
    }
  }

  /// Voltea la imagen horizontalmente para deshacer el espejo de la camara
  /// frontal. Si no se puede decodificar, devuelve los bytes originales.
  Uint8List _desespejar(Uint8List bytes) {
    final imagen = img.decodeImage(bytes);
    if (imagen == null) return bytes;
    return img.encodeJpg(img.flipHorizontal(imagen));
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
    // Ya se tomo la foto: se muestra congelada con el indicador de procesamiento.
    final foto = _fotoCapturada;
    if (foto != null) {
      return Semantics(
        label: 'Procesando la foto tomada.',
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(foto, fit: BoxFit.cover),
            Container(
              color: Colors.black54,
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text('Procesando...',
                      style: TextStyle(color: Colors.white, fontSize: 20)),
                ],
              ),
            ),
          ],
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

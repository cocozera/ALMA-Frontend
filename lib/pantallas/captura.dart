import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:image/image.dart' as img;

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/marco_escaneo.dart';
import 'resultado.dart';

/// Envio de varias tomas del mismo envase al backend, que las combina y se
/// queda con la mejor lectura de cada dato. El recorrido esta implementado y
/// probado, pero **apagado por decision de producto**: la app manda una sola
/// foto por consulta y, si la lectura sale mal, se vuelve a escanear de cero.
/// Poner en `true` para volver a ofrecer la toma adicional, sin mas cambios.
const bool capturaVariasTomas = false;

/// Camara real: saca la foto, la manda a /identificar y va al resultado.
class PantallaCaptura extends StatefulWidget {
  const PantallaCaptura({super.key});

  @override
  State<PantallaCaptura> createState() => _PantallaCapturaState();
}

class _PantallaCapturaState extends State<PantallaCaptura> {
  // El cliente de la sesion: lleva el token, y con token el backend guarda el
  // escaneo en el historial. Sin sesion identifica igual, de forma anonima.
  final AlmaApi _api = Sesion.actual.api;
  CameraController? _camara;
  String? _error;
  bool _procesando = false;
  // La camara frontal/webcam entrega la imagen espejada; hay que corregirla.
  bool _debeDesespejar = false;
  // Foto tomada: mientras se procesa se muestra congelada en vez del video.
  Uint8List? _fotoCapturada;
  // Tomas ya enviadas del mismo envase: se reenvian juntas al agregar otra.
  final List<ImagenCaptura> _tomas = [];

  /// Guia de encuadre de la toma que sigue, segun cuantas ya se enviaron.
  String get _guiaToma {
    switch (_tomas.length) {
      case 0:
        return 'Encuadrá el frente de la caja.';
      case 1:
        return 'Segunda foto: encuadrá un lateral, donde está la fórmula.';
      default:
        return 'Tercera foto: probá con otra cara de la caja.';
    }
  }

  @override
  void initState() {
    super.initState();
    _iniciarCamara();
  }

  Future<void> _iniciarCamara() async {
    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) {
        setState(() => _error = 'No se encontró ninguna cámara en el equipo.');
        return;
      }
      // Para escanear conviene la trasera; si no hay (ej. webcam), la primera.
      final elegida = camaras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => camaras.first,
      );
      // En web la webcam viene espejada; en movil, solo la frontal.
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
      setState(() => _error = 'No se pudo acceder a la cámara.\n$e');
    }
  }

  Future<void> _capturar() async {
    final camara = _camara;
    if (camara == null || _procesando) return;
    setState(() => _procesando = true);
    // Confirma por vibracion que la foto se tomo, sin depender de la vista.
    await HapticFeedback.mediumImpact();
    try {
      final foto = await camara.takePicture();
      var bytes = await foto.readAsBytes();
      var nombre = foto.name.isNotEmpty ? foto.name : 'captura.jpg';
      var tipo = foto.mimeType ?? 'image/jpeg';
      if (_debeDesespejar) {
        // Espejada, el OCR no puede leer el texto: se corrige antes de enviar.
        bytes = _desespejar(bytes);
        nombre = 'captura.jpg';
        tipo = 'image/jpeg';
      }
      // Congela la imagen (ya corregida) mientras el backend la procesa.
      if (mounted) setState(() => _fotoCapturada = bytes);
      // Las tomas anteriores viajan de nuevo: el backend se queda con la mejor
      // lectura de cada dato, en vez de reemplazar lo leido por la ultima foto.
      final tomas = [
        ..._tomas,
        ImagenCaptura(bytes, nombre: nombre, tipo: tipo),
      ];
      final Identificacion resultado = await _api.identificar(tomas);
      if (!mounted) return;
      // Se acumula recien ahora: una toma que fallo no sirve para la siguiente.
      _tomas
        ..clear()
        ..addAll(tomas);
      // El historial ya no se arma aca: si viajo el token, el backend guardo
      // el escaneo solo. Ojo si se reactiva la multi-toma, porque cada envio
      // es una entrada nueva alla y el mismo envase quedaria repetido.
      // Reutilizar el controlador tras navegar deja el preview en negro.
      await _camara?.dispose();
      if (mounted) setState(() => _camara = null);
      if (!mounted) return;
      final agregarOtra = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => PantallaResultado(
            identificacion: resultado,
            // Sin nada leido la primera foto no aporta: conviene rehacerla.
            puedeAgregarFoto: capturaVariasTomas &&
                resultado.nivel == NivelLectura.parcial &&
                tomas.length < AlmaApi.maxImagenes,
          ),
        ),
      );
      if (agregarOtra != true) {
        // Empieza de cero: lo anterior puede ser de otra caja.
        _tomas.clear();
      }
      if (mounted) setState(() => _fotoCapturada = null);
      await _iniciarCamara();
      // Sin la vista, el unico aviso de que hay que sacar otra foto es la voz.
      if (agregarOtra == true && mounted) anunciar(context, _guiaToma);
    } catch (e) {
      if (mounted) {
        // El cliente ya traduce los codigos del backend a algo comunicable;
        // se anuncia ademas de mostrarlo, porque quien no ve la pantalla no
        // se entera de que apareció un cartel.
        final motivo = e is ErrorApi
            ? e.mensaje
            : 'No se pudo procesar. Verificá que el servicio esté disponible.';
        avisar(context, '$motivo${kDebugMode && e is! ErrorApi ? '\n$e' : ''}');
      }
    } finally {
      // Descongela: en el camino de error no se reinicio la camara.
      if (mounted) {
        setState(() {
          _procesando = false;
          _fotoCapturada = null;
        });
      }
    }
  }

  /// Voltea la imagen para deshacer el espejo de la camara frontal.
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
    final puedeCapturar = _camara != null && !_procesando;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'Volver al inicio.',
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, size: 34),
                    color: ColoresAlma.navy,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: MarcoEscaneo(hijo: _vistaCamara()),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Solo cuando ya hay una toma: en la primera el marco alcanza.
              if (_tomas.isNotEmpty) ...[
                Text(
                  _guiaToma,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: ColoresAlma.navy,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              const _Vibracion(),
              const SizedBox(height: 18),
              _Obturador(onPressed: puedeCapturar ? _capturar : null),
              const SizedBox(height: 18),
              BotonAlma(
                texto: 'CANCELAR',
                icono: Icons.close,
                estilo: EstiloBoton.destructivo,
                onPressed:
                    _procesando ? null : () => Navigator.of(context).pop(),
                semantica: 'Cancelar. Vuelve al inicio sin escanear.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vistaCamara() {
    if (_error != null) {
      return Container(
        color: ColoresAlma.blanco,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, color: ColoresAlma.navy),
        ),
      );
    }
    // Ya se tomo la foto: se muestra congelada con el indicador de proceso.
    final foto = _fotoCapturada;
    if (foto != null) {
      return Semantics(
        label: 'Procesando la foto tomada.',
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(foto, fit: BoxFit.cover),
            Container(
              color: ColoresAlma.navy.withValues(alpha: 0.65),
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: ColoresAlma.blanco),
                  SizedBox(height: 16),
                  Text(
                    'Procesando...',
                    style: TextStyle(
                      color: ColoresAlma.blanco,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final camara = _camara;
    if (camara == null) {
      return Container(
        color: ColoresAlma.blanco,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: ColoresAlma.navy),
      );
    }
    // El preview es decorativo: la accion util es el boton de captura.
    return Semantics(
      label: 'Vista de la cámara. $_guiaToma',
      child: ExcludeSemantics(child: _preview(camara)),
    );
  }

  /// Recorta la vista de la camara al cuadrado del marco, sin deformarla.
  Widget _preview(CameraController camara) {
    final tam = camara.value.previewSize;
    if (tam == null) return CameraPreview(camara);
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // previewSize viene apaisada: se invierten los lados.
          width: tam.height,
          height: tam.width,
          child: CameraPreview(camara),
        ),
      ),
    );
  }
}

/// Aviso de que la captura confirma por vibracion, como indica el prototipo.
class _Vibracion extends StatelessWidget {
  const _Vibracion();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.vibration, color: ColoresAlma.navy, size: 28),
        SizedBox(width: 10),
        Text(
          'Vibración activa',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: ColoresAlma.navy,
          ),
        ),
      ],
    );
  }
}

/// Boton circular de captura, el blanco de toque mas grande de la pantalla.
class _Obturador extends StatelessWidget {
  const _Obturador({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPressed != null;
    return Semantics(
      button: true,
      enabled: habilitado,
      label: 'Capturar. Toma la foto de la caja del medicamento.',
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ColoresAlma.navy, width: 3),
          ),
          child: Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: habilitado
                    ? ColoresAlma.navy
                    : ColoresAlma.navy.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

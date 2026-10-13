import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/sesion.dart';
import '../opciones.dart';
import '../servicios/api.dart';
import '../servicios/guia_encuadre.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/marco_escaneo.dart';
import '../widgets/tarjeta.dart';
import 'resultado.dart';

/// Envio de varias tomas del mismo envase al backend, que las combina y se
/// queda con la mejor lectura de cada dato.
///
/// Se ofrece solo cuando la lectura salio incompleta y quedan tomas: sacar
/// otra cara de la caja suele completar el dato que falto, y lo ya leido no
/// se pierde. El tope lo pone el backend en [AlmaApi.maxImagenes].
/// Poner en `false` para volver a mandar una sola foto por consulta.
const bool capturaVariasTomas = true;

/// La guia completa de la camara ya se dijo en esta apertura de la app.
bool _guiaCompletaDicha = false;

/// Vuelve a dejar pendiente la guia completa, como al abrir la app (pruebas).
@visibleForTesting
void reiniciarGuiaCamara() => _guiaCompletaDicha = false;

/// Lo que se dice al abrir la camara: la guia entera la primera vez de cada
/// apertura de la app, despues solo que esta lista. Con el encuadre automatico
/// la foto sale sola, asi que no se manda a buscar el boton.
String textoAperturaCamara({required bool primeraVez, bool automatico = false}) {
  if (!primeraVez) return 'Cámara lista.';
  return automatico
      ? 'Cámara lista. Apuntá al frente de la caja, a unos 20 centímetros. '
          'Cuando esté bien encuadrada, la foto se saca sola.'
      : 'Cámara lista. Apuntá al frente de la caja, a unos 20 centímetros, y '
          'tocá el botón Sacar la foto, abajo de todo.';
}

/// Aviso unico para todos: el encuadre automatico viene prendido y se apaga
/// con el boton "Auto".
const String avisoEncuadreAutomatico = 'Tenés el encuadre automático: la foto '
    'se saca sola cuando la caja está bien. Si querés desactivarlo, tocá el '
    'botón Auto, arriba.';

/// Como se dice el zoom: "Sin zoom" en el minimo, "Zoom de 1,5 veces" si no.
String textoZoom(double nivel, {double minimo = 1}) => nivel <= minimo + 0.05
    ? 'Sin zoom'
    : 'Zoom de ${nivel.toStringAsFixed(1).replaceAll('.', ',')} veces';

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

  // Lo ultimo que se anuncio de la pantalla: region viva para TalkBack.
  String _anuncio = '';
  double _zoom = 1, _zoomMin = 1, _zoomMax = 1, _zoomAlEmpezar = 1;
  bool _linterna = false;
  // Punto enfocado, en coordenadas del visor de 0 a 1; null = centro.
  Offset? _puntoFoco;
  // El circulo de enfoque se ve un momento y se va.
  bool _mostrarCirculo = false;

  // Guia de encuadre: reconocedor de texto en el telefono, sin red.
  final GuiaEncuadre _guia = GuiaEncuadre();
  TextRecognizer? _reconocedor;
  bool _guiaActiva = false;
  bool _analizando = false;
  DateTime _ultimoAnalisis = DateTime.fromMillisecondsSinceEpoch(0);

  /// El reconocedor de texto existe solo en Android.
  bool get _guiaDisponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
    _iniciarCamara(presentar: true);
  }

  /// Dice algo por voz y lo deja en la region viva, asi le llega igual a
  /// quien usa TalkBack (la voz de la app se calla cuando hay lector).
  void _decir(String texto) {
    if (!mounted) return;
    // La region viva solo habla si el texto cambia: si se repite la misma
    // indicacion, se le agrega un caracter invisible para que TalkBack la lea.
    setState(() => _anuncio = texto == _anuncio ? '$texto\u200B' : texto);
    anunciar(context, texto, automatico: true);
  }

  /// Lo que hizo una herramienta (zoom, linterna): por voz y, para TalkBack,
  /// por la region viva del encabezado. Sin texto en pantalla.
  void _herramienta(String texto) {
    // Que la guia no pise lo que dice la herramienta.
    _guia.callarPor(const Duration(seconds: 3));
    _decir(texto);
  }

  Future<void> _iniciarCamara({bool presentar = false}) async {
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
      // Prendida por defecto para todos; se apaga con el boton "Auto".
      _guiaActiva = _guiaDisponible && Sesion.actual.guiaEncuadre;
      final controlador = CameraController(
        elegida,
        ResolutionPreset.medium,
        enableAudio: false,
        // El reconocedor de texto lee este formato directamente. Se pide
        // aunque la guia este apagada, para poder prenderla sin reiniciar.
        imageFormatGroup: _guiaDisponible ? ImageFormatGroup.nv21 : null,
      );
      await controlador.initialize();
      if (!mounted) {
        await controlador.dispose();
        return;
      }
      await _configurar(controlador);
      if (!mounted) return;
      setState(() => _camara = controlador);
      if (presentar) {
        _decir(textoAperturaCamara(
          primeraVez: !_guiaCompletaDicha,
          automatico: _guiaActiva,
        ));
        _guiaCompletaDicha = true;
        _avisarEncuadreAutomatico();
      }
      if (_guiaActiva) await _arrancarGuia(controlador);
    } catch (e) {
      setState(() => _error = 'No se pudo usar la cámara. Revisá que ALMA '
          'tenga permiso para usarla, en los ajustes del teléfono.'
          '${mostrarDiagnostico ? '\n$e' : ''}');
    }
  }

  /// Enfoque y luz automaticos, flash apagado (salvo la linterna) y el rango
  /// de zoom. Cada cosa por separado: si el equipo o el navegador no la
  /// soporta, se sigue sin ella.
  Future<void> _configurar(CameraController c) async {
    await _probar(() => c.setFocusMode(FocusMode.auto));
    await _probar(() => c.setExposureMode(ExposureMode.auto));
    // La camara se reinicia despues de cada foto y la luz se apaga con ella:
    // el boton tiene que volver a mostrarla apagada.
    _linterna = false;
    await _probar(() => c.setFlashMode(FlashMode.off));
    await _probar(() async {
      _zoomMin = await c.getMinZoomLevel();
      _zoomMax = await c.getMaxZoomLevel();
    });
    _zoom = _zoomMin;
    _puntoFoco = null;
  }

  /// Cartel de la primera vez que se abre la camara en el telefono, con o sin
  /// cuenta. No se dice con la voz de la app (la apertura ya dijo que la foto
  /// sale sola); TalkBack lo lee igual, porque el cartel es region viva.
  /// Las fotos que siguen no lo repiten.
  void _avisarEncuadreAutomatico() {
    final sesion = Sesion.actual;
    if (!_guiaActiva || !sesion.avisoGuiaPendiente) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text(avisoEncuadreAutomatico),
      duration: Duration(seconds: 7),
    ));
    sesion.marcarAvisoGuia();
  }

  /// Prende o apaga el encuadre automatico, y lo recuerda en el telefono.
  Future<void> _alternarGuia() async {
    final c = _camara;
    if (c == null || _procesando) return;
    final prender = !_guiaActiva;
    await Sesion.actual.cambiarGuiaEncuadre(prendida: prender);
    if (!mounted) return;
    setState(() => _guiaActiva = prender);
    if (prender) {
      await _arrancarGuia(c);
    } else {
      await _frenarGuia(c);
    }
    _herramienta(prender
        ? 'Encuadre automático prendido. La foto se saca sola.'
        : 'Encuadre automático apagado. Sacá la foto con el botón.');
  }

  Future<void> _probar(Future<void> Function() accion) async {
    try {
      await accion();
    } catch (_) {
      // No soportado en este equipo: la camara funciona igual sin esto.
    }
  }

  /// Enfoca y mide la luz en [punto] (de 0 a 1 dentro del visor).
  Future<void> _enfocar(Offset punto) async {
    final c = _camara;
    if (c == null || _procesando) return;
    // Se indica con el circulo, una vibracion corta y la voz. La vibracion
    // "de seleccion" es tan suave que muchos equipos la ignoran.
    await HapticFeedback.vibrate();
    setState(() {
      _puntoFoco = punto;
      _mostrarCirculo = true;
    });
    await _probar(() => c.setFocusMode(FocusMode.auto));
    if (c.value.focusPointSupported) await _probar(() => c.setFocusPoint(punto));
    if (c.value.exposurePointSupported) {
      await _probar(() => c.setExposurePoint(punto));
    }
    // Por voz y, para TalkBack, por la region viva del encabezado: sin
    // cartel en pantalla.
    _herramienta('Enfocado');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted && _puntoFoco == punto) setState(() => _mostrarCirculo = false);
  }

  Future<void> _cambiarZoom(double nivel, {bool avisar = false}) async {
    final c = _camara;
    if (c == null || _zoomMax <= _zoomMin) return;
    final z = nivel.clamp(_zoomMin, _zoomMax).toDouble();
    await _probar(() => c.setZoomLevel(z));
    if (!mounted) return;
    setState(() => _zoom = z);
    if (avisar) _herramienta(_textoZoom);
  }

  String get _textoZoom => textoZoom(_zoom, minimo: _zoomMin);

  Future<void> _alternarLinterna() async {
    final c = _camara;
    if (c == null) return;
    final prender = !_linterna;
    await _probar(
        () => c.setFlashMode(prender ? FlashMode.torch : FlashMode.off));
    if (!mounted) return;
    setState(() => _linterna = prender);
    _herramienta(prender ? 'Linterna prendida' : 'Linterna apagada');
  }

  /// Justo antes de la foto: enfoca (en el punto tocado o al centro), deja
  /// que asiente y fija enfoque y luz para que no cambien al disparar.
  Future<void> _fijarParaLaToma(CameraController c) async {
    final punto = _puntoFoco ?? const Offset(0.5, 0.5);
    await _probar(() => c.setFocusMode(FocusMode.auto));
    if (c.value.focusPointSupported) await _probar(() => c.setFocusPoint(punto));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _probar(() => c.setFocusMode(FocusMode.locked));
    await _probar(() => c.setExposureMode(ExposureMode.locked));
  }

  /// Empieza a mirar las imagenes de la camara para guiar el encuadre.
  Future<void> _arrancarGuia(CameraController c) async {
    _reconocedor ??= TextRecognizer();
    _guia.reiniciar();
    // La presentacion de la camara se escucha entera antes de la primera
    // indicacion.
    _guia.callarPor(const Duration(seconds: 4));
    if (!c.value.isStreamingImages) {
      await _probar(() => c.startImageStream(_analizar));
    }
  }

  Future<void> _frenarGuia(CameraController c) async {
    if (c.value.isStreamingImages) await _probar(c.stopImageStream);
  }

  /// Mira una imagen (como mucho una cada 300 ms) y hace lo que diga la guia.
  Future<void> _analizar(CameraImage imagen) async {
    final reconocedor = _reconocedor;
    final c = _camara;
    if (reconocedor == null || c == null || _analizando || _procesando) return;
    final ahora = DateTime.now();
    if (ahora.difference(_ultimoAnalisis) < const Duration(milliseconds: 300)) {
      return;
    }
    if (imagen.format.group != ImageFormatGroup.nv21 || imagen.planes.isEmpty) {
      return;
    }
    _analizando = true;
    _ultimoAnalisis = ahora;
    try {
      final rotacion = InputImageRotationValue.fromRawValue(
              c.description.sensorOrientation) ??
          InputImageRotation.rotation0deg;
      final plano = imagen.planes.first;
      final entrada = InputImage.fromBytes(
        bytes: plano.bytes,
        metadata: InputImageMetadata(
          size: Size(imagen.width.toDouble(), imagen.height.toDouble()),
          rotation: rotacion,
          format: InputImageFormat.nv21,
          bytesPerRow: plano.bytesPerRow,
        ),
      );
      final texto = await reconocedor.processImage(entrada);
      // Los recuadros vienen en la imagen ya derecha: de costado se invierten.
      final deCostado = rotacion == InputImageRotation.rotation90deg ||
          rotacion == InputImageRotation.rotation270deg;
      final tam = deCostado
          ? Size(imagen.height.toDouble(), imagen.width.toDouble())
          : Size(imagen.width.toDouble(), imagen.height.toDouble());
      final encuadre = evaluarEncuadre(
        [for (final b in texto.blocks) (b.boundingBox, b.text)],
        tam,
      );
      if (!mounted || _procesando) return;
      await _seguir(_guia.mirar(encuadre));
    } catch (_) {
      // Una imagen que no se pudo leer no frena nada: se mira la siguiente.
    } finally {
      _analizando = false;
    }
  }

  Future<void> _seguir(Indicacion indicacion) async {
    if (indicacion.vibrar >= 1) await HapticFeedback.vibrate();
    if (indicacion.vibrar >= 2) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      await HapticFeedback.vibrate();
    }
    final frase = indicacion.decir;
    if (frase != null) _decir(frase);
    if (indicacion.sacarFoto && _camara != null && !_procesando) {
      await _capturar();
    }
  }

  Future<void> _capturar() async {
    final camara = _camara;
    if (camara == null || _procesando) return;
    setState(() => _procesando = true);
    await _frenarGuia(camara);
    await _fijarParaLaToma(camara);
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
            // Y con la dosis sin confirmar tampoco sirve otra toma, porque
            // ahi el problema no es la lectura sino el registro oficial.
            puedeAgregarFoto: capturaVariasTomas &&
                resultado.estado == EstadoLectura.incompleto &&
                tomas.length < AlmaApi.maxImagenes,
          ),
        ),
      );
      if (agregarOtra != true) {
        // Empieza de cero: lo anterior puede ser de otra caja.
        _tomas.clear();
      }
      if (mounted) setState(() => _fotoCapturada = null);
      // Sin la vista, el unico aviso de que hay que sacar otra foto es la voz.
      await _iniciarCamara(presentar: agregarOtra != true);
      if (agregarOtra == true) _decir(_guiaToma);
    } catch (e) {
      if (mounted) {
        // El cliente ya traduce los codigos del backend a algo comunicable;
        // se anuncia ademas de mostrarlo, porque quien no ve la pantalla no
        // se entera de que apareció un cartel.
        final motivo = e is ErrorApi
            ? e.mensaje
            : 'No se pudo procesar. Verificá que el servicio esté disponible.';
        avisar(context, '$motivo${mostrarDiagnostico && e is! ErrorApi ? '\n$e' : ''}');
      }
    } finally {
      // Si fallo, la camara sigue: vuelve al enfoque y la luz automaticos.
      final c = _camara;
      if (c != null) {
        await _probar(() => c.setFocusMode(FocusMode.auto));
        await _probar(() => c.setExposureMode(ExposureMode.auto));
        // Si la foto fallo, la camara sigue: la guia vuelve a mirar.
        if (_guiaActiva) await _arrancarGuia(c);
      }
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
    _reconocedor?.close();
    super.dispose();
  }

  /// Lo que se dice al pedir ayuda por voz: como encuadrar y como disparar.
  String get _ayuda =>
      '$_guiaToma Tocá el botón Sacar la foto, abajo de todo. Tocar la imagen '
      'enfoca ese punto y con dos dedos acercás. El teléfono vibra cuando '
      'saca la foto.';

  @override
  Widget build(BuildContext context) {
    final puedeCapturar = _camara != null && !_procesando;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                16,
                MedidasAlma.margen,
                14,
              ),
              child: Row(
                children: [
              Expanded(
              child: Semantics(
                liveRegion: true,
                label: _anuncio,
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _procesando ? 'Leyendo el envase' : 'Buscando el envase',
                    style: EstilosAlma.tituloPantalla,
                  ),
                  const SizedBox(height: 4),
                  if (_procesando)
                    const Text(
                      'Esperá unos segundos',
                      style: EstilosAlma.subtitulo,
                    ),
                ],
              ),
              ),
              ),
                  // Fuera del visor: con zoom no se toca sin querer.
                  if (_guiaDisponible &&
                      _camara != null &&
                      _fotoCapturada == null) ...[
                    _botonGuia(puedeCapturar),
                    const SizedBox(width: 10),
                  ],
                  if (!kIsWeb && _camara != null && _fotoCapturada == null)
                    _botonLinterna(puedeCapturar),
                ],
              ),
            ),
            // El visor enfoca y hace zoom; la foto se saca solo con el boton,
            // asi un toque a ciegas no dispara una toma movida.
            // Ocupa el lugar libre: los botones de abajo quedan siempre a la vista.
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: MedidasAlma.margen),
                child: _visor(puedeCapturar),
              ),
            ),
            // Solo en la segunda y tercera foto: que cara de la caja sacar.
            if (_tomas.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  MedidasAlma.margen,
                  16,
                  MedidasAlma.margen,
                  0,
                ),
                child: FranjaInfo(
                  texto: _guiaToma,
                  icono: Icons.photo_camera_outlined,
                ),
              ),
            const SizedBox(height: MedidasAlma.separacion),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                0,
                MedidasAlma.margen,
                MedidasAlma.separacion,
              ),
              child: BotonAlma(
                texto: 'Sacar la foto',
                icono: Icons.photo_camera_outlined,
                estiloTexto: EstilosAlma.botonMedio,
                onPressed: puedeCapturar ? _capturar : null,
                semantica: 'Sacar la foto. $_ayuda',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                0,
                MedidasAlma.margen,
                10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: BotonAlma(
                      texto: 'Ayuda por voz',
                      icono: Icons.volume_up,
                      estilo: EstiloBoton.secundario,
                      forma: FormaBoton.columna,
                      alto: MedidasAlma.altoBotonInicio,
                      estiloTexto: EstilosAlma.botonMini,
                      onPressed: () => anunciar(context, _ayuda),
                    ),
                  ),
                  const SizedBox(width: MedidasAlma.separacion),
                  Expanded(
                    child: BotonAlma(
                      texto: 'Cancelar',
                      icono: Icons.close,
                      estilo: EstiloBoton.destructivo,
                      forma: FormaBoton.columna,
                      alto: MedidasAlma.altoBotonInicio,
                      estiloTexto: EstilosAlma.botonMini,
                      onPressed: _procesando
                          ? null
                          : () => Navigator.of(context).pop(),
                      semantica: 'Cancelar. Vuelve al inicio sin escanear.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vistaCamara() {
    if (_error != null) {
      // Sobre el visor oscuro el texto va claro, no navy.
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: EstilosAlma.textoFranja.copyWith(color: ColoresAlma.blanco),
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
              color: ColoresAlma.visor.withValues(alpha: 0.72),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    color: ColoresAlma.cyanClaro,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Leyendo el envase',
                    style: EstilosAlma.botonMedio
                        .copyWith(color: ColoresAlma.blanco),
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
      return const Center(
        child: CircularProgressIndicator(color: ColoresAlma.cyanClaro),
      );
    }
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _preview(camara),
          if (_puntoFoco != null && _mostrarCirculo)
            Align(
              alignment: Alignment(
                _puntoFoco!.dx * 2 - 1,
                _puntoFoco!.dy * 2 - 1,
              ),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ColoresAlma.cyanClaro, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Tocar enfoca ahi, dos dedos hacen zoom. Con TalkBack: doble toque enfoca
  /// al centro y deslizar hacia arriba o abajo acerca o aleja. Usa hasta su
  /// alto de diseno, centrado; en pantallas bajas se achica.
  Widget _visor(bool activo) {
    const paso = 0.5;
    return LayoutBuilder(
      builder: (context, limites) {
        final alto = limites.maxHeight < MedidasAlma.altoVisor
            ? limites.maxHeight
            : MedidasAlma.altoVisor;
        return Align(
          child: SizedBox(
            height: alto,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    label: 'Visor de la cámara. $_guiaToma Tocá dos veces '
                        'para enfocar al centro. Deslizá hacia arriba o hacia '
                        'abajo para acercar o alejar.',
                    value: _textoZoom,
                    increasedValue: textoZoom(
                      (_zoom + paso).clamp(_zoomMin, _zoomMax).toDouble(),
                      minimo: _zoomMin,
                    ),
                    decreasedValue: textoZoom(
                      (_zoom - paso).clamp(_zoomMin, _zoomMax).toDouble(),
                      minimo: _zoomMin,
                    ),
                    onTap: activo ? () => _enfocar(const Offset(0.5, 0.5)) : null,
                    onIncrease:
                        activo ? () => _cambiarZoom(_zoom + paso, avisar: true) : null,
                    onDecrease:
                        activo ? () => _cambiarZoom(_zoom - paso, avisar: true) : null,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: activo
                          ? (d) => _enfocar(Offset(
                                (d.localPosition.dx / limites.maxWidth)
                                    .clamp(0.0, 1.0),
                                (d.localPosition.dy / alto).clamp(0.0, 1.0),
                              ))
                          : null,
                      onScaleStart: activo ? (_) => _zoomAlEmpezar = _zoom : null,
                      onScaleUpdate: activo
                          ? (d) {
                              if (d.pointerCount >= 2) {
                                _cambiarZoom(_zoomAlEmpezar * d.scale);
                              }
                            }
                          : null,
                      onScaleEnd: activo
                          ? (_) {
                              if (_zoom != _zoomAlEmpezar) _herramienta(_textoZoom);
                            }
                          : null,
                      child: MarcoEscaneo(alto: alto, hijo: _vistaCamara()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Linterna redonda junto al titulo, de 56 x 56 para tocarla a ciegas.
  Widget _botonLinterna(bool activo) {
    return Semantics(
      button: true,
      toggled: _linterna,
      label: _linterna
          ? 'Linterna prendida. Tocá para apagarla.'
          : 'Linterna. Prende la luz del teléfono, para lugares con poca luz.',
      excludeSemantics: true,
      child: Material(
        color: _linterna ? ColoresAlma.azul : ColoresAlma.blanco,
        shape: const CircleBorder(
          side: BorderSide(color: ColoresAlma.bordeBoton, width: 2),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: activo ? _alternarLinterna : null,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(
              _linterna ? Icons.flashlight_on : Icons.flashlight_off,
              color: _linterna ? ColoresAlma.blanco : ColoresAlma.azul,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  /// Encuadre automatico: "Auto" junto a la linterna, del mismo alto. Relleno
  /// cuando esta prendido, como la linterna.
  Widget _botonGuia(bool activo) {
    final color = _guiaActiva ? ColoresAlma.blanco : ColoresAlma.azul;
    return Semantics(
      button: true,
      toggled: _guiaActiva,
      label: _guiaActiva
          ? 'Encuadre automático prendido. La foto se saca sola. Tocá para '
              'apagarlo.'
          : 'Encuadre automático apagado. Tocá para que la foto se saque sola.',
      excludeSemantics: true,
      child: Material(
        color: _guiaActiva ? ColoresAlma.azul : ColoresAlma.blanco,
        shape: const StadiumBorder(
          side: BorderSide(color: ColoresAlma.bordeBoton, width: 2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: activo ? _alternarGuia : null,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _guiaActiva
                        ? Icons.center_focus_strong
                        : Icons.center_focus_weak,
                    color: color,
                    size: 24,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Auto',
                    style: EstilosAlma.botonMini.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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


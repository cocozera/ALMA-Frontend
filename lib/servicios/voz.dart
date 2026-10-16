import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../modelos/cuenta.dart';
import '../modelos/identificacion.dart';

abstract interface class SalidaHablada {
  /// Habla cortando lo anterior.
  void hablar(String texto);

  void callar();
}

/// Voz propia de la aplicacion, sobre el motor de sintesis del dispositivo.
class VozDelSistema implements SalidaHablada {
  late final FlutterTts _motor = FlutterTts();

  Future<void>? _preparado;

  static const List<String> _idiomas = [
    'es-AR',
    'es-US',
    'es-MX',
    'es-ES',
    'es',
  ];

  Future<void> _fila = Future<void>.value();

  int _turno = 0;

  @override
  void hablar(String texto) {
    if (texto.trim().isEmpty) return;
    final mio = ++_turno;
    _encolar(() async {
      if (mio != _turno) return;
      await (_preparado ??= _preparar());
      await _intentar(() => _motor.stop());
      // En web hablar justo despues de cancelar a veces no suena.
      if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 150));
      if (mio != _turno) return;
      await _intentar(() => _motor.speak(texto));
    });
  }

  @override
  void callar() {
    final mio = ++_turno;
    _encolar(() async {
      if (mio != _turno) return;
      await _intentar(() => _motor.stop());
    });
  }

  void _encolar(Future<void> Function() orden) {
    _fila = _fila.then((_) => orden());
  }

  Future<void> _preparar() async {
    await _intentar(() async {
      for (final idioma in _idiomas) {
        if (await _motor.isLanguageAvailable(idioma) == true) {
          await _motor.setLanguage(idioma);
          break;
        }
      }
      // Se respeta la velocidad de voz del sistema.
      await _motor.setVolume(1.0);
      await _motor.setPitch(1.0);
    });
  }

  /// Si falla el motor de voz, la app sigue igual.
  Future<void> _intentar(Future<void> Function() accion) async {
    try {
      await accion();
    } catch (e) {
      debugPrint('ALMA: falló la síntesis de voz ($e)');
    }
  }
}

/// Salida que no dice nada, para las pruebas.
class VozMuda implements SalidaHablada {
  final List<String> dicho = [];

  @override
  void hablar(String texto) => dicho.add(texto);

  int callado = 0;

  @override
  void callar() => callado++;
}

SalidaHablada voz = VozDelSistema();

/// Frases que se le pasan a TalkBack cuando esta prendido.
abstract interface class SalidaLector {
  void decir(BuildContext contexto, String texto);
}

class LectorDelSistema implements SalidaLector {
  @override
  void decir(BuildContext contexto, String texto) {
    if (texto.trim().isEmpty) return;
    SemanticsService.sendAnnouncement(
        View.of(contexto), texto, TextDirection.ltr);
  }
}

/// Lector que anota lo que recibe, para las pruebas.
class LectorMudo implements SalidaLector {
  final List<String> dicho = [];

  @override
  void decir(BuildContext contexto, String texto) => dicho.add(texto);
}

SalidaLector lector = LectorDelSistema();

bool conLector(BuildContext contexto) =>
    MediaQuery.maybeAccessibleNavigationOf(contexto) ?? false;

/// Dice una frase con una sola voz: con TalkBack prendido habla TalkBack.
/// Lo automatico ya le llega a TalkBack por carteles y regiones vivas, salvo
/// que se pida mandarlo igual con alLector.
void anunciar(
  BuildContext contexto,
  String texto, {
  bool automatico = false,
  bool alLector = false,
}) {
  if (conLector(contexto)) {
    if (!automatico || alLector) lector.decir(contexto, texto);
    return;
  }
  if (automatico && vozAutomaticaSilenciada) return;
  _ultimaFrase = DateTime.now();
  voz.hablar(texto);
}

bool vozAutomaticaSilenciada = false;

DateTime _ultimaFrase = DateTime.fromMillisecondsSinceEpoch(0);

/// Solo para pruebas.
@visibleForTesting
void olvidarUltimaFrase() =>
    _ultimaFrase = DateTime.fromMillisecondsSinceEpoch(0);

bool get _fraseRecien =>
    DateTime.now().difference(_ultimaFrase) < const Duration(milliseconds: 500);

/// Muestra un cartel y lo dice en voz alta.
void avisar(BuildContext contexto, String texto) {
  ScaffoldMessenger.of(contexto).showSnackBar(SnackBar(content: Text(texto)));
  anunciar(contexto, texto, automatico: true);
}

/// Lo que se dice al terminar una identificacion.
String textoDeResultado(Identificacion id) {
  if (id.mensaje.isNotEmpty) return id.mensaje;
  if (!id.hayDatos) {
    return 'No se pudo leer con claridad. Volvé a intentar la captura.';
  }
  final salvedades = [...id.advertencias, ...id.alertas].join(' ');
  final datos = _datos(
    marca: id.marca?.valor,
    droga: id.droga?.valor,
    dosis: id.dosis?.valor,
  );
  return '$datos${salvedades.isEmpty ? '' : ' $salvedades'}';
}

/// Lo que se dice al repetir un escaneo ya guardado.
String textoDeEscaneo(Escaneo escaneo) {
  final datos = _datos(
    marca: escaneo.marca,
    droga: escaneo.droga,
    dosis: escaneo.dosis,
  );
  final sinConfirmar = escaneo.dosis != null && !escaneo.verificado('dosis');
  return sinConfirmar
      ? '$datos La dosis no se pudo confirmar en el registro oficial.'
      : datos;
}

/// Enumera unicamente los campos que se pudieron leer.
String _datos({String? marca, String? droga, String? dosis}) {
  final partes = <String>[];
  if (marca != null) partes.add('Marca $marca');
  if (droga != null) partes.add('droga $droga');
  if (dosis != null) partes.add('dosis ${dosisHablada(dosis)}');
  return partes.isEmpty
      ? 'No se pudo leer ningún dato.'
      : '${partes.join(', ')}.';
}

const Map<String, (String, String)> _unidadesHabladas = {
  'mg': ('miligramo', 'miligramos'),
  'mcg': ('microgramo', 'microgramos'),
  'g': ('gramo', 'gramos'),
  'ml': ('mililitro', 'mililitros'),
  'ui': ('unidad internacional', 'unidades internacionales'),
  '%': ('por ciento', 'por ciento'),
};

const Map<String, String> _unidadesEquivalentes = {
  'µg': 'mcg',
  'ug': 'mcg',
  'u.i.': 'ui',
  'u.i': 'ui',
};

final RegExp _unidadFinal =
    RegExp(r'^(.*?)\s*(mg|mcg|µg|ug|g|ml|ui|%)$', caseSensitive: false);

final RegExp _dosisRazon = RegExp(
  r'^([\d.,/]+)\s*(mg|mcg|µg|ug|g|ml|ui|%)\s*/\s*([\d.,]*)\s*'
  r'(mg|mcg|µg|ug|g|ml)$',
  caseSensitive: false,
);

String? _hablarUnidad(String numero, String unidad) {
  final clave = unidad.toLowerCase();
  final formas = _unidadesHabladas[_unidadesEquivalentes[clave] ?? clave];
  if (formas == null) return null;
  final (singular, plural) = formas;
  return '$numero ${numero.trim() == '1' ? singular : plural}'.trim();
}

/// Pasa la dosis a palabras, por ejemplo mg a miligramos.
String dosisHablada(String dosis) {
  final texto = dosis.trim();
  final razon = _dosisRazon.firstMatch(texto);
  if (razon != null) {
    final denominador = razon.group(3)!;
    final izquierda = _hablarUnidad(razon.group(1)!, razon.group(2)!);
    final derecha = _hablarUnidad(
      denominador.isEmpty ? '1' : denominador,
      razon.group(4)!,
    );
    if (izquierda == null || derecha == null) return texto;
    return '$izquierda por '
        '${denominador.isEmpty ? derecha.substring(2) : derecha}';
  }
  final simple = _unidadFinal.firstMatch(texto);
  if (simple == null) return texto;
  var numero = simple.group(1)!;
  final partes = numero.split('/').map((p) => p.trim()).toList();
  if (partes.length > 1 && partes.every((p) => p.isNotEmpty)) {
    numero = '${partes.sublist(0, partes.length - 1).join(', ')} y '
        '${partes.last}';
  }
  return _hablarUnidad(numero, simple.group(2)!) ?? texto;
}

/// Corta la voz al cambiar de pantalla o pasar a segundo plano.
class CortarVozAlNavegar extends NavigatorObserver with WidgetsBindingObserver {
  CortarVozAlNavegar() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) voz.callar();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute is PageRoute) voz.callar();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (!_fraseRecien) voz.callar();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      voz.callar();
    }
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../modelos/cuenta.dart';
import '../modelos/identificacion.dart';

/// Salida hablada de ALMA.
///
/// Es una interfaz y no una clase suelta para poder sustituirla en las pruebas,
/// donde no hay motor de sintesis y toda llamada al plugin falla.
abstract interface class SalidaHablada {
  /// Dice [texto], cortando lo que estuviera diciendo.
  void hablar(String texto);

  /// Corta la locucion en curso.
  void callar();
}

/// Voz propia de la aplicacion, sobre el motor de sintesis del dispositivo.
///
/// Hasta ahora ALMA no hablaba: pedia al lector de pantalla que leyera, asi que
/// con TalkBack apagado no sonaba nada. Ese canal ademas quedo deprecado en
/// Android 16. Con el motor del sistema la voz es de la app y no depende de que
/// haya un lector encendido.
class VozDelSistema implements SalidaHablada {
  /// El motor se crea recien cuando hay algo que decir: construirlo al arrancar
  /// demora el inicio por algo que quizas no se use en toda la sesion.
  late final FlutterTts _motor = FlutterTts();

  /// La configuracion corre una sola vez y las locuciones la esperan.
  Future<void>? _preparado;

  /// Idiomas aceptables, del mas al menos parecido al habla del publico de
  /// ALMA. Si el equipo no tiene ninguno, se deja el que venga configurado:
  /// mal acento es mejor que silencio.
  static const List<String> _idiomas = [
    'es-AR',
    'es-US',
    'es-MX',
    'es-ES',
    'es',
  ];

  /// Las ordenes al motor van en fila y en orden: un `stop` suelto que llega
  /// tarde corta la frase que se acaba de empezar (pasa en motores como el de
  /// Samsung).
  Future<void> _fila = Future<void>.value();

  /// Cada orden nueva deja sin efecto a las que esperan en la fila: un
  /// "callar" seguido de un "hablar" termina siendo una sola frase.
  int _turno = 0;

  @override
  void hablar(String texto) {
    if (texto.trim().isEmpty) return;
    final mio = ++_turno;
    _encolar(() async {
      if (mio != _turno) return;
      await (_preparado ??= _preparar());
      // Un anuncio nuevo reemplaza al anterior en vez de encolarse: lo que
      // importa es lo ultimo que paso, no lo que ya no esta en pantalla.
      await _intentar(() => _motor.stop());
      // En el navegador, hablar justo despues de cancelar a veces no suena.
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
      // Sin `setSpeechRate`: el motor arranca a la velocidad que la persona
      // eligio en las opciones de accesibilidad del sistema, que para este
      // publico suele estar puesta a proposito. Cuando ALMA tenga su propia
      // preferencia de velocidad, se fija aca.
      await _motor.setVolume(1.0);
      await _motor.setPitch(1.0);
    });
  }

  /// Que falte el motor de sintesis no puede tumbar la pantalla: sin voz la app
  /// sigue siendo usable mirandola, y el error se ve en consola.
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
  /// Todo lo dicho, en orden, para poder afirmar sobre la voz en las pruebas.
  final List<String> dicho = [];

  @override
  void hablar(String texto) => dicho.add(texto);

  /// Cuantas veces se pidio callar.
  int callado = 0;

  @override
  void callar() => callado++;
}

/// La voz en uso. Las pruebas la reemplazan por una [VozMuda].
SalidaHablada voz = VozDelSistema();

/// Dice [texto] en voz alta.
///
/// [automatico] marca lo que decide la aplicacion sola al abrir o cambiar de
/// pantalla, repitiendo algo que ya esta a la vista. Eso se calla cuando hay un
/// lector de pantalla activo: TalkBack ya lee la pantalla al entrar, y las dos
/// voces encimadas no se entienden ni se pueden cortar por separado.
///
/// Lo que la persona pide apretando "Escuchar" se dice siempre, haya lector o
/// no: es exactamente lo que el boton promete.
void anunciar(BuildContext contexto, String texto, {bool automatico = false}) {
  if (automatico &&
      (vozAutomaticaSilenciada ||
          (MediaQuery.maybeAccessibleNavigationOf(contexto) ?? false))) {
    return;
  }
  _ultimaFrase = DateTime.now();
  voz.hablar(texto);
}

/// Calla lo que la app dice sola (no los botones "Escuchar"). Lo prende la
/// sesion para las cuentas admin, que somos quienes la desarrollamos.
bool vozAutomaticaSilenciada = false;

/// Cuando empezo la ultima frase: lo que se dice justo al salir de una
/// pantalla ("Cerraste la sesion") no se corta al volver atras.
DateTime _ultimaFrase = DateTime.fromMillisecondsSinceEpoch(0);

/// Olvida la ultima frase, como si hiciera rato que no se habla (pruebas).
@visibleForTesting
void olvidarUltimaFrase() =>
    _ultimaFrase = DateTime.fromMillisecondsSinceEpoch(0);

bool get _fraseRecien =>
    DateTime.now().difference(_ultimaFrase) < const Duration(milliseconds: 500);

/// Comunica algo que paso (un error, una confirmacion) por los dos canales.
///
/// El cartel solo no alcanza: quien no ve la pantalla no se entera de que
/// aparecio, asi que ademas se dice. Va como automatico porque el `SnackBar` de
/// Flutter es una region viva y el lector de pantalla ya lo lee por su cuenta.
void avisar(BuildContext contexto, String texto) {
  ScaffoldMessenger.of(contexto).showSnackBar(SnackBar(content: Text(texto)));
  anunciar(contexto, texto, automatico: true);
}

/// Lo que se dice al terminar una identificacion. El texto lo arma el backend
/// en `mensaje`, con las salvedades ya incorporadas; el armado local es el
/// respaldo por si la respuesta no lo trae.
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
///
/// No se usa el `mensaje` de la identificacion original (el backend no lo
/// guarda, y ademas pide repetir la captura de una foto que ya no existe),
/// pero la salvedad sobre la dosis si viaja: tiene que ir pegada al dato.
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

/// Forma hablada de cada unidad: singular y plural.
const Map<String, (String, String)> _unidadesHabladas = {
  'mg': ('miligramo', 'miligramos'),
  'mcg': ('microgramo', 'microgramos'),
  'g': ('gramo', 'gramos'),
  'ml': ('mililitro', 'mililitros'),
  'ui': ('unidad internacional', 'unidades internacionales'),
  '%': ('por ciento', 'por ciento'),
};

/// Otras grafias de la misma unidad.
const Map<String, String> _unidadesEquivalentes = {
  'µg': 'mcg',
  'ug': 'mcg',
  'u.i.': 'ui',
  'u.i': 'ui',
};

final RegExp _unidadFinal =
    RegExp(r'^(.*?)\s*(mg|mcg|µg|ug|g|ml|ui|%)$', caseSensitive: false);

/// "2 g/100 ml": numerador y denominador con unidades propias, se leen "por".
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

/// La dosis como se dice en voz alta: "650 mg" pasa a "650 miligramos".
///
/// Replica `_dosis_hablada` del backend, que es quien arma el `mensaje` del
/// resultado; aca hace falta para el historial, que se verbaliza en la app.
/// Un lector de pantalla pronuncia "mg" como dos letras sueltas y lee la barra
/// de una dosis combinada ("160/4.5 mcg"), que se dice "160 y 4.5 microgramos".
///
/// Solo se transforma la unidad: los numeros salen tal cual. Ante una forma
/// que no se reconoce se devuelve intacta, porque es preferible que se
/// pronuncie mal la unidad a alterar una cifra.
String dosisHablada(String dosis) {
  final texto = dosis.trim();
  final razon = _dosisRazon.firstMatch(texto);
  if (razon != null) {
    final denominador = razon.group(3)!;
    final izquierda = _hablarUnidad(razon.group(1)!, razon.group(2)!);
    // "5 mg/ml" no lleva numero abajo: se lee "por mililitro".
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

/// Corta la voz al cambiar de pantalla, para adelante o para atras, y cuando
/// la app pasa a segundo plano: lo de la pantalla que se dejo ya no sirve.
/// No corta una frase que acaba de empezar al salir, como "Cerraste la
/// sesion", ni al abrirse un dialogo, que se presenta solo.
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

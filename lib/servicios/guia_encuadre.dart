import 'dart:ui' show Rect, Size;

/// Como esta encuadrada la caja segun el texto que se ve en la imagen.
enum Encuadre { sinTexto, lejos, cerca, costado, alReves, bien }

/// Lo que la camara tiene que hacer despues de mirar una imagen.
class Indicacion {
  const Indicacion({
    this.vibrar = 0,
    this.decir,
    this.sacarFoto = false,
  });

  final int vibrar;

  final String? decir;

  final bool sacarFoto;

  static const nada = Indicacion();
}

const String fraseSinTexto = 'No veo la caja todavía.';
const String fraseLejos = 'Acercá un poco.';
const String fraseCerca = 'Alejá un poco.';
const String fraseBien = 'Bien. Saco la foto.';
const String fraseCostado =
    'La caja está de costado. Girala para que las letras queden derechas.';
const String fraseAlReves = 'La caja está al revés. Dala vuelta.';

/// Mira hacia donde estan giradas las lineas de texto, en grados.
Encuadre? orientacion(List<double> angulos) {
  if (angulos.isEmpty) return null;
  final ordenados = [
    for (final a in angulos) ((a + 180) % 360 + 360) % 360 - 180,
  ]..sort();
  final medio = ordenados[ordenados.length ~/ 2].abs();
  if (medio >= 135) return Encuadre.alReves;
  if (medio >= 45) return Encuadre.costado;
  return null;
}

/// Decide el encuadre segun los recuadros de texto reconocidos.
Encuadre evaluarEncuadre(
  List<(Rect, String)> bloques,
  Size imagen, {
  List<double> angulos = const [],
}) {
  final conTexto = [
    for (final (recuadro, texto) in bloques)
      if (texto.replaceAll(RegExp(r'\s'), '').length >= 2) (recuadro, texto),
  ];
  final caracteres = conTexto.fold<int>(
      0, (total, b) => total + b.$2.replaceAll(RegExp(r'\s'), '').length);
  if (conTexto.isEmpty || caracteres < 4) return Encuadre.sinTexto;
  // El servidor solo lee texto derecho: primero hay que girar la caja.
  final girada = orientacion(angulos);
  if (girada != null) return girada;

  var union = conTexto.first.$1;
  for (final (recuadro, _) in conTexto.skip(1)) {
    union = union.expandToInclude(recuadro);
  }
  final fraccion = (union.width * union.height) / (imagen.width * imagen.height);
  // Si el texto toca los bordes la caja esta muy cerca.
  final margenX = imagen.width * 0.02, margenY = imagen.height * 0.02;
  final bordes = [
    union.left <= margenX,
    union.top <= margenY,
    union.right >= imagen.width - margenX,
    union.bottom >= imagen.height - margenY,
  ].where((toca) => toca).length;

  if (bordes >= 2 || fraccion > 0.80) return Encuadre.cerca;
  if (fraccion < 0.10) return Encuadre.lejos;
  if (caracteres < 10) return Encuadre.lejos;
  return Encuadre.bien;
}

/// Decide entre imagen e imagen cuando vibrar, hablar o sacar la foto.
class GuiaEncuadre {
  GuiaEncuadre({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now;

  final DateTime Function() _reloj;

  static const int cuadrosQuietos = 3;

  static const Duration entreFrases = Duration(seconds: 4);

  static const Duration esperaSinTexto = Duration(seconds: 3);

  late DateTime _inicio = _reloj();
  DateTime? _ultimaFrase;
  DateTime? _calladaHasta;
  Encuadre _anterior = Encuadre.sinTexto;
  int _bienSeguidos = 0;
  bool _fotoPedida = false;

  /// Vuelve a empezar despues de una foto.
  void reiniciar() {
    _inicio = _reloj();
    _ultimaFrase = null;
    _anterior = Encuadre.sinTexto;
    _bienSeguidos = 0;
    _fotoPedida = false;
  }

  /// Calla la guia para no pisar otro aviso.
  void callarPor(Duration tiempo) => _calladaHasta = _reloj().add(tiempo);

  Indicacion mirar(Encuadre encuadre) {
    final ahora = _reloj();
    final anterior = _anterior;
    _anterior = encuadre;
    if (_fotoPedida) return Indicacion.nada;

    if (encuadre != Encuadre.bien) _bienSeguidos = 0;
    final aparecioTexto =
        anterior == Encuadre.sinTexto && encuadre != Encuadre.sinTexto;

    if (encuadre == Encuadre.bien) {
      _bienSeguidos++;
      if (_bienSeguidos >= cuadrosQuietos) {
        _fotoPedida = true;
        return const Indicacion(vibrar: 2, decir: fraseBien, sacarFoto: true);
      }
      return Indicacion(vibrar: aparecioTexto ? 1 : 0);
    }

    final frase = switch (encuadre) {
      Encuadre.sinTexto =>
        ahora.difference(_inicio) >= esperaSinTexto ? fraseSinTexto : null,
      Encuadre.lejos => fraseLejos,
      Encuadre.cerca => fraseCerca,
      Encuadre.costado => fraseCostado,
      Encuadre.alReves => fraseAlReves,
      Encuadre.bien => null,
    };
    return Indicacion(
      vibrar: aparecioTexto ? 1 : 0,
      decir: _puedeHablar(ahora) && frase != null ? _hablo(ahora, frase) : null,
    );
  }

  bool _puedeHablar(DateTime ahora) {
    final callada = _calladaHasta;
    if (callada != null && ahora.isBefore(callada)) return false;
    final ultima = _ultimaFrase;
    return ultima == null || ahora.difference(ultima) >= entreFrases;
  }

  String _hablo(DateTime ahora, String frase) {
    _ultimaFrase = ahora;
    return frase;
  }
}

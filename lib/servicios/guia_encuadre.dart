import 'dart:ui' show Rect, Size;

/// Como esta encuadrada la caja segun el texto que se ve en la imagen.
enum Encuadre { sinTexto, lejos, cerca, bien }

/// Lo que la camara tiene que hacer despues de mirar una imagen.
class Indicacion {
  const Indicacion({
    this.vibrar = 0,
    this.decir,
    this.sacarFoto = false,
  });

  /// Pulsos de vibracion: 1 al aparecer texto, 2 cuando el encuadre esta bien.
  final int vibrar;

  /// Frase para la voz y para TalkBack, o `null` si no hay que decir nada.
  final String? decir;

  /// El encuadre esta bien y quieto: sacar la foto sin esperar el boton.
  final bool sacarFoto;

  static const nada = Indicacion();
}

const String fraseSinTexto = 'No veo la caja todavía.';
const String fraseLejos = 'Acercá un poco.';
const String fraseCerca = 'Alejá un poco.';
const String fraseBien = 'Bien. Saco la foto.';

/// Decide el encuadre a partir de los recuadros de texto que encontro el
/// reconocedor, en coordenadas de la imagen ya derecha.
Encuadre evaluarEncuadre(List<(Rect, String)> bloques, Size imagen) {
  final conTexto = [
    for (final (recuadro, texto) in bloques)
      if (texto.replaceAll(RegExp(r'\s'), '').length >= 2) (recuadro, texto),
  ];
  final caracteres = conTexto.fold<int>(
      0, (total, b) => total + b.$2.replaceAll(RegExp(r'\s'), '').length);
  if (conTexto.isEmpty || caracteres < 4) return Encuadre.sinTexto;

  var union = conTexto.first.$1;
  for (final (recuadro, _) in conTexto.skip(1)) {
    union = union.expandToInclude(recuadro);
  }
  final fraccion = (union.width * union.height) / (imagen.width * imagen.height);
  // Bordes que el texto toca: la caja se corta porque esta demasiado cerca.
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

/// Lleva el hilo entre imagen e imagen: cuando vibrar, cuando hablar sin
/// saturar y cuando el encuadre ya esta quieto como para sacar la foto.
class GuiaEncuadre {
  GuiaEncuadre({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now;

  final DateTime Function() _reloj;

  /// Imagenes seguidas bien encuadradas para sacar la foto (~1 s a 3 por s).
  static const int cuadrosQuietos = 3;

  /// Silencio minimo entre dos indicaciones de voz.
  static const Duration entreFrases = Duration(seconds: 4);

  /// Sin texto este tiempo desde que arranco, recien ahi se avisa.
  static const Duration esperaSinTexto = Duration(seconds: 3);

  late DateTime _inicio = _reloj();
  DateTime? _ultimaFrase;
  DateTime? _calladaHasta;
  Encuadre _anterior = Encuadre.sinTexto;
  int _bienSeguidos = 0;
  bool _fotoPedida = false;

  /// Vuelve a empezar, por ejemplo despues de sacar una foto.
  void reiniciar() {
    _inicio = _reloj();
    _ultimaFrase = null;
    _anterior = Encuadre.sinTexto;
    _bienSeguidos = 0;
    _fotoPedida = false;
  }

  /// Algo mas esta hablando (zoom, linterna, enfoque): la guia no lo pisa.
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

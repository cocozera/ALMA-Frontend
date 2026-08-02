import '../modelos/identificacion.dart';

/// Fuente de datos simulada para la maqueta.
///
/// Devuelve identificaciones de ejemplo sin llamar al backend, para poder probar
/// el flujo y la accesibilidad de la aplicacion antes de tener la API conectada.
/// Alterna entre un resultado confiable y uno con alerta ("no se pudo leer con
/// claridad") para poder ejercitar los dos caminos. Cuando se conecte la API
/// real, esta clase se reemplaza por el cliente HTTP; el resto de la app no
/// cambia porque trabaja contra el modelo [Identificacion].
class IdentificacionMock {
  static int _contador = 0;

  /// Simula el procesamiento de una foto y devuelve un resultado de ejemplo.
  Future<Identificacion> identificar() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    _contador++;
    // Cada tercera lectura simula una caja que no se pudo leer con claridad.
    if (_contador % 3 == 0) {
      return _sinLecturaClara;
    }
    return _ejemplos[_contador % _ejemplos.length];
  }

  static const List<Identificacion> _ejemplos = [
    Identificacion(
      confiable: true,
      marca: Campo(valor: 'IBUPIRAC', confianza: 0.90, textoOcr: 'IBUPIRAC 600'),
      droga: Campo(valor: 'ibuprofeno', confianza: 0.86, textoOcr: 'ibuprofeno'),
      dosis: Campo(valor: '600 mg', confianza: 0.78, textoOcr: '600 mg'),
      alertas: [],
    ),
    // Info parcial: se leyeron droga y dosis pero no la marca. Al haber una
    // alerta, `confiable` es false, pero igual hay algo util para comunicar.
    Identificacion(
      confiable: false,
      marca: null,
      droga: Campo(valor: 'mupirocina', confianza: 0.88, textoOcr: 'mupirocina'),
      dosis: Campo(valor: '2 %', confianza: 0.81, textoOcr: '2%'),
      alertas: ['No se pudo leer la marca con claridad.'],
    ),
  ];

  static const Identificacion _sinLecturaClara = Identificacion(
    confiable: false,
    marca: null,
    droga: null,
    dosis: null,
    alertas: ['No se pudo leer con claridad. Volve a intentar la captura.'],
  );
}

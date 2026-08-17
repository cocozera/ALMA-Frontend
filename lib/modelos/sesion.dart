import 'identificacion.dart';

/// Cuenta e historial en memoria, hasta conectar /auth y /usuario/historial.
class Sesion {
  Sesion._();

  /// Unica sesion de la aplicacion.
  static final Sesion actual = Sesion._();

  String? _nombre;
  String? _email;
  final List<Identificacion> _historial = [];

  bool get hayCuenta => _nombre != null;
  String get nombre => _nombre ?? '';
  String get email => _email ?? '';

  /// Identificaciones de la sesion, de la mas reciente a la mas antigua.
  List<Identificacion> get historial => List.unmodifiable(_historial);

  void crearCuenta({required String nombre, required String email}) {
    _nombre = nombre;
    _email = email;
  }

  /// Borra la cuenta y todo lo escaneado: no queda nada en el dispositivo.
  void eliminarCuenta() {
    _nombre = null;
    _email = null;
    _historial.clear();
  }

  /// Registra una identificacion. Solo se guarda lo que se leyo con confianza.
  ///
  /// Con [reemplaza] sustituye a la ultima registrada en vez de sumar otra
  /// entrada: es la misma caja, refotografiada para completar lo que faltaba.
  void registrar(Identificacion identificacion, {bool reemplaza = false}) {
    if (!identificacion.hayDatos) return;
    if (reemplaza && _historial.isNotEmpty) {
      _historial[0] = identificacion;
      return;
    }
    _historial.insert(0, identificacion);
  }
}

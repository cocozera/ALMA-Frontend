import 'identificacion.dart';

/// Cuenta e historial del usuario mientras la aplicacion esta abierta.
///
/// Es provisional: vive solo en memoria, para poder recorrer las pantallas de
/// cuenta e historial. Se reemplaza por el registro/login real contra el backend
/// (endpoints /auth y /usuario/historial), que ya existen.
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
  void registrar(Identificacion identificacion) {
    final algoLeido = identificacion.marca?.valor != null ||
        identificacion.droga?.valor != null ||
        identificacion.dosis?.valor != null;
    if (algoLeido) _historial.insert(0, identificacion);
  }
}

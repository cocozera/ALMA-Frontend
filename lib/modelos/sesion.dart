import 'package:shared_preferences/shared_preferences.dart';

import '../servicios/api.dart';
import '../servicios/voz.dart';
import 'cuenta.dart';

class Sesion {
  Sesion._();

  static final Sesion actual = Sesion._();

  AlmaApi api = AlmaApi();

  Perfil? _perfil;

  static const String _claveToken = 'alma_token';

  static const String _claveVozAdmin = 'alma_voz_automatica_admin';

  static const String _claveGuia = 'alma_guia_encuadre';

  static const String _claveAvisoGuia = 'alma_aviso_guia_visto';

  bool guiaEncuadre = true;

  bool avisoGuiaPendiente = true;

  Future<void> cambiarGuiaEncuadre({required bool prendida}) async {
    guiaEncuadre = prendida;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claveGuia, prendida);
  }

  /// El aviso de la guia se da una sola vez por telefono.
  Future<void> marcarAvisoGuia() async {
    avisoGuiaPendiente = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claveAvisoGuia, true);
  }

  bool get vozAutomatica => !vozAutomaticaSilenciada;

  /// Prende o apaga la voz automatica de un admin.
  Future<void> cambiarVozAutomatica({required bool prendida}) async {
    vozAutomaticaSilenciada = !prendida;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claveVozAdmin, prendida);
  }

  Future<void> _aplicarVoz() async {
    if (!(_perfil?.esAdmin ?? false)) {
      vozAutomaticaSilenciada = false;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    vozAutomaticaSilenciada = !(prefs.getBool(_claveVozAdmin) ?? false);
  }

  bool get hayCuenta => _perfil != null;

  Perfil? get perfil => _perfil;

  String get nombre => _perfil?.nombreCompleto ?? '';
  String get email => _perfil?.email ?? '';

  /// Recupera la sesion recordada al abrir la app.
  Future<void> restaurar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      guiaEncuadre = prefs.getBool(_claveGuia) ?? true;
      avisoGuiaPendiente = !(prefs.getBool(_claveAvisoGuia) ?? false);
    } catch (_) {
      guiaEncuadre = true;
    }
    final guardado = await _leerToken();
    if (guardado == null) return;
    api.token = guardado;
    try {
      _perfil = await api.perfil();
      await _aplicarVoz();
    } on ErrorApi {
      api.token = null;
      await _olvidarToken();
    }
  }

  Future<void> registrar({
    required String email,
    required String password,
    required String nombre,
    required String apellido,
    bool recordar = false,
  }) async {
    final token = await api.registrar(
      email: email,
      password: password,
      nombre: nombre,
      apellido: apellido,
    );
    await _abrir(token, recordar: recordar);
  }

  Future<void> iniciar({
    required String email,
    required String password,
    bool recordar = false,
  }) async {
    final token = await api.iniciarSesion(email: email, password: password);
    await _abrir(token, recordar: recordar);
  }

  /// Vuelve a pedir el perfil, por si confirmo el email desde el mail.
  Future<void> refrescarPerfil() async {
    if (api.token == null) return;
    try {
      _perfil = await api.perfil();
    } on ErrorApi {
      return;
    }
  }

  /// Cierra la sesion y borra el token guardado.
  Future<void> cerrar() async {
    _perfil = null;
    api.token = null;
    vozAutomaticaSilenciada = false;
    await _olvidarToken();
  }

  /// Borra la cuenta y cierra la sesion.
  Future<void> eliminarCuenta() async {
    await api.eliminarCuenta();
    await cerrar();
  }

  /// Cierra la sesion si el error fue un token vencido.
  Future<bool> cerrarSiVencio(ErrorApi error) async {
    if (!error.sesionVencida) return false;
    await cerrar();
    return true;
  }

  /// Abre la sesion y guarda el token si se pidio.
  Future<void> _abrir(String token, {required bool recordar}) async {
    api.token = token;
    _perfil = await api.perfil();
    await _aplicarVoz();
    if (recordar) {
      await _guardarToken(token);
    } else {
      await _olvidarToken();
    }
  }

  Future<String?> _leerToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_claveToken);
  }

  Future<void> _guardarToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveToken, token);
  }

  Future<void> _olvidarToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveToken);
  }
}

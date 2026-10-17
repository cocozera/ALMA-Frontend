import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../servicios/api.dart';
import '../servicios/voz.dart';
import 'cuenta.dart';

class Sesion {
  Sesion._();

  static final Sesion actual = Sesion._();

  AlmaApi api = AlmaApi();

  Perfil? _perfil;

  /// Avisa a las pantallas cuando cambian los datos de la cuenta.
  final ValueNotifier<int> cambios = ValueNotifier<int>(0);

  /// Con sesion pero sin el email confirmado todavia.
  bool get faltaConfirmar => !(_perfil?.emailConfirmado ?? true);

  static const String _claveToken = 'alma_token';

  /// El token va cifrado con el almacen de claves de Android.
  static const FlutterSecureStorage _seguro = FlutterSecureStorage();

  bool _sesionVencida = false;

  /// Avisa una sola vez que la sesion recordada vencio.
  bool consumirAvisoVencida() {
    final vencida = _sesionVencida;
    _sesionVencida = false;
    return vencida;
  }

  static const String _claveVozAdmin = 'alma_voz_automatica_admin';

  static const String _claveAvisoGuia = 'alma_aviso_guia_visto';

  bool avisoGuiaPendiente = true;

  /// Encuadre automatico elegido con el boton Auto; dura hasta cerrar la app.
  bool fotoAutomatica = true;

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
      avisoGuiaPendiente = !(prefs.getBool(_claveAvisoGuia) ?? false);
    } catch (_) {
      avisoGuiaPendiente = true;
    }
    final guardado = await _leerToken();
    if (guardado == null) return;
    api.token = guardado;
    try {
      _perfil = await api.perfil();
      await _aplicarVoz();
    } on ErrorApi catch (e) {
      api.token = null;
      // Sin conexion el token se guarda para la proxima vez.
      if (!e.sesionVencida) return;
      _sesionVencida = true;
      await _olvidarToken();
      return;
    }
    await _renovar();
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
      cambios.value++;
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

  /// Mientras se use la app la sesion no vence.
  Future<void> _renovar() async {
    try {
      final nuevo = await api.renovar();
      api.token = nuevo;
      await _guardarToken(nuevo);
    } on ErrorApi {
      return;
    }
  }

  Future<String?> _leerToken() async {
    final guardado = await _seguro.read(key: _claveToken);
    if (guardado != null) return guardado;
    // Las versiones anteriores lo guardaban sin cifrar.
    final prefs = await SharedPreferences.getInstance();
    final viejo = prefs.getString(_claveToken);
    if (viejo != null) {
      await _seguro.write(key: _claveToken, value: viejo);
      await prefs.remove(_claveToken);
    }
    return viejo;
  }

  Future<void> _guardarToken(String token) =>
      _seguro.write(key: _claveToken, value: token);

  Future<void> _olvidarToken() async {
    await _seguro.delete(key: _claveToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveToken);
  }
}

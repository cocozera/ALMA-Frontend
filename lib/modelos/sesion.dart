import 'package:shared_preferences/shared_preferences.dart';

import '../servicios/api.dart';
import '../servicios/voz.dart';
import 'cuenta.dart';

/// La sesion de la persona que usa la app.
///
/// El historial **no vive aca**: lo tiene el backend, atado a la cuenta, y
/// cada pantalla lo pide cuando lo necesita. Lo unico que se
/// guarda en el telefono es el token, y solo si se pidio expresamente recordar
/// la sesion, mas las preferencias del telefono (encuadre automatico). Sin
/// cuenta no se persiste ningun dato de la persona.
class Sesion {
  Sesion._();

  /// Unica sesion de la aplicacion.
  static final Sesion actual = Sesion._();

  /// Cliente del backend. Es reemplazable solo para las pruebas.
  AlmaApi api = AlmaApi();

  Perfil? _perfil;

  // Clave del token recordado. Es lo unico que la app deja en el dispositivo.
  static const String _claveToken = 'alma_token';

  // Si un admin prendio la voz automatica para probarla.
  static const String _claveVozAdmin = 'alma_voz_automatica_admin';

  // La guia de encuadre: prendida salvo que se haya apagado a mano.
  static const String _claveGuia = 'alma_guia_encuadre';

  // Ya se aviso en este telefono que la guia esta prendida y como se apaga.
  // No es un dato de la persona: se guarda igual con o sin cuenta.
  static const String _claveAvisoGuia = 'alma_aviso_guia_visto';

  /// Guia de encuadre en este telefono. Arranca prendida para todos, con o sin
  /// cuenta y con o sin TalkBack; se apaga con el boton "Auto" de la camara.
  bool guiaEncuadre = true;

  /// Falta avisar en este telefono que la guia esta prendida.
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

  /// La voz automatica esta prendida. Para un admin arranca apagada; para el
  /// resto de las cuentas, y sin cuenta, siempre esta prendida.
  bool get vozAutomatica => !vozAutomaticaSilenciada;

  /// Prende o apaga la voz automatica de un admin, y lo recuerda.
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

  /// Datos de la cuenta, o `null` si se esta usando la app de forma anonima.
  Perfil? get perfil => _perfil;

  String get nombre => _perfil?.nombreCompleto ?? '';
  String get email => _perfil?.email ?? '';

  /// Recupera la sesion recordada al abrir la app.
  ///
  /// Si no se pidio recordarla no hay nada que recuperar, que es justamente lo
  /// esperado: la sesion muere al cerrar la app. Un token que ya no sirve se
  /// descarta en silencio, sin molestar con un error al arrancar.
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
      // Vencido, revocado o backend sin persistencia: se arranca sin sesion.
      api.token = null;
      await _olvidarToken();
    }
  }

  /// Crea la cuenta y deja la sesion iniciada.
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

  /// Inicia sesion con una cuenta ya existente.
  ///
  /// Con [recordar] el token queda en el dispositivo y la sesion sobrevive al
  /// cierre de la app; sin eso vive solo mientras la app este abierta.
  Future<void> iniciar({
    required String email,
    required String password,
    bool recordar = false,
  }) async {
    final token = await api.iniciarSesion(email: email, password: password);
    await _abrir(token, recordar: recordar);
  }

  /// Cierra la sesion y borra el token recordado, si lo habia.
  Future<void> cerrar() async {
    _perfil = null;
    api.token = null;
    vozAutomaticaSilenciada = false;
    await _olvidarToken();
  }

  /// Borra la cuenta del backend con todo lo asociado, y cierra la sesion.
  ///
  /// Es irreversible: la confirmacion tiene que haberla dado la pantalla antes.
  Future<void> eliminarCuenta() async {
    await api.eliminarCuenta();
    await cerrar();
  }

  /// Cierra la sesion si el error fue un token vencido.
  ///
  /// Lo llaman las pantallas al atrapar un [ErrorApi]: evita quedar mostrando
  /// una cuenta que el backend ya no reconoce. Devuelve `true` si cerro.
  Future<bool> cerrarSiVencio(ErrorApi error) async {
    if (!error.sesionVencida) return false;
    await cerrar();
    return true;
  }

  /// Deja la sesion abierta y, si corresponde, la recuerda para el proximo
  /// arranque. El perfil se pide en el momento: es el dato que muestra la
  /// pantalla de cuenta y de paso confirma que el token sirve.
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

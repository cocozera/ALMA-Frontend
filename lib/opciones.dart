import 'package:flutter/foundation.dart' show kDebugMode;

/// Muestra los paneles y mensajes de diagnostico en pantalla.
///
/// Se apaga a mano para presentaciones o demos, aunque la app corra en debug.
const bool mostrarDiagnostico = kDebugMode && false;

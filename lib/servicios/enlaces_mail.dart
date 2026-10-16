import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../modelos/sesion.dart';
import '../pantallas/confirmar_email.dart';
import '../pantallas/nueva_contrasena.dart';
import 'api.dart';
import 'voz.dart';

enum TipoEnlace { confirmar, contrasena }

/// Enlace de un mail de ALMA que Android abrio en la app.
class EnlaceMail {
  const EnlaceMail(this.tipo, this.token);

  final TipoEnlace tipo;

  final String token;

  /// Devuelve null si la direccion no es de un mail de ALMA.
  static EnlaceMail? desde(Uri uri) {
    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) return null;
    return switch (uri.path) {
      '/cuenta/confirmar' => EnlaceMail(TipoEnlace.confirmar, token),
      '/cuenta/contrasena' => EnlaceMail(TipoEnlace.contrasena, token),
      _ => null,
    };
  }
}

const String fraseEmailConfirmado = 'Listo, tu email quedó confirmado.';
const String fraseConfirmacionVencida =
    'Este enlace ya no sirve. Si ya confirmaste tu email, no tenés que hacer '
    'nada más. Si no, pedí un mail nuevo desde Mi cuenta.';

final GlobalKey<NavigatorState> navegador = GlobalKey<NavigatorState>();

StreamSubscription<Uri>? _escucha;

/// Escucha los enlaces con que se abre la app, tambien el primero.
void escucharEnlaces({Stream<Uri>? enlaces}) {
  _escucha?.cancel();
  _escucha = (enlaces ?? AppLinks().uriLinkStream).listen((uri) {
    final enlace = EnlaceMail.desde(uri);
    final estado = navegador.currentState;
    if (enlace != null && estado != null) abrirEnlace(estado, enlace);
  });
}

Future<void> abrirEnlace(NavigatorState navegador, EnlaceMail enlace) async {
  switch (enlace.tipo) {
    case TipoEnlace.contrasena:
      await navegador.push(MaterialPageRoute<void>(
        builder: (_) => PantallaNuevaContrasena(token: enlace.token),
      ));
    case TipoEnlace.confirmar:
      await _confirmar(navegador, enlace.token);
  }
}

Future<void> _confirmar(NavigatorState navegador, String token) async {
  String mensaje;
  try {
    await Sesion.actual.api.confirmarEmail(token);
    await Sesion.actual.refrescarPerfil();
    // La pantalla de confirmacion ya lo anuncia sola.
    if (PantallaConfirmarEmail.abierta) return;
    mensaje = fraseEmailConfirmado;
  } on ErrorApi catch (e) {
    mensaje = e.codigo == 410 ? fraseConfirmacionVencida : e.mensaje;
  }
  if (navegador.mounted) avisar(navegador.context, mensaje);
}

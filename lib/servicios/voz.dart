import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Comunica un texto por voz. Hoy lo hace el lector de pantalla del sistema.
///
/// La sintesis propia de la aplicacion (TTS on-device) se integra mas adelante;
/// toda la app pasa por aca para que ese cambio sea en un solo lugar.
void anunciar(BuildContext contexto, String texto) {
  SemanticsService.sendAnnouncement(
      View.of(contexto), texto, TextDirection.ltr);
}

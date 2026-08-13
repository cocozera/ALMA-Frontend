import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Voz de la app: hoy via lector de pantalla, mas adelante TTS on-device.
void anunciar(BuildContext contexto, String texto) {
  SemanticsService.sendAnnouncement(
      View.of(contexto), texto, TextDirection.ltr);
}

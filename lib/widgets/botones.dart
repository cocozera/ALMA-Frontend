import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Variantes de boton del prototipo: accion principal, secundaria y destructiva.
enum EstiloBoton { primario, secundario, destructivo }

/// Boton ancho de la aplicacion: icono a la izquierda y texto en mayusculas.
///
/// El alto minimo (60) y el tamano de letra estan fijados por accesibilidad: son
/// blancos de toque grandes y legibles para personas con baja vision.
class BotonAlma extends StatelessWidget {
  const BotonAlma({
    super.key,
    required this.texto,
    required this.icono,
    required this.onPressed,
    this.estilo = EstiloBoton.primario,
    this.semantica,
  });

  /// Texto visible, ya en mayusculas tal como aparece en el prototipo.
  final String texto;

  final IconData icono;

  /// Accion del boton. En `null` queda deshabilitado.
  final VoidCallback? onPressed;

  final EstiloBoton estilo;

  /// Descripcion para el lector de pantalla; por defecto se lee [texto].
  final String? semantica;

  @override
  Widget build(BuildContext context) {
    final Color fondo;
    final Color contenido;
    final BorderSide borde;
    switch (estilo) {
      case EstiloBoton.primario:
        fondo = ColoresAlma.celeste;
        contenido = ColoresAlma.navy;
        borde = const BorderSide(color: ColoresAlma.cyan, width: 1.5);
      case EstiloBoton.secundario:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.navy;
        borde = BorderSide.none;
      case EstiloBoton.destructivo:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.rojo;
        borde = const BorderSide(color: ColoresAlma.rojo, width: 1.5);
    }
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semantica ?? texto,
      excludeSemantics: true,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, size: 26),
        label: Text(texto, style: EstilosAlma.boton),
        style: ElevatedButton.styleFrom(
          backgroundColor: fondo,
          foregroundColor: contenido,
          // Deshabilitado se ve traslucido sobre el azul, no gris.
          disabledBackgroundColor: fondo.withValues(alpha: 0.35),
          disabledForegroundColor: contenido.withValues(alpha: 0.45),
          elevation: 0,
          minimumSize: const Size.fromHeight(60),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: borde,
          ),
        ),
      ),
    );
  }
}

/// Circulo navy con un signo de exclamacion blanco, usado en los avisos.
class IconoExclamacion extends StatelessWidget {
  const IconoExclamacion({super.key, this.tamano = 36});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.circle, size: tamano, color: ColoresAlma.navy),
          Icon(Icons.priority_high,
              size: tamano * 0.62, color: ColoresAlma.blanco),
        ],
      ),
    );
  }
}

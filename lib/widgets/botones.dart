import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Variantes de boton.
enum EstiloBoton {
  primario,

  afirmativo,

  secundario,

  secundarioOscuro,

  secundarioAzul,

  destructivo,

  sobreVelo,
}

/// Icono y texto en fila o en columna.
enum FormaBoton {
  filaIzquierda,

  filaCentrada,

  columna,
}

class BotonAlma extends StatelessWidget {
  const BotonAlma({
    super.key,
    required this.texto,
    required this.icono,
    required this.onPressed,
    this.estilo = EstiloBoton.primario,
    this.forma = FormaBoton.filaIzquierda,
    this.alto = MedidasAlma.altoBotonGrande,
    this.estiloTexto = EstilosAlma.botonGrande,
    this.semantica,
  });

  final String texto;

  final IconData? icono;

  final VoidCallback? onPressed;

  final EstiloBoton estilo;
  final FormaBoton forma;
  final double alto;
  final TextStyle estiloTexto;

  final String? semantica;

  @override
  Widget build(BuildContext context) {
    final Color fondo;
    final Color contenido;
    final Color? colorBorde;
    switch (estilo) {
      case EstiloBoton.primario:
        fondo = ColoresAlma.azul;
        contenido = ColoresAlma.blanco;
        colorBorde = null;
      case EstiloBoton.afirmativo:
        fondo = ColoresAlma.azulOscuro;
        contenido = ColoresAlma.blanco;
        colorBorde = null;
      case EstiloBoton.secundario:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.azul;
        colorBorde = ColoresAlma.bordeBoton;
      case EstiloBoton.secundarioOscuro:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.azulOscuro;
        colorBorde = ColoresAlma.bordeBoton;
      case EstiloBoton.secundarioAzul:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.azul;
        colorBorde = ColoresAlma.azul;
      case EstiloBoton.destructivo:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.rojo;
        colorBorde = ColoresAlma.bordeRojo;
      case EstiloBoton.sobreVelo:
        fondo = ColoresAlma.blanco;
        contenido = ColoresAlma.azulOscuro;
        colorBorde = ColoresAlma.blanco;
    }

    // El color lo manda la variante, para no quedar invisible.
    final Color colorTexto =
        onPressed == null ? contenido.withValues(alpha: 0.4) : contenido;
    final TextStyle estiloFinal = estiloTexto.copyWith(color: colorTexto);

    final double medidaIcono = forma == FormaBoton.columna ? 24 : 26;
    final Widget contenidoBoton = switch (forma) {
      FormaBoton.columna => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icono != null) Icon(icono, size: medidaIcono),
            if (icono != null) const SizedBox(height: 4),
            Text(texto, style: estiloFinal, textAlign: TextAlign.center),
          ],
        ),
      FormaBoton.filaCentrada => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icono != null) Icon(icono, size: 22),
            if (icono != null) const SizedBox(width: 10),
            Flexible(child: Text(texto, style: estiloFinal)),
          ],
        ),
      FormaBoton.filaIzquierda => Row(
          children: [
            if (icono != null) Icon(icono, size: medidaIcono),
            if (icono != null) const SizedBox(width: 14),
            Expanded(child: Text(texto, style: estiloFinal)),
          ],
        ),
    };

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semantica ?? texto,
      excludeSemantics: true,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: fondo,
          foregroundColor: contenido,
          disabledBackgroundColor: fondo,
          disabledForegroundColor: contenido.withValues(alpha: 0.4),
          elevation: 0,
          minimumSize: Size.fromHeight(alto),
          padding: EdgeInsets.symmetric(
            horizontal: switch (forma) {
              FormaBoton.filaIzquierda => 22,
              FormaBoton.filaCentrada => 12,
              FormaBoton.columna => 6,
            },
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MedidasAlma.radioBoton),
            side: colorBorde == null
                ? BorderSide.none
                : BorderSide(color: colorBorde, width: MedidasAlma.borde),
          ),
        ),
        child: contenidoBoton,
      ),
    );
  }
}

/// Boton redondo con icono.
class BotonCircular extends StatelessWidget {
  const BotonCircular({
    super.key,
    required this.icono,
    required this.onPressed,
    required this.semantica,
    this.medida = 56,
  });

  final IconData icono;
  final VoidCallback? onPressed;

  final String semantica;

  final double medida;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semantica,
      excludeSemantics: true,
      child: SizedBox(
        width: medida,
        height: medida,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: ColoresAlma.azul,
            foregroundColor: ColoresAlma.blanco,
            elevation: 0,
            padding: EdgeInsets.zero,
            shape: const CircleBorder(),
          ),
          child: Icon(icono, size: medida * 0.46),
        ),
      ),
    );
  }
}

/// Circulo de color con icono.
class InsigniaIcono extends StatelessWidget {
  const InsigniaIcono({
    super.key,
    required this.icono,
    required this.color,
    this.medida = 40,
  });

  final IconData icono;
  final Color color;
  final double medida;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: medida,
      height: medida,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(icono, size: medida * 0.55, color: ColoresAlma.blanco),
    );
  }
}

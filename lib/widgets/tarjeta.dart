import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Tarjeta blanca con borde celeste: la superficie de contenido del rediseno.
class TarjetaAlma extends StatelessWidget {
  const TarjetaAlma({
    super.key,
    required this.hijo,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
    this.radio = MedidasAlma.radioTarjeta,
  });

  final Widget hijo;
  final EdgeInsetsGeometry padding;
  final double radio;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: ColoresAlma.blanco,
        borderRadius: BorderRadius.circular(radio),
        border: Border.all(
          color: ColoresAlma.bordeTarjeta,
          width: MedidasAlma.borde,
        ),
        boxShadow: MedidasAlma.sombraTarjeta,
      ),
      child: hijo,
    );
  }
}

/// Tarjeta de un dato leido: etiqueta chica arriba y valor grande abajo.
///
/// El lector de pantalla lee "etiqueta, valor" de una sola vez, para que no
/// queden como dos textos sueltos sin relacion.
class TarjetaDato extends StatelessWidget {
  const TarjetaDato({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.estiloValor = EstilosAlma.valorGrande,
    this.semantica,
  });

  final String etiqueta;
  final String valor;
  final TextStyle estiloValor;

  /// Reemplaza la lectura por defecto, para agregar salvedades.
  final String? semantica;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantica ?? '$etiqueta: $valor',
      excludeSemantics: true,
      child: TarjetaAlma(
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: EstilosAlma.etiqueta),
            const SizedBox(height: 2),
            Text(valor, style: estiloValor),
          ],
        ),
      ),
    );
  }
}

/// Franja informativa celeste: un dato de contexto que no pide accion.
class FranjaInfo extends StatelessWidget {
  const FranjaInfo({
    super.key,
    required this.texto,
    required this.icono,
    this.colorIcono = ColoresAlma.cyanIcono,
  });

  final String texto;
  final IconData icono;
  final Color colorIcono;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: MedidasAlma.altoFranja),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: ColoresAlma.franja,
        borderRadius: BorderRadius.circular(MedidasAlma.radioFranja),
        border: Border.all(
          color: ColoresAlma.bordeTarjeta,
          width: MedidasAlma.borde,
        ),
      ),
      child: Row(
        children: [
          Icon(icono, size: 26, color: colorIcono),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: EstilosAlma.textoFranja)),
        ],
      ),
    );
  }
}

/// Encabezado de pantalla: boton cuadrado de volver y titulo al lado.
class EncabezadoPantalla extends StatelessWidget {
  const EncabezadoPantalla({
    super.key,
    required this.titulo,
    required this.onVolver,
    this.subtitulo,
    this.icono = Icons.chevron_left,
    this.semanticaVolver = 'Volver',
  });

  final String titulo;

  /// En `null` no se dibuja el boton de volver.
  final VoidCallback? onVolver;

  final String? subtitulo;

  /// Chevron para volver, cruz para cerrar un formulario.
  final IconData icono;

  final String semanticaVolver;

  @override
  Widget build(BuildContext context) {
    final String? bajada = subtitulo;
    return Row(
      children: [
        if (onVolver != null) ...[
          Semantics(
            button: true,
            label: semanticaVolver,
            excludeSemantics: true,
            child: SizedBox(
              width: 52,
              height: 52,
              child: ElevatedButton(
                onPressed: onVolver,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ColoresAlma.blanco,
                  foregroundColor: ColoresAlma.azul,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(
                      color: ColoresAlma.bordeBoton,
                      width: MedidasAlma.borde,
                    ),
                  ),
                ),
                child: Icon(icono, size: 26),
              ),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: EstilosAlma.tituloPantalla,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (bajada != null) Text(bajada, style: EstilosAlma.subtitulo),
            ],
          ),
        ),
      ],
    );
  }
}

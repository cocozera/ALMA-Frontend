import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import 'botones.dart';

/// Tarjeta blanca: la superficie de contenido sobre el fondo azul.
class TarjetaAlma extends StatelessWidget {
  const TarjetaAlma({
    super.key,
    required this.hijo,
    this.padding = const EdgeInsets.all(20),
    this.radio = 18,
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
      ),
      child: hijo,
    );
  }
}

/// Encabezado de una tarjeta: icono navy y titulo, que ajusta si no entra.
class EncabezadoTarjeta extends StatelessWidget {
  const EncabezadoTarjeta({
    super.key,
    required this.icono,
    required this.titulo,
  });

  final IconData icono;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, color: ColoresAlma.navy, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titulo,
            style: EstilosAlma.titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Tarjeta de aviso sobre el fondo azul, con barra navy y signo de exclamacion.
class TarjetaAviso extends StatelessWidget {
  const TarjetaAviso({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ColoresAlma.aviso,
        border: Border(left: BorderSide(color: ColoresAlma.navy, width: 7)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 18, 18, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconoExclamacion(),
          const SizedBox(width: 14),
          Expanded(child: Text(texto, style: EstilosAlma.textoAviso)),
        ],
      ),
    );
  }
}

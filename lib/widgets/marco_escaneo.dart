import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Marco de escaneo: cuatro esquinas en L y, opcional, una linea de encuadre.
class MarcoEscaneo extends StatelessWidget {
  const MarcoEscaneo({
    super.key,
    required this.hijo,
    this.color = ColoresAlma.navy,
    this.lineaCentral = true,
    this.margen = 14,
  });

  final Widget hijo;
  final Color color;

  /// Linea horizontal a media altura que guia el encuadre de la caja.
  final bool lineaCentral;

  /// Separacion entre las esquinas del marco y el contenido.
  final double margen;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _PintorMarco(color: color, lineaCentral: lineaCentral),
      child: Padding(padding: EdgeInsets.all(margen), child: hijo),
    );
  }
}

class _PintorMarco extends CustomPainter {
  const _PintorMarco({required this.color, required this.lineaCentral});

  final Color color;
  final bool lineaCentral;

  @override
  void paint(Canvas lienzo, Size tam) {
    final pincel = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    final largo = math.min(tam.width, tam.height) * 0.22;
    void esquina(Offset origen, double haciaX, double haciaY) {
      lienzo.drawLine(origen, origen.translate(largo * haciaX, 0), pincel);
      lienzo.drawLine(origen, origen.translate(0, largo * haciaY), pincel);
    }

    const m = 2.0;
    esquina(const Offset(m, m), 1, 1);
    esquina(Offset(tam.width - m, m), -1, 1);
    esquina(Offset(m, tam.height - m), 1, -1);
    esquina(Offset(tam.width - m, tam.height - m), -1, -1);
    if (lineaCentral) {
      final medio = tam.height / 2;
      lienzo.drawLine(
        Offset(0, medio),
        Offset(tam.width, medio),
        pincel..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorMarco anterior) =>
      anterior.color != color || anterior.lineaCentral != lineaCentral;
}

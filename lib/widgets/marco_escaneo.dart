import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Visor de camara con el marco de encuadre.
class MarcoEscaneo extends StatelessWidget {
  const MarcoEscaneo({
    super.key,
    required this.hijo,
    this.alto = MedidasAlma.altoVisor,
  });

  final Widget hijo;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(MedidasAlma.radioVisor),
      child: Container(
        height: alto,
        width: double.infinity,
        decoration: BoxDecoration(
          color: ColoresAlma.visor,
          borderRadius: BorderRadius.circular(MedidasAlma.radioVisor),
          border: Border.all(
            color: ColoresAlma.bordeTarjeta,
            width: MedidasAlma.borde,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            hijo,
            const CustomPaint(painter: _PintorMarco()),
          ],
        ),
      ),
    );
  }
}

class _PintorMarco extends CustomPainter {
  const _PintorMarco();

  static const double _inset = 16;

  static const double _lado = 30;

  static const double _grosor = 4;

  static const double _radio = 8;

  @override
  void paint(Canvas lienzo, Size tam) {
    final pincel = Paint()
      ..color = ColoresAlma.cyanClaro
      ..strokeWidth = _grosor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    void esquina(double x, double y, double signoX, double signoY) {
      final ruta = Path()
        ..moveTo(x + signoX * _lado, y)
        ..lineTo(x + signoX * _radio, y)
        ..quadraticBezierTo(x, y, x, y + signoY * _radio)
        ..lineTo(x, y + signoY * _lado);
      lienzo.drawPath(ruta, pincel);
    }

    final double der = tam.width - _inset;
    final double aba = tam.height - _inset;
    esquina(_inset, _inset, 1, 1);
    esquina(der, _inset, -1, 1);
    esquina(_inset, aba, 1, -1);
    esquina(der, aba, -1, -1);
  }

  @override
  bool shouldRepaint(_PintorMarco anterior) => false;
}

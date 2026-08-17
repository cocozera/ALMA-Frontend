import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Visor de camara del rediseno: caja oscura redondeada con marco de encuadre.
///
/// El marco son cuatro esquinas en L celestes y una linea de barrido a media
/// altura. Es una ayuda para quien ve algo; quien no ve se guia por la voz y
/// por la vibracion, no por esto.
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

  /// Separacion de las esquinas respecto del borde del visor.
  static const double _inset = 16;

  /// Lado de cada esquina en L.
  static const double _lado = 30;

  static const double _grosor = 4;

  /// Redondeo de la punta exterior de cada esquina.
  static const double _radio = 8;

  @override
  void paint(Canvas lienzo, Size tam) {
    final pincel = Paint()
      ..color = ColoresAlma.cyanClaro
      ..strokeWidth = _grosor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Cada esquina se dibuja como un trazo en L con la punta redondeada.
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

    // Linea de barrido con resplandor, al 46 % de la altura como el prototipo.
    final double medio = tam.height * 0.46;
    final franja = Rect.fromLTWH(0, medio - _grosor / 2, tam.width, _grosor);
    lienzo.drawRect(
      franja,
      Paint()
        ..color = ColoresAlma.cyan.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
    );
    lienzo.drawRect(franja, Paint()..color = ColoresAlma.cyan);
  }

  @override
  bool shouldRepaint(_PintorMarco anterior) => false;
}

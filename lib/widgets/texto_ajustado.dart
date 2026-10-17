import 'package:flutter/material.dart';

/// Texto que no parte palabras al medio: si una no entra, achica la letra lo justo.
class TextoAjustado extends StatelessWidget {
  const TextoAjustado(this.texto, {super.key, required this.estilo});

  final String texto;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) {
    final escalaTexto = MediaQuery.textScalerOf(context);
    final direccion = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, limites) {
        final ancho = limites.maxWidth;
        var estiloFinal = estilo;
        if (ancho.isFinite) {
          final palabras = texto.split(RegExp(r'\s+'));
          var masAncha = 0.0;
          for (final palabra in palabras) {
            final medida = TextPainter(
              text: TextSpan(text: palabra, style: estilo),
              textDirection: direccion,
              textScaler: escalaTexto,
              maxLines: 1,
            )..layout();
            if (medida.width > masAncha) masAncha = medida.width;
            medida.dispose();
          }
          if (masAncha > ancho && estilo.fontSize != null) {
            // Un poco menos que el ancho justo, para que el redondeo no la vuelva a partir.
            final factor = ancho / masAncha * 0.98;
            estiloFinal = estilo.copyWith(fontSize: estilo.fontSize! * factor);
          }
        }
        return Text(texto, style: estiloFinal);
      },
    );
  }
}

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// Pantalla de resultado de la identificacion.
///
/// Presenta marca, droga y dosis de forma accesible. Respeta el criterio de
/// seguridad del proyecto: nunca muestra como cierto un campo que no se leyo con
/// confianza, comunica la informacion parcial que si se pudo leer, y ante una
/// lectura poco clara pide repetir la captura. Al abrirse, resume el resultado
/// por el lector de pantalla.
class PantallaResultado extends StatefulWidget {
  const PantallaResultado({super.key, required this.identificacion});

  final Identificacion identificacion;

  @override
  State<PantallaResultado> createState() => _PantallaResultadoState();
}

class _PantallaResultadoState extends State<PantallaResultado> {
  @override
  void initState() {
    super.initState();
    // Anuncia el resumen apenas se muestra la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  /// Construye el texto a comunicar por voz segun lo que se pudo leer.
  String _resumen() {
    final id = widget.identificacion;
    final partes = <String>[];
    if (id.marca?.valor != null) partes.add('Marca ${id.marca!.valor}');
    if (id.droga?.valor != null) partes.add('droga ${id.droga!.valor}');
    if (id.dosis?.valor != null) partes.add('dosis ${id.dosis!.valor}');
    if (partes.isEmpty) {
      return 'No se pudo leer con claridad. Volvé a intentar la captura.';
    }
    final texto = '${partes.join(', ')}.';
    return id.confiable ? texto : '$texto ${id.alertas.join(' ')}';
  }

  void _escuchar() => anunciar(context, _resumen());

  /// El reporte queda en la sesion: el envio al backend es un paso posterior.
  void _reportar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Gracias. El resultado quedó marcado como incorrecto.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.identificacion;
    final sinLectura = id.marca?.valor == null &&
        id.droga?.valor == null &&
        id.dosis?.valor == null;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (sinLectura)
                      TarjetaAviso(
                        texto: id.alertas.isNotEmpty
                            ? id.alertas.first
                            : 'No se pudo leer con claridad. Volvé a intentar.',
                      )
                    else ...[
                      TarjetaDato(
                        etiqueta: 'NOMBRE COMERCIAL',
                        valor: id.marca?.valor,
                      ),
                      const SizedBox(height: 14),
                      TarjetaDato(
                        etiqueta: 'PRINCIPIO ACTIVO',
                        valor: id.droga?.valor,
                      ),
                      const SizedBox(height: 14),
                      TarjetaDato(etiqueta: 'DOSIS', valor: id.dosis?.valor),
                      if (!id.confiable)
                        for (final alerta in id.alertas) ...[
                          const SizedBox(height: 14),
                          TarjetaAviso(texto: alerta),
                        ],
                    ],
                    if (kDebugMode) _DebugOcr(id: id),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (!sinLectura) ...[
                BotonAlma(
                  texto: 'ESCUCHAR DE NUEVO',
                  icono: Icons.volume_up,
                  estilo: EstiloBoton.secundario,
                  onPressed: _escuchar,
                  semantica: 'Escuchar de nuevo. Repite el resultado en voz alta.',
                ),
                const SizedBox(height: 12),
              ],
              BotonAlma(
                texto: 'VOLVER A ESCANEAR',
                icono: Icons.photo_camera,
                onPressed: () => Navigator.of(context).pop(),
                semantica: 'Volver a escanear. Abre la cámara otra vez.',
              ),
              const SizedBox(height: 12),
              BotonAlma(
                texto: 'REPORTAR RESULTADO',
                icono: Icons.close,
                estilo: EstiloBoton.destructivo,
                onPressed: _reportar,
                semantica: 'Reportar resultado. Avisá si la lectura es errónea.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de un dato identificado: etiqueta en cyan y valor grande en navy.
///
/// Si el backend no leyo el campo con confianza, [valor] llega en `null` y la
/// tarjeta lo dice explicitamente en vez de inventar un dato.
class TarjetaDato extends StatelessWidget {
  const TarjetaDato({super.key, required this.etiqueta, required this.valor});

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    final leido = valor != null;
    final descripcion =
        leido ? '$etiqueta: $valor' : '$etiqueta: no se pudo leer';
    return Semantics(
      label: descripcion,
      excludeSemantics: true,
      child: TarjetaAlma(
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: EstilosAlma.etiqueta),
            const SizedBox(height: 6),
            Text(
              leido ? valor! : 'No se pudo leer',
              style: EstilosAlma.valor.copyWith(
                fontStyle: leido ? FontStyle.normal : FontStyle.italic,
                color: leido
                    ? ColoresAlma.navy
                    : ColoresAlma.navy.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel de diagnostico (solo en debug): texto crudo del OCR y su confianza.
class _DebugOcr extends StatelessWidget {
  const _DebugOcr({required this.id});

  final Identificacion id;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: TarjetaAlma(
        padding: const EdgeInsets.all(12),
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DEBUG · OCR (confianza ${id.confianzaOcr.toStringAsFixed(1)})',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: ColoresAlma.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              id.textoOcr.isEmpty ? '(sin texto)' : id.textoOcr,
              style: const TextStyle(
                fontSize: 13,
                fontFamily: 'monospace',
                color: ColoresAlma.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

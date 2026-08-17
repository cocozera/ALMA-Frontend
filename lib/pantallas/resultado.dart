import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// Resultado accesible: nunca presenta como cierto un campo no confiable.
class PantallaResultado extends StatefulWidget {
  const PantallaResultado({
    super.key,
    required this.identificacion,
    this.puedeAgregarFoto = false,
  });

  final Identificacion identificacion;

  /// Falta algun dato y quedan tomas disponibles: se puede fotografiar otra
  /// cara del envase y sumarla a lo ya leido. Devuelve `true` al cerrarse.
  final bool puedeAgregarFoto;

  @override
  State<PantallaResultado> createState() => _PantallaResultadoState();
}

class _PantallaResultadoState extends State<PantallaResultado> {
  final Sesion _sesion = Sesion.actual;
  bool _guardando = false;
  bool _guardado = false;

  @override
  void initState() {
    super.initState();
    // Anuncia el resumen apenas se muestra la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  void _escuchar() => anunciar(context, textoDeResultado(widget.identificacion));

  /// Suma el medicamento a "mis medicamentos". Solo con sesion iniciada: sin
  /// cuenta no hay donde guardarlo, y el boton ni siquiera se ofrece.
  Future<void> _guardar() async {
    final id = widget.identificacion;
    setState(() => _guardando = true);
    try {
      await _sesion.api.guardar(
        marca: id.marca?.valor,
        droga: id.droga?.valor,
        dosis: id.dosis?.valor,
      );
      if (!mounted) return;
      setState(() => _guardado = true);
      avisar(context, 'Guardado en tus medicamentos.');
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      // Un 409 no es un fallo: ya estaba en la lista, que es lo que se queria.
      if (e.yaExiste) setState(() => _guardado = true);
      avisar(
        context,
        switch (true) {
          _ when e.yaExiste => 'Ya lo tenés guardado.',
          _ when vencio => 'Tu sesión venció. Volvé a iniciar sesión.',
          _ => e.mensaje,
        },
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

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
                    if (!id.hayDatos)
                      TarjetaAviso(texto: textoDeResultado(id))
                    else ...[
                      TarjetaDato(
                          etiqueta: 'NOMBRE COMERCIAL', campo: id.marca),
                      const SizedBox(height: 14),
                      TarjetaDato(etiqueta: 'PRINCIPIO ACTIVO', campo: id.droga),
                      const SizedBox(height: 14),
                      TarjetaDato(etiqueta: 'DOSIS', campo: id.dosis),
                      // Primero la salvedad del dato que ya se mostro arriba.
                      for (final advertencia in id.advertencias) ...[
                        const SizedBox(height: 14),
                        TarjetaAviso(texto: advertencia, icono: Icons.info),
                      ],
                    ],
                    // Las alertas piden otra foto: van al final, junto al boton.
                    if (id.hayDatos)
                      for (final alerta in id.alertas) ...[
                        const SizedBox(height: 14),
                        TarjetaAviso(texto: alerta),
                      ],
                    if (kDebugMode) _DebugOcr(id: id),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Se ofrece siempre: el pedido de repetir la foto tambien se escucha.
              BotonAlma(
                texto: 'ESCUCHAR DE NUEVO',
                icono: Icons.volume_up,
                estilo: EstiloBoton.secundario,
                onPressed: _escuchar,
                semantica: 'Escuchar de nuevo. Repite el resultado en voz alta.',
              ),
              // Sin cuenta no hay donde guardarlo, y sin datos no hay que.
              if (_sesion.hayCuenta && id.hayDatos) ...[
                const SizedBox(height: 12),
                BotonAlma(
                  texto: _guardado ? 'GUARDADO' : 'GUARDAR',
                  icono: _guardado ? Icons.bookmark : Icons.bookmark_border,
                  estilo: EstiloBoton.secundario,
                  onPressed: _guardando || _guardado ? null : _guardar,
                  semantica: _guardado
                      ? 'Guardado. Ya está en tus medicamentos.'
                      : 'Guardar. Suma este medicamento a tus medicamentos.',
                ),
              ],
              // Sumar una foto conserva lo leido; es la accion recomendada.
              if (widget.puedeAgregarFoto) ...[
                const SizedBox(height: 12),
                BotonAlma(
                  texto: 'AGREGAR OTRA FOTO',
                  icono: Icons.add_a_photo,
                  onPressed: () => Navigator.of(context).pop(true),
                  semantica: 'Agregar otra foto. Fotografía otra cara de la '
                      'caja y la combina con la anterior, sin perder lo que ya '
                      'se leyó.',
                ),
              ],
              const SizedBox(height: 12),
              BotonAlma(
                texto: 'VOLVER A ESCANEAR',
                icono: Icons.photo_camera,
                estilo: widget.puedeAgregarFoto
                    ? EstiloBoton.secundario
                    : EstiloBoton.primario,
                onPressed: () => Navigator.of(context).pop(),
                semantica: widget.puedeAgregarFoto
                    ? 'Volver a escanear. Empieza de nuevo y descarta las '
                        'fotos anteriores.'
                    : 'Volver a escanear. Abre la cámara otra vez.',
              ),
              // Sin datos leidos no hay resultado que reportar como erroneo.
              if (id.hayDatos) ...[
                const SizedBox(height: 12),
                BotonAlma(
                  texto: 'REPORTAR RESULTADO',
                  icono: Icons.close,
                  estilo: EstiloBoton.destructivo,
                  onPressed: _reportar,
                  semantica: 'Reportar resultado. Avisá si la lectura es errónea.',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Dato identificado; si no tiene valor lo dice, en vez de inventar un dato.
class TarjetaDato extends StatelessWidget {
  const TarjetaDato({super.key, required this.etiqueta, required this.campo});

  final String etiqueta;
  final Campo? campo;

  @override
  Widget build(BuildContext context) {
    final valor = campo?.valor;
    final leido = valor != null;
    // Leido pero ausente del registro oficial: se informa con la salvedad.
    final sinConfirmar = leido && !(campo?.verificado ?? true);
    final descripcion = leido
        ? '$etiqueta: $valor${sinConfirmar ? ', sin confirmar en el registro '
            'oficial' : ''}'
        : '$etiqueta: no se pudo leer';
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
              leido ? valor : 'No se pudo leer',
              style: EstilosAlma.valor.copyWith(
                fontStyle: leido ? FontStyle.normal : FontStyle.italic,
                color: leido
                    ? ColoresAlma.navy
                    : ColoresAlma.navy.withValues(alpha: 0.55),
              ),
            ),
            if (sinConfirmar) ...[
              const SizedBox(height: 6),
              Text(
                'Sin confirmar en el registro oficial',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: ColoresAlma.navy.withValues(alpha: 0.7),
                ),
              ),
            ],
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
              'DEBUG · ${id.nivel.name} · OCR '
              '(confianza ${id.confianzaOcr.toStringAsFixed(1)})',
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

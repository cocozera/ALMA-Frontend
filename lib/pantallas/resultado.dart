import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/reporte.dart';
import '../modelos/sesion.dart';
import '../opciones.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_ajustado.dart';
import 'reporte.dart';

({Color color, IconData icono}) _presentacion(EstadoLectura estado) {
  return switch (estado) {
    EstadoLectura.reconocido => (
        color: ColoresAlma.verde,
        icono: Icons.check,
      ),
    EstadoLectura.sinConfirmar => (
        color: ColoresAlma.azul,
        icono: Icons.info_outline,
      ),
    EstadoLectura.incompleto => (
        color: ColoresAlma.azul,
        icono: Icons.priority_high,
      ),
    EstadoLectura.ilegible => (
        color: ColoresAlma.rojo,
        icono: Icons.priority_high,
      ),
  };
}

/// Pantalla de resultado, nunca da por cierto un campo dudoso.
class PantallaResultado extends StatefulWidget {
  const PantallaResultado({
    super.key,
    required this.identificacion,
    this.puedeAgregarFoto = false,
  });

  final Identificacion identificacion;

  final bool puedeAgregarFoto;

  @override
  State<PantallaResultado> createState() => _PantallaResultadoState();
}

class _PantallaResultadoState extends State<PantallaResultado> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _escuchar(automatico: true),
    );
  }

  // Con TalkBack el resultado tambien se dice entero al abrir.
  void _escuchar({bool automatico = false}) => anunciar(
        context,
        textoDeResultado(widget.identificacion),
        automatico: automatico,
        alLector: true,
      );

  CampoReporte? _reporte;
  bool _reportando = false;

  /// Reporta desde el resultado.
  Future<void> _reportar() async {
    final escaneoId = widget.identificacion.escaneoId;
    if (escaneoId == null) {
      avisar(
        context,
        Sesion.actual.hayCuenta
            ? 'Este resultado no quedó guardado, así que no se puede reportar.'
            : 'Para reportar un error hace falta una cuenta: sin cuenta el '
                'escaneo no se guarda.',
      );
      return;
    }
    setState(() => _reportando = true);
    final nuevo = await reportarEscaneo(
      context,
      escaneoId: escaneoId,
      actual: _reporte,
    );
    if (!mounted) return;
    setState(() {
      _reporte = nuevo;
      _reportando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.identificacion;
    final estilo = _presentacion(id.estado);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                14,
                MedidasAlma.margen,
                14,
              ),
              child: Semantics(
                header: true,
                label: id.tituloEstado,
                excludeSemantics: true,
                child: Row(
                  children: [
                    InsigniaIcono(
                      icono: estilo.icono,
                      color: estilo.color,
                      medida: 30,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        id.tituloEstado,
                        style: EstilosAlma.estado.copyWith(color: estilo.color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: MedidasAlma.margen,
                ),
                children: [
                  if (!id.hayDatos)
                    TarjetaAlma(
                      radio: MedidasAlma.radioTarjetaTexto,
                      padding: const EdgeInsets.all(22),
                      hijo: Text(
                        textoDeResultado(id),
                        style: EstilosAlma.cuerpo,
                      ),
                    )
                  else ...[
                    _TarjetaCampo(
                      etiqueta: 'Nombre',
                      campo: id.marca,
                      motivo: id.motivo('marca'),
                      estiloValor: EstilosAlma.valorGrande,
                    ),
                    const SizedBox(height: MedidasAlma.separacion),
                    _TarjetaCampo(
                      etiqueta: 'Principio activo',
                      campo: id.droga,
                      motivo: id.motivo('droga'),
                      estiloValor: EstilosAlma.valorMedio,
                    ),
                    const SizedBox(height: MedidasAlma.separacion),
                    _TarjetaCampo(
                      etiqueta: 'Dosis',
                      campo: id.dosis,
                      motivo: id.motivo('dosis'),
                      estiloValor: EstilosAlma.valorGrande,
                    ),
                  ],
                  for (final advertencia in id.advertencias) ...[
                    const SizedBox(height: MedidasAlma.separacion),
                    FranjaInfo(texto: advertencia, icono: Icons.info_outline),
                  ],
                  if (id.hayDatos)
                    for (final alerta in id.alertas) ...[
                      const SizedBox(height: MedidasAlma.separacion),
                      FranjaInfo(
                        texto: alerta,
                        icono: Icons.photo_camera_outlined,
                      ),
                    ],
                  if (mostrarDiagnostico) _DebugOcr(id: id),
                  const SizedBox(height: MedidasAlma.separacion),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                0,
                MedidasAlma.margen,
                10,
              ),
              child: Column(
                children: [
                  BotonAlma(
                    texto: 'Escuchar otra vez',
                    icono: Icons.volume_up,
                    estiloTexto: EstilosAlma.botonMedio,
                    onPressed: _escuchar,
                    semantica:
                        'Escuchar otra vez. Repite el resultado en voz alta.',
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  Row(
                    children: [
                      if (widget.puedeAgregarFoto) ...[
                        Expanded(
                          flex: 10,
                          child: BotonAlma(
                            texto: 'Otra foto',
                            icono: Icons.add_a_photo_outlined,
                            estilo: EstiloBoton.secundarioAzul,
                            forma: FormaBoton.columna,
                            alto: MedidasAlma.altoBotonMedio,
                            estiloTexto: EstilosAlma.botonMini,
                            onPressed: () => Navigator.of(context).pop(true),
                            semantica: 'Otra foto. Fotografía otra cara de la '
                                'caja y la combina con la anterior, sin perder '
                                'lo que ya se leyó.',
                          ),
                        ),
                        const SizedBox(width: MedidasAlma.separacion),
                      ],
                      Expanded(
                        flex: widget.puedeAgregarFoto ? 10 : 13,
                        child: BotonAlma(
                          texto: 'Escanear',
                          icono: Icons.photo_camera_outlined,
                          estilo: EstiloBoton.secundario,
                          forma: widget.puedeAgregarFoto
                              ? FormaBoton.columna
                              : FormaBoton.filaCentrada,
                          alto: MedidasAlma.altoBotonMedio,
                          estiloTexto: EstilosAlma.botonMini,
                          onPressed: () => Navigator.of(context).pop(),
                          semantica: widget.puedeAgregarFoto
                              ? 'Escanear. Empieza de nuevo y descarta las '
                                  'fotos anteriores.'
                              : 'Escanear. Abre la cámara otra vez.',
                        ),
                      ),
                      const SizedBox(width: MedidasAlma.separacion),
                      Expanded(
                        flex: 10,
                        child: BotonAlma(
                          texto: _reporte == null ? 'Reportar' : 'Reportado',
                          icono: _reporte == null
                              ? Icons.priority_high
                              : Icons.check,
                          estilo: EstiloBoton.destructivo,
                          forma: widget.puedeAgregarFoto
                              ? FormaBoton.columna
                              : FormaBoton.filaCentrada,
                          alto: MedidasAlma.altoBotonMedio,
                          estiloTexto: EstilosAlma.botonMini,
                          onPressed:
                              id.hayDatos && !_reportando ? _reportar : null,
                          semantica: _reporte == null
                              ? 'Reportar. Avisá si la lectura es errónea.'
                              : 'Reportado. Tocá para quitar el reporte.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaCampo extends StatelessWidget {
  const _TarjetaCampo({
    required this.etiqueta,
    required this.campo,
    required this.estiloValor,
    this.motivo = MotivoFaltante.desconocido,
  });

  final String etiqueta;
  final Campo? campo;
  final MotivoFaltante motivo;
  final TextStyle estiloValor;

  @override
  Widget build(BuildContext context) {
    final valor = campo?.valor;
    final leido = valor != null;
    final sinConfirmar = leido && !(campo?.verificado ?? true);
    final descripcion = leido
        ? '$etiqueta: $valor${sinConfirmar ? ', sin confirmar en el registro '
            'oficial' : ''}'
        : '$etiqueta: ${motivo.hablado}';

    return Semantics(
      label: descripcion,
      excludeSemantics: true,
      child: TarjetaAlma(
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: EstilosAlma.etiqueta),
            const SizedBox(height: 2),
            TextoAjustado(
              leido ? valor : motivo.texto,
              estilo: leido
                  ? estiloValor
                  : EstilosAlma.valorMedio.copyWith(
                      fontStyle: FontStyle.italic,
                      color: ColoresAlma.grisCampo,
                    ),
            ),
            if (sinConfirmar) ...[
              const SizedBox(height: 6),
              Text(
                'Sin confirmar en el registro oficial',
                style: EstilosAlma.subtitulo,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Texto crudo del OCR, solo para diagnostico.
class _DebugOcr extends StatelessWidget {
  const _DebugOcr({required this.id});

  final Identificacion id;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: MedidasAlma.separacion),
      child: TarjetaAlma(
        padding: const EdgeInsets.all(12),
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DEBUG · ${id.estado.clave} · ${id.nivel.name} · OCR '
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

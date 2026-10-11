import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/reporte.dart';
import '../modelos/sesion.dart';
import '../opciones.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import 'reporte.dart';

/// Como se presenta cada estado de lectura.
///
/// El titulo lo escribe el backend (`titulo_estado`); lo que se decide aca es
/// el color y el icono, que es lo que ninguna respuesta puede traer. La escala
/// va de verde a rojo y usa solo colores del prototipo.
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

/// El aviso legal ya se dijo en esta apertura de la app.
bool _avisoLegalDicho = false;

/// Vuelve a dejar pendiente el aviso legal, como al abrir la app (pruebas).
@visibleForTesting
void reiniciarAvisoLegal() => _avisoLegalDicho = false;

class _PantallaResultadoState extends State<PantallaResultado> {
  @override
  void initState() {
    super.initState();
    // Anuncia el resumen apenas se muestra la pantalla.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _escuchar(automatico: true),
    );
  }

  void _escuchar({bool automatico = false}) {
    var texto = textoDeResultado(widget.identificacion);
    // La salvedad suena en el primer resultado de cada apertura, no en todos.
    if (automatico && !_avisoLegalDicho && widget.identificacion.hayDatos) {
      _avisoLegalDicho = true;
      texto = '$texto $avisoLegal';
    }
    anunciar(context, texto, automatico: automatico);
  }

  /// Si ya se reporto este resultado, para mostrar "Reportado" y poder
  /// retirarlo sin salir de la pantalla.
  CampoReporte? _reporte;
  bool _reportando = false;

  /// Reporta desde aca mismo, con la caja en la mano: si hubiera que ir a
  /// buscar el escaneo al historial despues, muchos errores no se reportarian.
  Future<void> _reportar() async {
    final escaneoId = widget.identificacion.escaneoId;
    if (escaneoId == null) {
      // Sin escaneo guardado no hay a que dirigir el reporte. Se explica en vez
      // de deshabilitar el boton, que con lector de pantalla no dice por que.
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
                  // Sin nada leido las tres tarjetas vacias solo hacen ruido:
                  // se explica en una sola, con el texto que arma el backend.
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
                      estiloValor: EstilosAlma.valorGrande,
                    ),
                    const SizedBox(height: MedidasAlma.separacion),
                    _TarjetaCampo(
                      etiqueta: 'Principio activo',
                      campo: id.droga,
                      estiloValor: EstilosAlma.valorMedio,
                    ),
                    const SizedBox(height: MedidasAlma.separacion),
                    _TarjetaCampo(
                      etiqueta: 'Dosis',
                      campo: id.dosis,
                      estiloValor: EstilosAlma.valorGrande,
                    ),
                  ],
                  // La salvedad de un dato que si se mostro: no pide otra foto.
                  for (final advertencia in id.advertencias) ...[
                    const SizedBox(height: MedidasAlma.separacion),
                    FranjaInfo(texto: advertencia, icono: Icons.info_outline),
                  ],
                  // Las alertas si piden otra foto, por eso van con la camara.
                  if (id.hayDatos)
                    for (final alerta in id.alertas) ...[
                      const SizedBox(height: MedidasAlma.separacion),
                      FranjaInfo(
                        texto: alerta,
                        icono: Icons.photo_camera_outlined,
                      ),
                    ],
                  if (mostrarDiagnostico) _DebugOcr(id: id),
                  if (id.hayDatos) ...[
                    const SizedBox(height: MedidasAlma.separacion),
                    const Text(
                      'ALMA no reemplaza la consulta con un profesional de la '
                      'salud.',
                      textAlign: TextAlign.center,
                      style: EstilosAlma.subtitulo,
                    ),
                  ],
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
                      // Sumar una foto conserva lo ya leido y es la accion
                      // recomendada cuando falto un dato. Entra en la misma
                      // fila, en vez de como boton aparte, para no empujar el
                      // resto de la pantalla cada vez que la lectura sale
                      // incompleta.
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
                          // Sin datos leidos no hay resultado que reportar.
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

/// Tarjeta de un dato leido. Si no tiene valor lo dice, en vez de inventarlo.
class _TarjetaCampo extends StatelessWidget {
  const _TarjetaCampo({
    required this.etiqueta,
    required this.campo,
    required this.estiloValor,
  });

  final String etiqueta;
  final Campo? campo;
  final TextStyle estiloValor;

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
            const SizedBox(height: 2),
            Text(
              leido ? valor : 'No se pudo leer',
              style: leido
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

/// Panel de diagnostico (solo con [mostrarDiagnostico]): texto crudo del OCR y su confianza.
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

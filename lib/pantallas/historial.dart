import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/cuenta.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/estado_servicio.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/dialogo_opciones.dart';
import '../widgets/tarjeta.dart';
import 'captura.dart';
import 'reporte.dart';

/// Lo que se puede hacer con un escaneo desde su boton de opciones.
enum _AccionEscaneo { reportar, borrar }

/// Identificaciones guardadas, de GET /usuario/escaneos. Solo existen con
/// cuenta: sin sesion el backend no guarda nada y no hay historial que ver.
class PantallaHistorial extends StatefulWidget {
  const PantallaHistorial({super.key});

  @override
  State<PantallaHistorial> createState() => _PantallaHistorialState();
}

class _PantallaHistorialState extends State<PantallaHistorial> {
  final Sesion _sesion = Sesion.actual;
  List<Escaneo> _escaneos = const [];
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
    EstadoServicio.actual?.addListener(_alVolverElServicio);
  }

  /// Si la carga habia fallado por la caida, se reintenta sola al volver.
  void _alVolverElServicio() {
    final estado = EstadoServicio.actual;
    if (estado != null && !estado.caido && _error != null && mounted) _cargar();
  }

  @override
  void dispose() {
    EstadoServicio.actual?.removeListener(_alVolverElServicio);
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final escaneos = await _sesion.api.escaneos();
      if (!mounted) return;
      setState(() {
        _escaneos = escaneos;
        _cargando = false;
      });
      anunciar(context, _resumenDeCarga(escaneos.length), automatico: true);
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      setState(() {
        _error = vencio ? 'Tu sesión venció. Volvé a iniciar sesión.' : e.mensaje;
        _cargando = false;
      });
    }
  }

  /// Lo primero que se escucha al abrir: cuantos hay, sin tener que recorrer.
  String _resumenDeCarga(int cantidad) {
    if (cantidad == 0) return 'Tu historial está vacío.';
    if (cantidad == 1) return 'Tenés 1 medicamento en el historial.';
    return 'Tenés $cantidad medicamentos en el historial.';
  }

  /// Opciones de un escaneo: reportarlo o borrarlo del historial.
  Future<void> _opciones(Escaneo escaneo) async {
    final accion = await mostrarOpciones<_AccionEscaneo?>(
      context,
      titulo: _tituloDe(escaneo),
      icono: Icons.more_horiz,
      opciones: [
        OpcionDialogo(
          texto: escaneo.reporte == null
              ? 'Reportar un error'
              : 'Quitar el reporte',
          icono: escaneo.reporte == null ? Icons.priority_high : Icons.undo,
          valor: _AccionEscaneo.reportar,
        ),
        const OpcionDialogo(
          texto: 'Borrar del historial',
          icono: Icons.delete_outline,
          valor: _AccionEscaneo.borrar,
          estilo: EstiloBoton.destructivo,
        ),
        const OpcionDialogo(
          texto: 'Cancelar',
          icono: Icons.chevron_left,
          valor: null,
          estilo: EstiloBoton.secundarioOscuro,
        ),
      ],
    );
    if (!mounted) return;
    switch (accion) {
      case _AccionEscaneo.reportar:
        await _reportar(escaneo);
      case _AccionEscaneo.borrar:
        await _borrar(escaneo);
      case null:
        break;
    }
  }

  /// Reporta, o quita el reporte si ya estaba: la eleccion ya se hizo en las
  /// opciones, no se vuelve a preguntar.
  Future<void> _reportar(Escaneo escaneo) async {
    final nuevo = escaneo.reporte == null
        ? await reportarEscaneo(context, escaneoId: escaneo.id)
        : (await quitarReporte(context, escaneoId: escaneo.id)
            ? null
            : escaneo.reporte);
    if (!mounted || nuevo == escaneo.reporte) return;
    setState(() {
      _escaneos = [
        for (final e in _escaneos)
          e.id == escaneo.id ? e.conReporte(nuevo) : e,
      ];
    });
  }

  /// Pide confirmacion antes de un borrado: ninguno de los dos se deshace.
  Future<bool> _confirmar(String titulo, String cuerpo) async {
    final si = await mostrarOpciones<bool>(
      context,
      titulo: titulo,
      cuerpo: cuerpo,
      icono: Icons.delete_outline,
      colorIcono: ColoresAlma.rojo,
      opciones: const [
        OpcionDialogo(
          texto: 'Cancelar',
          icono: Icons.chevron_left,
          valor: false,
          estilo: EstiloBoton.secundarioOscuro,
        ),
        OpcionDialogo(
          texto: 'Borrar',
          icono: Icons.delete_outline,
          valor: true,
          estilo: EstiloBoton.destructivo,
        ),
      ],
    );
    return si == true;
  }

  Future<void> _borrar(Escaneo escaneo) async {
    final titulo = _tituloDe(escaneo);
    final confirmado = await _confirmar(
      '¿Borrar $titulo?',
      'Se quita de tu historial. No se puede deshacer.',
    );
    if (!confirmado) return;
    await _intentar(() async {
      await _sesion.api.borrarEscaneo(escaneo.id);
      if (!mounted) return;
      setState(() {
        _escaneos = [
          for (final e in _escaneos)
            if (e.id != escaneo.id) e,
        ];
      });
      avisar(context, 'Se borró $titulo del historial.');
    });
  }

  /// Borra todo el historial. Antes la unica forma era eliminar la cuenta
  /// entera, y para un dato de salud eso es poco control.
  Future<void> _vaciar() async {
    final confirmado = await _confirmar(
      '¿Borrar todo el historial?',
      'Se borran todos tus escaneos. Tu cuenta sigue activa. '
          'No se puede deshacer.',
    );
    if (!confirmado) return;
    await _intentar(() async {
      await _sesion.api.vaciarHistorial();
      if (!mounted) return;
      setState(() => _escaneos = const []);
      avisar(context, 'Se borró todo tu historial.');
    });
  }

  /// Corre una accion contra el backend y avisa si falla.
  Future<void> _intentar(Future<void> Function() accion) async {
    try {
      await accion();
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      avisar(
        context,
        vencio ? 'Tu sesión venció. Volvé a iniciar sesión.' : e.mensaje,
      );
    }
  }

  void _escanear() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCaptura()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                14,
                MedidasAlma.margen,
                0,
              ),
              child: EncabezadoPantalla(
                titulo: 'Mi historial',
                subtitulo: 'Últimos escaneos',
                onVolver: () => Navigator.of(context).pop(),
                semanticaVolver: 'Cerrar el historial.',
              ),
            ),
            Expanded(child: _contenido()),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                MedidasAlma.separacion,
                MedidasAlma.margen,
                10,
              ),
              child: BotonAlma(
                texto: 'Escanear otro',
                icono: Icons.photo_camera_outlined,
                estiloTexto: EstilosAlma.botonMedio,
                onPressed: _escanear,
                semantica: 'Escanear otro. Abre la cámara.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: ColoresAlma.azul),
      );
    }
    final relleno = const EdgeInsets.fromLTRB(
      MedidasAlma.margen,
      18,
      MedidasAlma.margen,
      MedidasAlma.separacion,
    );
    final error = _error;
    if (error != null) {
      return ListView(
        padding: relleno,
        children: [
          FranjaInfo(
            texto: error,
            icono: Icons.priority_high,
            colorIcono: ColoresAlma.rojo,
          ),
          const SizedBox(height: MedidasAlma.separacion),
          BotonAlma(
            texto: 'Reintentar',
            icono: Icons.refresh,
            estilo: EstiloBoton.secundarioAzul,
            alto: MedidasAlma.altoBotonMedio,
            estiloTexto: EstilosAlma.botonChico,
            onPressed: _cargar,
            semantica: 'Reintentar. Vuelve a pedir el historial.',
          ),
        ],
      );
    }
    if (_escaneos.isEmpty) {
      return ListView(
        padding: relleno,
        children: [
          TarjetaAlma(
            radio: MedidasAlma.radioTarjetaTexto,
            padding: const EdgeInsets.all(22),
            hijo: const Text(
              'Todavía no escaneaste ningún medicamento.',
              style: EstilosAlma.cuerpo,
            ),
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: relleno,
        children: [
          for (final escaneo in _escaneos) ...[
            _TarjetaEscaneo(
              escaneo: escaneo,
              onOpciones: () => _opciones(escaneo),
            ),
            const SizedBox(height: MedidasAlma.separacion),
          ],
          // Al final de la lista y no fija abajo: es una accion rara e
          // irreversible, no tiene que quedar a mano de un toque distraido.
          const SizedBox(height: MedidasAlma.separacion),
          BotonAlma(
            texto: 'Borrar todo el historial',
            icono: Icons.delete_outline,
            estilo: EstiloBoton.destructivo,
            alto: MedidasAlma.altoBotonChico,
            estiloTexto: EstilosAlma.botonChico,
            onPressed: _vaciar,
            semantica: 'Borrar todo el historial. Pide confirmación.',
          ),
        ],
      ),
    );
  }
}

/// Como se nombra un escaneo: la marca, o la droga si la marca no se leyo.
String _tituloDe(Escaneo escaneo) =>
    escaneo.marca ?? escaneo.droga ?? 'No se pudo leer';

/// Un escaneo del historial: fecha, marca, detalle, escuchar y opciones.
class _TarjetaEscaneo extends StatelessWidget {
  const _TarjetaEscaneo({required this.escaneo, required this.onOpciones});

  final Escaneo escaneo;

  /// Abre las opciones del escaneo: reportarlo o borrarlo.
  final VoidCallback onOpciones;

  @override
  Widget build(BuildContext context) {
    final resumen = textoDeEscaneo(escaneo);
    final dosisSinConfirmar =
        escaneo.dosis != null && !escaneo.verificado('dosis');
    // Si no se leyo la marca, el titulo lo ocupa la droga y no se repite abajo.
    final titulo = _tituloDe(escaneo);
    final reporte = escaneo.reporte;
    final reportado =
        reporte == null ? '' : ' Reportaste un error en esta lectura.';
    final detalle = [
      if (escaneo.marca != null) escaneo.droga,
      escaneo.dosis,
    ].whereType<String>().join(' · ');

    return TarjetaAlma(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hijo: Row(
        children: [
          Expanded(
            child: Semantics(
              label: '${_fechaRelativa(escaneo.fecha)}. $resumen$reportado',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _fechaRelativa(escaneo.fecha),
                    style: EstilosAlma.etiqueta,
                  ),
                  const SizedBox(height: 2),
                  Text(titulo, style: EstilosAlma.itemHistorial),
                  if (detalle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(detalle, style: EstilosAlma.detalleHistorial),
                  ],
                  // La salvedad viaja pegada al dato: no se puede mostrar una
                  // dosis sin confirmar como si estuviera confirmada.
                  if (dosisSinConfirmar) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Dosis sin confirmar',
                      style: EstilosAlma.subtitulo,
                    ),
                  ],
                  if (reporte != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Reportado como error',
                      style: EstilosAlma.subtitulo
                          .copyWith(color: ColoresAlma.rojo),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          BotonCircular(
            icono: Icons.volume_up,
            onPressed: () => anunciar(context, resumen),
            semantica: 'Escuchar $titulo.',
          ),
          const SizedBox(width: 10),
          BotonCircular(
            icono: Icons.more_horiz,
            onPressed: onOpciones,
            semantica: 'Opciones de $titulo: reportar un error o borrarlo.',
          ),
        ],
      ),
    );
  }
}

/// Fecha en la forma del prototipo: "Hoy, 9:12", "Ayer, 21:40", "12 ago, 8:05".
///
/// Se arma a mano para no sumar `intl` por tres formatos.
String _fechaRelativa(DateTime? fecha) {
  if (fecha == null) return 'Sin fecha';
  const meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  final local = fecha.toLocal();
  final hora = '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
  final ahora = DateTime.now();
  final dia = DateTime(local.year, local.month, local.day);
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final diferencia = hoy.difference(dia).inDays;
  if (diferencia == 0) return 'Hoy, $hora';
  if (diferencia == 1) return 'Ayer, $hora';
  return '${local.day} ${meses[local.month - 1]}, $hora';
}

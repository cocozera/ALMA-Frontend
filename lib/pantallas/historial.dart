import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/cuenta.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import 'captura.dart';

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
      child: ListView.separated(
        padding: relleno,
        itemCount: _escaneos.length,
        separatorBuilder: (_, _) => const SizedBox(
          height: MedidasAlma.separacion,
        ),
        itemBuilder: (_, indice) => _TarjetaEscaneo(escaneo: _escaneos[indice]),
      ),
    );
  }
}

/// Un escaneo del historial: fecha, marca, detalle y el boton de escuchar.
class _TarjetaEscaneo extends StatelessWidget {
  const _TarjetaEscaneo({required this.escaneo});

  final Escaneo escaneo;

  @override
  Widget build(BuildContext context) {
    final resumen = textoDeEscaneo(escaneo);
    final dosisSinConfirmar =
        escaneo.dosis != null && !escaneo.verificado('dosis');
    // Si no se leyo la marca, el titulo lo ocupa la droga y no se repite abajo.
    final titulo = escaneo.marca ?? escaneo.droga ?? 'No se pudo leer';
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
              label: '${_fechaRelativa(escaneo.fecha)}. $resumen',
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

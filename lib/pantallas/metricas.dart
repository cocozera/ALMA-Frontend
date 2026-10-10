import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/metricas.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/estado_servicio.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// Que periodo se mira: todo, o los ultimos dias.
enum Periodo {
  todo('Todo', null),
  mes('30 días', 30),
  semana('7 días', 7);

  const Periodo(this.texto, this.dias);

  final String texto;
  final int? dias;

  /// Primer dia incluido, o `null` para no filtrar.
  DateTime? get desde =>
      dias == null ? null : DateTime.now().subtract(Duration(days: dias! - 1));
}

const Map<String, String> _nombreCampo = {
  'marca': 'Marca',
  'droga': 'Principio activo',
  'dosis': 'Dosis',
};

const Map<String, String> _nombreNivel = {
  'completo': 'Completo',
  'parcial': 'Parcial',
  'insuficiente': 'Insuficiente',
};

/// Tablero de que tan bien funciona el escaneo, con datos de uso real.
///
/// Solo se llega desde "Mi cuenta" con rol admin; igual, quien decide es el
/// backend: a cualquier otro le responde 403.
class PantallaMetricas extends StatefulWidget {
  const PantallaMetricas({super.key});

  @override
  State<PantallaMetricas> createState() => _PantallaMetricasState();
}

class _PantallaMetricasState extends State<PantallaMetricas> {
  final Sesion _sesion = Sesion.actual;
  Periodo _periodo = Periodo.todo;
  Metricas? _metricas;
  List<ReporteAdmin> _reportes = const [];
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
    final desde = _periodo.desde;
    try {
      final resultados = await Future.wait([
        _sesion.api.metricas(desde: desde),
        _sesion.api.reportesAdmin(desde: desde),
      ]);
      if (!mounted) return;
      final metricas = resultados[0] as Metricas;
      setState(() {
        _metricas = metricas;
        _reportes = resultados[1] as List<ReporteAdmin>;
        _cargando = false;
      });
      anunciar(context, _resumen(metricas), automatico: true);
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      setState(() {
        _error = vencio
            ? 'Tu sesión venció. Volvé a iniciar sesión.'
            : e.mensaje;
        _cargando = false;
      });
    }
  }

  void _elegir(Periodo periodo) {
    if (periodo == _periodo) return;
    setState(() => _periodo = periodo);
    _cargar();
  }

  String _resumen(Metricas m) {
    if (m.totalEscaneos == 0) return 'No hay escaneos en este período.';
    return '${m.totalEscaneos} escaneos. '
        '${_pct(m.completosSinReporte.pct)} completos y sin reporte. '
        '${_pct(m.conReporte.pct)} con reporte.';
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
                titulo: 'Métricas',
                subtitulo: 'Cómo está funcionando el escaneo',
                onVolver: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                14,
                MedidasAlma.margen,
                0,
              ),
              child: Row(
                children: [
                  for (final p in Periodo.values) ...[
                    if (p != Periodo.values.first) const SizedBox(width: 8),
                    Expanded(
                      child: BotonAlma(
                        texto: p.texto,
                        icono: p == _periodo
                            ? Icons.check
                            : Icons.calendar_today,
                        estilo: p == _periodo
                            ? EstiloBoton.primario
                            : EstiloBoton.secundario,
                        alto: 52,
                        estiloTexto: EstilosAlma.botonMini,
                        onPressed: _cargando ? null : () => _elegir(p),
                        semantica: p == _periodo
                            ? 'Período: ${p.texto}. Seleccionado.'
                            : 'Ver ${p.texto}.',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: _contenido()),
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
    const relleno = EdgeInsets.fromLTRB(
      MedidasAlma.margen,
      18,
      MedidasAlma.margen,
      MedidasAlma.separacion,
    );
    final error = _error;
    final m = _metricas;
    if (error != null || m == null) {
      return ListView(
        padding: relleno,
        children: [
          FranjaInfo(
            texto: error ?? 'No se pudieron cargar las métricas.',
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
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: relleno,
        children: [
          _Seccion(
            titulo: 'Resumen',
            hijos: [
              _Fila('Escaneos', '${m.totalEscaneos}'),
              _Fila(
                'Completos y sin reporte',
                _cantidad(m.completosSinReporte),
                color: ColoresAlma.verde,
              ),
              _Fila(
                'Con reporte',
                _cantidad(m.conReporte),
                color: ColoresAlma.rojo,
              ),
            ],
          ),
          _Seccion(
            titulo: 'Leídos sin reporte, por dato',
            hijos: [
              for (final entrada in _nombreCampo.entries)
                if (m.porCampo[entrada.key] case final campo?)
                  _Barra(
                    etiqueta: entrada.value,
                    valor: _cantidad(campo.leidosSinReporte),
                    pct: campo.leidosSinReporte.pct,
                    detalle:
                        'Leído ${_pct(campo.coberturaPct)} · '
                        'verificado ${_pct(campo.verificadosPct)} · '
                        'confianza ${_confianza(campo.confianzaMedia)}',
                  ),
            ],
          ),
          _Seccion(
            titulo: 'Nivel de lectura',
            hijos: [
              for (final entrada in _nombreNivel.entries)
                _Barra(
                  etiqueta: entrada.value,
                  valor: _cantidad(m.porNivel[entrada.key]),
                  pct: m.porNivel[entrada.key]?.pct ?? 0,
                ),
              _Fila('Confiables', _pct(m.confiablesPct)),
              _Fila(
                'Fotos por escaneo',
                m.imagenesPorEscaneo.toStringAsFixed(2),
              ),
            ],
          ),
          _Seccion(
            titulo: 'Reportes',
            hijos: [
              for (final entrada in {
                ..._nombreCampo,
                'todo': 'Sin detalle (un toque)',
              }.entries)
                if ((m.reportesPorCampo[entrada.key] ?? 0) > 0)
                  _Fila(entrada.value, '${m.reportesPorCampo[entrada.key]}'),
              _Fila('Confianza sin reporte', _confianza(m.confianzaSinReporte)),
              _Fila('Confianza con reporte', _confianza(m.confianzaConReporte)),
            ],
          ),
          if (m.marcasMasReportadas.isNotEmpty)
            _Seccion(
              titulo: 'Marcas más reportadas',
              hijos: [
                for (final marca in m.marcasMasReportadas)
                  _Fila(
                    marca.marca,
                    '${marca.reportes} de ${marca.escaneos} '
                    '(${_pct(marca.pct)})',
                  ),
              ],
            ),
          if (m.evolucionSemanal.isNotEmpty)
            _Seccion(
              titulo: 'Por semana',
              hijos: [
                for (final s in m.evolucionSemanal.reversed)
                  _Fila(
                    'Semana del ${_dia(s.semana)}',
                    '${s.escaneos} · completos ${_pct(s.completosPct)} · '
                        'reportados ${_pct(s.reportadosPct)}',
                  ),
              ],
            ),
          if (_reportes.isNotEmpty)
            _Seccion(
              titulo: 'Escaneos reportados',
              hijos: [for (final r in _reportes) _FilaReporte(r)],
            ),
          FranjaInfo(texto: m.advertencia, icono: Icons.info_outline),
        ],
      ),
    );
  }
}

String _pct(double valor) =>
    '${valor.toStringAsFixed(valor == valor.roundToDouble() ? 0 : 1)} %';

String _cantidad(Cantidad? c) =>
    c == null ? '0' : '${c.cantidad} (${_pct(c.pct)})';

String _confianza(double? valor) =>
    valor == null ? 'sin datos' : valor.toStringAsFixed(2);

String _dia(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

/// Una tarjeta con titulo y filas.
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.hijos});

  final String titulo;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MedidasAlma.separacion),
      child: TarjetaAlma(
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(titulo, style: EstilosAlma.etiqueta),
            ),
            const SizedBox(height: 6),
            ...hijos,
          ],
        ),
      ),
    );
  }
}

/// Etiqueta a la izquierda y valor a la derecha; se lee de una sola vez.
class _Fila extends StatelessWidget {
  const _Fila(this.etiqueta, this.valor, {this.color});

  final String etiqueta;
  final String valor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$etiqueta: $valor',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(etiqueta, style: EstilosAlma.detalleHistorial),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                valor,
                textAlign: TextAlign.right,
                style: EstilosAlma.detalleHistorial.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color ?? ColoresAlma.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila con barra de porcentaje y un detalle opcional debajo.
class _Barra extends StatelessWidget {
  const _Barra({
    required this.etiqueta,
    required this.valor,
    required this.pct,
    this.detalle,
  });

  final String etiqueta;
  final String valor;
  final double pct;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    final texto = detalle;
    return Semantics(
      label: '$etiqueta: $valor.${texto == null ? '' : ' $texto.'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Fila(etiqueta, valor),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (pct / 100).clamp(0, 1),
                minHeight: 10,
                color: ColoresAlma.azul,
                backgroundColor: ColoresAlma.franja,
              ),
            ),
            if (texto != null) ...[
              const SizedBox(height: 4),
              Text(texto, style: EstilosAlma.subtitulo),
            ],
          ],
        ),
      ),
    );
  }
}

/// Un escaneo reportado: cuando fue y que leyo la app.
class _FilaReporte extends StatelessWidget {
  const _FilaReporte(this.reporte);

  final ReporteAdmin reporte;

  @override
  Widget build(BuildContext context) {
    final leido = [
      'marca',
      'droga',
      'dosis',
    ].map((t) => reporte.valores[t]).whereType<String>().join(' · ');
    final hora =
        '${reporte.fecha.hour.toString().padLeft(2, '0')}:'
        '${reporte.fecha.minute.toString().padLeft(2, '0')}';
    return _Fila(
      '${_dia(reporte.fecha)} $hora · ${_nombreNivel[reporte.nivel] ?? reporte.nivel}',
      leido.isEmpty ? 'Sin datos leídos' : leido,
    );
  }
}

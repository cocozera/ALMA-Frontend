/// Lo que devuelven GET /metricas y GET /metricas/reportes (solo admin).
///
/// Ninguno trae datos de la persona: solo agregados y lo que leyo la app.
library;

/// Una cantidad y su porcentaje sobre el total de escaneos del periodo.
class Cantidad {
  const Cantidad(this.cantidad, this.pct);

  final int cantidad;
  final double pct;

  factory Cantidad.desdeJson(Object? json) {
    final mapa = json as Map<String, dynamic>? ?? const {};
    return Cantidad(
      (mapa['cantidad'] as num?)?.toInt() ?? 0,
      (mapa['pct'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Como le fue a un dato (marca, droga o dosis) en el periodo.
class MetricaCampo {
  const MetricaCampo({
    required this.coberturaPct,
    required this.confianzaMedia,
    required this.verificadosPct,
    required this.leidosSinReporte,
  });

  final double coberturaPct;
  final double confianzaMedia;
  final double verificadosPct;
  final Cantidad leidosSinReporte;

  factory MetricaCampo.desdeJson(Map<String, dynamic> json) => MetricaCampo(
    coberturaPct: (json['cobertura_pct'] as num?)?.toDouble() ?? 0,
    confianzaMedia: (json['confianza_media'] as num?)?.toDouble() ?? 0,
    verificadosPct: (json['verificados_pct'] as num?)?.toDouble() ?? 0,
    leidosSinReporte: Cantidad.desdeJson(json['leidos_sin_reporte']),
  );
}

/// Una marca con reportes: cuantos sobre cuantas veces se escaneo.
class MarcaReportada {
  const MarcaReportada(this.marca, this.reportes, this.escaneos, this.pct);

  final String marca;
  final int reportes;
  final int escaneos;
  final double pct;

  factory MarcaReportada.desdeJson(Map<String, dynamic> json) => MarcaReportada(
    json['marca'] as String? ?? '',
    (json['reportes'] as num?)?.toInt() ?? 0,
    (json['escaneos'] as num?)?.toInt() ?? 0,
    (json['pct'] as num?)?.toDouble() ?? 0,
  );
}

/// Los escaneos de una semana (que empieza el lunes [semana]).
class Semana {
  const Semana(
    this.semana,
    this.escaneos,
    this.completosPct,
    this.reportadosPct,
  );

  final DateTime semana;
  final int escaneos;
  final double completosPct;
  final double reportadosPct;

  factory Semana.desdeJson(Map<String, dynamic> json) => Semana(
    DateTime.parse(json['semana'] as String),
    (json['escaneos'] as num?)?.toInt() ?? 0,
    (json['completos_pct'] as num?)?.toDouble() ?? 0,
    (json['reportados_pct'] as num?)?.toDouble() ?? 0,
  );
}

/// El tablero completo de GET /metricas.
class Metricas {
  const Metricas({
    required this.totalEscaneos,
    required this.completosSinReporte,
    required this.conReporte,
    required this.porNivel,
    required this.confiablesPct,
    required this.porCampo,
    required this.reportesPorCampo,
    required this.confianzaSinReporte,
    required this.confianzaConReporte,
    required this.marcasMasReportadas,
    required this.imagenesPorEscaneo,
    required this.evolucionSemanal,
    required this.advertencia,
  });

  final int totalEscaneos;
  final Cantidad completosSinReporte;
  final Cantidad conReporte;

  /// completo, parcial e insuficiente.
  final Map<String, Cantidad> porNivel;
  final double confiablesPct;

  /// marca, droga y dosis.
  final Map<String, MetricaCampo> porCampo;

  /// marca, droga, dosis y todo.
  final Map<String, int> reportesPorCampo;

  final double? confianzaSinReporte;
  final double? confianzaConReporte;
  final List<MarcaReportada> marcasMasReportadas;
  final double imagenesPorEscaneo;
  final List<Semana> evolucionSemanal;

  /// Por que "sin reporte" no es lo mismo que "correcto"; se muestra siempre.
  final String advertencia;

  factory Metricas.desdeJson(Map<String, dynamic> json) {
    Map<String, dynamic> mapa(Object? valor) =>
        valor as Map<String, dynamic>? ?? const {};
    final resumen = mapa(json['resumen']);
    final lectura = mapa(json['lectura']);
    final reportes = mapa(json['reportes']);
    final confianza = mapa(json['confianza_media']);
    return Metricas(
      totalEscaneos: (json['total_escaneos'] as num?)?.toInt() ?? 0,
      completosSinReporte: Cantidad.desdeJson(resumen['completos_sin_reporte']),
      conReporte: Cantidad.desdeJson(resumen['con_reporte']),
      porNivel: mapa(
        lectura['por_nivel'],
      ).map((k, v) => MapEntry(k, Cantidad.desdeJson(v))),
      confiablesPct: (lectura['confiables_pct'] as num?)?.toDouble() ?? 0,
      porCampo: mapa(
        json['por_campo'],
      ).map((k, v) => MapEntry(k, MetricaCampo.desdeJson(mapa(v)))),
      reportesPorCampo: mapa(
        reportes['por_campo'],
      ).map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0)),
      confianzaSinReporte: (confianza['sin_reporte'] as num?)?.toDouble(),
      confianzaConReporte: (confianza['con_reporte'] as num?)?.toDouble(),
      marcasMasReportadas: [
        for (final m in json['marcas_mas_reportadas'] as List<dynamic>? ?? [])
          MarcaReportada.desdeJson(m as Map<String, dynamic>),
      ],
      imagenesPorEscaneo:
          (mapa(json['multicaptura'])['imagenes_por_escaneo'] as num?)
              ?.toDouble() ??
          0,
      evolucionSemanal: [
        for (final s in json['evolucion_semanal'] as List<dynamic>? ?? [])
          Semana.desdeJson(s as Map<String, dynamic>),
      ],
      advertencia: json['advertencia'] as String? ?? '',
    );
  }
}

/// Un escaneo reportado, de GET /metricas/reportes: lo que leyo la app.
class ReporteAdmin {
  const ReporteAdmin({
    required this.id,
    required this.fecha,
    required this.nivel,
    required this.cantidadImagenes,
    required this.valores,
    required this.confianzas,
  });

  final int id;
  final DateTime fecha;
  final String nivel;
  final int cantidadImagenes;

  /// marca, droga y dosis tal como se leyeron (`null` si no se leyo).
  final Map<String, String?> valores;
  final Map<String, double> confianzas;

  factory ReporteAdmin.desdeJson(Map<String, dynamic> json) {
    final campos = json['campos'] as Map<String, dynamic>? ?? const {};
    return ReporteAdmin(
      id: json['id'] as int,
      fecha: DateTime.parse(json['fecha'] as String).toLocal(),
      nivel: json['nivel'] as String? ?? '',
      cantidadImagenes: (json['cantidad_imagenes'] as num?)?.toInt() ?? 1,
      valores: campos.map(
        (k, v) => MapEntry(k, (v as Map<String, dynamic>)['valor'] as String?),
      ),
      confianzas: campos.map(
        (k, v) => MapEntry(
          k,
          ((v as Map<String, dynamic>)['confianza'] as num?)?.toDouble() ?? 0,
        ),
      ),
    );
  }
}

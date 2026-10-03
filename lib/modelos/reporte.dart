/// Que dato de una identificacion estuvo mal, segun quien la reporta.
///
/// Es una lista cerrada a proposito: el backend no acepta texto libre, para que
/// nadie termine escribiendo datos de su medicacion en un reporte.
enum CampoReporte {
  marca,
  droga,
  dosis,
  todo;

  /// Valor tal como lo espera POST /usuario/escaneos/{id}/reporte.
  String get clave => name;

  /// Como se nombra en pantalla y en voz, con las etiquetas del resultado.
  String get nombre => switch (this) {
        CampoReporte.marca => 'el nombre',
        CampoReporte.droga => 'el principio activo',
        CampoReporte.dosis => 'la dosis',
        CampoReporte.todo => 'todo',
      };

  /// Lee `reporte_campo` del historial. `null` si nadie reporto el escaneo.
  static CampoReporte? desde(String? texto) {
    for (final campo in CampoReporte.values) {
      if (campo.clave == texto) return campo;
    }
    return null;
  }
}

/// La frase que confirma un reporte, para el cartel y para la voz.
String textoReportado(CampoReporte campo) => campo == CampoReporte.todo
    ? 'Quedó reportado que todo estuvo mal.'
    : 'Quedó reportado que ${campo.nombre} estuvo mal.';

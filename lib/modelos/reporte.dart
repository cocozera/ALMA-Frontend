/// Que dato de una identificacion estuvo mal, segun quien la reporta.
///
/// La app reporta siempre [todo], con un solo boton; los otros valores solo
/// aparecen en escaneos reportados antes de ese cambio. Es una lista cerrada:
/// el backend no acepta texto libre.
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

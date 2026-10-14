/// Que dato de una identificacion estuvo mal, segun quien la reporta.
enum CampoReporte {
  marca,
  droga,
  dosis,
  todo;

  String get clave => name;

  String get nombre => switch (this) {
        CampoReporte.marca => 'el nombre',
        CampoReporte.droga => 'el principio activo',
        CampoReporte.dosis => 'la dosis',
        CampoReporte.todo => 'todo',
      };

  static CampoReporte? desde(String? texto) {
    for (final campo in CampoReporte.values) {
      if (campo.clave == texto) return campo;
    }
    return null;
  }
}

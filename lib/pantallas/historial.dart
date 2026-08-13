import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/identificacion.dart';
import '../modelos/sesion.dart';
import '../servicios/voz.dart';
import '../widgets/tarjeta.dart';

/// Historial de medicamentos escaneados, con un boton para escuchar cada uno.
///
/// Solo lista lo que se leyo con confianza. Es de la sesion en curso: al
/// conectar el backend pasa a leerse de GET /usuario/historial.
class PantallaHistorial extends StatelessWidget {
  const PantallaHistorial({super.key});

  @override
  Widget build(BuildContext context) {
    final historial = Sesion.actual.historial;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: 'Cerrar el historial.',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 34),
                  color: ColoresAlma.navy,
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 0, 18),
                child: Text('Mi Historial', style: EstilosAlma.titulo),
              ),
              Expanded(
                child: historial.isEmpty
                    ? const TarjetaAviso(
                        texto: 'Todavía no escaneaste ningún medicamento.',
                      )
                    : ListView.separated(
                        itemCount: historial.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (_, indice) =>
                            _Escaneo(identificacion: historial[indice]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una identificacion del historial: los tres datos y el boton de escucha.
class _Escaneo extends StatelessWidget {
  const _Escaneo({required this.identificacion});

  final Identificacion identificacion;

  /// Arma el texto a leer en voz alta con lo que se pudo identificar.
  String _resumen() {
    final partes = <String>[];
    final marca = identificacion.marca?.valor;
    final droga = identificacion.droga?.valor;
    final dosis = identificacion.dosis?.valor;
    if (marca != null) partes.add('Marca $marca');
    if (droga != null) partes.add('droga $droga');
    if (dosis != null) partes.add('dosis $dosis');
    return '${partes.join(', ')}.';
  }

  @override
  Widget build(BuildContext context) {
    return TarjetaAlma(
      padding: const EdgeInsets.fromLTRB(18, 16, 8, 18),
      hijo: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              label: _resumen(),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Dato(
                      etiqueta: 'Nombre Comercial',
                      valor: identificacion.marca?.valor),
                  _Dato(
                      etiqueta: 'Principio Activo',
                      valor: identificacion.droga?.valor),
                  _Dato(etiqueta: 'Dosis', valor: identificacion.dosis?.valor),
                ],
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Escuchar este medicamento.',
            excludeSemantics: true,
            child: IconButton(
              onPressed: () => anunciar(context, _resumen()),
              icon: const Icon(Icons.volume_up, size: 30),
              color: ColoresAlma.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta cyan y valor navy, en el tamano compacto de la lista.
class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: EstilosAlma.etiqueta),
          Text(
            valor ?? 'No se pudo leer',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: valor != null
                  ? ColoresAlma.navy
                  : ColoresAlma.navy.withValues(alpha: 0.55),
              fontStyle: valor != null ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

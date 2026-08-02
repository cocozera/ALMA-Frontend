import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../modelos/identificacion.dart';

/// Pantalla de resultado de la identificacion.
///
/// Presenta marca, droga y dosis de forma accesible. Respeta el criterio de
/// seguridad del proyecto: nunca muestra como cierto un campo que no se leyo con
/// confianza, comunica la informacion parcial que si se pudo leer, y ante una
/// lectura poco clara pide repetir la captura. Al abrirse, resume el resultado
/// por el lector de pantalla.
class PantallaResultado extends StatefulWidget {
  const PantallaResultado({super.key, required this.identificacion});

  final Identificacion identificacion;

  @override
  State<PantallaResultado> createState() => _PantallaResultadoState();
}

class _PantallaResultadoState extends State<PantallaResultado> {
  @override
  void initState() {
    super.initState();
    // Anuncia el resumen apenas se muestra la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  /// Construye el texto a comunicar por voz segun lo que se pudo leer.
  String _resumen() {
    final id = widget.identificacion;
    final partes = <String>[];
    if (id.marca?.valor != null) partes.add('Marca ${id.marca!.valor}');
    if (id.droga?.valor != null) partes.add('droga ${id.droga!.valor}');
    if (id.dosis?.valor != null) partes.add('dosis ${id.dosis!.valor}');
    if (partes.isEmpty) {
      return 'No se pudo leer con claridad. Volve a intentar la captura.';
    }
    final texto = '${partes.join(', ')}.';
    return id.confiable ? texto : '$texto ${id.alertas.join(' ')}';
  }

  void _escuchar() {
    // En la maqueta se comunica a traves del lector de pantalla. La sintesis de
    // voz propia de la aplicacion (TTS on-device) se integra mas adelante.
    SemanticsService.sendAnnouncement(
        View.of(context), _resumen(), TextDirection.ltr);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.identificacion;
    final sinLectura = id.marca?.valor == null &&
        id.droga?.valor == null &&
        id.dosis?.valor == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Resultado')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (sinLectura)
                      _Aviso(texto: id.alertas.isNotEmpty
                          ? id.alertas.first
                          : 'No se pudo leer con claridad. Volve a intentar.')
                    else ...[
                      _CampoResultado(etiqueta: 'Marca', valor: id.marca?.valor),
                      _CampoResultado(etiqueta: 'Droga', valor: id.droga?.valor),
                      _CampoResultado(etiqueta: 'Dosis', valor: id.dosis?.valor),
                      if (!id.confiable)
                        for (final alerta in id.alertas)
                          _Aviso(texto: alerta),
                    ],
                    if (kDebugMode) _DebugOcr(id: id),
                  ],
                ),
              ),
              if (!sinLectura)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton.icon(
                    onPressed: _escuchar,
                    icon: const Icon(Icons.volume_up),
                    label: const Text('Escuchar', style: TextStyle(fontSize: 20)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Escanear otro', style: TextStyle(fontSize: 22)),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Muestra un campo (marca, droga o dosis) con su etiqueta, o el aviso de que no
/// se pudo leer. Se agrupa en un solo nodo semantico para el lector de pantalla.
class _CampoResultado extends StatelessWidget {
  const _CampoResultado({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    final leido = valor != null;
    final descripcion = leido ? '$etiqueta: $valor' : '$etiqueta: no se pudo leer';
    return Semantics(
      label: descripcion,
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(etiqueta.toUpperCase(),
                  style: const TextStyle(fontSize: 14, letterSpacing: 1)),
              const SizedBox(height: 4),
              Text(
                leido ? valor! : 'No se pudo leer',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontStyle: leido ? FontStyle.normal : FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso de relectura ("volve a intentar"), destacado.
class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Card(
      color: colores.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colores.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(fontSize: 20, color: colores.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel de diagnostico (solo en debug): muestra el texto crudo que leyo el OCR
/// y su confianza, para entender por que el backend acepto o rechazo cada campo.
class _DebugOcr extends StatelessWidget {
  const _DebugOcr({required this.id});

  final Identificacion id;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.amber.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DEBUG · OCR (confianza ${id.confianzaOcr.toStringAsFixed(1)})',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              id.textoOcr.isEmpty ? '(sin texto)' : id.textoOcr,
              style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
            ),
          ],
        ),
      ),
    );
  }
}

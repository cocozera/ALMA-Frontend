import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import 'botones.dart';

/// Una salida del dialogo: lo que se ve, lo que se lee y lo que devuelve.
class OpcionDialogo<T> {
  const OpcionDialogo({
    required this.texto,
    required this.icono,
    required this.valor,
    this.estilo = EstiloBoton.secundarioAzul,
    this.semantica,
  });

  final String texto;
  final IconData icono;
  final T valor;
  final EstiloBoton estilo;

  /// Descripcion para el lector de pantalla; por defecto se lee [texto].
  final String? semantica;
}

/// Dialogo con una pregunta y una lista de salidas, sobre el velo azul.
///
/// Sigue la forma del dialogo de cuenta: se anuncia al abrirse y abajo tiene
/// "Escuchar opciones", porque quien no ve la pantalla no tiene otro modo de
/// enterarse de cuales son. Tocar fuera o volver atras devuelve `null`.
Future<T?> mostrarOpciones<T>(
  BuildContext context, {
  required String titulo,
  String? cuerpo,
  required IconData icono,
  Color colorIcono = ColoresAlma.azul,
  required List<OpcionDialogo<T>> opciones,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: ColoresAlma.velo,
    pageBuilder: (_, _, _) => _DialogoOpciones<T>(
      titulo: titulo,
      cuerpo: cuerpo,
      icono: icono,
      colorIcono: colorIcono,
      opciones: opciones,
    ),
  );
}

class _DialogoOpciones<T> extends StatefulWidget {
  const _DialogoOpciones({
    required this.titulo,
    required this.cuerpo,
    required this.icono,
    required this.colorIcono,
    required this.opciones,
  });

  final String titulo;
  final String? cuerpo;
  final IconData icono;
  final Color colorIcono;
  final List<OpcionDialogo<T>> opciones;

  @override
  State<_DialogoOpciones<T>> createState() => _DialogoOpcionesState<T>();
}

class _DialogoOpcionesState<T> extends State<_DialogoOpciones<T>> {
  /// Titulo, cuerpo y las salidas en orden, como se escuchan.
  String get _enVoz {
    final opciones = widget.opciones.map((o) => o.texto).join(', ');
    return [
      widget.titulo,
      if (widget.cuerpo != null) widget.cuerpo!,
      'Opciones: $opciones.',
    ].join(' ');
  }

  @override
  void initState() {
    super.initState();
    // Quien no ve la pantalla necesita enterarse de que se abrio un dialogo.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(context, _enVoz, automatico: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 24,
                    ),
                    decoration: BoxDecoration(
                      color: ColoresAlma.blanco,
                      borderRadius: BorderRadius.circular(
                        MedidasAlma.radioDialogo,
                      ),
                      boxShadow: MedidasAlma.sombraDialogo,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Row(
                            children: [
                              InsigniaIcono(
                                icono: widget.icono,
                                color: widget.colorIcono,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  widget.titulo,
                                  style: EstilosAlma.tituloDialogo,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.cuerpo != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            widget.cuerpo!,
                            style: EstilosAlma.cuerpoDialogo,
                          ),
                        ],
                        for (final opcion in widget.opciones) ...[
                          const SizedBox(height: 10),
                          BotonAlma(
                            texto: opcion.texto,
                            icono: opcion.icono,
                            estilo: opcion.estilo,
                            alto: MedidasAlma.altoBotonChico,
                            estiloTexto: EstilosAlma.botonChico,
                            onPressed: () =>
                                Navigator.of(context).pop(opcion.valor),
                            semantica: opcion.semantica,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                MedidasAlma.separacion,
                MedidasAlma.margen,
                10,
              ),
              child: BotonAlma(
                texto: 'Escuchar opciones',
                icono: Icons.volume_up,
                estilo: EstiloBoton.sobreVelo,
                alto: 68,
                estiloTexto: EstilosAlma.botonChico,
                onPressed: () => anunciar(context, _enVoz),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

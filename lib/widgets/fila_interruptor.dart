import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Fila con interruptor.
class FilaInterruptor extends StatelessWidget {
  const FilaInterruptor({
    super.key,
    required this.texto,
    required this.icono,
    required this.valor,
    required this.alCambiar,
    this.explicacion,
  });

  final String texto;
  final IconData icono;
  final bool valor;

  final ValueChanged<bool>? alCambiar;

  final String? explicacion;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        hint: explicacion,
        child: Container(
          constraints: const BoxConstraints(minHeight: MedidasAlma.altoBotonChico),
          padding: const EdgeInsets.only(left: 20, right: 8),
          decoration: BoxDecoration(
            color: ColoresAlma.blanco,
            borderRadius: BorderRadius.circular(MedidasAlma.radioBoton),
            border: Border.all(
              color: ColoresAlma.bordeBoton,
              width: MedidasAlma.borde,
            ),
          ),
          child: Row(
            children: [
              Icon(icono, color: ColoresAlma.azul, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  texto,
                  style: EstilosAlma.botonChico.copyWith(
                    color: ColoresAlma.azul,
                  ),
                ),
              ),
              Switch(
                value: valor,
                onChanged: alCambiar,
                activeThumbColor: ColoresAlma.blanco,
                activeTrackColor: ColoresAlma.azul,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

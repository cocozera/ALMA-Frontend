import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Campo de formulario del prototipo: etiqueta navy y caja celeste redondeada.
class CampoAlma extends StatelessWidget {
  const CampoAlma({
    super.key,
    required this.etiqueta,
    required this.controlador,
    this.pista,
    this.oculto = false,
    this.tipo = TextInputType.text,
  });

  /// Texto que encabeza el campo, por ejemplo "Nombre:".
  final String etiqueta;

  final TextEditingController controlador;

  /// Texto de ejemplo dentro de la caja cuando esta vacia.
  final String? pista;

  /// Oculta lo escrito (contrasena).
  final bool oculto;

  final TextInputType tipo;

  /// Borde de las cajas de texto, compartido con [CampoLectura].
  static const OutlineInputBorder borde = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
    borderSide: BorderSide(color: ColoresAlma.cyan, width: 1.5),
  );

  /// Estilo de la etiqueta que encabeza el campo.
  static const TextStyle estiloEtiqueta = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: estiloEtiqueta),
        const SizedBox(height: 8),
        TextField(
          controller: controlador,
          obscureText: oculto,
          keyboardType: tipo,
          style: const TextStyle(fontSize: 19, color: ColoresAlma.navy),
          decoration: InputDecoration(
            hintText: pista,
            hintStyle: const TextStyle(fontSize: 19, color: Color(0xFF5A6B8C)),
            filled: true,
            fillColor: ColoresAlma.celeste,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            border: borde,
            enabledBorder: borde,
            focusedBorder: borde.copyWith(
              borderSide: const BorderSide(color: ColoresAlma.navy, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Casilla de opcion del tamano de toque grande que pide la accesibilidad.
class CasillaAlma extends StatelessWidget {
  const CasillaAlma({
    super.key,
    required this.texto,
    required this.valor,
    required this.onChanged,
    this.semantica,
  });

  final String texto;
  final bool valor;
  final ValueChanged<bool> onChanged;

  /// Descripcion para el lector de pantalla; por defecto se lee [texto].
  final String? semantica;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: valor,
      label: semantica ?? texto,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!valor),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Checkbox(
                value: valor,
                onChanged: (marcado) => onChanged(marcado ?? false),
                activeColor: ColoresAlma.navy,
                side: const BorderSide(color: ColoresAlma.navy, width: 2),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: ColoresAlma.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dato de la cuenta mostrado como un campo, pero sin edicion posible.
class CampoLectura extends StatelessWidget {
  const CampoLectura({
    super.key,
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$etiqueta $valor',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: CampoAlma.estiloEtiqueta),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: ColoresAlma.celeste,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ColoresAlma.cyan, width: 1.5),
            ),
            child: Text(
              valor,
              style: const TextStyle(fontSize: 19, color: ColoresAlma.navy),
            ),
          ),
        ],
      ),
    );
  }
}

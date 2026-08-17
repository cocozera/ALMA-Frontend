import 'package:flutter/material.dart';

import '../diseno/tema.dart';

/// Campo de formulario del rediseno: etiqueta arriba y caja blanca redondeada.
///
/// El borde sigue la convencion del prototipo: azul cuando el campo tiene algo
/// escrito o esta enfocado, celeste cuando esta vacio. Asi se ve de un vistazo
/// que falta completar.
class CampoAlma extends StatefulWidget {
  const CampoAlma({
    super.key,
    required this.etiqueta,
    required this.controlador,
    this.pista,
    this.oculto = false,
    this.tipo = TextInputType.text,
    this.onEnviar,
  });

  /// Texto que encabeza el campo, por ejemplo "Nombre".
  final String etiqueta;

  final TextEditingController controlador;

  /// Texto de ejemplo dentro de la caja cuando esta vacia.
  final String? pista;

  /// Oculta lo escrito (contrasena) y agrega el ojo para revelarlo.
  final bool oculto;

  final TextInputType tipo;

  /// Accion del teclado al confirmar.
  final VoidCallback? onEnviar;

  @override
  State<CampoAlma> createState() => _CampoAlmaState();
}

class _CampoAlmaState extends State<CampoAlma> {
  final FocusNode _foco = FocusNode();
  bool _revelado = false;

  @override
  void initState() {
    super.initState();
    _foco.addListener(_alCambiarFoco);
    widget.controlador.addListener(_alEscribir);
  }

  @override
  void dispose() {
    _foco.removeListener(_alCambiarFoco);
    widget.controlador.removeListener(_alEscribir);
    _foco.dispose();
    super.dispose();
  }

  void _alCambiarFoco() => setState(() {});

  // El borde depende de si hay texto, asi que hay que redibujar al escribir.
  void _alEscribir() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final bool activo = _foco.hasFocus || widget.controlador.text.isNotEmpty;
    final Color colorBorde =
        activo ? ColoresAlma.azul : ColoresAlma.bordeTarjeta;
    final OutlineInputBorder borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(MedidasAlma.radioCampo),
      borderSide: BorderSide(color: colorBorde, width: MedidasAlma.borde),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.etiqueta, style: EstilosAlma.etiquetaCampo),
        const SizedBox(height: 5),
        TextField(
          controller: widget.controlador,
          focusNode: _foco,
          obscureText: widget.oculto && !_revelado,
          keyboardType: widget.tipo,
          onSubmitted: widget.onEnviar == null ? null : (_) => widget.onEnviar!(),
          style: EstilosAlma.textoCampo,
          decoration: InputDecoration(
            hintText: widget.pista,
            hintStyle: EstilosAlma.textoCampo
                .copyWith(color: ColoresAlma.grisCampo),
            filled: true,
            fillColor: ColoresAlma.blanco,
            constraints:
                const BoxConstraints(minHeight: MedidasAlma.altoCampo),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            border: borde,
            enabledBorder: borde,
            focusedBorder: borde,
            suffixIcon: widget.oculto
                ? IconButton(
                    icon: Icon(
                      _revelado
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: ColoresAlma.azul,
                    ),
                    tooltip: _revelado
                        ? 'Ocultar la contrasena'
                        : 'Mostrar la contrasena',
                    onPressed: () => setState(() => _revelado = !_revelado),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

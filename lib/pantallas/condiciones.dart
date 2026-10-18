import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// Cada parte de las condiciones, con su titulo.
const List<(String, String)> seccionesCondiciones = [
  (
    'Qué es ALMA',
    'ALMA te ayuda a identificar un medicamento leyendo lo que dice su caja. '
        'No da diagnósticos, no indica tratamientos ni recomienda dosis: solo '
        'te dice lo que ya está escrito en el envase.',
  ),
  (
    'Es gratis y sin cuenta',
    'Usar ALMA es gratis y voluntario. No necesitás una cuenta para escanear. '
        'La cuenta es opcional y sirve solo para guardar tu historial.',
  ),
  (
    'Tus fotos no se guardan',
    'Las fotos que sacás se usan para leer la caja y después se descartan. '
        'No quedan guardadas en ningún lado.',
  ),
  (
    'Qué se guarda si tenés cuenta',
    'Tu nombre, apellido y email. De cada escaneo, solo el nombre del '
        'medicamento, el principio activo, la dosis y la fecha. El historial '
        'se borra solo al año.',
  ),
  (
    'Tus derechos',
    'Podés ver tu historial, borrar un escaneo o todo el historial, y '
        'eliminar tu cuenta con todos sus datos desde Mi cuenta. Así lo '
        'prevé la Ley 25.326 de Protección de Datos Personales. Para pedir '
        'que corrijamos un dato o para cualquier consulta, escribinos a '
        'ralanci@uade.edu.ar o a emlomonaco@uade.edu.ar.',
  ),
  (
    'Quién es responsable',
    'ALMA es el proyecto final de Ramiro Lanci y Emma Lomónaco, de la '
        'Universidad Argentina de la Empresa, que son responsables de los '
        'datos guardados.',
  ),
  (
    'ALMA puede equivocarse',
    'ALMA usa inteligencia artificial y puede equivocarse, sobre todo si '
        'la caja está gastada o '
        'la foto no salió bien. ALMA no reemplaza a un médico ni a un '
        'farmacéutico. Si tenés dudas, confirmá la información de otra forma.',
  ),
  (
    'Uso permitido',
    'Usá ALMA solo para identificar medicamentos. No está permitido usarla '
        'para otra cosa, alterar cómo funciona ni hacer algo que afecte su '
        'seguridad o la de otras personas.',
  ),
  (
    'Ley aplicable',
    'Estas condiciones se rigen por las leyes de la República Argentina.',
  ),
];

/// Todo el texto seguido, para escucharlo.
String get textoCondiciones => [
  'Condiciones de uso.',
  for (final (titulo, texto) in seccionesCondiciones) '$titulo. $texto',
].join(' ');

/// Condiciones de uso de ALMA.
class PantallaCondiciones extends StatefulWidget {
  const PantallaCondiciones({super.key});

  @override
  State<PantallaCondiciones> createState() => _PantallaCondicionesState();
}

class _PantallaCondicionesState extends State<PantallaCondiciones> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(
        context,
        'Condiciones de uso. Tocá Escuchar las condiciones para oírlas '
        'completas.',
        automatico: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                14,
                MedidasAlma.margen,
                0,
              ),
              child: EncabezadoPantalla(
                titulo: 'Condiciones de uso',
                onVolver: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  MedidasAlma.margen,
                  18,
                  MedidasAlma.margen,
                  MedidasAlma.separacion,
                ),
                children: [
                  for (final (titulo, texto) in seccionesCondiciones) ...[
                    Semantics(
                      header: true,
                      child: Text(titulo, style: EstilosAlma.tituloSeccion),
                    ),
                    const SizedBox(height: 6),
                    Text(texto, style: EstilosAlma.cuerpo),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                0,
                MedidasAlma.margen,
                10,
              ),
              child: BotonAlma(
                texto: 'Escuchar las condiciones',
                icono: Icons.volume_up,
                estilo: EstiloBoton.secundarioAzul,
                alto: MedidasAlma.altoBotonMedio,
                estiloTexto: EstilosAlma.botonChico,
                onPressed: () => anunciar(context, textoCondiciones),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frase que lleva a las condiciones; todo el renglon se puede tocar.
class EnlaceCondiciones extends StatelessWidget {
  const EnlaceCondiciones(this.texto, {super.key});

  /// Tiene que terminar en condiciones de uso, que se ve subrayado.
  final String texto;

  static const String _enlace = 'condiciones de uso.';

  @override
  Widget build(BuildContext context) {
    final inicio = texto.endsWith(_enlace)
        ? texto.substring(0, texto.length - _enlace.length)
        : '$texto ';
    return Semantics(
      button: true,
      label: '$texto Abre las condiciones de uso.',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(MedidasAlma.radioFranja),
        onTap: () {
          voz.callar();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PantallaCondiciones(),
            ),
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: inicio),
                  const TextSpan(
                    text: _enlace,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ColoresAlma.azul,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
              style: EstilosAlma.textoFranja,
            ),
          ),
        ),
      ),
    );
  }
}

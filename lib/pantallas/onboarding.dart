import 'package:flutter/material.dart';

import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import 'inicio.dart';

/// Avisos que se muestran al abrir la aplicacion, antes de poder escanear.
///
/// Son dos: el alcance de ALMA (no reemplaza al profesional de la salud) y el
/// uso de la camara. Ambos se pueden escuchar, porque son los primeros textos
/// que enfrenta una persona que no puede leerlos.
class PantallaOnboarding extends StatefulWidget {
  const PantallaOnboarding({super.key});

  @override
  State<PantallaOnboarding> createState() => _PantallaOnboardingState();
}

class _PantallaOnboardingState extends State<PantallaOnboarding> {
  static const String _avisoAlcance =
      'ALMA es una herramienta de asistencia para la identificación de '
      'medicamentos. No brinda indicaciones terapéuticas, no sugiere dosis ni '
      'administración, y no sustituye la consulta con un profesional de la '
      'salud. Ante cualquier duda, consulte a su médico o farmacéutico.';

  static const String _avisoCamara =
      'ALMA utiliza la cámara para leer el envase del medicamento. No se graba '
      'video ni se almacenan las imágenes capturadas. El permiso puede '
      'desactivarse en cualquier momento desde la configuración del '
      'dispositivo.';

  int _paso = 0;

  @override
  void initState() {
    super.initState();
    // El aviso se lee solo al abrir la app: es informacion legal, no opcional.
    WidgetsBinding.instance.addPostFrameCallback((_) => _escuchar());
  }

  String get _texto => _paso == 0 ? _avisoAlcance : _avisoCamara;

  void _escuchar() => anunciar(context, _texto);

  void _continuar() {
    if (_paso == 0) {
      setState(() => _paso = 1);
      _escuchar();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const PantallaInicio()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
          child: Column(
            children: [
              TarjetaAviso(texto: _texto),
              const Spacer(),
              BotonAlma(
                texto: 'ESCUCHAR ANUNCIO',
                icono: Icons.volume_up,
                estilo: EstiloBoton.secundario,
                onPressed: _escuchar,
                semantica: 'Escuchar anuncio. Repite el aviso en voz alta.',
              ),
              const SizedBox(height: 14),
              BotonAlma(
                texto: 'ENTENDIDO, CONTINUAR',
                icono: _paso == 0 ? Icons.check_circle : Icons.shield,
                onPressed: _continuar,
                semantica: 'Entendido, continuar.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

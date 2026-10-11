import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import 'botones.dart';

/// Lo que se dice y se muestra mientras el servicio no responde.
const String textoFueraDeServicio =
    'ALMA está fuera de servicio. No me pude conectar con el servicio: puede '
    'que no tengas internet o que el servicio esté caído. Sigo intentando y te '
    'aviso apenas vuelva.';

/// Lo que se dice cuando el servicio vuelve.
const String textoServicioVuelto = 'ALMA volvió a funcionar.';

/// Capa que tapa la app mientras el servicio esta caido. No se navega a otra
/// pantalla: al volver el servicio se saca y todo sigue donde estaba.
class FueraDeServicio extends StatefulWidget {
  const FueraDeServicio({super.key});

  @override
  State<FueraDeServicio> createState() => _FueraDeServicioState();
}

class _FueraDeServicioState extends State<FueraDeServicio> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(context, textoFueraDeServicio, automatico: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColoresAlma.fondo,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MedidasAlma.margen),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 72, color: ColoresAlma.rojo),
              const SizedBox(height: 24),
              // Region viva con el mensaje entero: TalkBack lo lee al aparecer.
              Semantics(
                liveRegion: true,
                header: true,
                label: textoFueraDeServicio,
                excludeSemantics: true,
                child: const Column(
                  children: [
                    Text(
                      'ALMA está fuera de servicio',
                      textAlign: TextAlign.center,
                      style: EstilosAlma.tituloOnboarding,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No me pude conectar con el servicio: puede que no '
                      'tengas internet o que el servicio esté caído. Sigo '
                      'intentando y te aviso apenas vuelva.',
                      textAlign: TextAlign.center,
                      style: EstilosAlma.cuerpo,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: ColoresAlma.azul,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('Reintentando…', style: EstilosAlma.subtitulo),
                ],
              ),
              const SizedBox(height: 32),
              BotonAlma(
                texto: 'Escuchar de nuevo',
                icono: Icons.volume_up,
                estilo: EstiloBoton.secundarioAzul,
                alto: MedidasAlma.altoBotonMedio,
                estiloTexto: EstilosAlma.botonChico,
                onPressed: () => anunciar(context, textoFueraDeServicio),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

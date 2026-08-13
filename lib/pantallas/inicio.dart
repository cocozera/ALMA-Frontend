import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../widgets/botones.dart';
import '../widgets/marco_escaneo.dart';
import 'captura.dart';
import 'cuenta.dart';

/// Pantalla principal: una sola accion enorme para escanear un medicamento.
///
/// La accion ocupa casi toda la pantalla a proposito: es el unico gesto que
/// necesita saber una persona con baja vision para usar la aplicacion. "Mi
/// cuenta" queda como accion secundaria al pie.
class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key});

  void _escanear(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCaptura()),
    );
  }

  void _miCuenta(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCuenta()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Escanear medicamento. '
                        'Abre la cámara para fotografiar la caja.',
                    excludeSemantics: true,
                    child: Material(
                      color: ColoresAlma.blanco,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => _escanear(context),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: 210,
                                child: MarcoEscaneo(
                                  hijo: const Center(
                                    child: Icon(Icons.image_outlined,
                                        size: 96, color: ColoresAlma.navy),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              const Text(
                                'ESCANEAR\nMEDICAMENTO',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  color: ColoresAlma.navy,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              BotonAlma(
                texto: 'MI CUENTA',
                icono: Icons.person,
                onPressed: () => _miCuenta(context),
                semantica: 'Mi cuenta. Datos, historial y cuenta.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

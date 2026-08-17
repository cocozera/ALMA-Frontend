import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../widgets/botones.dart';
import 'captura.dart';
import 'crear_cuenta.dart';
import 'cuenta.dart';
import 'historial.dart';
import 'sin_cuenta.dart';

/// Pantalla principal: una sola accion enorme, el unico gesto imprescindible.
class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  void _escanear() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCaptura()),
    );
  }

  /// Abre una pantalla que necesita sesion, o explica antes por que hace falta.
  Future<void> _conSesion(Widget destino) async {
    if (Sesion.actual.hayCuenta) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => destino),
      );
      if (mounted) setState(() {});
      return;
    }
    final eleccion = await mostrarSinCuenta(context);
    if (!mounted || eleccion != OpcionSinCuenta.crearCuenta) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCrearCuenta()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            MedidasAlma.margen,
            20,
            MedidasAlma.margen,
            10,
          ),
          child: Column(
            children: [
              Semantics(
                label: 'ALMA',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Image.asset(
                      'assets/imagenes/logo_alma.png',
                      height: MedidasAlma.altoLogo,
                    ),
                    const SizedBox(height: 6),
                    const Text('ALMA', style: EstilosAlma.logotipo),
                  ],
                ),
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Escanear medicamento. '
                      'Abre la cámara para fotografiar la caja. '
                      'Se puede tocar en cualquier lugar de la pantalla.',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _escanear,
                    child: Center(child: _AccionEscanear(onTap: _escanear)),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: BotonAlma(
                      texto: 'Mi cuenta',
                      icono: Icons.person_outline,
                      estilo: EstiloBoton.secundario,
                      forma: FormaBoton.columna,
                      alto: MedidasAlma.altoBotonInicio,
                      estiloTexto: EstilosAlma.botonMini,
                      onPressed: () => _conSesion(const PantallaCuenta()),
                      semantica: 'Mi cuenta. Datos de la cuenta.',
                    ),
                  ),
                  const SizedBox(width: MedidasAlma.separacion),
                  Expanded(
                    child: BotonAlma(
                      texto: 'Mi historial',
                      icono: Icons.schedule,
                      estilo: EstiloBoton.secundario,
                      forma: FormaBoton.columna,
                      alto: MedidasAlma.altoBotonInicio,
                      estiloTexto: EstilosAlma.botonMini,
                      onPressed: () => _conSesion(const PantallaHistorial()),
                      semantica: 'Mi historial. Escaneos anteriores.',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta azul con la unica accion imprescindible de la app.
class _AccionEscanear extends StatelessWidget {
  const _AccionEscanear({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(MedidasAlma.radioAccionInicio);
    // La sombra va en un contenedor externo: dentro del Material queda tapada.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radio,
        boxShadow: MedidasAlma.sombraAccion,
      ),
      child: Material(
        color: ColoresAlma.azul,
        borderRadius: radio,
        child: InkWell(
          borderRadius: radio,
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 44),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.photo_camera_outlined,
                    size: 88, color: ColoresAlma.blanco),
                SizedBox(height: 18),
                Text(
                  'Escanear\nmedicamento',
                  textAlign: TextAlign.center,
                  style: EstilosAlma.accionInicio,
                ),
                SizedBox(height: 18),
                Text(
                  'Tocá en cualquier lugar',
                  textAlign: TextAlign.center,
                  style: EstilosAlma.pistaInicio,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

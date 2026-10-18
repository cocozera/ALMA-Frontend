import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/actualizacion.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import 'captura.dart';
import 'condiciones.dart';
import 'confirmar_email.dart';
import 'crear_cuenta.dart';
import 'cuenta.dart';
import 'historial.dart';
import 'login.dart';
import 'onboarding.dart';
import 'sin_cuenta.dart';

/// Pantalla principal.
class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

const String textoSesionVencida =
    'Tu sesión venció. Para guardar tu historial, volvé a iniciar sesión.';

class _PantallaInicioState extends State<PantallaInicio> {
  bool _dialogoAbierto = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (Sesion.actual.consumirAvisoVencida()) {
        avisar(context, textoSesionVencida);
      }
      // Con la cuenta sin confirmar, primero la confirmacion.
      if (Sesion.actual.faltaConfirmar) {
        await pedirConfirmacion(context);
        if (!mounted) return;
        setState(() {});
      }
      ofrecerActualizacion(context);
    });
  }

  void _escanear() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCaptura()),
    );
  }

  /// Abre una pantalla que necesita sesion o explica por que hace falta.
  Future<void> _conSesion(Widget destino, MotivoSinCuenta motivo) async {
    if (!Sesion.actual.hayCuenta) {
      setState(() => _dialogoAbierto = true);
      final eleccion = await mostrarSinCuenta(context, motivo: motivo);
      if (!mounted) return;
      setState(() => _dialogoAbierto = false);
      if (eleccion == null || eleccion == OpcionSinCuenta.volverAlInicio) {
        return;
      }
      final Widget pantalla = eleccion == OpcionSinCuenta.crearCuenta
          ? const PantallaCrearCuenta()
          : const PantallaLogin();
      final abrio = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => pantalla),
      );
      if (!mounted) return;
      setState(() {});
      if (abrio != true) return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => destino),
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
              Visibility(
                visible: !_dialogoAbierto,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Semantics(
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
                    child: Center(
                      child: SingleChildScrollView(
                        child: _AccionEscanear(onTap: _escanear),
                      ),
                    ),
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
                      onPressed: () => _conSesion(
                        const PantallaCuenta(),
                        MotivoSinCuenta.cuenta,
                      ),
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
                      onPressed: () => _conSesion(
                        const PantallaHistorial(),
                        MotivoSinCuenta.historial,
                      ),
                      semantica: 'Mi historial. Escaneos anteriores.',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              BotonAlma(
                texto: 'Ver los avisos de nuevo',
                icono: Icons.info_outline,
                estilo: EstiloBoton.secundarioOscuro,
                forma: FormaBoton.filaCentrada,
                alto: 52,
                estiloTexto: EstilosAlma.botonMini,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PantallaOnboarding(repaso: true),
                  ),
                ),
                semantica: 'Ver los avisos de nuevo. Para qué sirve ALMA y '
                    'cómo usa la cámara.',
              ),
              const SizedBox(height: 8),
              BotonAlma(
                texto: 'Condiciones de uso',
                icono: Icons.description_outlined,
                estilo: EstiloBoton.secundarioOscuro,
                forma: FormaBoton.filaCentrada,
                alto: 52,
                estiloTexto: EstilosAlma.botonMini,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PantallaCondiciones(),
                  ),
                ),
                semantica: 'Condiciones de uso. Qué guarda ALMA y tus '
                    'derechos.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta para escanear.
class _AccionEscanear extends StatelessWidget {
  const _AccionEscanear({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(MedidasAlma.radioAccionInicio);
    // La sombra va afuera porque el Material la tapa.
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

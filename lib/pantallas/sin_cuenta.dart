import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';

/// Lo que eligio la persona en el dialogo de cuenta.
enum OpcionSinCuenta { crearCuenta, iniciarSesion, seguirSinCuenta }

const String _cuerpo = 'Podés seguir usando ALMA sin cuenta. Con cuenta se '
    'guarda tu historial de escaneos.';

/// Lo que se lee en voz: incluye las tres salidas, porque quien no ve la
/// pantalla no puede descubrirlas de otro modo.
const String _opciones = 'Todavía no tenés cuenta. $_cuerpo '
    'Tres opciones: crear una cuenta, entrar si ya tenés una, '
    'o seguir sin cuenta.';

/// Dialogo que explica para que sirve tener cuenta, sin obligar a crearla.
///
/// Aparece cuando se toca algo que necesita sesion (cuenta o historial). La
/// funcion principal de ALMA no pasa por aca a proposito: identificar un
/// medicamento funciona sin cuenta y el login no puede ser una barrera.
Future<OpcionSinCuenta?> mostrarSinCuenta(BuildContext context) {
  return showGeneralDialog<OpcionSinCuenta>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: ColoresAlma.velo,
    pageBuilder: (_, _, _) => const _DialogoSinCuenta(),
  );
}

class _DialogoSinCuenta extends StatefulWidget {
  const _DialogoSinCuenta();

  @override
  State<_DialogoSinCuenta> createState() => _DialogoSinCuentaState();
}

class _DialogoSinCuentaState extends State<_DialogoSinCuenta> {
  @override
  void initState() {
    super.initState();
    // Quien no ve la pantalla necesita enterarse de que se abrio un dialogo.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(context, _opciones, automatico: true),
    );
  }

  void _elegir(OpcionSinCuenta opcion) =>
      Navigator.of(context).pop(opcion);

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
                      horizontal: MedidasAlma.margen,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: ColoresAlma.blanco,
                      borderRadius:
                          BorderRadius.circular(MedidasAlma.radioDialogo),
                      boxShadow: MedidasAlma.sombraDialogo,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const InsigniaIcono(
                              icono: Icons.priority_high,
                              color: ColoresAlma.azul,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Todavía no\ntenés cuenta',
                                style: EstilosAlma.tituloDialogo,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(_cuerpo, style: EstilosAlma.cuerpoDialogo),
                        const SizedBox(height: 24),
                        BotonAlma(
                          texto: 'Crear una cuenta',
                          icono: Icons.person_outline,
                          estilo: EstiloBoton.afirmativo,
                          alto: MedidasAlma.altoBotonInicio,
                          estiloTexto: EstilosAlma.cuerpoDialogo
                              .copyWith(fontWeight: FontWeight.bold, height: 1),
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.crearCuenta),
                        ),
                        const SizedBox(height: MedidasAlma.separacion),
                        // El Figma no ofrecia entrar, y sin esto la pantalla
                        // de login quedaba sin ninguna puerta de acceso.
                        BotonAlma(
                          texto: 'Ya tengo cuenta',
                          icono: Icons.login,
                          estilo: EstiloBoton.secundarioAzul,
                          forma: FormaBoton.filaCentrada,
                          alto: 72,
                          estiloTexto: EstilosAlma.botonChico,
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.iniciarSesion),
                          semantica: 'Ya tengo cuenta. Ir a iniciar sesión.',
                        ),
                        const SizedBox(height: MedidasAlma.separacion),
                        BotonAlma(
                          texto: 'Seguir sin cuenta',
                          icono: null,
                          estilo: EstiloBoton.secundario,
                          forma: FormaBoton.filaCentrada,
                          alto: 72,
                          estiloTexto: EstilosAlma.botonChico,
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.seguirSinCuenta),
                        ),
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
                alto: MedidasAlma.altoBotonMedio,
                estiloTexto: EstilosAlma.botonChico,
                onPressed: () =>
                    anunciar(context, 'Todavía no tenés cuenta. $_cuerpo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

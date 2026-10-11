import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';

/// Lo que eligio la persona en el dialogo de cuenta.
enum OpcionSinCuenta { iniciarSesion, crearCuenta, volverAlInicio }

/// Que se toco sin sesion: el titulo nombra eso, no otra cosa.
enum MotivoSinCuenta {
  cuenta('Tu cuenta necesita una sesión'),
  historial('El historial necesita una cuenta');

  const MotivoSinCuenta(this.titulo);

  final String titulo;
}

const String _cuerpo = 'Para escanear no hace falta cuenta.';

/// Lo que se lee en voz: incluye las tres salidas, porque quien no ve la
/// pantalla no puede descubrirlas de otro modo.
String _opciones(MotivoSinCuenta motivo) => '${motivo.titulo}. $_cuerpo '
    'Tres opciones: entrar si ya tenés cuenta, crear una, '
    'o volver al inicio.';

/// Dialogo que explica para que sirve tener cuenta, sin obligar a crearla.
///
/// Aparece cuando se toca algo que necesita sesion (cuenta o historial). La
/// funcion principal de ALMA no pasa por aca a proposito: identificar un
/// medicamento funciona sin cuenta y el login no puede ser una barrera.
Future<OpcionSinCuenta?> mostrarSinCuenta(
  BuildContext context, {
  MotivoSinCuenta motivo = MotivoSinCuenta.historial,
}) {
  return showGeneralDialog<OpcionSinCuenta>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: ColoresAlma.velo,
    pageBuilder: (_, _, _) => _DialogoSinCuenta(motivo: motivo),
  );
}

class _DialogoSinCuenta extends StatefulWidget {
  const _DialogoSinCuenta({required this.motivo});

  final MotivoSinCuenta motivo;

  @override
  State<_DialogoSinCuenta> createState() => _DialogoSinCuentaState();
}

class _DialogoSinCuentaState extends State<_DialogoSinCuenta> {
  @override
  void initState() {
    super.initState();
    // Quien no ve la pantalla necesita enterarse de que se abrio un dialogo.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(context, _opciones(widget.motivo), automatico: true),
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
                      horizontal: 22,
                      vertical: 24,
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
                                widget.motivo.titulo,
                                style: EstilosAlma.tituloDialogo,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(_cuerpo, style: EstilosAlma.cuerpoDialogo),
                        const SizedBox(height: 18),
                        // Entrar quedo como accion principal: quien llega hasta
                        // aca casi siempre ya tiene cuenta y viene por su
                        // historial.
                        BotonAlma(
                          texto: 'Ya tengo cuenta',
                          icono: Icons.login,
                          estilo: EstiloBoton.afirmativo,
                          alto: MedidasAlma.altoBotonInicio,
                          estiloTexto: EstilosAlma.cuerpoDialogo
                              .copyWith(fontWeight: FontWeight.bold, height: 1),
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.iniciarSesion),
                          semantica: 'Ya tengo cuenta. Ir a iniciar sesión.',
                        ),
                        const SizedBox(height: 10),
                        BotonAlma(
                          texto: 'Crear una cuenta',
                          icono: Icons.person_outline,
                          estilo: EstiloBoton.secundarioAzul,
                          alto: 68,
                          estiloTexto: EstilosAlma.botonChico,
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.crearCuenta),
                        ),
                        const SizedBox(height: 10),
                        BotonAlma(
                          texto: 'Volver al inicio',
                          icono: Icons.chevron_left,
                          estilo: EstiloBoton.secundarioOscuro,
                          forma: FormaBoton.filaCentrada,
                          alto: 62,
                          estiloTexto: EstilosAlma.textoFranja
                              .copyWith(fontWeight: FontWeight.bold),
                          onPressed: () =>
                              _elegir(OpcionSinCuenta.volverAlInicio),
                          semantica: 'Volver al inicio. Podés seguir '
                              'escaneando sin cuenta.',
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
                alto: 68,
                estiloTexto: EstilosAlma.botonChico,
                // Enumera las tres salidas: es el unico modo de descubrirlas
                // sin ver la pantalla.
                onPressed: () => anunciar(context, _opciones(widget.motivo)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

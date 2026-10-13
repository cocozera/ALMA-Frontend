import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/fila_interruptor.dart';
import '../widgets/tarjeta.dart';
import 'historial.dart';
import 'metricas.dart';

/// "Mi cuenta": es opcional, pero es lo que hace que el historial se guarde.
///
/// Solo se abre con sesion iniciada. Sin cuenta, quien invita a crearla es el
/// dialogo de Inicio, no esta pantalla.
class PantallaCuenta extends StatefulWidget {
  const PantallaCuenta({super.key});

  @override
  State<PantallaCuenta> createState() => _PantallaCuentaState();
}

class _PantallaCuentaState extends State<PantallaCuenta> {
  final Sesion _sesion = Sesion.actual;
  bool _ocupado = false;

  Future<void> _cambiarGuia(bool prendida) async {
    await _sesion.cambiarGuiaEncuadre(prendida: prendida);
    if (!mounted) return;
    setState(() {});
    avisar(
      context,
      prendida ? 'Guía de encuadre prendida.' : 'Guía de encuadre apagada.',
    );
  }

  Future<void> _cambiarVoz(bool prendida) async {
    await _sesion.cambiarVozAutomatica(prendida: prendida);
    if (!mounted) return;
    setState(() {});
    avisar(
      context,
      prendida ? 'Voz automática prendida.' : 'Voz automática apagada.',
    );
  }

  Future<void> _cerrarSesion() async {
    await _sesion.cerrar();
    if (!mounted) return;
    avisar(context, 'Cerraste la sesión.');
    // Sin sesion esta pantalla no tiene nada que mostrar.
    Navigator.of(context).pop();
  }

  Future<void> _eliminarCuenta() async {
    final confirmado = await _confirmarBaja();
    if (confirmado != true || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await _sesion.eliminarCuenta();
      if (!mounted) return;
      avisar(context, 'Se eliminó tu cuenta y todos tus datos.');
      Navigator.of(context).pop();
    } on ErrorApi catch (e) {
      // Si el token ya no servia, la cuenta local se cierra igual.
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      avisar(context, vencio ? 'Tu sesión ya había vencido.' : e.mensaje);
      if (vencio) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  /// Confirmacion propia: el backend borra sin volver a pedir la contrasena.
  Future<bool?> _confirmarBaja() {
    return showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        backgroundColor: ColoresAlma.blanco,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MedidasAlma.radioDialogo),
        ),
        title: const Text('¿Eliminar la cuenta?',
            style: EstilosAlma.tituloDialogo),
        content: const Text(
          'Se borran tus datos y todo tu historial. No se puede deshacer.',
          style: EstilosAlma.cuerpoDialogo,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar',
                style: TextStyle(color: ColoresAlma.azul, fontSize: 17)),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Eliminar',
                style: TextStyle(color: ColoresAlma.rojo, fontSize: 17)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _sesion.perfil;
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
                titulo: 'Mi cuenta',
                onVolver: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  MedidasAlma.margen,
                  22,
                  MedidasAlma.margen,
                  MedidasAlma.separacion,
                ),
                children: [
                  TarjetaDato(
                    etiqueta: 'Nombre',
                    valor: perfil?.nombre ?? '',
                    estiloValor: EstilosAlma.valorCuenta,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  TarjetaDato(
                    etiqueta: 'Apellido',
                    valor: perfil?.apellido ?? '',
                    estiloValor: EstilosAlma.valorCuenta,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  TarjetaDato(
                    etiqueta: 'Email',
                    valor: perfil?.email ?? '',
                    estiloValor: EstilosAlma.valorEmail,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  // Para cualquier persona: con TalkBack ya se prende sola.
                  FilaInterruptor(
                    texto: 'Guía de encuadre',
                    icono: Icons.center_focus_strong_outlined,
                    valor: _sesion.guiaEncuadre,
                    alCambiar: _ocupado ? null : _cambiarGuia,
                    explicacion: 'Mientras apuntás la cámara, vibra y te dice si '
                        'acercar o alejar la caja, y saca la foto sola cuando '
                        'está bien. Con TalkBack se prende sola.',
                  ),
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
              child: Column(
                children: [
                  BotonAlma(
                    texto: 'Mi historial',
                    icono: Icons.schedule,
                    estiloTexto: EstilosAlma.botonMedio,
                    onPressed: _ocupado
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PantallaHistorial(),
                              ),
                            ),
                    semantica: 'Mi historial. Medicamentos escaneados.',
                  ),
                  // Solo para admin; el backend igual rechaza a cualquier otro.
                  if (perfil?.esAdmin ?? false) ...[
                    const SizedBox(height: MedidasAlma.separacion),
                    BotonAlma(
                      texto: 'Métricas',
                      icono: Icons.bar_chart,
                      estilo: EstiloBoton.secundarioAzul,
                      alto: MedidasAlma.altoBotonMedio,
                      estiloTexto: EstilosAlma.botonChico,
                      onPressed: _ocupado
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PantallaMetricas(),
                                ),
                              ),
                      semantica: 'Métricas. Cómo está funcionando el escaneo.',
                    ),
                    // La voz automatica arranca apagada para quienes
                    // desarrollamos la app; se prende aca para probarla.
                    const SizedBox(height: MedidasAlma.separacion),
                    FilaInterruptor(
                      texto: 'Voz automática',
                      icono: Icons.record_voice_over_outlined,
                      valor: _sesion.vozAutomatica,
                      alCambiar: _ocupado ? null : _cambiarVoz,
                      explicacion: 'Para probar cómo suena la app. Los botones '
                          'Escuchar hablan siempre.',
                    ),
                  ],
                  const SizedBox(height: MedidasAlma.separacion),
                  BotonAlma(
                    texto: 'Cerrar sesión',
                    icono: Icons.logout,
                    estilo: EstiloBoton.secundario,
                    alto: MedidasAlma.altoBotonMedio,
                    estiloTexto: EstilosAlma.botonChico,
                    onPressed: _ocupado ? null : _cerrarSesion,
                    semantica: 'Cerrar sesión. Tus datos quedan guardados en '
                        'el servicio.',
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  BotonAlma(
                    texto: 'Eliminar cuenta',
                    icono: Icons.delete_outline,
                    estilo: EstiloBoton.destructivo,
                    alto: MedidasAlma.altoBotonMedio,
                    estiloTexto: EstilosAlma.botonChico,
                    onPressed: _ocupado ? null : _eliminarCuenta,
                    semantica: 'Eliminar cuenta. Borra tus datos y tu '
                        'historial, sin poder deshacerlo.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

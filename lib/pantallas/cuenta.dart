import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';
import 'crear_cuenta.dart';
import 'guardados.dart';
import 'historial.dart';
import 'login.dart';

/// "Mi cuenta": es opcional, pero es lo que hace que el historial se guarde.
class PantallaCuenta extends StatefulWidget {
  const PantallaCuenta({super.key});

  @override
  State<PantallaCuenta> createState() => _PantallaCuentaState();
}

class _PantallaCuentaState extends State<PantallaCuenta> {
  final Sesion _sesion = Sesion.actual;
  bool _ocupado = false;

  /// Abre una pantalla de sesion y refresca si volvio con la sesion iniciada.
  Future<void> _abrirSesion(Widget pantalla) async {
    final entro = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => pantalla),
    );
    if (mounted && entro == true) setState(() {});
  }

  void _ir(Widget pantalla) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => pantalla),
    );
  }

  Future<void> _cerrarSesion() async {
    await _sesion.cerrar();
    if (!mounted) return;
    setState(() {});
    avisar(context, 'Cerraste la sesión.');
  }

  Future<void> _eliminarCuenta() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        backgroundColor: ColoresAlma.blanco,
        title: const Text('¿Eliminar la cuenta?',
            style: TextStyle(color: ColoresAlma.navy)),
        content: const Text(
          'Se borran tus datos y todo tu historial. No se puede deshacer.',
          style: TextStyle(fontSize: 18, color: ColoresAlma.navy),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('CANCELAR',
                style: TextStyle(color: ColoresAlma.navy)),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('ELIMINAR',
                style: TextStyle(color: ColoresAlma.rojo)),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _ocupado = true);
    try {
      await _sesion.eliminarCuenta();
      if (!mounted) return;
      setState(() {});
      avisar(context, 'Se eliminó tu cuenta y todos tus datos.');
    } on ErrorApi catch (e) {
      // Si el token ya no servia, la cuenta local se cierra igual.
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      setState(() {});
      avisar(context, vencio ? 'Tu sesión ya había vencido.' : e.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'Volver al inicio.',
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, size: 34),
                    color: ColoresAlma.navy,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _sesion.hayCuenta ? _conCuenta() : _sinCuenta(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Estado con cuenta: datos personales, historial, guardados y baja.
  Widget _conCuenta() {
    final perfil = _sesion.perfil;
    // Va en scroll: son cuatro acciones y en un equipo chico no entran fijas.
    return ListView(
      children: [
        TarjetaAlma(
          hijo: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const EncabezadoTarjeta(icono: Icons.person, titulo: 'Mi cuenta'),
              const SizedBox(height: 20),
              CampoLectura(etiqueta: 'Nombre:', valor: perfil?.nombre ?? ''),
              const SizedBox(height: 18),
              CampoLectura(
                  etiqueta: 'Apellido:', valor: perfil?.apellido ?? ''),
              const SizedBox(height: 18),
              CampoLectura(etiqueta: 'Email:', valor: perfil?.email ?? ''),
            ],
          ),
        ),
        const SizedBox(height: 20),
        BotonAlma(
          texto: 'MI HISTORIAL',
          icono: Icons.history,
          estilo: EstiloBoton.secundario,
          onPressed: _ocupado ? null : () => _ir(const PantallaHistorial()),
          semantica: 'Mi historial. Medicamentos escaneados.',
        ),
        const SizedBox(height: 12),
        BotonAlma(
          texto: 'MIS MEDICAMENTOS',
          icono: Icons.bookmark,
          estilo: EstiloBoton.secundario,
          onPressed: _ocupado ? null : () => _ir(const PantallaGuardados()),
          semantica: 'Mis medicamentos. Los que guardaste para tenerlos a mano.',
        ),
        const SizedBox(height: 12),
        BotonAlma(
          texto: 'CERRAR SESIÓN',
          icono: Icons.logout,
          onPressed: _ocupado ? null : _cerrarSesion,
          semantica: 'Cerrar sesión. Tus datos quedan guardados en el servicio.',
        ),
        const SizedBox(height: 12),
        BotonAlma(
          texto: 'ELIMINAR CUENTA',
          icono: Icons.delete,
          estilo: EstiloBoton.destructivo,
          onPressed: _ocupado ? null : _eliminarCuenta,
          semantica: 'Eliminar cuenta. Borra tus datos y tu historial, '
              'sin poder deshacerlo.',
        ),
      ],
    );
  }

  /// Estado sin cuenta: la app funciona igual, la cuenta es opcional.
  Widget _sinCuenta() {
    return ListView(
      children: [
        const SizedBox(height: 24),
        TarjetaAlma(
          padding: const EdgeInsets.all(24),
          hijo: Column(
            children: [
              const IconoExclamacion(tamano: 66),
              const SizedBox(height: 20),
              const Text(
                'No tienes una cuenta creada',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ColoresAlma.navy,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Escanear funciona sin cuenta. Con cuenta, además, se guarda '
                'tu historial.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: ColoresAlma.navy),
              ),
              const SizedBox(height: 22),
              BotonAlma(
                texto: 'CREAR UNA CUENTA',
                icono: Icons.person,
                onPressed: () => _abrirSesion(const PantallaCrearCuenta()),
                semantica: 'Crear una cuenta.',
              ),
              const SizedBox(height: 12),
              BotonAlma(
                texto: 'YA TENGO CUENTA',
                icono: Icons.login,
                estilo: EstiloBoton.secundario,
                onPressed: () => _abrirSesion(const PantallaLogin()),
                semantica: 'Ya tengo cuenta. Iniciar sesión.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

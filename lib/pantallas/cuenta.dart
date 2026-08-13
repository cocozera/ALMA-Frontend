import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';
import 'crear_cuenta.dart';
import 'historial.dart';

/// Pantalla "Mi cuenta": datos del usuario, o el aviso de que no tiene cuenta.
///
/// La cuenta es opcional en ALMA: se puede escanear sin registrarse. Sirve solo
/// para guardar el historial de identificaciones.
class PantallaCuenta extends StatefulWidget {
  const PantallaCuenta({super.key});

  @override
  State<PantallaCuenta> createState() => _PantallaCuentaState();
}

class _PantallaCuentaState extends State<PantallaCuenta> {
  final Sesion _sesion = Sesion.actual;

  Future<void> _crearCuenta() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCrearCuenta()),
    );
    if (mounted) setState(() {});
  }

  void _verHistorial() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaHistorial()),
    );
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
    setState(_sesion.eliminarCuenta);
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
              if (_sesion.hayCuenta) ..._conCuenta() else ..._sinCuenta(),
            ],
          ),
        ),
      ),
    );
  }

  /// Estado con cuenta: datos personales, historial y baja.
  List<Widget> _conCuenta() {
    return [
      TarjetaAlma(
        hijo: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const EncabezadoTarjeta(icono: Icons.person, titulo: 'Mi cuenta'),
            const SizedBox(height: 20),
            CampoLectura(etiqueta: 'Nombre:', valor: _sesion.nombre),
            const SizedBox(height: 18),
            CampoLectura(etiqueta: 'Email:', valor: _sesion.email),
          ],
        ),
      ),
      const SizedBox(height: 20),
      BotonAlma(
        texto: 'MI HISTORIAL',
        icono: Icons.history,
        estilo: EstiloBoton.secundario,
        onPressed: _verHistorial,
        semantica: 'Mi historial. Medicamentos escaneados.',
      ),
      const SizedBox(height: 12),
      BotonAlma(
        texto: 'ELIMINAR CUENTA',
        icono: Icons.delete,
        estilo: EstiloBoton.destructivo,
        onPressed: _eliminarCuenta,
        semantica: 'Eliminar cuenta. Borra tus datos y tu historial.',
      ),
    ];
  }

  /// Estado sin cuenta: la app funciona igual, la cuenta es opcional.
  List<Widget> _sinCuenta() {
    return [
      const Spacer(),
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
            const SizedBox(height: 22),
            BotonAlma(
              texto: 'CREAR UNA CUENTA',
              icono: Icons.person,
              onPressed: _crearCuenta,
              semantica: 'Crear una cuenta.',
            ),
          ],
        ),
      ),
      const Spacer(flex: 2),
    ];
  }
}

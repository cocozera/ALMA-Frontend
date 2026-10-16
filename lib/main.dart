import 'package:flutter/material.dart';

import 'diseno/tema.dart';
import 'modelos/sesion.dart';
import 'pantallas/inicio.dart';
import 'pantallas/onboarding.dart';
import 'servicios/api.dart';
import 'servicios/enlaces_mail.dart';
import 'servicios/estado_servicio.dart';
import 'servicios/voz.dart';
import 'widgets/fuera_de_servicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Sesion.actual.restaurar();
  final estado = EstadoServicio(comprobar: () async {
    await Sesion.actual.api.salud();
    return true;
  })
    ..observar();
  EstadoServicio.actual = estado;
  AlmaApi.alFallarConexion = estado.reportarFalla;
  final avisosVistos = await PantallaOnboarding.yaVisto();
  runApp(AlmaApp(estado: estado, mostrarAvisos: !avisosVistos));
  estado.verificar();
  escucharEnlaces();
}

final CortarVozAlNavegar _cortarVoz = CortarVozAlNavegar();

class AlmaApp extends StatelessWidget {
  const AlmaApp({super.key, this.estado, this.mostrarAvisos = true});

  final bool mostrarAvisos;

  final EstadoServicio? estado;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALMA',
      navigatorKey: navegador,
      theme: temaAlma(),
      home: mostrarAvisos ? const PantallaOnboarding() : const PantallaInicio(),
      navigatorObservers: [_cortarVoz],
      builder: (context, pantalla) {
        final actual = estado;
        if (actual == null) return pantalla!;
        return _ConAviso(estado: actual, pantalla: pantalla!);
      },
    );
  }
}

class _ConAviso extends StatefulWidget {
  const _ConAviso({required this.estado, required this.pantalla});

  final EstadoServicio estado;
  final Widget pantalla;

  @override
  State<_ConAviso> createState() => _ConAvisoState();
}

class _ConAvisoState extends State<_ConAviso> {
  bool _estabaCaido = false;

  @override
  void initState() {
    super.initState();
    widget.estado.addListener(_cambio);
  }

  void _cambio() {
    final caido = widget.estado.caido;
    if (_estabaCaido && !caido) avisar(context, textoServicioVuelto);
    _estabaCaido = caido;
    setState(() {});
  }

  @override
  void dispose() {
    widget.estado.removeListener(_cambio);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ExcludeSemantics(excluding: widget.estado.caido, child: widget.pantalla),
        if (widget.estado.caido) const Positioned.fill(child: FueraDeServicio()),
      ],
    );
  }
}

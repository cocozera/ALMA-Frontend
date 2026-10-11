import 'package:flutter/material.dart';

import 'diseno/tema.dart';
import 'modelos/sesion.dart';
import 'pantallas/inicio.dart';
import 'pantallas/onboarding.dart';
import 'servicios/api.dart';
import 'servicios/estado_servicio.dart';
import 'servicios/voz.dart';
import 'widgets/fuera_de_servicio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Recupera la sesion solo si se pidio recordarla; si no, arranca anonima.
  // No frena el arranque ante un fallo: escanear funciona igual sin cuenta.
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
}

/// Uno solo para toda la app: tambien escucha cuando pasa a segundo plano.
final CortarVozAlNavegar _cortarVoz = CortarVozAlNavegar();

class AlmaApp extends StatelessWidget {
  const AlmaApp({super.key, this.estado, this.mostrarAvisos = true});

  /// La primera vez se arranca por los avisos; despues, directo al inicio.
  final bool mostrarAvisos;

  /// Si el servicio responde; en `null` (pruebas) no se muestra el aviso.
  final EstadoServicio? estado;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALMA',
      theme: temaAlma(),
      // Los avisos de alcance y de camara, solo la primera vez.
      home: mostrarAvisos ? const PantallaOnboarding() : const PantallaInicio(),
      navigatorObservers: [_cortarVoz],
      // Por encima de cualquier pantalla: al volver el servicio se saca y la
      // persona sigue exactamente donde estaba.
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
    // Por el mismo canal que el resto de los avisos: con TalkBack lo lee el
    // cartel, sin TalkBack la voz de la app. Asi no se enciman dos voces.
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
        // Mientras esta caido, TalkBack no puede recorrer lo de abajo.
        ExcludeSemantics(excluding: widget.estado.caido, child: widget.pantalla),
        if (widget.estado.caido) const Positioned.fill(child: FueraDeServicio()),
      ],
    );
  }
}

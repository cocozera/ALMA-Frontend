import 'package:flutter/material.dart';

import 'diseno/tema.dart';
import 'modelos/sesion.dart';
import 'pantallas/onboarding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Recupera la sesion solo si se pidio recordarla; si no, arranca anonima.
  // No frena el arranque ante un fallo: escanear funciona igual sin cuenta.
  await Sesion.actual.restaurar();
  runApp(const AlmaApp());
}

class AlmaApp extends StatelessWidget {
  const AlmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ALMA',
      theme: temaAlma(),
      // Se arranca por los avisos de alcance y de uso de la camara.
      home: const PantallaOnboarding(),
    );
  }
}

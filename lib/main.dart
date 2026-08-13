import 'package:flutter/material.dart';

import 'diseno/tema.dart';
import 'pantallas/onboarding.dart';

void main() {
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

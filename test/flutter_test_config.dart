import 'dart:async';

import 'package:alma_frontend/servicios/voz.dart';

/// En las pruebas no hay motor de sintesis: la voz se reemplaza por una que
/// anota lo dicho, para que ninguna pantalla intente hablar de verdad.
Future<void> testExecutable(FutureOr<void> Function() main) async {
  voz = VozMuda();
  await main();
}

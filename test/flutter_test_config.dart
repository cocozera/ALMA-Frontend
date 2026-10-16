import 'dart:async';

import 'package:alma_frontend/servicios/voz.dart';

/// En las pruebas la voz solo anota lo dicho.
Future<void> testExecutable(FutureOr<void> Function() main) async {
  voz = VozMuda();
  lector = LectorMudo();
  await main();
}

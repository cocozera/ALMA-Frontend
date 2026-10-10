import 'package:alma_frontend/main.dart';
import 'package:alma_frontend/servicios/estado_servicio.dart';
import 'package:alma_frontend/servicios/voz.dart';
import 'package:alma_frontend/widgets/fuera_de_servicio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('se da por caido solo si /salud tampoco responde', () async {
    var responde = true;
    final estado = EstadoServicio(comprobar: () async => responde);

    estado.reportarFalla();
    await Future<void>.delayed(Duration.zero);
    expect(estado.caido, isFalse);

    responde = false;
    await estado.verificar();
    expect(estado.caido, isTrue);

    responde = true;
    await estado.verificar();
    expect(estado.caido, isFalse);
    estado.dispose();
  });

  test('una consulta que tira error cuenta como caido', () async {
    final estado = EstadoServicio(comprobar: () async => throw Exception('sin red'));
    await estado.verificar();
    expect(estado.caido, isTrue);
    estado.dispose();
  });

  test('mientras esta caido reintenta solo y vuelve sin intervencion', () async {
    var responde = false;
    final estado = EstadoServicio(
      comprobar: () async => responde,
      intervalo: const Duration(milliseconds: 20),
    );
    await estado.verificar();
    expect(estado.caido, isTrue);

    responde = true;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(estado.caido, isFalse);
    estado.dispose();
  });

  testWidgets('el aviso tapa la app y se va solo cuando vuelve el servicio',
      (tester) async {
    final muda = VozMuda();
    voz = muda;
    var responde = false;
    final estado = EstadoServicio(
      comprobar: () async => responde,
      intervalo: const Duration(hours: 1),
    );
    await tester.pumpWidget(AlmaApp(estado: estado));
    expect(find.text('Entendí, seguir'), findsOneWidget);

    await estado.verificar();
    // La ruedita de "Reintentando" no se detiene: cuadros fijos, no pumpAndSettle.
    await tester.pump();
    await tester.pump();
    expect(find.text('ALMA está fuera de servicio'), findsOneWidget);
    expect(muda.dicho, contains(textoFueraDeServicio));

    responde = true;
    await estado.verificar();
    await tester.pumpAndSettle();
    expect(find.text('ALMA está fuera de servicio'), findsNothing);
    // Sigue en la misma pantalla que antes de la caida.
    expect(find.text('Entendí, seguir'), findsOneWidget);
    expect(muda.dicho.last, textoServicioVuelto);
    estado.dispose();
  });
}

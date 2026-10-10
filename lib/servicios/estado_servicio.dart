import 'dart:async';

import 'package:flutter/widgets.dart';

/// Si el backend responde. Mientras esta caido, la app muestra la pantalla de
/// fuera de servicio y reintenta sola; al volver, la saca y todo sigue donde
/// estaba.
class EstadoServicio extends ChangeNotifier with WidgetsBindingObserver {
  EstadoServicio({
    required this.comprobar,
    this.intervalo = const Duration(seconds: 5),
  });

  /// `true` si el servicio contesta. Lo provee quien crea el estado (en la
  /// app, una consulta a /salud).
  final Future<bool> Function() comprobar;

  /// Cada cuanto se reintenta mientras esta caido.
  final Duration intervalo;

  /// El de la app, creado en `main`. Las pantallas lo escuchan para
  /// recargar lo que habia fallado cuando el servicio vuelve.
  static EstadoServicio? actual;

  bool _caido = false;
  bool _comprobando = false;
  Timer? _reintento;

  bool get caido => _caido;

  /// Escucha cuando la app vuelve al frente, para comprobar en ese momento.
  void observar() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) verificar();
  }

  /// Una consulta no pudo conectarse: se confirma con /salud antes de dar el
  /// servicio por caido (un escaneo lento no es una caida).
  void reportarFalla() => verificar();

  /// Consulta /salud y actualiza el estado.
  Future<void> verificar() async {
    if (_comprobando) return;
    _comprobando = true;
    bool responde;
    try {
      responde = await comprobar();
    } catch (_) {
      responde = false;
    } finally {
      _comprobando = false;
    }
    _actualizar(caido: !responde);
  }

  void _actualizar({required bool caido}) {
    if (caido) {
      _reintento ??= Timer.periodic(intervalo, (_) => verificar());
    } else {
      _reintento?.cancel();
      _reintento = null;
    }
    if (caido == _caido) return;
    _caido = caido;
    notifyListeners();
  }

  @override
  void dispose() {
    _reintento?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

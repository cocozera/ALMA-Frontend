import 'dart:async';

import 'package:flutter/widgets.dart';

class EstadoServicio extends ChangeNotifier with WidgetsBindingObserver {
  EstadoServicio({
    required this.comprobar,
    this.intervalo = const Duration(seconds: 5),
  });

  final Future<bool> Function() comprobar;

  final Duration intervalo;

  static EstadoServicio? actual;

  bool _caido = false;
  bool _comprobando = false;
  Timer? _reintento;

  bool get caido => _caido;

  /// Comprueba de nuevo cuando la app vuelve al frente.
  void observar() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) verificar();
  }

  /// Antes de darlo por caido se confirma con salud.
  void reportarFalla() => verificar();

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

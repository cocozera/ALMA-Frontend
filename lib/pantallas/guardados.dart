import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/cuenta.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// "Mis medicamentos": los que la persona guardo para tenerlos a mano, de
/// GET /usuario/guardados. A diferencia del historial, esta lista la arma
/// ella a proposito, no se llena sola con cada escaneo.
class PantallaGuardados extends StatefulWidget {
  const PantallaGuardados({super.key});

  @override
  State<PantallaGuardados> createState() => _PantallaGuardadosState();
}

class _PantallaGuardadosState extends State<PantallaGuardados> {
  final Sesion _sesion = Sesion.actual;
  List<Guardado> _guardados = const [];
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final guardados = await _sesion.api.guardados();
      if (!mounted) return;
      setState(() {
        _guardados = guardados;
        _cargando = false;
      });
      anunciar(context, _resumenDeCarga(guardados.length));
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      setState(() {
        _error =
            vencio ? 'Tu sesión venció. Volvé a iniciar sesión.' : e.mensaje;
        _cargando = false;
      });
    }
  }

  /// Lo primero que se escucha al abrir: cuantos hay, sin tener que recorrer.
  String _resumenDeCarga(int cantidad) {
    if (cantidad == 0) return 'No tenés medicamentos guardados.';
    if (cantidad == 1) return 'Tenés 1 medicamento guardado.';
    return 'Tenés $cantidad medicamentos guardados.';
  }

  Future<void> _borrar(Guardado guardado) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        backgroundColor: ColoresAlma.blanco,
        title: const Text('¿Sacarlo de la lista?',
            style: TextStyle(color: ColoresAlma.navy)),
        content: Text(
          textoDeGuardado(guardado),
          style: const TextStyle(fontSize: 18, color: ColoresAlma.navy),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('CANCELAR',
                style: TextStyle(color: ColoresAlma.navy)),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child:
                const Text('SACAR', style: TextStyle(color: ColoresAlma.rojo)),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    try {
      await _sesion.api.borrarGuardado(guardado.id);
      if (!mounted) return;
      setState(() => _guardados =
          _guardados.where((item) => item.id != guardado.id).toList());
      avisar(context, 'Se sacó de tus medicamentos.');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: 'Cerrar mis medicamentos.',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 34),
                  color: ColoresAlma.navy,
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 0, 18),
                child: Text('Mis Medicamentos', style: EstilosAlma.titulo),
              ),
              Expanded(child: _contenido()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: ColoresAlma.blanco),
      );
    }
    final error = _error;
    if (error != null) {
      return ListView(
        children: [
          TarjetaAviso(texto: error),
          const SizedBox(height: 16),
          BotonAlma(
            texto: 'REINTENTAR',
            icono: Icons.refresh,
            onPressed: _cargar,
            semantica: 'Reintentar. Vuelve a pedir tus medicamentos.',
          ),
        ],
      );
    }
    if (_guardados.isEmpty) {
      return const TarjetaAviso(
        texto: 'Todavía no guardaste ningún medicamento. Podés guardarlos '
            'desde el resultado de un escaneo.',
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.separated(
        itemCount: _guardados.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, indice) => _TarjetaGuardado(
          guardado: _guardados[indice],
          onBorrar: () => _borrar(_guardados[indice]),
        ),
      ),
    );
  }
}

/// Un medicamento guardado: los tres datos, escuchar y sacar de la lista.
class _TarjetaGuardado extends StatelessWidget {
  const _TarjetaGuardado({required this.guardado, required this.onBorrar});

  final Guardado guardado;
  final VoidCallback onBorrar;

  @override
  Widget build(BuildContext context) {
    final resumen = textoDeGuardado(guardado);
    return TarjetaAlma(
      padding: const EdgeInsets.fromLTRB(18, 16, 8, 18),
      hijo: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              label: resumen,
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Dato(etiqueta: 'Nombre Comercial', valor: guardado.marca),
                  _Dato(etiqueta: 'Principio Activo', valor: guardado.droga),
                  _Dato(etiqueta: 'Dosis', valor: guardado.dosis),
                ],
              ),
            ),
          ),
          Column(
            children: [
              Semantics(
                button: true,
                label: 'Escuchar este medicamento.',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: () => anunciar(context, resumen),
                  icon: const Icon(Icons.volume_up, size: 30),
                  color: ColoresAlma.navy,
                ),
              ),
              Semantics(
                button: true,
                label: 'Sacar este medicamento de la lista.',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: onBorrar,
                  icon: const Icon(Icons.delete_outline, size: 28),
                  color: ColoresAlma.rojo,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Etiqueta cyan y valor navy, en el tamano compacto de la lista.
class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiqueta, style: EstilosAlma.etiqueta),
          Text(
            valor ?? 'No se pudo leer',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: valor != null
                  ? ColoresAlma.navy
                  : ColoresAlma.navy.withValues(alpha: 0.55),
              fontStyle: valor != null ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

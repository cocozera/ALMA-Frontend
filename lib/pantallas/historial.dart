import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/cuenta.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

/// Identificaciones guardadas, de GET /usuario/escaneos. Solo existen con
/// cuenta: sin sesion el backend no guarda nada y no hay historial que ver.
class PantallaHistorial extends StatefulWidget {
  const PantallaHistorial({super.key});

  @override
  State<PantallaHistorial> createState() => _PantallaHistorialState();
}

class _PantallaHistorialState extends State<PantallaHistorial> {
  final Sesion _sesion = Sesion.actual;
  List<Escaneo> _escaneos = const [];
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
      final escaneos = await _sesion.api.escaneos();
      if (!mounted) return;
      setState(() {
        _escaneos = escaneos;
        _cargando = false;
      });
      anunciar(context, _resumenDeCarga(escaneos.length));
    } on ErrorApi catch (e) {
      final vencio = await _sesion.cerrarSiVencio(e);
      if (!mounted) return;
      setState(() {
        _error = vencio ? 'Tu sesión venció. Volvé a iniciar sesión.' : e.mensaje;
        _cargando = false;
      });
    }
  }

  /// Lo primero que se escucha al abrir: cuantos hay, sin tener que recorrer.
  String _resumenDeCarga(int cantidad) {
    if (cantidad == 0) return 'Tu historial está vacío.';
    if (cantidad == 1) return 'Tenés 1 medicamento en el historial.';
    return 'Tenés $cantidad medicamentos en el historial.';
  }

  Future<void> _borrar(Escaneo escaneo) async {
    final confirmado = await _confirmar(
      titulo: '¿Borrar este escaneo?',
      detalle: textoDeEscaneo(escaneo),
    );
    if (confirmado != true || !mounted) return;
    try {
      await _sesion.api.borrarEscaneo(escaneo.id);
      if (!mounted) return;
      setState(() =>
          _escaneos = _escaneos.where((item) => item.id != escaneo.id).toList());
      avisar(context, 'Escaneo borrado.');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
    }
  }

  Future<void> _vaciar() async {
    final confirmado = await _confirmar(
      titulo: '¿Borrar todo el historial?',
      detalle: 'Se borran los ${_escaneos.length} escaneos guardados. '
          'No se puede deshacer.',
    );
    if (confirmado != true || !mounted) return;
    try {
      await _sesion.api.vaciarHistorial();
      if (!mounted) return;
      setState(() => _escaneos = const []);
      avisar(context, 'Se borró todo tu historial.');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
    }
  }

  Future<bool?> _confirmar({required String titulo, required String detalle}) {
    return showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        backgroundColor: ColoresAlma.blanco,
        title: Text(titulo, style: const TextStyle(color: ColoresAlma.navy)),
        content: Text(
          detalle,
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
                const Text('BORRAR', style: TextStyle(color: ColoresAlma.rojo)),
          ),
        ],
      ),
    );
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
                label: 'Cerrar el historial.',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 34),
                  color: ColoresAlma.navy,
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 0, 18),
                child: Text('Mi Historial', style: EstilosAlma.titulo),
              ),
              Expanded(child: _contenido()),
              if (_escaneos.isNotEmpty && !_cargando) ...[
                const SizedBox(height: 16),
                BotonAlma(
                  texto: 'BORRAR TODO',
                  icono: Icons.delete_sweep,
                  estilo: EstiloBoton.destructivo,
                  onPressed: _vaciar,
                  semantica: 'Borrar todo el historial. Pide confirmación.',
                ),
              ],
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
            semantica: 'Reintentar. Vuelve a pedir el historial.',
          ),
        ],
      );
    }
    if (_escaneos.isEmpty) {
      return const TarjetaAviso(
        texto: 'Todavía no escaneaste ningún medicamento.',
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.separated(
        itemCount: _escaneos.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, indice) => _TarjetaEscaneo(
          escaneo: _escaneos[indice],
          onBorrar: () => _borrar(_escaneos[indice]),
        ),
      ),
    );
  }
}

/// Un escaneo del historial: los tres datos, escuchar y borrar.
class _TarjetaEscaneo extends StatelessWidget {
  const _TarjetaEscaneo({required this.escaneo, required this.onBorrar});

  final Escaneo escaneo;
  final VoidCallback onBorrar;

  @override
  Widget build(BuildContext context) {
    final resumen = textoDeEscaneo(escaneo);
    final dosisSinConfirmar =
        escaneo.dosis != null && !escaneo.verificado('dosis');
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
                  _Dato(etiqueta: 'Nombre Comercial', valor: escaneo.marca),
                  _Dato(etiqueta: 'Principio Activo', valor: escaneo.droga),
                  _Dato(
                    etiqueta: 'Dosis',
                    valor: escaneo.dosis,
                    nota: dosisSinConfirmar
                        ? 'Sin confirmar en el registro oficial'
                        : null,
                  ),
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
                label: 'Borrar este escaneo del historial.',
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
  const _Dato({required this.etiqueta, required this.valor, this.nota});

  final String etiqueta;
  final String? valor;

  /// Salvedad bajo el dato, por ejemplo una dosis que no figura en el registro.
  final String? nota;

  @override
  Widget build(BuildContext context) {
    final salvedad = nota;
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
          if (salvedad != null)
            Text(
              salvedad,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ColoresAlma.navy.withValues(alpha: 0.7),
              ),
            ),
        ],
      ),
    );
  }
}

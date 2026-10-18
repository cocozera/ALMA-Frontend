import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import 'condiciones.dart';
import 'inicio.dart';

const String textoAceptarAlSeguir =
    'Al seguir, aceptás las condiciones de uso.';

/// Paso del onboarding.
class _Paso {
  const _Paso({
    required this.titulo,
    required this.icono,
    required this.tramos,
    required this.accion,
    required this.iconoAccion,
    this.conCondiciones = false,
  });

  final String titulo;

  final IconData icono;

  final List<(String, bool)> tramos;

  final String accion;
  final IconData iconoAccion;

  /// Seguir desde este aviso es aceptar las condiciones de uso.
  final bool conCondiciones;

  String get textoPlano => [
    tramos.map((t) => t.$1).join(),
    if (conCondiciones) textoAceptarAlSeguir,
  ].join(' ');
}

/// Avisos iniciales antes de escanear.
class PantallaOnboarding extends StatefulWidget {
  const PantallaOnboarding({super.key, this.repaso = false});

  final bool repaso;

  static const String _claveVisto = 'alma_onboarding_visto';

  /// Si ya se vieron los avisos en este telefono.
  static Future<bool> yaVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_claveVisto) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _marcarVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_claveVisto, true);
    } catch (_) {}
  }

  @override
  State<PantallaOnboarding> createState() => _PantallaOnboardingState();
}

class _PantallaOnboardingState extends State<PantallaOnboarding> {
  static const List<_Paso> _pasos = [
    _Paso(
      titulo: 'Antes de empezar',
      icono: Icons.priority_high,
      tramos: [
        ('ALMA sirve para ', false),
        ('identificar', true),
        (
          ' medicamentos.\n\nNo indica dosis ni tratamiento, y no reemplaza '
              'la consulta con un profesional de la salud. Usa inteligencia '
              'artificial y puede equivocarse. Ante la duda, confirmalo.',
          false,
        ),
      ],
      accion: 'Entendí, seguir',
      iconoAccion: Icons.check,
      conCondiciones: true,
    ),
    _Paso(
      titulo: 'Permiso de cámara',
      icono: Icons.photo_camera_outlined,
      tramos: [
        ('ALMA usa la cámara para leer el envase.\n\n', false),
        ('No graba video', true),
        (
          ' ni guarda las imágenes. Podés quitar el permiso cuando quieras.',
          false,
        ),
      ],
      accion: 'Permitir y seguir',
      iconoAccion: Icons.check,
    ),
  ];

  int _indice = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _escuchar(automatico: true),
    );
  }

  _Paso get _paso => _pasos[_indice];

  void _escuchar({bool automatico = false}) =>
      anunciar(context, _paso.textoPlano, automatico: automatico);

  void _continuar() {
    voz.callar();
    if (_indice < _pasos.length - 1) {
      setState(() => _indice += 1);
      _escuchar(automatico: true);
      return;
    }
    if (widget.repaso) {
      Navigator.of(context).pop();
      return;
    }
    PantallaOnboarding._marcarVisto();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const PantallaInicio()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paso = _paso;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            MedidasAlma.margen,
            24,
            MedidasAlma.margen,
            10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                header: true,
                label:
                    'Paso ${_indice + 1} de ${_pasos.length}. '
                    '${paso.titulo}. ${paso.textoPlano}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    InsigniaIcono(icono: paso.icono, color: ColoresAlma.azul),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Paso ${_indice + 1} de ${_pasos.length}',
                            style: EstilosAlma.paso,
                          ),
                          Text(
                            paso.titulo,
                            style: EstilosAlma.tituloOnboarding,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: ExcludeSemantics(
                    child: TarjetaAlma(
                      radio: MedidasAlma.radioTarjetaTexto,
                      padding: const EdgeInsets.all(22),
                      hijo: Text.rich(
                        TextSpan(
                          children: [
                            for (final (texto, negrita) in paso.tramos)
                              TextSpan(
                                text: texto,
                                style: negrita
                                    ? const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: ColoresAlma.navy,
                                      )
                                    : null,
                              ),
                          ],
                        ),
                        style: EstilosAlma.cuerpo,
                      ),
                    ),
                  ),
                ),
              ),
              if (paso.conCondiciones)
                const EnlaceCondiciones(textoAceptarAlSeguir),
              const SizedBox(height: MedidasAlma.separacion),
              BotonAlma(
                texto: 'Escuchar',
                icono: Icons.volume_up,
                estilo: EstiloBoton.secundarioAzul,
                onPressed: _escuchar,
                semantica: 'Escuchar. Repite el aviso en voz alta.',
              ),
              const SizedBox(height: MedidasAlma.separacion),
              BotonAlma(
                texto: paso.accion,
                icono: paso.iconoAccion,
                estilo: EstiloBoton.afirmativo,
                onPressed: _continuar,
                semantica: paso.conCondiciones
                    ? '${paso.accion}. $textoAceptarAlSeguir'
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../diseno/tema.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';
import 'inicio.dart';

/// Un paso del onboarding, tal como esta definido en el prototipo.
class _Paso {
  const _Paso({
    required this.titulo,
    required this.icono,
    required this.tramos,
    required this.accion,
    required this.iconoAccion,
  });

  final String titulo;

  /// Icono de la insignia redonda que acompana al titulo.
  final IconData icono;

  /// Texto del aviso partido en tramos; el segundo de cada par va en negrita.
  final List<(String, bool)> tramos;

  final String accion;
  final IconData iconoAccion;

  /// Version plana del aviso, que es la que se dice en voz alta.
  String get textoPlano => tramos.map((t) => t.$1).join();
}

/// Avisos de alcance y de camara, escuchables, antes de poder escanear.
class PantallaOnboarding extends StatefulWidget {
  const PantallaOnboarding({super.key, this.repaso = false});

  /// Abierta desde el inicio para volver a ver los avisos: al terminar vuelve
  /// atras en lugar de reemplazar la pantalla.
  final bool repaso;

  static const String _claveVisto = 'alma_onboarding_visto';

  /// Si la persona ya paso por los avisos alguna vez en este telefono.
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
    } catch (_) {
      // Sin almacenamiento se vuelven a mostrar la proxima vez: no traba nada.
    }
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
              'la consulta con un profesional de la salud.',
          false,
        ),
      ],
      accion: 'Entendí, seguir',
      iconoAccion: Icons.check,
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
    // El aviso se lee solo al abrir la app: es informacion legal, no opcional.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _escuchar(automatico: true),
    );
  }

  _Paso get _paso => _pasos[_indice];

  void _escuchar({bool automatico = false}) =>
      anunciar(context, _paso.textoPlano, automatico: automatico);

  void _continuar() {
    // Avanzar es decidir seguir: lo que se estaba leyendo se corta.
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
    // Los avisos se muestran una sola vez: desde la proxima apertura se
    // entra directo al inicio, con la sesion ya abierta si estaba guardada.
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
              // Al pasar de aviso cambia el contenido pero no la pantalla:
              // como region viva, TalkBack lee el aviso nuevo por su cuenta.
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
              // El aviso es largo y no se puede recortar: en pantallas bajas o
              // con la letra agrandada tiene que poder scrollearse entero.
              Expanded(
                child: SingleChildScrollView(
                  // Ya lo lee la region viva de arriba; no se repite.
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

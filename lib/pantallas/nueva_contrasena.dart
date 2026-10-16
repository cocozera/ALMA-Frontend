import 'dart:convert';

import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/cuenta.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';
import 'login.dart';
import 'olvide_contrasena.dart';

const String fraseEnlaceVencido =
    'Este enlace ya no sirve. Puede que ya lo hayas usado o que hayan pasado '
    'más de 10 minutos. Pedí un mail nuevo.';
const String fraseContrasenaCambiada =
    'Listo, tu contraseña cambió. Ya podés iniciar sesión con la nueva.';

enum _Paso { revisando, formulario, vencido, listo }

/// Elegir una contraseña nueva desde el enlace del mail.
class PantallaNuevaContrasena extends StatefulWidget {
  const PantallaNuevaContrasena({super.key, required this.token});

  final String token;

  @override
  State<PantallaNuevaContrasena> createState() =>
      _PantallaNuevaContrasenaState();
}

class _PantallaNuevaContrasenaState extends State<PantallaNuevaContrasena> {
  final TextEditingController _contrasena = TextEditingController();
  _Paso _paso = _Paso.revisando;
  String _email = '';
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _revisar();
  }

  @override
  void dispose() {
    _contrasena.dispose();
    super.dispose();
  }

  /// Antes de pedir la contraseña se fija si el enlace sigue sirviendo.
  Future<void> _revisar() async {
    try {
      _email = await Sesion.actual.api.enlaceContrasenaVigente(widget.token);
      if (!mounted) return;
      setState(() => _paso = _Paso.formulario);
      anunciar(
        context,
        'Nueva contraseña. Escribí la contraseña nueva, de al menos 6 '
        'letras, y tocá Guardar la contraseña.',
        automatico: true,
      );
    } on ErrorApi catch (e) {
      if (!mounted) return;
      if (e.codigo == 410) {
        setState(() => _paso = _Paso.vencido);
        anunciar(context, fraseEnlaceVencido, automatico: true);
      } else {
        setState(() => _paso = _Paso.formulario);
        avisar(context, e.mensaje);
      }
    }
  }

  String? _problema() {
    if (_contrasena.text.length < 6) {
      return 'La contraseña necesita al menos 6 caracteres.';
    }
    if (utf8.encode(_contrasena.text).length > largoMaximoContrasena) {
      return 'La contraseña es demasiado larga.';
    }
    return null;
  }

  void _escuchar() {
    final texto = switch (_paso) {
      _Paso.revisando => 'Revisando el enlace del mail.',
      _Paso.vencido => fraseEnlaceVencido,
      _Paso.listo => fraseContrasenaCambiada,
      _Paso.formulario => 'Nueva contraseña. Un campo: la contraseña nueva, de '
          'al menos 6 letras. ${_problema() ?? 'Está completo, podés '
              'guardarla.'}',
    };
    anunciar(context, texto);
  }

  Future<void> _guardar() async {
    final problema = _problema();
    if (problema != null) {
      avisar(context, problema);
      return;
    }
    setState(() => _enviando = true);
    try {
      await Sesion.actual.api.nuevaContrasena(widget.token, _contrasena.text);
      if (!mounted) return;
      setState(() => _paso = _Paso.listo);
      anunciar(context, fraseContrasenaCambiada, automatico: true);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      if (e.codigo == 410) {
        setState(() => _paso = _Paso.vencido);
        anunciar(context, fraseEnlaceVencido, automatico: true);
      } else {
        avisar(context, e.mensaje);
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _irAlLogin() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => PantallaLogin(email: _email),
    ));
  }

  void _pedirOtro() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => const PantallaOlvideContrasena(),
    ));
  }

  Widget _contenido() {
    switch (_paso) {
      case _Paso.revisando:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(
              semanticsLabel: 'Revisando el enlace del mail',
            ),
          ),
        );
      case _Paso.vencido:
        return Semantics(
          liveRegion: true,
          child: const FranjaInfo(
            texto: fraseEnlaceVencido,
            icono: Icons.link_off,
          ),
        );
      case _Paso.listo:
        return Semantics(
          liveRegion: true,
          child: const FranjaInfo(
            texto: fraseContrasenaCambiada,
            icono: Icons.check_circle_outline,
          ),
        );
      case _Paso.formulario:
        return CampoAlma(
          etiqueta: 'Contraseña nueva',
          controlador: _contrasena,
          pista: 'Al menos 6 letras',
          oculto: true,
          onEnviar: _enviando ? null : _guardar,
        );
    }
  }

  Widget? _botonPrincipal() {
    switch (_paso) {
      case _Paso.revisando:
        return null;
      case _Paso.vencido:
        return BotonAlma(
          texto: 'Pedir otro mail',
          icono: Icons.mail_outline,
          estilo: EstiloBoton.afirmativo,
          onPressed: _pedirOtro,
        );
      case _Paso.listo:
        return BotonAlma(
          texto: 'Iniciar sesión',
          icono: Icons.login,
          estilo: EstiloBoton.afirmativo,
          onPressed: _irAlLogin,
        );
      case _Paso.formulario:
        return BotonAlma(
          texto: _enviando ? 'Guardando...' : 'Guardar la contraseña',
          icono: Icons.lock_outline,
          estilo: EstiloBoton.afirmativo,
          onPressed: _enviando ? null : _guardar,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final principal = _botonPrincipal();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                14,
                MedidasAlma.margen,
                0,
              ),
              child: EncabezadoPantalla(
                titulo: 'Nueva contraseña',
                icono: Icons.close,
                semanticaVolver: 'Cerrar. Vuelve sin cambiar la contraseña.',
                onVolver: _enviando ? null : () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  MedidasAlma.margen,
                  18,
                  MedidasAlma.margen,
                  MedidasAlma.separacion,
                ),
                children: [_contenido()],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MedidasAlma.margen,
                0,
                MedidasAlma.margen,
                10,
              ),
              child: Column(
                children: [
                  if (principal != null) ...[
                    principal,
                    const SizedBox(height: MedidasAlma.separacion),
                  ],
                  BotonAlma(
                    texto: 'Escuchar la pantalla',
                    icono: Icons.volume_up,
                    estilo: EstiloBoton.secundarioAzul,
                    alto: MedidasAlma.altoBotonMedio,
                    estiloTexto: EstilosAlma.botonChico,
                    onPressed: _escuchar,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

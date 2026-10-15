import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';

const String fraseMailEnviado =
    'Listo. Si ese email tiene una cuenta de ALMA, te llega un mail con un '
    'botón para elegir una contraseña nueva. Si no lo ves en unos minutos, '
    'mirá en la carpeta de correo no deseado.';

/// Pide el mail para elegir una contraseña nueva.
class PantallaOlvideContrasena extends StatefulWidget {
  const PantallaOlvideContrasena({super.key, this.email = ''});

  final String email;

  @override
  State<PantallaOlvideContrasena> createState() =>
      _PantallaOlvideContrasenaState();
}

class _PantallaOlvideContrasenaState extends State<PantallaOlvideContrasena> {
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  bool _enviando = false;
  bool _enviado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(
        context,
        'Olvidé mi contraseña. Escribí tu email y te mandamos un mail para '
        'elegir una contraseña nueva.',
        automatico: true,
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? _problema() =>
      _email.text.contains('@') ? null : 'Escribí un email válido.';

  void _escucharFormulario() {
    if (_enviado) {
      anunciar(context, fraseMailEnviado);
      return;
    }
    final problema = _problema();
    anunciar(
      context,
      'Olvidé mi contraseña. Un campo: tu email. '
      '${problema ?? 'Está completo, podés pedir el mail.'}',
    );
  }

  Future<void> _pedir() async {
    final problema = _problema();
    if (problema != null) {
      avisar(context, problema);
      return;
    }
    setState(() => _enviando = true);
    try {
      await Sesion.actual.api.olvideContrasena(_email.text.trim());
      if (!mounted) return;
      setState(() => _enviado = true);
      anunciar(context, fraseMailEnviado, automatico: true);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                titulo: 'Olvidé mi contraseña',
                semanticaVolver: 'Volver a iniciar sesión.',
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
                children: [
                  if (_enviado)
                    Semantics(
                      liveRegion: true,
                      child: const FranjaInfo(
                        texto: fraseMailEnviado,
                        icono: Icons.mark_email_read_outlined,
                      ),
                    )
                  else
                    CampoAlma(
                      etiqueta: 'Email',
                      controlador: _email,
                      pista: 'tu@email.com',
                      tipo: TextInputType.emailAddress,
                      onEnviar: _enviando ? null : _pedir,
                    ),
                ],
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
                  if (_enviado)
                    BotonAlma(
                      texto: 'Volver a iniciar sesión',
                      icono: Icons.login,
                      estilo: EstiloBoton.afirmativo,
                      onPressed: () => Navigator.of(context).pop(),
                    )
                  else
                    BotonAlma(
                      texto: _enviando ? 'Enviando...' : 'Mandarme el mail',
                      icono: Icons.mail_outline,
                      estilo: EstiloBoton.afirmativo,
                      onPressed: _enviando ? null : _pedir,
                      semantica: 'Mandarme el mail para elegir una contraseña '
                          'nueva.',
                    ),
                  const SizedBox(height: MedidasAlma.separacion),
                  BotonAlma(
                    texto: 'Escuchar el formulario',
                    icono: Icons.volume_up,
                    estilo: EstiloBoton.secundarioAzul,
                    alto: MedidasAlma.altoBotonMedio,
                    estiloTexto: EstilosAlma.botonChico,
                    onPressed: _escucharFormulario,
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

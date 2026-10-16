import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/tarjeta.dart';

enum SalidaConfirmacion { confirmado, corregir, sinCuenta }

const String fraseEmailListo =
    'Listo, tu email quedó confirmado. Ya podés usar ALMA con tu cuenta.';

String fraseConfirmarEmail(String email) =>
    'Confirmá tu email. Te mandamos un mail a $email. Abrilo y tocá el botón '
    'Confirmar mi email. Cuando lo hagas, esta pantalla sigue sola.';

/// Antes de entrar con la cuenta hay que confirmar el email.
class PantallaConfirmarEmail extends StatefulWidget {
  const PantallaConfirmarEmail({super.key, this.puedeCorregir = false});

  /// Solo recien creada la cuenta se puede corregir el email.
  final bool puedeCorregir;

  /// Si esta abierta, el aviso del enlace lo da esta pantalla.
  static bool abierta = false;

  @override
  State<PantallaConfirmarEmail> createState() => _PantallaConfirmarEmailState();
}

class _PantallaConfirmarEmailState extends State<PantallaConfirmarEmail>
    with WidgetsBindingObserver {
  final Sesion _sesion = Sesion.actual;
  bool _confirmado = false;
  bool _ocupado = false;

  String get _email => _sesion.email;

  @override
  void initState() {
    super.initState();
    PantallaConfirmarEmail.abierta = true;
    WidgetsBinding.instance.addObserver(this);
    _sesion.cambios.addListener(_revisar);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(context, fraseConfirmarEmail(_email), automatico: true),
    );
  }

  @override
  void dispose() {
    PantallaConfirmarEmail.abierta = false;
    WidgetsBinding.instance.removeObserver(this);
    _sesion.cambios.removeListener(_revisar);
    super.dispose();
  }

  /// Si confirmo desde otro lado, al volver a la app se entera.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sesion.refrescarPerfil();
  }

  void _revisar() {
    if (!mounted || _confirmado || _sesion.faltaConfirmar) return;
    setState(() => _confirmado = true);
    anunciar(context, fraseEmailListo, automatico: true);
  }

  Future<void> _reenviar() async {
    setState(() => _ocupado = true);
    try {
      await _sesion.api.reenviarConfirmacion();
      if (!mounted) return;
      avisar(context, 'Listo, te mandamos el mail de nuevo a $_email.');
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  /// Borra la cuenta recien creada para volver a crearla con el email bien.
  Future<void> _corregir() async {
    setState(() => _ocupado = true);
    try {
      await _sesion.eliminarCuenta();
      if (!mounted) return;
      Navigator.of(context).pop(SalidaConfirmacion.corregir);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(context, e.mensaje);
      setState(() => _ocupado = false);
    }
  }

  Future<void> _salirSinCuenta() async {
    await _sesion.cerrar();
    if (!mounted) return;
    Navigator.of(context).pop(SalidaConfirmacion.sinCuenta);
  }

  void _escuchar() => anunciar(
        context,
        _confirmado ? fraseEmailListo : fraseConfirmarEmail(_email),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho && !_ocupado) {
          _confirmado
              ? Navigator.of(context).pop(SalidaConfirmacion.confirmado)
              : _salirSinCuenta();
        }
      },
      child: Scaffold(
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
                  titulo: 'Confirmá tu email',
                  icono: Icons.close,
                  semanticaVolver: _confirmado
                      ? 'Cerrar y empezar a usar ALMA.'
                      : 'Cerrar. Sale sin cuenta; podés escanear igual.',
                  onVolver: _ocupado
                      ? null
                      : _confirmado
                          ? () => Navigator.of(context)
                              .pop(SalidaConfirmacion.confirmado)
                          : _salirSinCuenta,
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
                    Semantics(
                      liveRegion: _confirmado,
                      child: FranjaInfo(
                        texto: _confirmado
                            ? fraseEmailListo
                            : 'Te mandamos un mail a $_email. Abrilo y tocá '
                                'el botón Confirmar mi email. Cuando lo '
                                'hagas, esta pantalla sigue sola.',
                        icono: _confirmado
                            ? Icons.mark_email_read_outlined
                            : Icons.mark_email_unread_outlined,
                      ),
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
                    if (_confirmado)
                      BotonAlma(
                        texto: 'Empezar',
                        icono: Icons.check,
                        estilo: EstiloBoton.afirmativo,
                        onPressed: () => Navigator.of(context)
                            .pop(SalidaConfirmacion.confirmado),
                      )
                    else ...[
                      BotonAlma(
                        texto: _ocupado ? 'Enviando...' : 'Reenviar el mail',
                        icono: Icons.mail_outline,
                        estilo: EstiloBoton.afirmativo,
                        onPressed: _ocupado ? null : _reenviar,
                        semantica: 'Reenviar el mail para confirmar tu email.',
                      ),
                      if (widget.puedeCorregir) ...[
                        const SizedBox(height: MedidasAlma.separacion),
                        BotonAlma(
                          texto: 'Corregir el email',
                          icono: Icons.edit_outlined,
                          estilo: EstiloBoton.secundarioOscuro,
                          alto: MedidasAlma.altoBotonMedio,
                          estiloTexto: EstilosAlma.botonChico,
                          onPressed: _ocupado ? null : _corregir,
                          semantica: 'Corregir el email. Vuelve al formulario '
                              'con tus datos para escribirlo de nuevo.',
                        ),
                      ],
                    ],
                    const SizedBox(height: MedidasAlma.separacion),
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
      ),
    );
  }
}

/// Muestra la confirmacion si hace falta. Devuelve si quedo con cuenta.
Future<bool> pedirConfirmacion(BuildContext context,
    {bool puedeCorregir = false}) async {
  if (!Sesion.actual.faltaConfirmar) return true;
  final salida = await Navigator.of(context).push<SalidaConfirmacion>(
    MaterialPageRoute<SalidaConfirmacion>(
      builder: (_) => PantallaConfirmarEmail(puedeCorregir: puedeCorregir),
    ),
  );
  return salida == SalidaConfirmacion.confirmado;
}

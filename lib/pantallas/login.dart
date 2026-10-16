import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';
import 'confirmar_email.dart';
import 'crear_cuenta.dart';
import 'olvide_contrasena.dart';

/// Pantalla de inicio de sesion.
class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key, this.email = ''});

  final String email;

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  final TextEditingController _contrasena = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _email.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  String? _problema() {
    if (!_email.text.contains('@')) return 'Escribí un email válido.';
    if (_contrasena.text.isEmpty) return 'Escribí tu contraseña.';
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(
        context,
        'Iniciar sesión. Completá tu email y tu contraseña. Tocá Escuchar el formulario para que te lea cada campo.',
        automatico: true,
      ),
    );
  }

  void _escucharFormulario() {
    final problema = _problema();
    anunciar(
      context,
      'Iniciar sesión. Dos campos: email y contraseña. '
      '${problema ?? 'Está todo completo, podés entrar.'}',
    );
  }

  Future<void> _entrar() async {
    final problema = _problema();
    if (problema != null) {
      avisar(context, problema);
      return;
    }
    setState(() => _enviando = true);
    try {
      await Sesion.actual.iniciar(
        email: _email.text.trim(),
        password: _contrasena.text,
        recordar: true,
      );
      if (!mounted) return;
      if (Sesion.actual.faltaConfirmar) {
        final conCuenta = await pedirConfirmacion(context);
        if (mounted) Navigator.of(context).pop(conCuenta);
        return;
      }
      anunciar(context, 'Sesión iniciada. Hola ${Sesion.actual.nombre}.');
      Navigator.of(context).pop(true);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      // Un 401 aca es un dato mal escrito, no una sesion vencida.
      avisar(
        context,
        e.sesionVencida ? 'El email o la contraseña no coinciden.' : e.mensaje,
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _olvide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaOlvideContrasena(email: _email.text.trim()),
      ),
    );
  }

  Future<void> _crearCuenta() async {
    final creo = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const PantallaCrearCuenta()),
    );
    if (mounted && creo == true) Navigator.of(context).pop(true);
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
                titulo: 'Iniciar sesión',
                icono: Icons.close,
                semanticaVolver: 'Cerrar. Vuelve sin iniciar sesión.',
                onVolver:
                    _enviando ? null : () => Navigator.of(context).pop(),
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
                  CampoAlma(
                    etiqueta: 'Email',
                    controlador: _email,
                    pista: 'tu@email.com',
                    tipo: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  CampoAlma(
                    etiqueta: 'Contraseña',
                    controlador: _contrasena,
                    pista: 'Tu contraseña',
                    oculto: true,
                    onEnviar: _enviando ? null : _entrar,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  _OlvideContrasena(onTap: _enviando ? null : _olvide),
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
                  BotonAlma(
                    texto: _enviando ? 'Entrando...' : 'Entrar',
                    icono: Icons.login,
                    estilo: EstiloBoton.afirmativo,
                    onPressed: _enviando ? null : _entrar,
                    semantica: 'Entrar con los datos ingresados.',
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
                  const SizedBox(height: MedidasAlma.separacion),
                  BotonAlma(
                    texto: 'Crear una cuenta',
                    icono: Icons.person_outline,
                    estilo: EstiloBoton.secundarioOscuro,
                    forma: FormaBoton.filaCentrada,
                    alto: MedidasAlma.altoBotonChico,
                    estiloTexto: EstilosAlma.textoFranja
                        .copyWith(fontWeight: FontWeight.bold),
                    onPressed: _enviando ? null : _crearCuenta,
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

/// Enlace de olvide mi contraseña.
class _OlvideContrasena extends StatelessWidget {
  const _OlvideContrasena({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Olvidé mi contraseña. Te mandamos un mail para elegir una '
          'nueva.',
      excludeSemantics: true,
      child: Material(
        color: ColoresAlma.franja,
        borderRadius: BorderRadius.circular(MedidasAlma.radioFranja),
        child: InkWell(
          borderRadius: BorderRadius.circular(MedidasAlma.radioFranja),
          onTap: onTap,
          child: Container(
            constraints:
                const BoxConstraints(minHeight: MedidasAlma.altoFranja),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline,
                    size: 20, color: ColoresAlma.azul),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Olvidé mi contraseña',
                    style: EstilosAlma.textoFranja.copyWith(
                      fontWeight: FontWeight.bold,
                      color: ColoresAlma.azul,
                      decoration: TextDecoration.underline,
                      decorationColor: ColoresAlma.azul,
                      decorationThickness: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

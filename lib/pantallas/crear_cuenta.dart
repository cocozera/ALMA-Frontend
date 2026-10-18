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
import 'condiciones.dart';
import 'confirmar_email.dart';
import 'login.dart';

const String textoAceptarCondiciones =
    'Al crear la cuenta se guardan tus datos. Para más información, '
    'consultá las condiciones de uso.';

const String textoCorregirEmail =
    'Se borró la cuenta. Corregí el email y tocá Crear cuenta de nuevo.';

/// Pantalla para crear cuenta.
class PantallaCrearCuenta extends StatefulWidget {
  const PantallaCrearCuenta({super.key});

  @override
  State<PantallaCrearCuenta> createState() => _PantallaCrearCuentaState();
}

class _PantallaCrearCuentaState extends State<PantallaCrearCuenta> {
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _apellido = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _email.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// Valida igual que el backend.
  String? _problema() {
    if (_nombre.text.trim().isEmpty) return 'Escribí tu nombre.';
    if (_apellido.text.trim().isEmpty) return 'Escribí tu apellido.';
    if (!_email.text.contains('@')) return 'Escribí un email válido.';
    if (_contrasena.text.length < 6) {
      return 'La contraseña necesita al menos 6 caracteres.';
    }
    if (utf8.encode(_contrasena.text).length > largoMaximoContrasena) {
      return 'La contraseña es demasiado larga.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => anunciar(
        context,
        'Crear cuenta. Completá tu nombre, apellido, email y una contraseña. Tocá Escuchar el formulario para que te lea cada campo.',
        automatico: true,
      ),
    );
  }

  /// Lee el formulario en voz alta, diciendo que falta completar.
  void _escucharFormulario() {
    final problema = _problema();
    anunciar(
      context,
      'Crear cuenta. Cuatro campos: nombre, apellido, email y contraseña de '
      'al menos 6 letras. $textoAceptarCondiciones '
      '${problema ?? 'Está todo completo, podés crear la '
              'cuenta.'}',
    );
  }

  Future<void> _crear() async {
    final problema = _problema();
    if (problema != null) {
      avisar(context, problema);
      return;
    }
    setState(() => _enviando = true);
    try {
      await Sesion.actual.registrar(
        email: _email.text.trim(),
        password: _contrasena.text,
        nombre: _nombre.text.trim(),
        apellido: _apellido.text.trim(),
        recordar: true,
      );
      if (!mounted) return;
      if (!Sesion.actual.faltaConfirmar) {
        anunciar(context, 'Cuenta creada. Hola ${Sesion.actual.nombre}.');
        Navigator.of(context).pop(true);
        return;
      }
      final salida = await Navigator.of(context).push<SalidaConfirmacion>(
        MaterialPageRoute<SalidaConfirmacion>(
          builder: (_) => const PantallaConfirmarEmail(puedeCorregir: true),
        ),
      );
      if (!mounted) return;
      if (salida == SalidaConfirmacion.corregir) {
        avisar(context, textoCorregirEmail);
        return;
      }
      Navigator.of(context).pop(salida == SalidaConfirmacion.confirmado);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      avisar(
        context,
        e.yaExiste ? 'Ya existe una cuenta con ese email.' : e.mensaje,
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _iniciarSesion() async {
    final entro = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const PantallaLogin()),
    );
    if (mounted && entro == true) Navigator.of(context).pop(true);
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
                titulo: 'Crear cuenta',
                icono: Icons.close,
                semanticaVolver: 'Cerrar. Vuelve sin crear la cuenta.',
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
                    etiqueta: 'Nombre',
                    controlador: _nombre,
                    pista: 'Tu nombre',
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  CampoAlma(
                    etiqueta: 'Apellido',
                    controlador: _apellido,
                    pista: 'Tu apellido',
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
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
                    pista: 'Mínimo 6 letras',
                    oculto: true,
                    onEnviar: _enviando ? null : _crear,
                  ),
                  const SizedBox(height: MedidasAlma.separacion),
                  const EnlaceCondiciones(textoAceptarCondiciones),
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
                    texto: _enviando ? 'Creando...' : 'Crear cuenta',
                    icono: Icons.check,
                    estilo: EstiloBoton.afirmativo,
                    onPressed: _enviando ? null : _crear,
                    semantica:
                        'Crear cuenta con los datos ingresados. '
                        '$textoAceptarCondiciones',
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
                    texto: 'Ya tengo cuenta',
                    icono: Icons.login,
                    estilo: EstiloBoton.secundarioOscuro,
                    forma: FormaBoton.filaCentrada,
                    alto: MedidasAlma.altoBotonChico,
                    estiloTexto: EstilosAlma.textoFranja
                        .copyWith(fontWeight: FontWeight.bold),
                    onPressed: _enviando ? null : _iniciarSesion,
                    semantica: 'Ya tengo cuenta. Ir a iniciar sesión.',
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

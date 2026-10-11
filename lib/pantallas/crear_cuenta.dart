import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';
import 'login.dart';

/// Alta de cuenta contra /auth/registro. Devuelve `true` si la sesion quedo
/// abierta, para que la pantalla que la abrio se actualice.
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

  /// Valida con los mismos criterios que exige el backend en /auth/registro.
  String? _problema() {
    if (_nombre.text.trim().isEmpty) return 'Escribí tu nombre.';
    if (_apellido.text.trim().isEmpty) return 'Escribí tu apellido.';
    if (!_email.text.contains('@')) return 'Escribí un email válido.';
    if (_contrasena.text.length < 6) {
      return 'La contraseña necesita al menos 6 caracteres.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    // Al abrirse dice que pantalla es; con TalkBack no, porque ya la lee el.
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
      'al menos 6 letras. ${problema ?? 'Está todo completo, podés crear la '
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
        // El rediseno saca la casilla de "recordar mi sesion" y en cambio pone
        // "Cerrar sesion" en Mi cuenta, que solo tiene sentido si la sesion
        // sobrevive al cierre de la app.
        recordar: true,
      );
      if (!mounted) return;
      anunciar(context, 'Cuenta creada. Hola ${Sesion.actual.nombre}.');
      Navigator.of(context).pop(true);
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

  /// Va a iniciar sesion. El prototipo enlaza login con registro pero no al
  /// revés, y sin esto la pantalla de login quedaria inalcanzable.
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
                    semantica: 'Crear cuenta con los datos ingresados.',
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

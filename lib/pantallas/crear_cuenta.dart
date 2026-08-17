import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';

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
  final TextEditingController _contrasena = TextEditingController();
  final TextEditingController _email = TextEditingController();
  bool _recordar = false;
  bool _enviando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _contrasena.dispose();
    _email.dispose();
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
        recordar: _recordar,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'Cerrar. Vuelve sin crear la cuenta.',
                  excludeSemantics: true,
                  child: IconButton(
                    onPressed:
                        _enviando ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 34),
                    color: ColoresAlma.navy,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: TarjetaAlma(
                    hijo: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EncabezadoTarjeta(
                          icono: Icons.person,
                          titulo: 'Crear una cuenta',
                        ),
                        const SizedBox(height: 20),
                        CampoAlma(
                          etiqueta: 'Nombre:',
                          controlador: _nombre,
                          pista: 'Ingresar nombre...',
                        ),
                        const SizedBox(height: 18),
                        CampoAlma(
                          etiqueta: 'Apellido:',
                          controlador: _apellido,
                          pista: 'Ingresar apellido...',
                        ),
                        const SizedBox(height: 18),
                        CampoAlma(
                          etiqueta: 'Contraseña:',
                          controlador: _contrasena,
                          pista: 'Ingresar contraseña...',
                          oculto: true,
                        ),
                        const SizedBox(height: 18),
                        CampoAlma(
                          etiqueta: 'Email:',
                          controlador: _email,
                          pista: 'Ingresar email...',
                          tipo: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        CasillaAlma(
                          texto: 'Recordar mi sesión',
                          valor: _recordar,
                          onChanged: (valor) =>
                              setState(() => _recordar = valor),
                          semantica: 'Recordar mi sesión. Si la activás no hace '
                              'falta volver a entrar la próxima vez que abras '
                              'la aplicación en este teléfono.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              BotonAlma(
                texto: _enviando ? 'CREANDO...' : 'CREAR CUENTA',
                icono: Icons.check_circle,
                onPressed: _enviando ? null : _crear,
                semantica: 'Crear cuenta con los datos ingresados.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

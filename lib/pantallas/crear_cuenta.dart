import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';

/// Alta de cuenta. Los datos quedan en la sesion hasta conectar POST /auth/registro.
class PantallaCrearCuenta extends StatefulWidget {
  const PantallaCrearCuenta({super.key});

  @override
  State<PantallaCrearCuenta> createState() => _PantallaCrearCuentaState();
}

class _PantallaCrearCuentaState extends State<PantallaCrearCuenta> {
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  final TextEditingController _email = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _contrasena.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Valida con los mismos criterios que exige el backend en /auth/registro.
  String? _problema() {
    if (_nombre.text.trim().isEmpty) return 'Escribí tu nombre.';
    if (!_email.text.contains('@')) return 'Escribí un email válido.';
    if (_contrasena.text.length < 6) {
      return 'La contraseña necesita al menos 6 caracteres.';
    }
    return null;
  }

  void _crear() {
    final problema = _problema();
    if (problema != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problema)),
      );
      return;
    }
    Sesion.actual.crearCuenta(
      nombre: _nombre.text.trim(),
      email: _email.text.trim(),
    );
    Navigator.of(context).pop();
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
                    onPressed: () => Navigator.of(context).pop(),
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
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              BotonAlma(
                texto: 'CREAR CUENTA',
                icono: Icons.check_circle,
                onPressed: _crear,
                semantica: 'Crear cuenta con los datos ingresados.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

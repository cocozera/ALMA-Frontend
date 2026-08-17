import 'package:flutter/material.dart';

import '../diseno/tema.dart';
import '../modelos/sesion.dart';
import '../servicios/api.dart';
import '../servicios/voz.dart';
import '../widgets/botones.dart';
import '../widgets/campo_texto.dart';
import '../widgets/tarjeta.dart';

/// Inicio de sesion contra /auth/login. Devuelve `true` si la sesion quedo
/// abierta, para que la pantalla que la abrio se actualice.
class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  bool _recordar = false;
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
        recordar: _recordar,
      );
      if (!mounted) return;
      anunciar(context, 'Sesión iniciada. Hola ${Sesion.actual.nombre}.');
      Navigator.of(context).pop(true);
    } on ErrorApi catch (e) {
      if (!mounted) return;
      // El backend contesta 401 con credenciales que no son: no es una sesion
      // vencida sino un dato mal escrito, y conviene decirlo asi.
      avisar(
        context,
        e.sesionVencida ? 'El email o la contraseña no coinciden.' : e.mensaje,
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
                  label: 'Cerrar. Vuelve sin iniciar sesión.',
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
                          titulo: 'Iniciar sesión',
                        ),
                        const SizedBox(height: 20),
                        CampoAlma(
                          etiqueta: 'Email:',
                          controlador: _email,
                          pista: 'Ingresar email...',
                          tipo: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 18),
                        CampoAlma(
                          etiqueta: 'Contraseña:',
                          controlador: _contrasena,
                          pista: 'Ingresar contraseña...',
                          oculto: true,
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
                texto: _enviando ? 'ENTRANDO...' : 'INICIAR SESIÓN',
                icono: Icons.login,
                onPressed: _enviando ? null : _entrar,
                semantica: 'Iniciar sesión con los datos ingresados.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

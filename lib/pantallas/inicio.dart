import 'package:flutter/material.dart';

import 'captura.dart';

/// Pantalla de inicio de la aplicacion.
///
/// Ofrece una accion principal muy grande y de alto contraste ("Escanear
/// medicamento") pensada para baja vision y para ser el primer elemento que
/// enfoca el lector de pantalla. El acceso a Historial queda como accion
/// secundaria (por ahora, un marcador de posicion de la maqueta).
class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key});

  void _escanear(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaCaptura()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ALMA')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Escanear medicamento. '
                      'Abre la camara para fotografiar la caja.',
                  child: FilledButton(
                    onPressed: () => _escanear(context),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt,
                            size: 88, color: colores.onPrimary),
                        const SizedBox(height: 16),
                        const Text(
                          'Escanear\nmedicamento',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _mostrarPendiente(context),
                  icon: const Icon(Icons.history),
                  label: const Text('Historial', style: TextStyle(fontSize: 20)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarPendiente(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('El historial se agrega mas adelante.')),
    );
  }
}

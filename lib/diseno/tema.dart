import 'package:flutter/material.dart';

/// Paleta de ALMA, tomada del prototipo de interfaz (valores muestreados de el).
class ColoresAlma {
  const ColoresAlma._();

  /// Fondo de todas las pantallas.
  static const Color fondo = Color(0xFF0077B6);

  /// Texto, iconos y bordes principales. Es el color de maximo contraste.
  static const Color navy = Color(0xFF03045E);

  /// Etiquetas de los datos identificados (marca, droga, dosis).
  static const Color cyan = Color(0xFF00B4D8);

  /// Relleno de la accion principal y de los campos de formulario.
  static const Color celeste = Color(0xFFCAF0F8);

  /// Superficie de las tarjetas de contenido.
  static const Color blanco = Color(0xFFFFFFFF);

  /// Acciones destructivas y avisos de lectura no confiable.
  static const Color rojo = Color(0xFFE01E37);

  /// Fondo de las tarjetas de aviso sobre el fondo azul.
  static const Color aviso = Color(0xFF65B3D7);
}

/// Estilos de texto de la aplicacion, con tamanos grandes por accesibilidad.
class EstilosAlma {
  const EstilosAlma._();

  /// Titulo de pantalla ("Mi Historial").
  static const TextStyle titulo = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  /// Etiqueta de un dato identificado, en cyan sobre tarjeta blanca.
  static const TextStyle etiqueta = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.cyan,
    letterSpacing: 0.4,
  );

  /// Valor de un dato identificado: el texto mas grande de la aplicacion.
  static const TextStyle valor = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  /// Texto de los botones, siempre en mayusculas.
  static const TextStyle boton = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.8,
  );

  /// Cuerpo de las tarjetas de aviso sobre el fondo azul.
  static const TextStyle textoAviso = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.blanco,
    height: 1.35,
  );
}

/// Tema global: fondo azul, superficies blancas y texto navy en toda la app.
ThemeData temaAlma() {
  const esquema = ColorScheme.light(
    primary: ColoresAlma.navy,
    onPrimary: ColoresAlma.blanco,
    secondary: ColoresAlma.cyan,
    surface: ColoresAlma.blanco,
    onSurface: ColoresAlma.navy,
    error: ColoresAlma.rojo,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: ColoresAlma.fondo,
    iconTheme: const IconThemeData(color: ColoresAlma.navy),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ColoresAlma.navy,
      contentTextStyle: TextStyle(color: ColoresAlma.blanco, fontSize: 17),
    ),
  );
}

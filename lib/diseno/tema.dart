import 'package:flutter/material.dart';

const String familiaAlma = 'Lexend';

/// Colores del prototipo.
class ColoresAlma {
  const ColoresAlma._();

  static const Color fondo = Color(0xFFF6FAFC);

  static const Color blanco = Color(0xFFFFFFFF);

  static const Color navy = Color(0xFF03045E);

  static const Color azul = Color(0xFF0077B6);

  static const Color azulOscuro = Color(0xFF023E8A);

  static const Color bordeTarjeta = Color(0xFFCAF0F8);

  // Borde de los botones claros: el mismo azul del texto, para que se distingan del fondo.
  static const Color bordeBoton = Color(0xFF0077B6);

  static const Color rojo = Color(0xFFB3242E);

  static const Color bordeRojo = Color(0xFFB3242E);

  static const Color verde = Color(0xFF0F7D57);

  // Texto de ejemplo de los campos, con contraste suficiente sobre blanco.
  static const Color grisCampo = Color(0xFF5C7999);

  static const Color franja = Color(0xFFEAF7FB);

  static const Color cyanIcono = Color(0xFF0096C7);

  static const Color cyanClaro = Color(0xFF90E0EF);

  static const Color visor = Color(0xFF0A1533);

  static const Color velo = Color(0xDC023E8A);
}

/// Estilos de texto del prototipo.
class EstilosAlma {
  const EstilosAlma._();

  static const TextStyle paso = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 13,
    color: ColoresAlma.azul,
  );

  static const TextStyle tituloOnboarding = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 23,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  static const TextStyle tituloPantalla = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 25,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  static const TextStyle subtitulo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 14,
    color: ColoresAlma.azul,
  );

  static const TextStyle cuerpo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 20,
    color: ColoresAlma.azulOscuro,
    height: 1.5,
  );

  static const TextStyle etiqueta = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 13,
    color: ColoresAlma.azul,
  );

  static const TextStyle valorGrande = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 34,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.05,
  );

  static const TextStyle valorMedio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  static const TextStyle valorCuenta = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 26,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  static const TextStyle valorEmail = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 19,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  static const TextStyle estado = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle accionInicio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 30,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.blanco,
    height: 1.1,
  );

  static const TextStyle pistaInicio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 16,
    color: ColoresAlma.bordeTarjeta,
  );

  static const TextStyle logotipo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.azulOscuro,
    letterSpacing: 3.52,
  );

  static const TextStyle etiquetaCampo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.azulOscuro,
  );

  static const TextStyle textoCampo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 19,
    color: ColoresAlma.navy,
  );

  static const TextStyle itemHistorial = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  /// Titulo de cada dia en el historial.
  static const TextStyle tituloSeccion = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  static const TextStyle detalleHistorial = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    color: ColoresAlma.azulOscuro,
  );

  static const TextStyle textoFranja = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 16,
    color: ColoresAlma.azulOscuro,
  );

  static const TextStyle tituloDialogo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 21,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.2,
  );

  static const TextStyle cuerpoDialogo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    color: ColoresAlma.azulOscuro,
    height: 1.45,
  );

  static const TextStyle botonGrande = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle botonMedio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 19,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle botonChico = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle botonMini = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 14,
    fontWeight: FontWeight.bold,
  );
}

/// Medidas del prototipo.
class MedidasAlma {
  const MedidasAlma._();

  static const double margen = 24;

  static const double separacion = 12;

  static const double borde = 2;

  static const double radioTarjeta = 20;
  static const double radioTarjetaTexto = 22;
  static const double radioBoton = 18;
  static const double radioCampo = 16;
  static const double radioFranja = 16;
  static const double radioVisor = 24;
  static const double radioDialogo = 26;
  static const double radioAccionInicio = 28;

  static const double altoBotonGrande = 84;
  static const double altoBotonMedio = 74;
  static const double altoBotonInicio = 80;
  static const double altoBotonChico = 66;

  static const double altoCampo = 58;
  static const double altoFranja = 52;

  // Tope del visor; en pantallas chicas se achica solo.
  static const double altoVisor = 460;

  static const double altoLogo = 44;

  static const List<BoxShadow> sombraTarjeta = [
    BoxShadow(
      color: Color(0x0D03045E),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> sombraDialogo = [
    BoxShadow(
      color: Color(0x4D03045E),
      blurRadius: 40,
      offset: Offset(0, 16),
    ),
  ];

  static const List<BoxShadow> sombraAccion = [
    BoxShadow(
      color: Color(0x470077B6),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Tema general de la app.
ThemeData temaAlma() {
  const esquema = ColorScheme.light(
    primary: ColoresAlma.azul,
    onPrimary: ColoresAlma.blanco,
    secondary: ColoresAlma.azulOscuro,
    onSecondary: ColoresAlma.blanco,
    surface: ColoresAlma.blanco,
    onSurface: ColoresAlma.navy,
    error: ColoresAlma.rojo,
    onError: ColoresAlma.blanco,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    fontFamily: familiaAlma,
    scaffoldBackgroundColor: ColoresAlma.fondo,
    iconTheme: const IconThemeData(color: ColoresAlma.azul),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ColoresAlma.navy,
      contentTextStyle: TextStyle(
        fontFamily: familiaAlma,
        color: ColoresAlma.blanco,
        fontSize: 17,
      ),
    ),
  );
}

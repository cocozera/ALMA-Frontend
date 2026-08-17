import 'package:flutter/material.dart';

/// Tipografia del rediseno, empaquetada en assets/fuentes.
const String familiaAlma = 'Lexend';

/// Paleta del rediseno, tomada del HTML del prototipo en alma_figma/.
///
/// El rediseno invierte la app: antes el fondo era azul pleno con tarjetas
/// encima, ahora el fondo es claro y el azul quedo como color de acento.
class ColoresAlma {
  const ColoresAlma._();

  /// Fondo de todas las pantallas.
  static const Color fondo = Color(0xFFF6FAFC);

  /// Superficie de tarjetas, campos y botones secundarios.
  static const Color blanco = Color(0xFFFFFFFF);

  /// Texto principal. Es el color de maximo contraste sobre el fondo.
  static const Color navy = Color(0xFF03045E);

  /// Color de acento: etiquetas, iconos, boton principal del resultado.
  static const Color azul = Color(0xFF0077B6);

  /// Cuerpo de texto y accion afirmativa (crear cuenta, entrar, seguir).
  static const Color azulOscuro = Color(0xFF023E8A);

  /// Borde de las tarjetas de contenido.
  static const Color bordeTarjeta = Color(0xFFCAF0F8);

  /// Borde de los botones secundarios.
  static const Color bordeBoton = Color(0xFFADE8F4);

  /// Acciones destructivas: cancelar, reportar, eliminar cuenta.
  static const Color rojo = Color(0xFFB3242E);

  /// Borde de las acciones destructivas.
  static const Color bordeRojo = Color(0xFFE7B9BD);

  /// Estado de lectura confirmada en el resultado.
  static const Color verde = Color(0xFF0F7D57);

  /// Texto de sugerencia dentro de los campos vacios.
  static const Color grisCampo = Color(0xFF6E8AA8);

  /// Fondo de las franjas informativas ("Vibra cuando lo reconozca").
  static const Color franja = Color(0xFFEAF7FB);

  /// Linea de barrido del visor de camara.
  static const Color cyan = Color(0xFF00B4D8);

  /// Iconos sobre la franja informativa.
  static const Color cyanIcono = Color(0xFF0096C7);

  /// Esquinas en L del marco de encuadre.
  static const Color cyanClaro = Color(0xFF90E0EF);

  /// Fondo del visor de camara mientras no hay imagen.
  static const Color visor = Color(0xFF0A1533);

  /// Velo sobre Inicio cuando se abre el dialogo de cuenta.
  static const Color velo = Color(0xDC023E8A);
}

/// Estilos de texto del rediseno, con los tamanos exactos del prototipo.
class EstilosAlma {
  const EstilosAlma._();

  /// Etiqueta de paso del onboarding ("Paso 1 de 2").
  static const TextStyle paso = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 13,
    color: ColoresAlma.azul,
  );

  /// Titulo de los pasos del onboarding.
  static const TextStyle tituloOnboarding = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 23,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  /// Titulo de pantalla ("Mi cuenta", "Crear cuenta", "Mi historial").
  static const TextStyle tituloPantalla = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 25,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  /// Bajada del titulo de pantalla ("Ultimos escaneos").
  static const TextStyle subtitulo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 14,
    color: ColoresAlma.azul,
  );

  /// Cuerpo de las tarjetas de texto del onboarding.
  static const TextStyle cuerpo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 20,
    color: ColoresAlma.azulOscuro,
    height: 1.5,
  );

  /// Etiqueta de un dato identificado, arriba del valor.
  static const TextStyle etiqueta = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 13,
    color: ColoresAlma.azul,
  );

  /// Valor mas grande: marca y dosis en el resultado.
  static const TextStyle valorGrande = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 34,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.05,
  );

  /// Valor del principio activo, un paso mas chico que marca y dosis.
  static const TextStyle valorMedio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  /// Valor de los datos de la cuenta (nombre y apellido).
  static const TextStyle valorCuenta = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 26,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  /// Email en la pantalla de cuenta: mas chico porque puede ser largo.
  static const TextStyle valorEmail = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 19,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
  );

  /// Fila de estado del resultado ("Medicamento reconocido").
  static const TextStyle estado = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    fontWeight: FontWeight.bold,
  );

  /// Titulo de la accion de Inicio.
  static const TextStyle accionInicio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 30,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.blanco,
    height: 1.1,
  );

  /// Pista debajo de la accion de Inicio ("Toca en cualquier lugar").
  static const TextStyle pistaInicio = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 16,
    color: ColoresAlma.bordeTarjeta,
  );

  /// Palabra ALMA debajo del logo.
  static const TextStyle logotipo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.azulOscuro,
    letterSpacing: 3.52,
  );

  /// Etiqueta arriba de un campo de formulario.
  static const TextStyle etiquetaCampo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.azulOscuro,
  );

  /// Texto tipeado dentro de un campo.
  static const TextStyle textoCampo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 19,
    color: ColoresAlma.navy,
  );

  /// Marca del medicamento en un item del historial.
  static const TextStyle itemHistorial = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.1,
  );

  /// Droga y dosis de un item del historial.
  static const TextStyle detalleHistorial = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 17,
    color: ColoresAlma.azulOscuro,
  );

  /// Texto de las franjas informativas.
  static const TextStyle textoFranja = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 16,
    color: ColoresAlma.azulOscuro,
  );

  /// Titulo del dialogo de cuenta.
  static const TextStyle tituloDialogo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: ColoresAlma.navy,
    height: 1.15,
  );

  /// Cuerpo del dialogo de cuenta.
  static const TextStyle cuerpoDialogo = TextStyle(
    fontFamily: familiaAlma,
    fontSize: 18,
    color: ColoresAlma.azulOscuro,
    height: 1.45,
  );

  /// Texto de boton. El prototipo usa cuatro tamanos segun la jerarquia.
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

/// Medidas del prototipo: radios, altos y separaciones.
///
/// Estan sacadas del HTML tal cual. La barra de estado y la barra inferior
/// que se ven en el prototipo son el marco del mockup, no UI de la app: esas
/// las dibuja Android y aca no se replican.
class MedidasAlma {
  const MedidasAlma._();

  /// Margen lateral de todas las pantallas.
  static const double margen = 24;

  /// Separacion entre tarjetas y entre botones apilados.
  static const double separacion = 12;

  /// Grosor de todos los bordes del prototipo.
  static const double borde = 2;

  static const double radioTarjeta = 20;
  static const double radioTarjetaTexto = 22;
  static const double radioBoton = 18;
  static const double radioCampo = 16;
  static const double radioFranja = 16;
  static const double radioVisor = 24;
  static const double radioDialogo = 26;
  static const double radioAccionInicio = 28;

  /// Altos de boton segun jerarquia, del prototipo.
  static const double altoBotonGrande = 84;
  static const double altoBotonMedio = 74;
  static const double altoBotonInicio = 80;
  static const double altoBotonChico = 66;

  static const double altoCampo = 58;
  static const double altoFranja = 52;

  /// Alto del visor de camara en la pantalla de captura.
  static const double altoVisor = 340;

  /// Alto del logo en Inicio.
  static const double altoLogo = 44;

  /// Sombra suave de las tarjetas de contenido.
  static const List<BoxShadow> sombraTarjeta = [
    BoxShadow(
      color: Color(0x0D03045E),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  /// Sombra del dialogo, mas marcada porque flota sobre el velo.
  static const List<BoxShadow> sombraDialogo = [
    BoxShadow(
      color: Color(0x4D03045E),
      blurRadius: 40,
      offset: Offset(0, 16),
    ),
  ];

  /// Sombra de la accion principal de Inicio.
  static const List<BoxShadow> sombraAccion = [
    BoxShadow(
      color: Color(0x470077B6),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}

/// Tema global: fondo claro, superficies blancas y texto navy.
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

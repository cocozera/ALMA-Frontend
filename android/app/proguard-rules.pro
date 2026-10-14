# ML Kit: el paquete referencia los reconocedores de otros alfabetos, que ALMA no usa
# (solo latino). Sin esto, R8 corta la compilacion de release por clases faltantes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

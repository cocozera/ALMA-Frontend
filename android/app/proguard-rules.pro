# ML Kit: el paquete referencia los reconocedores de otros alfabetos, que ALMA no usa
# (solo latino). Sin esto, R8 corta la compilacion de release por clases faltantes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit: sin esto R8 rompe el paso de los cuadros de la camara al reconocedor y la foto automatica no anda.
-keep class com.google_mlkit_commons.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }

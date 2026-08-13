# Historia del desarrollo — Frontend de ALMA

Registro cronológico del desarrollo de la aplicación móvil de ALMA, con las
decisiones tomadas, su justificación y los resultados de cada etapa. Fuente para
la redacción del documento de tesis (secciones de diseño de la aplicación,
integración y experiencia de usuario).

La aplicación es el componente cliente del sistema: captura la foto del envase,
la envía al backend por HTTP, recibe la identificación estructurada (marca, droga
y dosis con sus confianzas y alertas) y la comunica al usuario por voz. El
backend (procesamiento e identificación) se documenta por separado en el repo
`ALMA-Backend`.

---

## 0. Arranque del frontend (29-jul-2026)

**Contexto**: el backend ya estaba completo de extremo a extremo (API FastAPI que
expone `/identificar`, autenticación y datos de usuario). Correspondía iniciar la
aplicación móvil que lo consume.

**Decisiones de partida**:

- **Tecnología**: Flutter (Android), en línea con lo justificado para el proyecto.
  A diferencia de Python, la gestión de dependencias de Dart aísla cada proyecto
  automáticamente mediante `pubspec.yaml` y `flutter pub get`, sin necesidad de un
  entorno virtual; la versión del SDK puede fijarse por proyecto con FVM cuando el
  desarrollo es compartido.
- **Contrato de integración**: se relevó la API del backend para fijar el contrato
  que la aplicación debe consumir. El endpoint principal, `POST /identificar`,
  recibe la imagen del envase y devuelve, por cada campo (marca, droga, dosis), el
  valor a comunicar, su confianza y el texto que leyó el OCR, junto con un
  indicador de fiabilidad y las alertas de relectura. La aplicación debe respetar
  estos indicadores: nunca presentar como cierto un campo que el backend marcó
  como no confiable, y comunicar la información parcial cuando corresponda.
- **Convenciones**: se replicaron las del backend (control de commits manual,
  discusión previa a la construcción, registro sobrio, prioridad de seguridad y
  privacidad) para mantener coherencia entre ambos componentes del sistema.

**Estado**: repositorio inicializado y documentación de trabajo establecida. La
construcción de la aplicación comienza en la iteración siguiente.

---

## 1. Estructura inicial de la aplicación y verificación de conectividad (29-jul-2026)

**Objetivo**: establecer el esqueleto de la aplicación Flutter y una primera
funcionalidad verificable que confirme la comunicación con el backend, como base
sobre la cual construir las pantallas de captura, identificación por voz y cuenta
de usuario.

**Estructura**: se generó el proyecto Flutter para las plataformas Android y web
(iOS queda fuera del alcance del proyecto). Se incorporó la biblioteca `http` para
la comunicación con la API. Se adoptó el criterio de versionar el archivo de bloqueo
de dependencias, propio de una aplicación, para garantizar compilaciones
reproducibles entre los integrantes del equipo.

**Capa de comunicación**: se diseñó una clase cliente única (`AlmaApi`) que
centraliza el acceso a la API y admite configurar la dirección del servidor. En
esta etapa expone la consulta de estado del servicio (`GET /salud`); las llamadas
de identificación de medicamentos y de cuenta de usuario se agregarán sobre esta
misma abstracción, de modo que toda la lógica de red quede en un solo lugar.

**Interfaz**: una pantalla inicial ofrece una acción de prueba de conexión que
consulta el estado del backend y comunica el resultado. Es deliberadamente mínima:
su función es validar el circuito aplicación–servidor antes de incorporar la
captura de imágenes.

**Verificación**: el análisis estático del proyecto no reporta observaciones y la
prueba de interfaz de la pantalla inicial se ejecuta con éxito. La verificación del
intercambio real con el backend en ejecución quedó supeditada a una decisión de
configuración: al ejecutar la aplicación en un navegador, la política de mismo
origen impide la llamada al servidor local mientras este no habilite el uso
compartido de recursos entre orígenes (CORS), restricción que no aplica en la
ejecución nativa (dispositivo o escritorio).

**Estado**: esqueleto de la aplicación en funcionamiento, con la capa de
comunicación y la pantalla de arranque verificadas de forma estática. Pendiente de
cerrar el intercambio con el backend en ejecución.

---

## 2. Maqueta del flujo principal y bases de accesibilidad (02-ago-2026)

**Objetivo**: construir una maqueta navegable del recorrido principal de la
aplicación —abrir, capturar la caja y recibir la identificación— con foco en la
accesibilidad, de modo de poder evaluar la experiencia con lector de pantalla
antes de disponer del backend conectado. La maqueta emplea datos simulados; la
integración con la API se aborda en una etapa posterior.

**Recorrido**: se definió un flujo de tres pantallas. Una pantalla de inicio
presenta una acción principal de gran tamaño y alto contraste para iniciar el
escaneo, junto con un acceso secundario al historial. Una pantalla de captura
muestra la cámara y permite tomar la foto del envase. Una pantalla de resultado
comunica la marca, la droga y la dosis obtenidas.

**Criterio de seguridad en la presentación**: la pantalla de resultado respeta la
premisa del proyecto de no presentar como cierto ningún dato que no se haya leído
con confianza. Distingue tres situaciones: identificación confiable, información
parcial (por ejemplo, se reconoce la droga y la dosis pero no la marca) y lectura
no lograda, caso en el que se solicita repetir la captura en lugar de arriesgar un
dato. Esta distinción es coherente con el comportamiento del backend, que emite
alertas de relectura y prioriza rechazar antes que comunicar un valor incorrecto.

**Accesibilidad**: las acciones se etiquetaron semánticamente para el lector de
pantalla, con áreas de toque amplias y tipografía grande. Al mostrarse el
resultado, la aplicación emite un resumen hablado con lo identificado. Estas
decisiones sientan la base sobre la cual se incorporará luego la síntesis de voz
propia de la aplicación.

**Captura de imagen**: se incorporó el acceso real a la cámara del dispositivo,
compatible tanto con el teléfono como, durante el desarrollo, con la cámara del
equipo a través del navegador. En esta etapa, la toma de la foto desencadena una
identificación simulada; la sustitución por la llamada real al backend no altera
el resto de la aplicación, que trabaja contra un modelo de datos común.

**Verificación**: el análisis estático del proyecto no reporta observaciones y la
prueba de la pantalla de inicio se ejecuta con éxito. La ejecución interactiva del
recorrido completo, incluida la evaluación con lector de pantalla en un
dispositivo Android, queda como paso siguiente.

**Estado**: maqueta del flujo principal construida y verificada de forma estática,
con las bases de accesibilidad establecidas. Pendiente de ejercitarla en ejecución
y de incorporar la síntesis de voz y la conexión con el backend.

---

## 3. Conexión con el backend y realimentación visual de la captura (02-ago-2026)

**Objetivo**: reemplazar los datos simulados por la comunicación real con el
servicio de identificación, de modo que la fotografía tomada se analice en el
backend y la aplicación muestre el resultado efectivo. En paralelo, mejorar la
realimentación de la captura para que el usuario perciba con claridad que la foto
fue tomada y está siendo procesada.

**Comunicación con el servicio**: se amplió el cliente de la aplicación con la
operación de identificación, que envía la imagen del envase al backend y recibe la
respuesta estructurada, interpretándola hacia el modelo de datos común. La pantalla
de captura pasó a invocar esta operación real en lugar de la fuente simulada, que
se retiró. El resto de la aplicación permaneció sin cambios, lo que confirma el
beneficio de haber trabajado desde el inicio contra un modelo de datos único.

**Habilitación del acceso entre orígenes**: al ejecutarse en un navegador, la
aplicación y el servicio residen en orígenes distintos, por lo que la política de
seguridad del navegador exige que el backend autorice explícitamente las solicitudes
de otros orígenes. Se incorporó esa autorización en el servicio, habilitando el
intercambio en el entorno de desarrollo. Esta restricción es propia de la ejecución
en navegador y no aplica a la ejecución nativa en el dispositivo.

**Realimentación de la captura**: se ajustó el comportamiento para que, al tomar la
foto, la imagen quede congelada en pantalla —sustituyendo la vista en vivo de la
cámara— acompañada de un indicador de procesamiento, hasta que el servicio responde.
Al finalizar, la aplicación retoma la vista de la cámara para una nueva captura.
Este cambio hace explícito el estado del sistema, en línea con los criterios de
usabilidad y accesibilidad del proyecto.

**Verificación**: se comprobó que el servicio responde correctamente a la consulta
de estado; el análisis estático del proyecto no reporta observaciones y las pruebas
se ejecutan con éxito. La ejecución interactiva del recorrido completo contra el
servicio en el navegador queda como paso inmediato siguiente.

**Estado**: aplicación conectada al servicio real de identificación, con la
realimentación visual de la captura incorporada. Pendiente de ejercitar el
recorrido completo en ejecución y de sumar la síntesis de voz propia.

---

## 4. Ejecución en dispositivo Android y ajustes de captura (13-ago-2026)

**Objetivo**: ejercitar el recorrido completo en un teléfono Android real —el
destino final de la aplicación— y resolver los problemas de captura detectados al
usar la cámara.

**Corrección de la imagen espejada**: al probar con la cámara del equipo se observó
que la imagen se capturaba invertida horizontalmente (efecto espejo propio de las
cámaras frontales), lo que impedía la lectura del texto por el motor de
reconocimiento. Se corrigió volteando la imagen antes de enviarla al servicio,
únicamente cuando la cámara es frontal; la cámara trasera del teléfono, que no
invierte la imagen, se deja intacta. La vista previa se conserva en modo espejo,
que es el comportamiento natural esperado por el usuario.

**Diagnóstico de lectura**: se incorporó, solo en las compilaciones de desarrollo,
la visualización del texto crudo reconocido y su nivel de confianza, para poder
entender por qué el servicio acepta o rechaza cada campo. Esta información resultó
clave para distinguir los problemas de captura de las decisiones de seguridad del
propio servicio.

**Estabilidad de la cámara**: se resolvió un defecto por el cual la vista previa
quedaba en negro al volver a escanear, liberando el recurso de la cámara al pasar
al resultado y reinicializándolo al regresar.

**Puesta en marcha en Android**: se montó el entorno de compilación para Android
sin necesidad de un entorno de desarrollo integrado, instalando únicamente las
herramientas de línea de comandos y el kit de desarrollo de Java. La dirección del
servicio se hizo configurable en tiempo de compilación, y se habilitó el tráfico
sin cifrar solo en las compilaciones de desarrollo, ya que el servicio local no
utiliza cifrado. La comunicación entre el teléfono y el servicio se resolvió a
través de la conexión por cable, redirigiendo el puerto local, lo que evita la
dependencia de la red inalámbrica.

**Verificación**: la aplicación se ejecutó en un teléfono Android e identificó
medicamentos reales de extremo a extremo. En particular, se logró la identificación
completa y confiable de un medicamento (nombre comercial, principio activo y dosis),
y la lectura correcta del nombre comercial y el principio activo en otros casos, con
el rechazo prudente de la dosis cuando no coincidía con el registro oficial. Se
confirma así el funcionamiento de la cadena completa captura–servicio–identificación
en el dispositivo de destino.

**Estado**: aplicación funcionando de extremo a extremo en un teléfono Android real.
A continuación se aborda el rediseño visual de todas las pantallas conforme al
prototipo de interfaz definido.

---

## 5. Identidad visual y construcción de las pantallas restantes (13-ago-2026)

**Objetivo**: llevar la aplicación desde la maqueta funcional, construida con los
componentes por defecto del entorno, hasta la interfaz definitiva definida en el
prototipo de diseño, y completar las pantallas que aún no existían.

**Sistema de diseño**: se formalizó la identidad visual en un módulo propio, de modo
que ninguna pantalla defina colores ni tamaños por su cuenta. La paleta se obtuvo
directamente del prototipo: un azul de fondo constante, un azul marino para textos,
iconos y bordes —el color de mayor contraste—, un celeste para las acciones
principales y los campos de formulario, el blanco para las superficies de contenido,
un cian para las etiquetas de los datos identificados y un rojo reservado a las
acciones destructivas y a los avisos de lectura no confiable. Sobre esa base se
definieron los estilos de texto y un conjunto de componentes reutilizables: la
tarjeta blanca de contenido, la tarjeta de aviso, el botón ancho en sus tres
variantes, el campo de formulario y el marco de escaneo.

**Criterios de accesibilidad incorporados al sistema**: los botones tienen una altura
mínima uniforme, superior a la recomendada, y un tamaño de letra grande; los valores
identificados se presentan en el cuerpo tipográfico más grande de la aplicación; y
cada acción expone al lector de pantalla una descripción propia, distinta del texto
visible, que explica su consecuencia. Las decisiones de tamaño no son estéticas: son
requisitos derivados del público destinatario.

**Avisos iniciales**: se incorporaron las dos pantallas que anteceden al uso. La
primera delimita el alcance de la herramienta: ALMA asiste en la identificación, no
brinda indicaciones terapéuticas, no sugiere dosis ni administración y no sustituye
la consulta profesional. La segunda informa el uso de la cámara y deja constancia de
que no se graba video ni se almacenan las imágenes capturadas. Ambos avisos pueden
escucharse, porque son los primeros textos que enfrenta una persona que no puede
leerlos, y su lectura se dispara automáticamente al mostrarse.

**Pantalla principal y captura**: la pantalla de inicio quedó reducida a una única
acción, de gran tamaño, con el motivo del marco de escaneo, y una acción secundaria
de acceso a la cuenta. La pantalla de captura se rediseñó con el encuadre guiado
—las cuatro esquinas y la línea de referencia—, un obturador circular como blanco de
toque principal, y la indicación explícita de que la captura se confirma por
vibración, comportamiento que se implementó efectivamente para que el aviso sea
cierto.

**Resultado**: los tres datos se presentan en tarjetas independientes, cada una con
su etiqueta y su valor, jerarquía que permite localizar un dato sin leer el resto.
Se mantuvo el criterio de seguridad del proyecto: un campo que el servicio no leyó
con confianza se muestra declarando que no se pudo leer, nunca como un dato válido,
y las alertas se comunican junto al resultado parcial. Se sumó la acción de reportar
un resultado erróneo.

**Cuenta e historial**: se construyeron las pantallas de cuenta, alta de cuenta y
historial de identificaciones. La cuenta es opcional: la aplicación identifica
medicamentos sin registro, y el registro solo habilita la conservación del historial.
Por ese motivo la pantalla de cuenta contempla explícitamente el estado sin cuenta.
El historial lista los medicamentos leídos con un botón de escucha por elemento. En
esta etapa los datos de cuenta e historial residen únicamente en la memoria de la
aplicación; la conexión con los servicios de registro, autenticación e historial, que
ya existen, se aborda en la iteración siguiente.

**Verificación**: se generaron representaciones de cada pantalla mediante pruebas de
composición visual, lo que permitió comprobar la fidelidad al prototipo y detectar un
defecto de desborde en el encabezado de una tarjeta con anchos de pantalla reducidos,
que fue corregido. El análisis estático no reporta observaciones y las pruebas
automatizadas, ampliadas para cubrir el recorrido de los avisos iniciales y el acceso
a la cuenta, se ejecutan con éxito.

**Estado**: interfaz completa conforme al prototipo, con las nueve pantallas
construidas y navegables. Resta conectar la cuenta y el historial con el servicio, e
incorporar la síntesis de voz propia de la aplicación.

---

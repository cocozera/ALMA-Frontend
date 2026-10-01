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

## 6. Adaptación al nuevo contrato de identificación (15-ago-2026)

**Contexto**: el servicio de identificación incorporó una versión revisada de su
modelo y, con ella, una respuesta más expresiva. El trabajo se realizó sobre una
rama independiente, de modo que la versión en funcionamiento permaneciera intacta
mientras se validaba la nueva integración.

**El cambio conceptual**: la respuesta pasó a distinguir dos ejes que antes estaban
confundidos en un único indicador de confiabilidad. El primero, cuánto se logró
leer del envase, expresado en un nivel de lectura que puede ser completo, parcial
o insuficiente. El segundo, con cuánta certeza puede afirmarse lo leído. Ambos son
independientes: es posible haber leído los tres datos y aun así no poder confirmar
la dosis contra el registro oficial. La distinción importa porque cada eje pide una
acción distinta del usuario, y confundirlos llevaba a pedir una nueva fotografía en
situaciones donde el dato ya era correcto.

**Separación entre falta de dato y falta de confirmación**: consecuentemente, los
mensajes del servicio se dividieron en dos conjuntos con consecuencias opuestas.
Las alertas indican que falta un dato y la acción que corresponde es repetir la
captura. Las advertencias indican que el dato está presente pero no pudo
contrastarse con el registro, y la acción correcta es comunicarlo junto con esa
salvedad, sin repetir la fotografía. La aplicación los presenta de forma
diferenciada y ubica las advertencias inmediatamente debajo del dato que califican,
mientras que las alertas se sitúan junto a la acción de volver a capturar.

**Criterio sobre datos no confirmados**: se adoptó la política del servicio de
informar la dosis leída aunque no figure en el registro oficial disponible, dejando
constancia explícita de esa limitación tanto en pantalla como en la descripción que
recibe el lector de pantalla. El registro de referencia presenta ausencias
conocidas, y descartar esas lecturas suprimía información correcta de medicamentos
reales. La salvedad se comunica; el dato no se oculta.

**Centralización del texto hablado**: la respuesta incorporó un texto ya redactado
para ser verbalizado, que combina los datos leídos con sus salvedades y expande las
unidades a su forma hablada, de modo que la síntesis de voz no pronuncie las
abreviaturas como letras sueltas. La aplicación adoptó ese texto como fuente
principal de su salida por voz. La decisión tiene una justificación de seguridad:
la determinación de qué puede afirmarse y qué no es la parte del sistema con riesgo
sanitario, y concentrarla en un único lugar evita que la salvedad se pierda por una
omisión del cliente. El armado propio se conservó como respaldo para el caso de que
la respuesta no incluya ese texto.

**Excepción en el historial**: se detectó que ese texto no es apropiado para repetir
una identificación ya guardada, porque incluye indicaciones de volver a fotografiar
el envase, instrucción sin sentido sobre un escaneo realizado tiempo atrás. El
historial conserva por lo tanto un armado propio, que enuncia los datos junto con
sus advertencias pero omite los pedidos de nueva captura.

**Verificación**: se incorporaron pruebas automatizadas que utilizan como casos las
respuestas reales documentadas por el servicio, cubriendo las cuatro situaciones
previstas: lectura completa y confirmada, completa sin confirmar, parcial e
insuficiente. Estas pruebas operan como contrato verificable entre los dos
componentes del sistema: un cambio en la forma de la respuesta las hace fallar. Se
añadió además el caso de una respuesta emitida por la versión anterior del
servicio, comprobando que la aplicación sigue funcionando contra ella sin inventar
salvedades inexistentes.

**Estado**: aplicación integrada con la nueva respuesta del servicio. El análisis
estático no reporta observaciones y las pruebas automatizadas se ejecutan con éxito.

---

## 7. Captura de varias tomas del mismo envase (16-ago-2026)

**Problema**: los tres datos rara vez son legibles en una sola fotografía. La marca
figura habitualmente en el frente del envase y la fórmula en un lateral, de modo que
una única toma impone un techo estructural: sobre el conjunto de prueba de 94
fotografías, la identificación completa a partir de una sola captura no supera el
24 %, y la lectura parcial es el resultado más frecuente, con 61 casos. El servicio
incorporó la posibilidad de recibir hasta tres fotografías del mismo envase y
combinar la mejor lectura de cada dato, lo que traslada a la aplicación la decisión
de cómo solicitar esas tomas adicionales.

**Decisión de diseño**: se evaluaron dos alternativas. La primera consistía en
retener al usuario en la pantalla de captura solicitando una segunda fotografía
cuando la lectura resultara parcial. La segunda, la adoptada, presenta el resultado
parcial y ofrece allí la posibilidad de sumar una toma. Se optó por la segunda
porque la primera oculta la información ya obtenida y traslada la decisión a la
aplicación: una persona que no ve la pantalla quedaría sujeta a un pedido de nueva
fotografía sin conocer antes qué se logró leer. El criterio del proyecto es que el
usuario escuche primero lo obtenido y decida después si desea completarlo.

**Comportamiento**: cuando la lectura es parcial y restan tomas disponibles, la
pantalla de resultado ofrece agregar una fotografía. Al aceptar, la aplicación
regresa a la cámara conservando las tomas anteriores y envía el conjunto completo,
en lugar de reemplazar lo ya capturado. La acción alternativa descarta lo acumulado
y comienza de nuevo, prevista para el caso de haber fotografiado un envase
equivocado. Ambas acciones exponen al lector de pantalla una descripción que
explica esa diferencia, que no es evidente en el texto visible de los botones.

**Guía de la segunda toma**: al regresar a la cámara, la aplicación anuncia por voz
qué debe fotografiarse a continuación, indicando el lateral del envase, donde
habitualmente se imprime la fórmula. Sin ese anuncio, una persona que no ve la
pantalla regresaría a la cámara sin saber que debe realizar otra captura ni de qué
parte del envase. La indicación se muestra además en pantalla.

**Casos en que no se ofrece**: la incorporación de tomas se ofrece únicamente ante
una lectura parcial. Cuando la lectura resulta insuficiente, la primera fotografía
no aporta información aprovechable y conviene rehacerla en lugar de acumularla,
evitando además el costo de procesamiento que cada imagen adicional supone.

**Integridad de lo acumulado**: una toma se incorpora al conjunto únicamente después
de que el servicio haya respondido. De ese modo, una fotografía cuyo envío falla no
queda registrada para el intento siguiente, mientras que las tomas previas se
conservan y no se pierden por un error de comunicación. La espera máxima se extiende
en función de la cantidad de imágenes, para no interrumpir una lectura que el
servicio todavía está resolviendo.

**Corrección en el historial**: el registro de identificaciones pasó a contemplar
que varias lecturas sucesivas pueden corresponder al mismo envase. Anteriormente,
cada envío generaba una entrada propia, de modo que completar una lectura parcial
producía dos escaneos aparentemente distintos del mismo medicamento. La entrada
correspondiente se actualiza ahora en lugar de duplicarse.

**Verificación**: las pruebas automatizadas cubren que la incorporación de tomas se
ofrezca solo ante lectura parcial, que la respuesta de la pantalla de resultado
distinga conservar de descartar, que el historial no duplique el envase y que las
acciones disponibles no desborden el diseño en anchos de pantalla reducidos, dado
que esta iteración añadió una acción no prevista en el prototipo original. El
análisis estático no reporta observaciones.

**Decisión sobre su activación**: una vez construido y verificado el recorrido, se
resolvió no ofrecerlo en esta etapa. La aplicación envía una sola fotografía por
consulta y, cuando la lectura resulta insatisfactoria, la acción disponible es
repetir la captura desde cero, que el servicio trata como una consulta enteramente
independiente. La funcionalidad permanece implementada y cubierta por pruebas,
gobernada por una única constante que la reactiva sin requerir otros cambios. El
criterio fue conservar el trabajo, que responde a una limitación real y medida del
sistema, sin incorporar todavía a la experiencia una decisión adicional para el
usuario. Como efecto secundario, la indicación del servicio ante una lectura
parcial —que sugiere repetir la fotografía— vuelve a coincidir exactamente con la
única acción que la aplicación ofrece.

**Estado**: recorrido de captura múltiple implementado, verificado en dispositivo y
desactivado deliberadamente a la espera de decidir su incorporación. Continúan
pendientes la conexión de la cuenta y el historial con los servicios
correspondientes y la incorporación de la síntesis de voz propia de la aplicación.

---

## 8. Conexión de la cuenta y el historial con la base de datos (17-ago-2026)

Hasta esta iteración la cuenta y el historial existían únicamente en memoria: se
perdían al cerrar la aplicación y no llegaban a ningún servicio. El backend
incorporó una base de datos PostgreSQL con el esquema versionado, y con ella un
conjunto de endpoints de autenticación, historial y medicamentos guardados. Esta
iteración conecta la aplicación con ellos y retira la simulación local.

**Dónde vive cada dato**. El cambio de fondo no es la incorporación de llamadas
sino el desplazamiento de la responsabilidad. El historial dejó de tener una copia
propia en la aplicación: lo conserva el servicio, asociado a la cuenta, y cada
pantalla lo solicita cuando lo necesita. La consecuencia práctica es que una
identificación queda registrada únicamente si la consulta viaja autenticada, de
modo que la credencial se incorporó también al envío de la fotografía. Sin sesión
iniciada la identificación funciona igual, de forma anónima y sin dejar registro,
conforme al criterio sostenido desde el comienzo de que la cuenta no puede ser una
barrera para la función principal.

**Permanencia de la sesión**. Se incorporó una opción explícita de recordar la
sesión, que es lo único que la aplicación conserva en el dispositivo, y en tal
caso solo la credencial. Sin esa elección la sesión vive mientras la aplicación
permanezca abierta y se pierde al cerrarla; sin cuenta no se guarda absolutamente
nada en el teléfono. El criterio es coherente con el tratamiento de datos de
salud que rige el proyecto: la información sensible reside en el servicio, bajo
una cuenta que la persona puede eliminar por completo, y no dispersa en el
dispositivo. Una credencial vencida se descarta en silencio durante el arranque,
sin interrumpir el uso de la aplicación.

**Recorridos incorporados**. Se sumó el inicio de sesión, inexistente hasta
ahora: sin él, una credencial vencida dejaba a la persona sin manera de recuperar
su cuenta. El formulario de registro incorporó el apellido, que el servicio pasó a
exigir. La sección de cuenta muestra el perfil obtenido del servicio y conecta la
baja definitiva, que elimina la cuenta y todos sus datos en una sola operación
irreversible; la confirmación previa es responsabilidad de la aplicación, dado que
el servicio no vuelve a solicitarla. El historial permite eliminar una entrada o
vaciarse por completo. Se construyó además la pantalla de medicamentos guardados,
con la particularidad de que el intento de guardar un medicamento ya presente se
comunica como tal y no como un error genérico.

**Comunicación de las salvedades**. El registro guardado de una identificación no
conserva el texto hablado que el servicio elabora en el momento, porque tampoco
conserva la imagen ni la lectura en bruto. La salvedad sobre una dosis que no
figura en el registro oficial se reconstruye, en cambio, a partir del detalle por
campo que acompaña a cada escaneo, de manera que la reserva siga viajando junto al
dato al repetirlo en voz alta. Se mantuvo la distinción ya establecida entre lo
que se comunica al terminar una identificación y lo que se comunica sobre una
guardada: la invitación a repetir la fotografía carece de sentido sobre un escaneo
de semanas atrás, cuando esa fotografía ya no existe.

**Verificación**. Las pruebas automatizadas cubren la interpretación de las
respuestas del servicio a partir de los ejemplos reales de su documentación, de
modo que un cambio en su forma se manifieste en el repositorio del frontend y no
en el dispositivo. Para comprobar además lo que la aplicación envía —la credencial
en la consulta de identificación, el apellido en el registro— las pruebas levantan
un servidor propio en lugar de sustituir el cliente de red. Se incorporó asimismo
un recorrido completo contra el backend real con la base conectada, que verifica
registro, inicio de sesión, historial, guardados y baja de cuenta, y confirma que
una identificación autenticada queda efectivamente registrada mientras que una
anónima no. Ese recorrido se omite solo si el servicio no está disponible, de modo
que las pruebas puedan ejecutarse sin él. El análisis estático no reporta
observaciones.

**Estado**: cuenta, historial y medicamentos guardados conectados y verificados
contra la base de datos, y comprobados a continuación en el dispositivo. La
sección de medicamentos guardados se retiró pocas horas después, por el motivo
que se detalla en el apartado siguiente. Continúa pendiente la incorporación de la
síntesis de voz propia de la aplicación y la revisión del recorrido completo con
lector de pantalla en dispositivo.

---

## 9. Retiro de la sección de medicamentos guardados (17-ago-2026)

El mismo día en que se conectó la cuenta con la base de datos, el backend eliminó
la tabla de medicamentos guardados y los tres endpoints que la exponían, que
pasaron a responder `404`. El motivo registrado en su documentación es que la
función no correspondía a ningún requerimiento del proyecto ni a ninguna pantalla
del prototipo de interfaz: se había incorporado por estar disponible en la interfaz
del servicio, no por responder a una necesidad relevada.

**Alcance del retiro**. Se eliminaron la pantalla correspondiente, el modelo de
datos, los tres métodos del cliente y la construcción del texto hablado asociado,
junto con los accesos desde la pantalla de cuenta y desde el resultado de una
identificación. La pantalla de resultado volvió con ello a no depender de la
sesión, como estaba antes de la iteración anterior.

**Por qué se eliminó en lugar de desactivarse**. El proyecto ya había optado, ante
la captura de varias tomas, por conservar el recorrido completo gobernado por una
constante que permitiera reactivarlo. Aquí se resolvió lo contrario, y la
diferencia es pertinente: en aquel caso el servicio seguía admitiendo la función y
lo que estaba en discusión era una decisión de producto reversible, mientras que
aquí no existen ni la tabla ni las rutas que pudieran sostener la pantalla.
Conservarla desactivada habría dejado código imposible de reactivar sin trabajo
previo del lado del servidor, que es precisamente lo que el criterio de conservar
buscaba evitar.

**Verificación**. Se conservaron dos comprobaciones destinadas a que la decisión no
se revierta por descuido: una que fija que la acción de guardar no reaparezca en la
pantalla de resultado, y otra, contra el servicio real, que confirma la respuesta
`404` de las rutas retiradas. Esta última cumple además una función informativa: si
la funcionalidad volviera a ofrecerse del lado del servidor, la comprobación
fallaría y lo haría explícito. El análisis estático no reporta observaciones y la
totalidad de las pruebas se ejecuta correctamente contra el servicio actualizado.

**Estado**: cuenta e historial conectados con la base de datos y verificados tanto
por pruebas automatizadas como en el dispositivo. Continúan pendientes la síntesis
de voz propia de la aplicación, el traslado de las preferencias de accesibilidad al
almacenamiento local y la revisión del recorrido con lector de pantalla.

## 10. Rediseño completo de la interfaz (17-ago-2026)

La interfaz se rehízo por entero a partir de un prototipo nuevo, entregado como un
documento autocontenido de diez pantallas que se incorporó al repositorio junto al
material de diseño anterior. El cambio no fue un ajuste de detalle sino una
inversión del lenguaje visual: donde antes toda la aplicación se apoyaba sobre un
azul pleno con tarjetas superpuestas, ahora el fondo es claro y el azul quedó
reservado para los acentos y las acciones. Cambió también la tipografía, que pasó a
una familia empaquetada con la aplicación, y el tono de los textos, que abandonó las
mayúsculas sostenidas en favor de frases breves en segunda persona.

**Tipografía y recursos**. La familia tipográfica del prototipo se incorporó como
recurso propio en lugar de descargarse en tiempo de ejecución. La razón es de
accesibilidad antes que estética: una aplicación destinada a personas con
dificultades de lectura no puede quedar sujeta a que haya conexión para mostrarse
como fue diseñada. Se verificó previamente que los archivos incluyeran los signos
del castellano, de modo que las palabras acentuadas y los signos de apertura no
aparezcan como recuadros vacíos. El logotipo, que en el prototipo anterior no había
podido aprovecharse por venir sobre fondo oscuro, esta vez sí es utilizable y se
incorporó en tres densidades.

**Sistema de diseño**. Se reescribieron la paleta, los estilos de texto y las
medidas, todos tomados del prototipo, y sobre ellos los componentes compartidos:
botones con cinco variantes de jerarquía y tres disposiciones, tarjetas de dato,
franjas informativas, campos de formulario y encabezados de pantalla. Las alturas
del prototipo se aplicaron como mínimos y no como valores fijos, de manera que al
agrandar la letra del sistema los controles crezcan en lugar de recortar el texto.
Las barras superior e inferior que aparecen en el prototipo se interpretaron como
marco del maquetado y no se replicaron, ya que las dibuja el propio sistema
operativo.

**Los cuatro estados del resultado**. El prototipo describía únicamente el caso
favorable, aquel en que se leen los tres datos y todos se confirman, mientras que el
servicio distingue cuatro situaciones posibles. Se resolvió incorporar al servicio
una clave que resume en un solo valor los dos ejes que ya informaba —cuánto se pudo
leer y con cuánta certeza— junto con el rótulo escrito que corresponde a cada caso.
El criterio que ordenó ese reparto es el mismo que ya regía para el texto hablado:
la redacción de lo que puede afirmarse y lo que no es la parte con consecuencias
sanitarias y conviene mantenerla en un único lugar, mientras que la presentación
—el color, el ícono, la disposición— no puede provenir de una respuesta y quedó del
lado de la aplicación. La aplicación deduce ese valor por su cuenta si el servicio
no lo envía, de modo que una versión anterior del servidor no deje la pantalla sin
encabezado. Los cuatro casos quedaron cubiertos por pruebas.

**Cuenta sin barreras**. La invitación a crear una cuenta dejó de ser una pantalla y
pasó a ser un diálogo que aparece sobre la pantalla principal cuando se toca algo
que requiere sesión. El cambio refuerza una decisión que el proyecto sostiene desde
el principio: identificar un medicamento funciona sin cuenta, y el registro no puede
interponerse en el camino de la función principal. El diálogo ofrece crear la cuenta
o seguir sin ella, y esa segunda opción devuelve a la persona exactamente adonde
estaba.

**Verificación**. Se generaron capturas transitorias de cada pantalla, con la
tipografía real cargada, para compararlas contra el prototipo; luego se eliminaron.
El procedimiento detectó un defecto que la lectura del código no habría revelado: un
botón cuyo texto quedaba pintado del mismo tono que su fondo y resultaba por completo
invisible. La causa era que un estilo con color propio prevalecía sobre el color de
la variante del botón, de modo que se corrigió en el componente y no en el lugar
donde se manifestaba, para que el defecto no pudiera repetirse. Las comprobaciones
existentes se actualizaron a los textos nuevos y se sumaron pruebas del diálogo de
cuenta y de los cuatro estados del resultado. El análisis estático no reporta
observaciones y la totalidad de las pruebas se ejecuta correctamente.

**Estado**: las diez pantallas del prototipo están construidas y verificadas por
pruebas automatizadas. Queda pendiente la revisión en dispositivo y con lector de
pantalla, además de las decisiones de diseño que el prototipo dejó abiertas y se
detallan en el registro de trabajo.

## 11. Ajustes del diálogo de cuenta y regreso de la captura múltiple (22-ago-2026)

Una segunda entrega del prototipo trajo cambios acotados a una sola pantalla, y en
paralelo se resolvió reponer una función que estaba implementada pero apagada.

**El diálogo de cuenta.** El prototipo revisó la pantalla que aparece al tocar algo
que requiere sesión, y lo hizo en la dirección que la iteración anterior había
dejado señalada. El encabezado pasó de anunciar la ausencia de cuenta a nombrar el
motivo concreto por el que hace falta, el cuerpo se acortó a una sola frase que
aclara que escanear no la necesita, y sobre todo se invirtió la jerarquía de las
acciones: entrar con una cuenta existente quedó como acción principal y crear una
nueva como secundaria. La tercera salida, que antes se llamaba seguir sin cuenta,
pasó a nombrar su destino. El cambio reconoce algo que el recorrido anterior
trataba al revés: quien llega hasta ese punto casi siempre ya tiene cuenta y viene
a buscar su historial.

**Captura de varias tomas.** El envío de hasta tres fotografías del mismo envase
estaba construido y probado desde una iteración anterior, pero desactivado por una
decisión de producto que quiso primero observar el comportamiento con una sola
toma. Se resolvió reponerlo. Lo que se revisó no fue el mecanismo, que siguió
intacto, sino la manera de ofrecerlo: antes ocupaba un botón propio que empujaba el
resto de la pantalla hacia abajo cada vez que una lectura salía incompleta. Ahora
se incorpora a la fila de acciones que ya existía, que pasa de dos elementos a
tres únicamente en ese caso. La condición para ofrecerlo se expresó además sobre la
clave de estado incorporada en la iteración anterior, más directa que la
combinación de los dos ejes que se usaba antes, y se dejó explicado por qué no
corresponde ofrecer otra toma cuando la dosis no pudo confirmarse: allí el
obstáculo no está en la lectura sino en el registro oficial, y otra fotografía no
lo resolvería.

**Verificación.** El procedimiento de capturas transitorias volvió a encontrar un
defecto que las pruebas no señalaban: al incorporar el tercer elemento a la fila,
uno de ellos quedaba con una fracción del ancho de los otros y su texto se
descomponía carácter por carácter en sentido vertical. No producía desbordamiento,
de modo que ninguna comprobación fallaba. Se corrigió el reparto y se agregó una
prueba que verifica que los tres elementos midan lo mismo y que su texto entre en
el espacio disponible; se comprobó además que esa prueba efectivamente falla al
reintroducir el defecto a propósito, para no dejar una comprobación que no
comprueba. Una segunda revisión mostró que en equipos angostos las palabras se
partían en dos renglones, y se ajustó el relleno lateral de esa disposición. El
análisis estático no reporta observaciones y la totalidad de las pruebas se ejecuta
correctamente.

**Estado**: el prototipo está implementado en su versión vigente y la captura de
varias tomas vuelve a estar disponible. Continúan pendientes la revisión en
dispositivo con lector de pantalla y las decisiones de diseño que el prototipo dejó
abiertas.

---

## 12. Voz propia de la aplicación (22-ago-2026)

Hasta esta iteración ALMA no hablaba por sí misma: todo lo que debía comunicarse en
voz alta se entregaba al lector de pantalla del sistema para que lo leyera. Ese
canal tenía dos problemas. Con el lector apagado no sonaba nada, de modo que el
botón "Escuchar" no cumplía lo que prometía para quien usa la aplicación sin
TalkBack, que es una parte relevante del público con dificultades lectoras pero
visión suficiente para manejar el teléfono. Además, el mecanismo de anuncios que
se utilizaba quedó deprecado en Android 16.

**El motor de síntesis del sistema.** Se incorporó la síntesis de voz del propio
dispositivo, que funciona sin conexión y no envía el texto a ningún servicio
externo. La elección del idioma recorre una lista ordenada por cercanía al habla
del público de ALMA, empezando por el español rioplatense; si el equipo no tiene
ninguna de esas variantes, se usa la que venga configurada, con el criterio de que
un acento ajeno es preferible al silencio. No se fija la velocidad de locución: el
motor respeta la que la persona eligió en las opciones de accesibilidad del
sistema, que en este público suele estar ajustada a propósito. Un anuncio nuevo
interrumpe al anterior en lugar de encolarse, porque lo que importa es lo último
que ocurrió y no lo que ya dejó de estar en pantalla. Si el motor falla o no está
disponible, la aplicación sigue funcionando y el error queda registrado en la
consola. En Android fue necesario declarar en el manifiesto la consulta al
servicio de síntesis, sin la cual el sistema lo oculta a la aplicación desde la
versión 11.

**Convivencia con el lector de pantalla.** Con dos voces disponibles, el riesgo
pasa a ser que se superpongan: TalkBack lee la pantalla al entrar y, si la
aplicación dice lo mismo por su cuenta, las dos locuciones se pisan y no se pueden
interrumpir por separado. Se distinguió entonces entre lo que la aplicación dice
por iniciativa propia al abrir o cambiar de pantalla, que se omite cuando hay un
lector activo, y lo que la persona pide de manera explícita con "Escuchar", que se
dice siempre. Los avisos breves, que ya se muestran en una región que el lector
lee por sí mismo, siguen la primera regla.

**Verificación.** La salida de voz se definió como una interfaz con dos
implementaciones, la real y una silenciosa que registra lo dicho, de modo que las
pruebas automatizadas puedan comprobar qué se anuncia sin depender de un motor de
síntesis. Se agregaron pruebas que cubren la regla de convivencia en ambos
sentidos.

---

## 13. Ocultamiento del diagnóstico en pantalla (28-ago-2026)

Las compilaciones de desarrollo mostraban un panel con el texto crudo del OCR y su
confianza en la pantalla de resultado, y agregaban el detalle técnico del error a
los avisos de falla. Era útil durante el ajuste del reconocimiento, pero
inconveniente en presentaciones y demostraciones, que se hacen con esas mismas
compilaciones. Se reemplazó la condición atada al modo de compilación por una
opción explícita, definida en un único lugar, que se activa a mano cuando hace
falta diagnosticar y queda apagada por defecto. La versión de distribución no
cambia: allí el diagnóstico nunca se mostraba.

**Estado**: la aplicación cuenta con voz propia y el diagnóstico en pantalla queda
apagado salvo pedido expreso. Continúan pendientes la revisión en dispositivo con
lector de pantalla, la adecuación al contrato de reportes del backend y las
decisiones de diseño que el prototipo dejó abiertas.

---

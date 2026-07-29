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

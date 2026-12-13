# Fotos

Con las fotos, WuselWall muestra **vuestras propias imágenes de vuestra propia biblioteca de fotos**: como presentación en la pantalla de pared cuando nadie la usa, como recuerdos de este día («Hace 1 año») en Hoy y para los niños, y en la página de un [viaje](/es/trips/#photos). Durante unas semanas después de un viaje, sus imágenes también salen con los recuerdos.

**WuselWall solo muestra las imágenes.** No guarda ninguna copia, no comparte nada y no cambia nada en vuestra biblioteca: no se sube, borra ni comparte nada.

Las fotos están **desactivadas** al principio. Conectáis una biblioteca en dos pasos (véase [Activar](#switch-on) y [Conectar Immich](#immich)).

<Shot name="photos-memories" alt="Hoy con la tarjeta Recuerdos: imágenes pequeñas de este día en años anteriores" />

## Activar {#switch-on}

1. Un padre o una madre activa **Fotos** en **Ajustes → Familia → Funciones** (véase [Activar y desactivar funciones](/es/settings/household#functions)).
2. Entonces aparece el grupo **Fotos** en los ajustes. Ahí conectáis la biblioteca de fotos.

Si volvéis a desactivar las fotos, desaparecen de toda la app; no se borra nada. Los datos de la biblioteca quedan guardados.

<Shot name="photos-settings" alt="El grupo de ajustes Fotos con la biblioteca Immich conectada, el álbum y los interruptores de la presentación y los recuerdos" />

## Conectar la biblioteca de fotos {#immich}

De momento funciona con **Immich**, un gestor de fotos que alojáis vosotros mismos. Hay otras bibliotecas previstas: los álbumes compartidos de OneDrive y de iCloud. Google Fotos, por desgracia, no permite que otras apps accedan a vuestras imágenes.

**Lo que necesitáis antes:** vuestro Immich debe ser **accesible desde internet**, con una dirección que empiece por `https://`. Un Immich que solo se alcanza dentro de la red de casa no funciona: lo consulta vuestro servidor de WuselWall, y el servidor solo llega a direcciones públicas.

### 1. Crear una clave en Immich

Abre Immich en el navegador y ve a **Ajustes de la cuenta → Claves de API**. Crea una clave nueva, ponle un nombre como «WuselWall» y elige exactamente estos tres permisos:

- `asset.read`
- `asset.view`
- `album.read`

Copia la clave enseguida: Immich la muestra una sola vez.

### 2. Conectarla en WuselWall

Abre **Ajustes → Fotos** e introduce:

- **Dirección**: la dirección de vuestro Immich, con `https://` al principio
- **Clave de API**: la clave de Immich

Toca **Conectar** y luego **Probar**.

- **Funciona**: todo está bien. La tarjeta indica **Conectado**.
- **Dirección rechazada**: la dirección no sirve. Debe empezar por `https://` y ser accesible desde internet. WuselWall no acepta una dirección solo para la red de casa. Lo mejor es copiarla de la barra de direcciones del navegador en el que Immich te funciona desde fuera.
- **Clave rechazada**: Immich no conoce la clave, o le falta uno de los tres permisos. Crea en Immich una clave nueva con los tres e introdúcela.
- **No disponible**: vuestro servidor no llega hasta Immich. ¿Está en marcha? ¿Es correcta la dirección? ¿Es Immich realmente accesible desde internet? Prueba la dirección en un teléfono con datos móviles, no con wifi.
- **Respuesta inesperada**: algo responde en esa dirección, pero no como Immich. Suele haber otro servicio delante, o la dirección no apunta al propio Immich. Revisa la dirección; en ella Immich abre su página de inicio de sesión.

Nadie puede volver a leer la clave: más adelante la página solo muestra sus últimos caracteres (**Clave …1234**).

**Solo los padres pueden hacerlo.** Los demás adultos ven si una biblioteca está **Conectado**, nada más. **Desconectar** lo termina todo de golpe: las imágenes desaparecen de la app y vuestro servidor deja de consultar la biblioteca. En Immich también podéis borrar la clave.

## ¿Qué imágenes? {#album}

En **Álbum** eliges **Todas las fotos** o un único álbum de vuestra biblioteca.

::: warning Elegid un álbum hecho para la pared
**Toda la familia ve estas fotos**: los niños, la pantalla de pared y, por tanto, también las visitas en la cocina. Con **Todas las fotos** puede salir una imagen que no estaba pensada para todos. Mejor crear en Immich un álbum que preparéis para la pared y elegirlo aquí. WuselWall nunca muestra vídeos, imágenes en la papelera ni imágenes archivadas.
:::

## Los interruptores {#switches}

El grupo **Fotos** contiene:

- **Presentación en la pared**: si la pantalla de pared muestra imágenes cuando nadie la usa (activado al principio)
- **Recuerdos**: si las imágenes de este día en años anteriores salen en Hoy y para los niños (activado al principio)

En la vista **Avanzados** (arriba a la derecha) se añaden dos más:

- **Empieza tras**: cuántos minutos sin tocar la pantalla hasta que empieza la presentación, de 2 a 60 minutos (5 al principio)
- **Fotos después de un viaje**: durante cuántas semanas después de un viaje sus imágenes salen con los recuerdos, de 1 a 12 semanas, o **No** (4 semanas al principio)

## La presentación en la pared {#slideshow}

En la pantalla de pared y en una tableta compartida que muestra la vista de la familia, la presentación empieza cuando nadie ha tocado la pantalla durante los minutos ajustados. No empieza de noche, ni mientras hay un evento o una hoja abierta.

- Cada 20 segundos llega una imagen nueva, con un fundido suave.
- La imagen **nunca se recorta**: cabe entera en la pantalla, sobre un fondo oscuro.
- Abajo están el título («Hace 3 años», el nombre de un viaje) con la fecha de la imagen, y la hora.
- **Un toque** termina la presentación y vuelve la semana. El toque no maneja nada de lo que hay debajo.

Primero salen las imágenes de este día y del último viaje, después imágenes al azar de vuestra biblioteca. Si una imagen no se carga, sale la siguiente. Si la biblioteca no responde en absoluto, la presentación termina y vuelve a empezar tras la siguiente espera.

<Shot name="photos-wall" alt="La pantalla de pared como presentación: una imagen entera en la pantalla, con su título, su fecha y la hora debajo" wide />

Más sobre la pared: [Pantalla de pared y niños](/es/guide/wall#photos).

## Recuerdos {#memories}

Las imágenes tomadas este día en años anteriores forman un grupo por año: **Hace 1 año**, **Hace 5 años**. Hay como máximo 12 por año, hasta 15 años atrás. En Hoy y en la pantalla de inicio de los niños, la tarjeta **Recuerdos** muestra unas pocas imágenes pequeñas. Un toque las abre en grande: desliza hacia un lado para la imagen siguiente y usa el botón de cierre para volver. No se puede compartir, descargar ni borrar nada.

Si no hay nada para ese día, no hay tarjeta.

Si los padres ajustan **Fotos después de un viaje**, las imágenes de un viaje siguen formando parte de los recuerdos durante ese número de semanas tras su final, en Hoy, para los niños y en la presentación. La página del viaje también las muestra (véase [Viajes](/es/trips/#photos)).

## Qué pasa con vuestras imágenes {#privacy}

- **Solo vuestro servidor habla con vuestra biblioteca.** Los teléfonos y la pantalla de pared reciben las imágenes de vuestro servidor, nunca directamente de la biblioteca.
- La biblioteca ve la dirección de internet de vuestro servidor y lo que se pide: una fecha o un álbum. **Nada sobre quién pregunta**: ni nombres, ni dispositivo, ni cuenta.
- **WuselWall no guarda ninguna copia.** Una imagen está un momento en la memoria de la app, mientras se muestra.
- La clave de API se guarda solo en vuestro servidor. Ningún dispositivo puede leerla, tampoco el vuestro.
- WuselWall nunca cambia nada en la biblioteca. La clave solo puede leer y ver.

---
title: La guía completa
subtitle: Todo lo que sabe hacer tu consola, paso a paso
contents: Índice
version: Para OwneetOS 0.1
back: owneetos.org
backtext: OwneetOS convierte un PC en una consola que se usa con el mando, desde el sofá: tus juegos de Steam y GOG, tus propios juegos de otras consolas con el programa de emulación, tus vídeos y tu música, y las apps de streaming que elijas.
licence: OwneetOS es software libre, bajo la GNU General Public License 3.0 o posterior. Steam, GOG y los demás nombres de esta guía son marcas de sus propietarios y solo indican lo que funciona con OwneetOS; OwneetOS no está afiliado a ellos.
---

## Bienvenida

Esta guía muestra todo lo que sabe hacer OwneetOS: cómo instalarlo, cómo moverte por la consola y cómo jugar, ver y
escuchar. Cada pantalla de esta guía es una pantalla real de la consola.

### Solo necesitas un mando

Usas toda la consola con un mando, desde el primer arranque hasta el último juego. Los botones están dibujados como los
dibuja la consola en la parte inferior de cada pantalla: {A} elige, {B} vuelve atrás, {LB} y {RB} pasan de una sección a
otra, y {Home} (el botón central del mando) siempre te devuelve a la consola.

> Con un mando de PlayStation o de Nintendo, la consola dibuja los botones de ese mando: esta guía usa los de Xbox.

### Cómo está hecha la consola

La consola tiene cuatro secciones, una al lado de otra en la barra superior: **Inicio**, **Biblioteca**, **Apps** y
**Ajustes**. {LB} y {RB} pasan de una a otra. En la parte inferior de cada pantalla, la consola te dice qué hace cada
botón en ella.

## Antes de empezar

### Requisitos

| | Mínimos | Recomendados |
|---|---|---|
| Procesador | 64 bits (x86-64) | 64 bits (x86-64) |
| Firmware | UEFI | UEFI |
| Memoria | 4 GB de RAM | 8 GB de RAM |
| Gráficos | cualquier tarjeta | con soporte de Vulkan |
| Almacenamiento | 32 GB | 32 GB + el espacio que necesiten tus juegos |
| Para instalar | una memoria USB de 4 GB o más | una memoria USB de 4 GB o más |
| Mando | Bluetooth, o con cable | Bluetooth, o con cable |

> Sin Vulkan, la consola funciona en **modo reducido**: Inicio no puede abrirse sobre un juego en curso, así que una
> pulsación corta de {Home} no hace nada y mantenerlo 2 segundos cierra el juego; los juegos que necesitan Vulkan no
> arrancan.

Todo lo que hay en la memoria USB se borra cuando escribes OwneetOS en ella: asegúrate de que esté vacía.

### ¿Tu PC arranca en modo UEFI?

1. En Windows, abre Inicio, escribe `msinfo32` y abre **Información del sistema**.
2. Busca la línea **Modo de BIOS**. **UEFI**: tu PC es apto para OwneetOS. **Heredado** (Legacy): el PC arranca a la
   antigua; la mayoría de los PC desde 2012 pueden pasar a UEFI en los ajustes del firmware (ver «Arranca el PC desde la
   memoria»). Un PC que no puede pasar a UEFI no es apto para OwneetOS.

> La instalación borra todo el disco que elijas, Windows incluido. Copia antes en otro disco lo que quieras conservar.

## Instala OwneetOS

### Descarga OwneetOS

OwneetOS es un solo archivo, una **imagen ISO** de unos 2 GB. Pulsa **Descargar** arriba a la derecha de owneetos.org:
el enlace te lleva a SourceForge, donde empieza la descarga. El nombre del archivo es parecido a
`owneetos-X.Y.Z-x86_64.iso`, donde X, Y y Z son el número de versión.

### Comprueba la descarga

Dos comprobaciones, para quien las quiera. No hacen falta para instalar OwneetOS.

**¿El archivo está completo?** En la misma página, descarga también `owneetos-X.Y.Z-x86_64.iso.sha256`, en la misma
carpeta que la ISO, y luego calcula el código del archivo:

- **Windows**: en esa carpeta, abre PowerShell y escribe `Get-FileHash owneetos-X.Y.Z-x86_64.iso`.
- **macOS**: en Terminal, en esa carpeta, escribe `shasum -a 256 owneetos-X.Y.Z-x86_64.iso`.
- **Linux**: en un terminal, en esa carpeta, escribe `sha256sum -c owneetos-X.Y.Z-x86_64.iso.sha256`: debe decir
  **OK**.

En Windows y macOS, abre el archivo `.sha256` con un editor de texto: su código largo debe ser igual al que has obtenido
(mayúsculas o minúsculas no importan). Si no lo es, vuelve a descargar la ISO.

**¿Es de verdad nuestro?** Necesitas GnuPG (en Windows, Gpg4win). Descarga también `owneetos-X.Y.Z-x86_64.iso.sig`,
nuestra firma, y nuestra clave pública `owneetos.asc` desde owneetos.org, en la misma carpeta. Importa la clave una sola
vez con `gpg --import owneetos.asc` y luego comprueba la firma con `gpg --verify owneetos-X.Y.Z-x86_64.iso.sig`. Debe
decir **Good signature from "OwneetOS Package Signing"**, con la huella de la clave principal
`B3BD F4E3 E477 2D3F 7E86 1A87 8D02 23BC EE51 456E`.

### Escribe la imagen descargada

Se borra todo lo que hay en la memoria. Puedes usar un programa gratuito, como:

- **balenaEtcher** (Windows, macOS, Linux): elige la ISO, elige la memoria y pulsa Flash.
- **Ventoy** (Windows, Linux): instálalo una vez en la memoria y luego copia la ISO en ella como cualquier archivo. La
  memoria puede guardar también otras ISO.

### Arranca el PC desde la memoria

Conecta la memoria, enciende el PC y pulsa enseguida, varias veces, la tecla del menú de arranque. Elige la memoria USB:
aparece con su nombre o con el de su fabricante (p. ej. «USB HDD»). Si aparece dos veces, elige la opción con «UEFI».

| Fabricante de la placa base | Menú de arranque | Ajustes del firmware |
|---|---|---|
| Acer | F12 (activa antes «F12 Boot Menu» en el firmware) | F2 (sobremesa: Supr) |
| ASUS | Esc (portátiles), F8 (sobremesa) | F2 o Supr |
| Dell | F12 | F2 |
| HP | Esc, luego F9 | Esc, luego F10 |
| Lenovo | F12, o el botón Novo | F2 (IdeaPad, Yoga), F1 (ThinkPad, sobremesa) |
| MSI | F11 | Supr |
| Gigabyte | F12 | Supr |
| ASRock | F11 | F2 o Supr |
| Microsoft Surface | mantén Bajar volumen, pulsa Encendido | mantén Subir volumen, pulsa Encendido |

Las teclas pueden cambiar de un modelo a otro: a menudo el PC las muestra un momento al encenderse. En los portátiles
puede hacer falta Fn junto con la tecla F.

**¿No funciona ninguna tecla?** Desde Windows: Configuración → Sistema → Recuperación → Inicio avanzado → Reiniciar
ahora, luego «Usar un dispositivo» (la memoria), o Solucionar problemas → Opciones avanzadas → Configuración de firmware
UEFI.

**En los ajustes del firmware**, si la memoria no arranca o el PC está en Legacy:

- **Secure Boot: desactivado.** A menudo en Security, Boot o Authentication. Algunos PC solo dejan cambiarlo después de
  poner una contraseña del firmware (supervisor).
- **Legacy o CSM: desactivado**, para que el PC arranque en UEFI.
- Guarda y sal, a menudo con F10.

> Con Secure Boot desactivado, algunos juegos de Windows con antitrampas no funcionan: necesitan Secure Boot y no
> funcionan en OwneetOS.

### Pruébalo primero

La memoria arranca OwneetOS tal cual, sin instalarlo: echa un vistazo, prueba el mando y la red. No se escribe nada en
los discos del PC, y al apagarlo no queda nada.

![Arrancado desde la memoria: la franja de arriba lo instala.](user-guide-stick/01-live-home.png)

### Instala con el mando

Elige **Instalar OwneetOS** en Inicio (o en Ajustes → Sistema) y sigue las pantallas: sin teclado ni ratón.

1. Elige el disco. Solo aparecen los discos internos del PC; Windows y los discos cifrados están señalados.
2. Se borra todo lo que hay en ese disco: la consola te pide confirmar que lo has entendido.
3. Mantén {A} tres segundos para empezar.
4. Cuando termine, quita la memoria y reinicia.

![La elección del disco.](user-guide-stick/03-disks.png)

![Mantén A tres segundos para empezar.](user-guide-stick/05-confirm-holding.png)

Actualmente, el arranque dual no está soportado.

## El primer arranque

La consola encuentra el mando y luego pide el idioma, la red y la zona horaria. Sin internet elige **Ahora no:
configurarlo más tarde**: los juegos en discos y los juegos sin DRM funcionan igual.

![El idioma: el teclado lo sigue.](user-guide-first-start/01-language.png)

![La red, para Steam, el streaming y las actualizaciones.](user-guide-first-start/03-network.png)

![La zona horaria.](user-guide-first-start/06-time-suggested.png)

Para escribir una contraseña o un nombre, la consola abre su propio teclado en pantalla, que se usa con el mando.

## Inicio

Inicio es donde arranca la consola y adonde te devuelve {Home}.

![Inicio.](user-guide-console/01-home.png)

### El juego de arriba

La tarjeta grande de arriba muestra el último juego al que has jugado, listo para empezar: **Jugar** lo inicia,
**Detalles** muestra cuánto tiempo has jugado, dónde está y más. Mientras hay un juego o una app abiertos, la tarjeta los
muestra en su lugar: **Reanudar** te lleva de vuelta, **Cerrar** los cierra.

### Jugados recientemente y todos tus juegos

Debajo de la tarjeta están los últimos juegos a los que has jugado, juegos de Steam y locales juntos. {A} inicia un
juego, {X} muestra sus detalles, {Menu} sus opciones. **Todos los juegos**, al final de la fila, abre la Biblioteca.

### Apps

A la derecha están tus apps: Vídeos, Música, Steam y las apps de streaming. Con más de seis apps, el último lugar se
convierte en **Todas las apps**, que abre la sección Apps.

### Notificaciones

La campana de la barra superior muestra las notificaciones: una descarga lista, un disco conectado, una actualización.
{Y} en Inicio abre su lista.

### El menú rápido

{B} en Inicio (y donde no hay nada a lo que volver) abre el menú rápido: **Opciones de energía** (suspender, reiniciar,
apagar) y **Controles y funciones**, que muestra qué hace cada botón.

![El menú rápido.](user-guide-console/02-quick-menu.png)

## Biblioteca

La Biblioteca contiene todos los juegos de tu consola: tus juegos de Steam y los juegos de tus discos.

![La Biblioteca.](library/01-library.png)

### Encontrar un juego

- {LT} y {RT} pasan por los filtros: **Todos**, **Instalados**, **Favoritos**, **Steam** y **Locales**.
- {Y} ordena los juegos: **Jugados recientemente**, **Nombre** o **Más jugados**.
- Arriba a la derecha ves los discos y cuánto espacio libre tienen. Pulsa arriba desde la primera fila y luego {A} para
  verlos todos.

![Los discos y su espacio libre.](apps-disks-sort/ads-03-disks-window.png)

### Los detalles y las opciones de un juego

{X} sobre un juego muestra sus detalles: de dónde viene, cuándo jugaste por última vez y cuánto tiempo, en qué disco
está, dónde están sus partidas guardadas. {Menu} muestra sus opciones: añadirlo a tus favoritos, cambiar su portada,
moverlo a otro disco, instalarlo o desinstalarlo, y más, según el juego.

![Las opciones de un juego.](home/06-options.png)

### Añadir juegos

**Añadir juegos**, el último lugar de la Biblioteca, explica todas las formas de traer juegos a la consola: la tienda de
Steam, y la carpeta de juegos en un disco.

## Juegos

### Los juegos de Steam

Cada juego que tienes en Steam está en la Biblioteca, instalado o no. {A} sobre un juego no instalado pregunta primero, y
luego Steam lo descarga; su portada y las notificaciones de Inicio muestran el progreso, y una notificación te dice
cuándo está listo. La desinstalación está en las opciones del juego. Steam debe estar instalado antes (capítulo «Apps»).

Mientras Steam está en pantalla, una pulsación corta de {Home} es de Steam (su menú); mantenlo un segundo para volver a la
consola.

![Instalar un juego de Steam.](library-steam/06-install-question.png)

### Los juegos en un disco

Los juegos sin tienda (los juegos sin DRM, como los de GOG) van en una carpeta llamada `Juegos` en la raíz de un disco o
de una memoria USB, o en el disco de la consola; la carpeta también puede llamarse `Games` o tener su nombre en otro
idioma de la consola (`Giochi`, `Spiele`, `Jeux`). Una carpeta por juego, con el nombre del juego, con cualquier cosa
dentro.

- **Los juegos listos para jugar** arrancan tal cual, para Linux o para Windows. Cuando la consola no sabe qué archivo
  inicia un juego, te lo pregunta una vez y lo recuerda.
- **Los juegos con instalador**: la consola los instala sola, en segundo plano, después de mostrarte la licencia del
  juego.
- Un `cover.jpg` o `cover.png` en la carpeta de un juego se convierte en su portada.

### Los juegos de Windows

Los juegos de Windows funcionan sin Windows. La primera vez que hay un juego de Windows en la Biblioteca, la consola
descarga una sola vez lo que necesita para ejecutarlos (unos 650 MB), cuando está conectada; Ajustes → Sistema muestra el
progreso. Hasta entonces, un juego de Windows indica que necesita esa descarga.

### Tus propios emuladores

OwneetOS no trae emuladores ni juegos, pero hace que los tuyos sean fáciles de usar. En la raíz de un disco, junto a la
carpeta de juegos, crea una carpeta llamada `Emulación`. Dentro, una carpeta por consola, con el nombre que quieras, y
dentro de cada una dos carpetas: `Emuladores` con el emulador, y `Juegos` con los juegos de esa consola. Cada juego
aparece entonces en la Biblioteca, y arranca con su emulador.

Cuando la consola no sabe cómo un emulador inicia un juego, los detalles del juego te dejan elegirlo una vez para esa
consola. Usa solo programas de confianza, y juegos que tengas derecho a jugar.

![Un juego de tu propio emulador, con sus detalles.](emulators/emu-02-details.png)

### La carpeta Otro

Una carpeta llamada `Otro` (o con su nombre en otro idioma de la consola: `Other`, `Altro`, `Sonstiges`, `Autres`) en la
raíz de un disco guarda los archivos que quieras. OwneetOS no gestiona sus archivos por sí mismo. El programa de
emulación lee sus archivos de sistema de la carpeta Otro del disco de la consola.

### El mando como ratón

Algunas ventanas están hechas para un ratón. Con un juego abierto, {Home} y luego **Reanudar con el puntero** convierte
el mando en un ratón: el stick izquierdo mueve el puntero, {A} hace clic, y puedes escribir texto con el teclado en
pantalla. Se desactiva solo cuando otra ventana ocupa la pantalla.

![Reanudar con el puntero.](pointer/02-pointer-button.png)

## Apps

La sección Apps contiene todas las apps de tu consola: Vídeos y Música, Steam, las apps de streaming y el programa de
emulación. Llegas a ella con {LB} y {RB}, o con **Todas las apps** en Inicio.

![La sección Apps: cada app, sus filtros, los discos y cómo se ordenan las apps.](apps-disks-sort/ads-01-section.png)

### Encontrar una app

- {LT} y {RT} pasan por los filtros: **Todas**, **Juegos**, **Multimedia**, **Locales** (funcionan sin internet) y
  **En línea**. Cada uno muestra cuántas apps tiene.
- {Y} ordena las apps: **Orden predeterminado**, **Nombre** o **Más usadas**. La consola recuerda tu elección.
- Arriba a la derecha ves los discos y cuánto espacio libre tienen. Pulsa arriba desde la primera fila y luego {A} para
  verlos todos.

![{Y} ordena las apps.](apps-disks-sort/ads-04-sort-window.png)

### Instalar una app

Una app que aún no está instalada aparece atenuada, con una marca de descarga. Elígela con {A}: la consola te dice cuánto
espacio ocupa y qué necesita, y luego **Instalar**. El mosaico muestra el progreso; cuando termina, la app está lista.

![Instalar Steam: su espacio y lo que necesita.](steam-optional/so-03-install-window.png)

Los vídeos protegidos (en algunas apps de streaming) necesitan Widevine de Google: la consola te pide aceptar las
condiciones de Google la primera vez que abres una de esas apps.

### Abrir y cerrar apps

{A} abre una app. Una app abierta tiene un punto verde en su mosaico, y {A} te lleva de vuelta a ella. Para volver a la
consola desde una app, pulsa {Home}; en Steam y en el programa de emulación mantenlo un segundo (una pulsación corta abre
su propio menú). Dentro de las apps de streaming, {View} muestra qué hace cada botón.

{Menu} sobre el mosaico de la app abierta muestra sus opciones: **Reanudar**, **Cerrar** y, para las apps que has
instalado, **Quitar**. Cerrar pregunta primero, con **Cancelar** seleccionado, porque lo que se esté reproduciendo se
detiene.

![Las opciones de la app abierta.](open-app-options/oa-04-tile-options.png)

### Steam

Una consola nueva no tiene Steam: instálalo desde su mosaico como cualquier otra app. En su primer arranque, Steam
descarga sus propios archivos (unos 2,5 GB), así que necesita internet.

Para quitarlo, cierra antes Steam, luego {Menu} sobre su mosaico y **Quitar**:

- **Quitar, conservar los juegos** conserva tus juegos, tus partidas guardadas y tu sesión: al volver a instalar Steam lo
  encuentras todo.
- **Quitar también los juegos** pregunta una vez más, con cuántos juegos y cuánto espacio: borra los juegos de todos los
  discos conectados, y las partidas guardadas que no están en la nube de Steam.

![Quitar Steam: conservar los juegos, o quitarlos también.](steam-optional/so-07-remove-window.png)

### El programa de emulación

**Emulación** es una app con su propia interfaz, para tus propios juegos de otras consolas. Instálala desde su mosaico;
encuentra tus juegos en los discos. En un juego, una pulsación corta de {Home} abre su menú (partidas guardadas,
opciones, salir), y mantenerlo un segundo vuelve a la consola.

## Vídeos y Música

**Vídeos** y **Música** reproducen los archivos de tus discos y memorias USB: ponlos en una carpeta llamada `Vídeos` o
`Música` en la raíz de un disco (o `Películas`, `Videos`, `Canciones`, `Movies`, `Music` y sus nombres en los demás
idiomas). Cuenta todo lo que hay dentro, subcarpetas incluidas.

### Vídeos

Vídeos muestra las carpetas tal como son, con sus imágenes. **Seguir viendo**, arriba, trae de vuelta los vídeos que has
empezado: {A} sigue desde donde lo dejaste, y las opciones los inician desde el principio.

![Vídeos.](media/02-videos-top.png)

### Música

Música tiene dos vistas: **por carpeta**, como en el disco, y **por artista y álbum**, a partir de los datos de las
propias canciones.

![Música por artista.](media/13-artists.png)

### El reproductor

| Botón | En el reproductor |
|---|---|
| {A} | Pausa / reproducir |
| Cruceta izquierda / derecha | Retroceder / avanzar 10 segundos |
| {LT} {RT} | Vídeo o canción anterior / siguiente |
| {X} | El siguiente idioma de audio |
| {Menu} | Subtítulos: desactivados, luego cada idioma |
| {Y} | Reproducir el siguiente vídeo solo, activado o no |
| {B} | Volver a la lista (se guarda la posición) |
| {View} | Qué hace cada botón |

El audio y los subtítulos que elijas pasan a ser los preferidos para todos los vídeos. {Home} te lleva a la consola
mientras la música sigue; la tarjeta de arriba de Inicio muestra lo que se está reproduciendo.

![Inicio mientras se reproduce un vídeo.](media-player/03-home-hero.png)

## Discos y memorias USB

La consola usa cada disco y cada memoria USB que conectas: sus juegos, vídeos y música aparecen solos.

### Conectar un disco con juegos

Cuando conectas un disco USB con juegos (o vídeos, música, o una carpeta Otro), la consola pregunta: **Jugar desde aquí**
o **Copiar a la consola**. Al copiar eliges qué copiar y si borrar el original del disco USB una vez comprobada su
copia; luego eliges el disco de destino. Los archivos con el mismo nombre preguntan una vez: conservar ambos, o
reemplazarlos.

![Un disco USB con juegos.](emulators-move/emum-12-plugged.png)

![Qué copiar, y qué borrar del disco USB.](emulators-move/emum-13-what-to-copy.png)

### Mover un juego a otro disco

{Menu} sobre un juego, luego **Mover a otro disco**: la copia se comprueba antes de que se borre el original. Una copia
sigue detrás de su ventana: {Home} te deja usar la consola mientras tanto.

![Mover un juego.](emulators-move/emum-02-disks.png)

### Preparar un disco para juegos

Ajustes → Almacenamiento → **Preparar para juegos** convierte un disco en un disco para la consola: se borra todo lo que
contiene, luego la consola lo usa para juegos y multimedia, y Windows y Mac ya no pueden leerlo.

### Gestor de archivos

Ajustes → Avanzado → **Gestor de archivos** muestra los archivos de los discos: las carpetas de los juegos, sus partidas
guardadas, las carpetas Otro. Puedes borrar lo que no hace falta; la consola pregunta antes.

![El gestor de archivos.](file-manager/02-places.png)

### Quitar un disco de forma segura

Antes de desconectar un disco o una memoria USB, ve a Ajustes → Avanzado → **Quitar un disco de forma segura** y elígelo:
una notificación te dice cuándo puedes desconectarlo. Un disco con uno de sus juegos abierto, o con una copia en curso,
se puede quitar cuando terminen.

![Quitar un disco de forma segura.](remove-disk/rd-02-which-disk.png)

## Ajustes

Ajustes tiene una página por tema: elígelo a la izquierda, y luego sus ajustes a la derecha.

### Red

Las redes Wi-Fi cercanas, con su señal; elige una y escribe su contraseña con el teclado en pantalla. Un cable de red
funciona solo.

![Red.](user-guide-settings/01-network.png)

### Mandos y Bluetooth

Los mandos conectados, con su batería. **Emparejar un mando nuevo** añade un mando Bluetooth: ponlo antes en modo de
emparejamiento.

![Mandos y Bluetooth.](user-guide-settings/02-controllers.png)

### Sonido

Adónde va el sonido, su volumen, y los sonidos propios de la consola.

### Pantalla

La pantalla que usa la consola cuando hay varias, su resolución, su frecuencia de actualización y su brillo. Un cambio te
pregunta si quieres conservarlo: sin respuesta, vuelve el ajuste anterior.

![Pantalla.](user-guide-settings/04-display.png)

### Apariencia

La paleta de colores, el tamaño del texto, los botones dibujados en las indicaciones (Xbox, PlayStation, Nintendo, o
automático) y menos animaciones.

![Apariencia.](user-guide-settings/05-appearance.png)

### Idioma

El idioma de la consola, la distribución del teclado, la zona horaria y la fecha y la hora.

### Almacenamiento

Los discos de la consola, y **Preparar para juegos** (capítulo «Discos y memorias USB»).

### Sistema

La versión de OwneetOS, las actualizaciones (capítulo «Actualizaciones»), las opciones de energía, los juegos de Windows,
y los créditos y las licencias.

### Avanzado

El gestor de archivos y **Quitar un disco de forma segura** (capítulo «Discos y memorias USB»).

## Actualizaciones

### Actualizar OwneetOS

La consola busca actualizaciones sola y te avisa; las instalas en Ajustes → Sistema cuando quieras: **Descargar e
instalar**, y luego **Reiniciar ahora**. **Novedades** te dice qué cambia.

![Hay una actualización disponible.](system-update/03-available.png)

### Si una actualización no funciona

Si la consola no arranca bien después de una actualización, vuelve sola a la versión anterior y te avisa.

### Volver atrás

**Volver a la versión anterior** recupera la versión que tenías antes de la última actualización. **Otras versiones** te
deja volver a cualquier versión publicada. Tus juegos, partidas guardadas y perfiles se quedan como están: no vuelven
atrás.

![Elegir otra versión.](system-update-versions/03-list.png)

## Problemas y respuestas

### La memoria no aparece en el menú de arranque

Prueba otro puerto USB (en un sobremesa, uno de la parte trasera); en los ajustes del firmware desactiva Fast Boot y
cambia Legacy / CSM a UEFI; como último recurso, vuelve a escribir la memoria.

### Un mensaje sobre Secure Boot o una infracción de seguridad

Secure Boot sigue activado: desactívalo en los ajustes del firmware (capítulo «Instala OwneetOS»).

### El PC arranca directamente Windows

Pulsa la tecla antes y más veces, o usa el inicio avanzado de Windows.

### Una pantalla negra después del logo

En un sobremesa con tarjeta gráfica, conecta la pantalla a la tarjeta, no a la placa base; luego espera un minuto.

### El instalador no muestra mi disco

Solo muestra los discos internos del PC de 32 GB o más: nunca los discos USB.

### Otra cosa

Cuéntanoslo en GitHub: github.com/fancy-dino/OwneetOS/issues.

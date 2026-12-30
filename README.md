# Judo, por cinturones

App QML para [Runik](https://github.com/nextsigner/runik) que explica las técnicas, los saludos, las posturas y las caídas del
judo, separadas por color de cinturón. Cada técnica se ve **en 3D y en movimiento**, en tres fases (kuzushi, tsukuri y kake),
desde el lado que uno quiera, con una explicación **leída en voz alta**.

Runik es una aplicación de Android que abre apps hechas en QML desde GitHub.

## Probarla

1. Instalar Runik desde [Runik Releases](https://github.com/nextsigner/runik/releases/latest): `..._arm64-v8a.apk` para
   celulares de 64 bits, casi todos los actuales, o `..._armeabi-v7a.apk` para equipos de 32 bits.
2. En Runik escribir `https://github.com/nextsigner/runik-ejemplo` y tocar **Actualizar**.

## Qué tiene

| Cinturón | Contenido | Cantidad |
|---|---|---|
| Blanco | Saludos, posturas, agarre, desplazamientos y caídas | 12 |
| Amarillo | Primer grupo del Gokyo, ippon seoi nage y 4 inmovilizaciones | 13 |
| Naranja | Segundo grupo y 3 inmovilizaciones | 11 |
| Verde | Tercer grupo, 3 estrangulaciones y 2 palancas | 13 |
| Azul | Cuarto grupo, 3 estrangulaciones y 4 palancas | 15 |
| Marrón | Quinto grupo, 5 estrangulaciones y 3 palancas | 16 |
| Negro | 8 lanzamientos fuera del Gokyo y 3 inmovilizaciones | 11 |

Los lanzamientos siguen el orden del Gokyo del Kodokan, un grupo por cinturón. **No es el programa oficial de ninguna
federación**: cada una, y cada dojo, reparte las técnicas a su manera. Para pasar una técnica a otro cinturón alcanza con
mover su nombre de lista en `CINTURONES`, al principio de `tecnicas.js`.

Es una ayuda para repasar y no reemplaza a un profesor.

## Cómo se usa

- Al elegir una técnica, la voz explica todo y los dos judocas acompañan. **Detener** la corta.
- **1, 2 y 3**: esa fase sola, que se repite, con su explicación.
- **Un dedo sobre la escena** la gira y **dos dedos** la acercan o la alejan. **‹ Girar** y **Girar ›** hacen lo mismo; si se dejan
  apretados, sigue girando.
- **Loop**: la técnica entera, de corrido y repetida, sin voz. Sigue activo al pasar a otra técnica.
- **Lento**: cámara lenta, a un cuarto de la velocidad.
- **Anterior** y **Siguiente**: otra técnica del mismo cinturón. **Voz**: lenta, normal o rápida.
- Con teclado: izquierda y derecha cambian de fase, arriba y abajo de técnica, espacio escucha o detiene
  y Escape vuelve. **Ctrl + izquierda o derecha** gira la vista, **Ctrl + arriba o abajo** la sube o la baja, **Ctrl + L** activa o
  quita el loop y **L**, la cámara lenta. Con mouse, arrastrar gira y la rueda acerca.
- **Tori** va siempre de blanco con cinturón negro y **uke** de azul con cinturón naranja. El eri, el cuello de la chaqueta, es rojo y
  grueso en los dos, para que se vea cuándo se lo agarra.
- **Las esferas rojas translúcidas** marcan dónde hay que tocar, apoyar, empujar o hacer palanca. La más grande e intensa, que late,
  es el punto de palanca. Se encienden con el contacto y se apagan cuando los cuerpos se separan.
- Los puntos amarillos con punta marcan el recorrido de una mano; los rojos, el de una pierna o el de la caída.
- En los saludos, posturas y caídas las tres partes son pasos, y en el suelo son entrada, posición y control.

- **F5** pregunta si se quiere actualizar la aplicación. Con las flechas o Tab se elige **Sí** o **No**, y Enter (también el del
  teclado numérico) confirma. Con **Sí**, Runik descarga la última versión de la app que se está usando y la vuelve a abrir.

## Grabar un video

Con una técnica abierta y el celular **en vertical**, **Ctrl + G** graba un video en `Descargas/<nombre de la técnica>.mp4`:

1. Android pide permiso para grabar la pantalla, cada vez. Si deja elegir, hay que compartir la pantalla completa.
2. Tres placas de letras blancas sobre negro: "Ricardo Martín Pizarro presenta" (5 segundos), "Técnica de Judo" (5) y el cinturón con el
   nombre de la técnica (7).
3. Dos segundos quieto, y la voz explica: presentación, kuzushi, tsukuri y kake, a velocidad normal.
4. Avisa que sigue en cámara lenta y muestra la técnica entera mientras la cámara da una vuelta alrededor.
5. Tres segundos de pausa y el cierre, de 7 segundos: "Creado en Runik" y, al pie, "Buenos Aires Argentina 2027".

Dura cerca de un minuto y medio, según la técnica. En horizontal no graba y avisa. Desde que se aprieta Ctrl + G se ve
solo la escena, a pantalla completa, sin botones ni textos, y los toques no hacen nada; **Ctrl + G** o **Escape** cancelan sin guardar. Si ya había un video de esa técnica, lo reemplaza. Conviene activar
*No molestar*, para que no aparezcan notificaciones.

La primera vez descarga [runik-stream-plugin](https://github.com/nextsigner/runik-stream-plugin), que tiene que ser la versión 1.1.0 o
más nueva.

## Archivos

- `tecnicas.js`: los cinturones, los textos y cómo se pronuncian los nombres japoneses.
- `movimientos.js`: el movimiento de cada técnica, cuadro clave por cuadro clave. Cómo se escribe está explicado al principio.
- `esqueleto.js`: el cuerpo. Rodillas y codos son bisagras con tope, así que no pueden doblarse para el lado equivocado, y las
  manos quedan prendidas de la solapa o de la manga mientras los dos se mueven. También hace el movimiento entre una pose y otra, a
  60 posturas por segundo, con cada parte del cuerpo a su propio tiempo.
- `ajustes.js`: correcciones para que los cuerpos no se atraviesen. Después de tocar los movimientos se rehace con
  `node herramientas/ajustar.js`, que tarda un minuto, y recién después las flechas. `node pruebas/choques.js` muestra, de peor a
  mejor, qué partes se siguen metiendo una en otra y en qué momento.
- `contactos.js`: qué se marca con esferas en cada técnica y fase, y con cuánta fuerza. Alcanza con cambiar una línea para corregir
  un punto. Si cambia uno de fuerza 3, hay que volver a correr `herramientas/ajustar.js`, que además hace que se toquen de verdad.
- `flechas.js`: los recorridos marcados. Se rehace con `node herramientas/flechas.js` después de tocar los movimientos.
- `Escena.qml`: la escena en QtQuick3D, la cámara y las flechas.
- `cuerpo/`: las piezas del judoca (formato `.mesh`), hechas con `python3 herramientas/judoca.py`. No hay modelos de terceros.
- `Judo.qml`: las pantallas y la voz (Qt TextToSpeech). `main.qml` la carga y, si falla, muestra el error.
- `Grabador.qml` y `guion.js`: el video de Ctrl + G. El orden, los tiempos y lo que se dice están en `guion.js`;
  `node pruebas/guion.js osotogari` lo muestra paso por paso.
- `Actualizacion.qml`: el cuadro de F5. No depende del resto: se puede copiar a cualquier app de Runik (cómo, al principio del archivo).
- `node pruebas/tecnicas.js`: recorre las 91 técnicas cuadro por cuadro y comprueba textos, articulaciones y agarres.
- `pruebas/ver.js`: dibuja en la PC las técnicas que se le pidan, para mirarlas (necesita playwright).

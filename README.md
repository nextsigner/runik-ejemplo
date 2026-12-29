# Judo, por cinturones

App QML para [Runik](https://github.com/nextsigner/runik) que explica las técnicas, los saludos, las posturas y las caídas del
judo, separadas por color de cinturón. Cada técnica tiene **tres dibujos** (kuzushi, tsukuri y kake) y una explicación
**leída en voz alta**.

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

- Al elegir una técnica, la voz explica todo y el dibujo acompaña. **Detener** la corta.
- **1, 2 y 3**, o deslizar el dedo sobre el dibujo: esa fase sola, con su explicación.
- **Anterior** y **Siguiente**: otra técnica del mismo cinturón. **Voz**: lenta, normal o rápida.
- Con teclado: izquierda y derecha cambian de fase, arriba y abajo de técnica, espacio escucha o detiene, Escape vuelve.
- En los dibujos, tori va de azul y uke de blanco. Flecha amarilla: la fuerza de las manos o del cuerpo. Flecha roja: la pierna,
  el movimiento o la caída. Círculo rojo: dónde se hace contacto.
- En los saludos, posturas y caídas las tres partes son pasos, y en el suelo son entrada, posición y control.

## Archivos

- `tecnicas.js`: los cinturones, los textos y cómo se pronuncian los nombres japoneses.
- `poses.js`: la posición de los cuerpos en cada dibujo. No hay fotos ni imágenes de terceros: todo se dibuja en el momento.
- `figura.js`: el motor que dibuja las figuras y el movimiento de una fase a la otra.
- **Profundidad**: qué brazo, pierna, torso o cabeza va adelante se elige por técnica y por fase en `CAPAS`, al final de
  `poses.js`. Los órdenes posibles están explicados en `ORDEN`, al principio de `figura.js`.
- `Judo.qml`: las pantallas y la voz (Qt TextToSpeech). `main.qml` la carga y, si falla, muestra el error.
- `node pruebas/tecnicas.js`: comprueba que no falte ningún texto ni dibujo.
- `python3 pruebas/hoja.py ogoshi uchimata`: arma una hoja con esos dibujos en `/tmp/hoja.png` (necesita Chrome). Con `todas`, todos.

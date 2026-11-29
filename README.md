# Cielo Astrológico 3D

App en QtQuick3D para [Runik](https://github.com/nextsigner/runik): cargás una fecha, hora, GMT y lugar, y te parás en ese punto de la Tierra a contemplar el cielo con las posiciones astrológicas de ese momento, calculadas con Swiss Ephemeris (el `Swe` que trae Runik).

## Qué se ve
- **Banda zodiacal** de 20° de ancho (±10° alrededor de la eclíptica), con los 12 signos coloreados por elemento (fuego, tierra, aire, agua).
- **Ángulos**: Ascendente, Descendente, Medio Cielo y Fondo del Cielo, con líneas y etiquetas destacadas.
- **Las 12 casas**: una línea en cada cúspide y una etiqueta con signo y grado.
- **Cuerpos**: Sol, Luna, Mercurio a Plutón, Nodo Norte, Nodo Sur, Quirón y Lilith, con etiquetas de signo, grado, minutos, casa y ℞ si está retrógrado.
- **Suelo plano semitransparente**: deja ver lo que está debajo del horizonte. El color del cielo cambia según la altura del Sol (día, crepúsculo o noche).

## Cómo se usa
- **✎ Datos**: fecha, hora, GMT (acepta fracciones, por ejemplo 5.5), lugar y sistema de casas. **Buscar** encuentra la ciudad y completa la latitud, la longitud y la altitud (usa la geocodificación gratuita de Open-Meteo y necesita internet). También se pueden cargar a mano.
- Arrastrá con el dedo para mirar alrededor y pellizcá (o usá ＋ / －) para el zoom.
- Tocá una etiqueta, o un botón de la barra de abajo (ASC, MC, DSC, FC o un cuerpo), para girar la mirada hacia ese punto.
- **☰ Lista**: muestra todas las posiciones en una tabla.

## Notas
- Las casas se calculan con `swe.getHousesPos` y los cuerpos con `swe.getBodiePosJson` (topocéntricos), igual que en zoolandv2. El tiempo sidéreo se toma del MC que devuelve Swiss Ephemeris, así el ASC queda exactamente sobre el horizonte Este.
- Hoy `getBodiePosJson` devuelve solo la longitud eclíptica, así que los cuerpos se dibujan sobre la línea central de la banda. Si en Runik se agrega `obj["lat"] = results[1];`, la app usa esa latitud sola y los cuerpos se ubican en su altura real dentro de la banda.

El sistema solar 3D anterior quedó guardado en la rama `sistema-solar`.

## Cómo correrla
En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.

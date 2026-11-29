# Zool 3D (Qt 6) para Runik

Adaptación a **Qt 6 / QtQuick3D** de la rueda zodiacal 3D de [nextsigner/zool3d](https://github.com/nextsigner/zool3d) (hecha para Qt 5.14.2), para que corra en [Runik](https://github.com/nextsigner/runik).

## Qué se tomó de zool3d
- **Banda de signos**: 12 sólidos curvos de 30° (uno por signo) generados con `ProceduralMesh` en `ArcosZodiaco.qml`, con los colores de zool3d (fuego rojo, tierra `#FBE103`, aire `#09F4E2`, agua `#1976D2`), los glifos de los signos y las marcas de los 360 grados en una sola malla. Si el módulo `QtQuick3D.Helpers` no estuviera disponible, se usan bloques de 5° como respaldo.
- **Casas**: ejes verdes desde el centro y número de casa al final. Los ejes de la casa donde está el cuerpo elegido se ponen en rojo.
- **Cuerpos**: planetas como esferas con las texturas de zool3d (Saturno y Urano con anillo), ubicados en carriles fijos y alturas por grupo (personales, sociales, transpersonales). Nodos, Quirón, Selena, Lilith y asteroides van como cubos con su glifo.
- **La Tierra** girando en el centro, **4 luces direccionales**, el **grado elegido parpadeando** (blanco, rojo, amarillo) y el puntero **"Sen"** apuntando al grado.
- **Cámara Giro** (como `cameraGiro`): se ubica detrás del centro y mira hacia el cuerpo elegido. Además hay vista **Frente**, **Cuerpo** (cerca del elegido) y **Libre** (arrastrar para girar, pellizcar para zoom).
- Al cargar una carta, la rueda gira hasta dejar el Ascendente a la izquierda.

## Estado
✅ **Probado y funcionando** en Runik v1.11.24.0 (Qt 6.11.0, Android) el 29/11/2026. Esta versión quedó marcada con la etiqueta `zool3d-qt6-v1` y guardada en la rama `zool3d-qt6`.

## Estructura
- `main.qml`: lanzador mínimo (solo QtQuick). Carga `Carta.qml` y, si falla, muestra el error de QML en pantalla para copiarlo, en vez de que Runik se cierre.
- `Carta.qml`: la rueda zodiacal 3D, el formulario de datos y los pedidos a Swiss Ephemeris.
- `ArcosZodiaco.qml`: los 12 arcos de signos y las marcas de grados con `ProceduralMesh` (si falta `QtQuick3D.Helpers`, se usan bloques de respaldo).
- `imgs/`: texturas y glifos tomados de zool3d.

## Datos: como zoolandv2
`getSweJson()` pide a `swe.getHousesPos(...)` y `swe.getBodiePosJson(...)` con los mismos índices de cuerpos que zoolandv2 (`aIndexSweBodies`) y arma el mismo JSON: `ph` (casas), `pc.cN` (cuerpos, con `ih`) y `params`. El Nodo Sur se calcula opuesto al Norte. Con **✎ Datos** se cambian la fecha, la hora, el GMT, el lugar (con búsqueda de latitud, longitud y altitud) y el sistema de casas.

## Cómo correrla
En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.

Versiones anteriores: el sistema solar está en la rama `sistema-solar`.

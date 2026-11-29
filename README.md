# Sistema Solar 3D

Sistema solar animado en QtQuick3D para correr en [Runik](https://github.com/nextsigner/runik). Pensado para verse en pantalla grande.

## Cómo se usa
- Tocá un cuerpo en la escena 3D, o su botón en la barra de abajo, y la cámara viaja hasta él.
- **Modos de vista** (a la derecha):
  - **Seguir**: la cámara acompaña al cuerpo desde el lado iluminado. En la vista general gira lentamente.
  - **Manual**: arrastrá con el dedo para girar alrededor del cuerpo y pellizcá para acercar o alejar. Si arrastrás en cualquier modo, pasa solo a Manual.
  - **Desde arriba** y **De costado**: vistas fijas desde arriba o desde el plano de las órbitas.
  - Botones **＋ / －** para el zoom.
- Cada cuerpo tiene una ficha con sus datos y un dato curioso. Incluye a **Plutón** (planeta enano), con su órbita inclinada 17°.
- **Recorrido**: visita todos los cuerpos solos, uno cada 12 segundos.
- **Pausa** y **Velocidad** (x0,5 a x8) controlan la animación.
- En la PC: flechas para cambiar de cuerpo, rueda del mouse o +/- para el zoom, espacio para pausar y Esc para volver.

Tamaños y distancias no están a escala real. Las velocidades orbitales sí respetan la proporción entre planetas.

## Créditos
Texturas: [Solar System Scope](https://www.solarsystemscope.com/textures) (CC BY 4.0). La textura de Plutón es propia y estilizada. Más detalles en `texturas/LICENCIA.txt`.

## Cómo correrla
En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.

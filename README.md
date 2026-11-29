# Carta Natal 3D

Una carta astral recreada en 3D para [Runik](https://github.com/nextsigner/runik), orientada como se ve desde el lugar elegido. Cargás fecha, hora, GMT y lugar, y la escena se arma con las posiciones calculadas por Swiss Ephemeris (el `Swe` que trae Runik).

## Qué se ve
- **Plano del horizonte (topocéntrico)**: suelo semitransparente con las direcciones N, E, S y O. Deja ver lo que está debajo del horizonte.
- **Anillo zodiacal**: un cilindro hueco y sólido de 12 sectores de 30°, que sigue la eclíptica tal como está inclinada en ese lugar y momento.
  - Fuego en rojo, Tierra en amarillo, Aire en cian y Agua en azul.
  - Mide 20° de ancho.
  - Su radio interior es mayor que la distancia a la que se dibujan los cuerpos, así no los tapa.
- **Cuerpos**: Sol, Luna, Mercurio a Plutón, Nodos, Quirón y Lilith, sin escala de tamaño ni de distancia, como en una carta.
  - Los que están muy juntos se dibujan en carriles más adentro.
  - Cada uno tiene una línea hacia su grado exacto en el anillo.
- **Ángulos**: ASC, DSC, MC y FC atraviesan el anillo y terminan en una flecha.
- **Casas**: ejes de cúspide sobre el plano de la eclíptica, con su número.
- **Etiquetas** con signo, grado, minutos, casa y ℞.
- **Muñeco observador** parado en el lugar. Al comienzo mira al Este. Cuando elegís un cuerpo o un ángulo, gira la cabeza y el cuerpo hacia él y lo señala con el brazo.
- **Flecha aérea con cartel**: indica desde dónde se está observando.

## Vistas
- **🌐 General**: arrastrá para girar alrededor de la escena y pellizcá para acercar o alejar.
- **🧍 Detrás**: la cámara va detrás del muñeco, mirando lo mismo que él.
- **👁 Sus ojos**: ves lo que ve el muñeco.

En las vistas Detrás y Sus ojos, arrastrar con el dedo mueve la mirada del muñeco.

## Datos
- **✎ Datos**: fecha, hora, GMT (acepta fracciones), lugar con **Buscar** (geocodificación de Open-Meteo, que completa latitud, longitud y altitud) y sistema de casas.
- **☰ Lista**: todas las posiciones en una tabla.

Si `getBodiePosJson` de Runik devuelve `lat` (latitud eclíptica), la app la usa automáticamente.

El sistema solar 3D anterior quedó en la rama `sistema-solar`.

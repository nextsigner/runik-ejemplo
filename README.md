# runik-ejemplo

App de ejemplo en QML para correr en [Runik](https://github.com/nextsigner/runik).

## Qué hace
- Muestra un saludo, la fecha y la hora en vivo, y la plataforma.
- Tiene un contador táctil que se guarda entre ejecuciones (mantené apretado para ponerlo en cero).
- Lista la posición actual de los planetas (Sol a Plutón) en Buenos Aires con el motor Swiss Ephemeris que trae Runik (`import swe 1.0`), y marca los retrógrados con ℞.

## Cómo correrla
1. Subí `main.qml` a la raíz de la rama `main` de un repo público, por ejemplo `nextsigner/runik-ejemplo`.
2. En Runik, ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.

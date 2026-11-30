# Prueba de TalkBack para Runik

App QML (Qt 6) para comprobar qué componentes detecta **TalkBack** de Android cuando corren dentro de [Runik](https://github.com/nextsigner/runik).

Cada componente tiene un número, para poder anotar fácilmente qué anda y qué no ("el 5 no se lee", "el 7 no cambia al deslizar", etc.).

## Componentes

**Hechos a mano, solo con QtQuick** (`Accesibilidad.qml`):

| N° | Componente | Qué se prueba |
|----|------------|---------------|
| 1 | Título | Texto con `Accessible.name` propio |
| 2 | Texto común | Texto **sin** propiedades de accesibilidad: ¿lo lee igual? |
| 3 | Último aviso | Muestra lo último que pasó y el contador |
| 4 | Botón "Sumar uno" | `Rectangle` + `MouseArea` con `Accessible.role: Button` y `onPressAction` |
| 5 | Botón sin accesibilidad | El mismo botón **sin** nada de `Accessible`, para comparar con el 4 |
| 6 | Interruptor "Luz" | Rol `CheckBox`, con `checkable` y `checked` |
| 7 | Volumen | Rol `Slider`, con `onIncreaseAction` / `onDecreaseAction` (deslizar arriba/abajo con un dedo) |
| 8 | Color preferido | Grupo de 3 opciones con rol `RadioButton` |
| 9 | Sol amarillo | Imagen con rol `Graphic` y descripción. Al lado hay un "adorno" con `Accessible.ignored` que **no** se debería leer |
| 10 | Tu nombre + "Saludar" | `TextInput` con rol `EditableText` |

**Controles estándar de Qt Quick Controls** (`ControlesQt.qml`, se carga aparte; si el módulo falta, el resto sigue andando):

11 Button · 12 CheckBox · 13 Switch · 14 Slider · 15 RadioButton · 16 TextField · 17 ComboBox · 18 SpinBox

Además hay botones **Ir al final**, **Ir al principio** y **Restablecer todo**.

## Avisos hablados
Cada vez que se activa algo, la app lo muestra en el recuadro 3 y además intenta que TalkBack lo diga en voz alta con `Accessible.announce()` (disponible desde Qt 6.8). Si no se oye el aviso pero el recuadro 3 cambia, la acción sí llegó a la app.

## Cómo probar
1. En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.
2. Activá TalkBack (Ajustes → Accesibilidad → TalkBack).
3. Deslizá un dedo a la derecha/izquierda para pasar de un elemento a otro y tocá dos veces para activar.
4. Fijate, para cada número: ¿TalkBack lo enfoca? ¿Lee bien el nombre y el tipo (botón, casilla, etc.)? ¿Se activa con doble toque? ¿Se dice el aviso?
5. Probá también si la pantalla se desplaza sola al pasar a elementos que están más abajo. Si no, usá **Ir al final** o el desplazamiento con dos dedos.

## Estructura
- `main.qml`: lanzador mínimo. Carga `Accesibilidad.qml` y, si falla, muestra el error de QML en pantalla para copiarlo, en vez de que Runik se cierre. El botoncito **log** muestra el registro de mensajes.
- `Accesibilidad.qml`: componentes 1 a 10 y la pantalla completa.
- `ControlesQt.qml`: componentes 11 a 18.

La app anterior (Cámara frontal) quedó en el historial de este repositorio.

# runik-ejemplo · Chat JSON

App QML para [Runik](https://github.com/nextsigner/runik) que se conecta a un
servidor [jsonwss](https://github.com/nextsigner/jsonwss). Cada JSON que manda
cualquier cliente rebota a todos los de la misma sala, como un chat de JSON.

**Requiere Runik compilado con QtWebSockets** (`QT += websockets`, ver
`WEBSOCKETS.md` en el repo de Runik). Con un APK viejo, la app muestra el error
`module "QtWebSockets" is not installed` en vez de cerrarse.

## Cómo probar

1. En el servidor: `python3 jsonwss.py` (puerto 8765 por defecto).
2. En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.
3. En **Ajustes** poné `ws://192.168.1.12:8765/general` (ya viene cargada) y tu nombre, y tocá **Conectar**.
4. Abrí la misma app en otra ventana de Runik (**Otra ventana**), en otro
   celular o en la PC, con otro nombre: lo que escribe uno aparece en todos.

La dirección y el nombre quedan guardados; la próxima vez se conecta sola.

## Uso

- Letra grande, en negrita, blanco sobre negro. Para agrandar o achicar todo,
  cambiar `property real escala: 1.9` al principio de `ChatJson.qml`.

- **Chat**: lo que escribís se manda como
  `{"tipo":"chat","de":"Ricardo","texto":"hola","app":"runik-ejemplo","_id_cliente":3}`.
- **JSON**: tocá el botón **Chat** para pasar a modo **JSON** y lo que escribas
  se manda tal cual (tiene que ser JSON válido). Sirve para probar los mensajes
  que después van a usar otras apps.
- Tocar un mensaje muestra el JSON completo que llegó.
- Los mensajes de otras apps (sin `texto`) se muestran como JSON.
- Los mensajes nuevos aparecen **arriba**, junto a la caja de escribir, para que
  el teclado no los tape.
- Con TalkBack, los mensajes que llegan se anuncian en voz alta.
- Cambiando la sala en la dirección (`/general`, `/zool`, …) cada grupo de apps
  queda separado.

## Estructura

- `main.qml`: lanzador mínimo. Carga `ChatJson.qml` y, si falla, muestra el
  error de QML en pantalla para copiarlo.
- `ChatJson.qml`: la app de chat.

La app anterior (prueba de accesibilidad) quedó en el historial de este repositorio.

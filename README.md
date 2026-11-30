# Cámara frontal para Runik

App QML (Qt 6.11.0) que muestra a pantalla completa la **cámara frontal** del teléfono, la que te mira, para correr en [Runik](https://github.com/nextsigner/runik).

## Qué hace
- Busca la cámara con posición `CameraDevice.FrontFace` y la muestra con `Camera` + `CaptureSession` + `VideoOutput` (QtMultimedia).
- La imagen se ve **en espejo** (como cuando te mirás en un espejo). Con el botón **Espejo** se puede desactivar.
- Botón para pasar a la **cámara trasera** y volver.
- **Visor flotante**: se arrastra con el dedo, se agranda o achica pellizcando, con la esquina o con los botones **Agrandar** / **Achicar**. Forma rectangular o **redonda**. Doble toque: pantalla completa.
- **Sobre otras apps**: pasa a la ventanita de *Imagen en imagen* de Android (requiere Runik con el objeto `ventana`). Con el visor flotante, al tocar Inicio pasa sola. Sirve para aparecer en las grabaciones de pantalla.
- Pide el **permiso de cámara** de Android con `CameraPermission` (QtCore). Si Runik no lo tiene, avisa cómo activarlo.

## Estructura
- `main.qml`: lanzador mínimo (solo QtQuick). Carga `Camara.qml` y, si falla, muestra el error de QML en pantalla para copiarlo, en vez de que Runik se cierre.
- `Camara.qml`: la vista de la cámara y los botones.
- `Mascara.qml`: recorte redondo del visor (QtQuick.Effects). Si falta el módulo, el visor queda rectangular.
- `Permiso.qml`: pedido del permiso de cámara. Va aparte para que, si falta el módulo QtCore, la cámara se intente abrir igual.

## Cómo correrla
En Runik ingresá `https://github.com/nextsigner/runik-ejemplo` y tocá **Actualizar**.

La app anterior (Zool 3D) quedó guardada en el repositorio [nextsigner/zoolar](https://github.com/nextsigner/zoolar).

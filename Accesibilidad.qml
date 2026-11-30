import QtQuick

// Prueba de accesibilidad para Runik.
//
// MODO EXPLORACIÓN (hecho por la app, sin TalkBack):
//   Al apoyar y arrastrar un dedo, o al pasar el puntero del mouse, la app
//   dice en voz alta qué hay debajo y de qué tipo es ("Botón, Sumar uno").
//   Doble toque (o doble clic) activa el elemento.
//   La voz es accesibilidad.decir() de Runik (TextToSpeech de Android).
//
// Con TalkBack prendido, el modo exploración arranca apagado: TalkBack ya
// hace lo mismo con su propia exploración táctil.
//
// Para que el explorador encuentre un elemento, el elemento tiene que tener
//   property string voz: "Tipo, nombre, estado"
// y si se puede activar:
//   function activar() { ... }
// Un Text sin "voz" se lee igual, como "Texto: ...".

Item {
    id: r
    anchors.fill: parent

    property real fs: 16
    property int cuenta: 0
    property bool luz: false
    property int volumen: 5
    property int opcion: 0
    property string ultimo: "Todavía no activaste nada"
    property var opciones: ["Rojo", "Verde", "Azul"]

    readonly property bool hayRunik: typeof accesibilidad !== "undefined"
    readonly property bool hayTalkback: hayRunik && accesibilidad.talkback
    readonly property bool hayVoz: hayRunik && typeof accesibilidad.decir === "function"
    property bool explorar: !hayTalkback
    property string dicho: ""

    readonly property color cFondo: "#f5f5f0"
    readonly property color cTexto: "#1a1a1a"
    readonly property color cSuave: "#555555"
    readonly property color cAzul: "#1e4fd8"
    readonly property color cBorde: "#9aa0aa"

    // ---------- Voz ----------

    // Habla por el mejor medio disponible
    function hablar(t) {
        dicho = t
        console.log("Voz: " + t)
        if (hayTalkback) { accesibilidad.anunciar(t); return }   // TalkBack lo lee
        if (hayVoz) { accesibilidad.decir(t); return }            // voz propia de Runik
        try { Accessible.announce(t) } catch (e) {}               // Qt 6.8+ (solo con lector de pantalla)
    }

    // Aviso de una acción: se muestra en el recuadro 3 y se dice
    function avisar(t) {
        ultimo = t
        hablar(t)
    }

    // ---------- Explorador ----------

    function tieneVoz(it) { return typeof it.voz === "string" && it.voz !== "" }
    function esTexto(it) { return typeof it.text === "string" && it.text !== "" && typeof it.wrapMode !== "undefined" }

    // Elemento que está debajo del punto (x, y) de r
    function itemEn(x, y) {
        let it = flick.contentItem
        let p = it.mapFromItem(r, x, y)
        let conVoz = null, texto = null
        while (it) {
            if (tieneVoz(it)) conVoz = it
            else if (!conVoz && esTexto(it)) texto = it
            let c = it.childAt(p.x, p.y)
            if (!c) break
            p = c.mapFromItem(it, p.x, p.y)
            it = c
        }
        return conVoz ? conVoz : texto
    }

    function describir(it) {
        if (!it) return ""
        if (tieneVoz(it)) return it.voz
        return "Texto: " + it.text
    }

    function activarItem(it) {
        if (!it) { hablar("Acá no hay nada"); return }
        if (typeof it.activar === "function") it.activar()
        else hablar(describir(it) + ". No se puede activar")
    }

    function cambiarVolumen(d) {
        let v = Math.max(0, Math.min(10, volumen + d))
        if (v === volumen) { avisar(v === 0 ? "El volumen ya está al mínimo" : "El volumen ya está al máximo"); return }
        volumen = v
        avisar("Volumen " + v + " de 10")
    }

    function restablecer() {
        cuenta = 0; luz = false; volumen = 5; opcion = 0
        nombre.text = ""
        if (controles.item) controles.item.restablecer()
        avisar("Todo volvió a como estaba al principio")
    }

    Rectangle { anchors.fill: parent; color: r.cFondo }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.implicitHeight + r.SafeArea.margins.top + r.SafeArea.margins.bottom + r.fs * 6
        clip: true
        interactive: !r.explorar
        onContentYChanged: explorador.marcar()

        Column {
            id: col
            x: r.fs
            y: r.SafeArea.margins.top + r.fs
            width: flick.width - r.fs * 2
            spacing: r.fs * 0.9

            // 1. Título
            Text {
                property string voz: "Título: Prueba de accesibilidad"
                width: col.width
                wrapMode: Text.WordWrap
                text: "Prueba de accesibilidad"
                color: r.cTexto
                font.pixelSize: r.fs * 1.6
                font.bold: true
                Accessible.role: Accessible.StaticText
                Accessible.name: "Prueba de accesibilidad. Título"
            }

            // Interruptor del modo exploración
            BotonA {
                fs: r.fs
                width: col.width
                texto: r.explorar ? "Modo exploración: activado" : "Modo exploración: desactivado"
                ayuda: "Con el modo exploración, la app dice qué hay debajo del dedo o del mouse"
                color: r.explorar ? "#1f7a45" : "#6b6b6b"
                onActivado: {
                    r.explorar = !r.explorar
                    r.avisar(r.explorar ? "Modo exploración activado. Pasá un dedo por la pantalla para escuchar qué hay. Tocá dos veces para activar."
                                        : "Modo exploración desactivado. Los toques vuelven a funcionar normalmente.")
                }
            }

            // 2. Texto común, SIN propiedades de accesibilidad ni voz
            Text {
                width: col.width
                wrapMode: Text.WordWrap
                text: "2. Con el modo exploración, apoyá un dedo y arrastralo por la pantalla, o pasá el mouse: se dice qué hay debajo. Tocá dos veces sobre un elemento para activarlo. Para bajar, dejá el dedo en el borde de abajo de la pantalla; para subir, en el borde de arriba."
                color: r.cTexto
                font.pixelSize: r.fs * 0.9
            }

            Text {
                visible: !r.hayVoz
                width: col.width
                wrapMode: Text.WordWrap
                text: "Esta versión de Runik no tiene voz propia (accesibilidad.decir). Actualizá Runik para escuchar el modo exploración; mientras tanto, lo que se diría aparece abajo."
                color: "#b00020"
                font.pixelSize: r.fs * 0.85
            }

            BotonA {
                fs: r.fs
                texto: "Ir al final"
                ayuda: "Mueve la pantalla hasta abajo"
                onActivado: { flick.contentY = Math.max(0, flick.contentHeight - flick.height); r.avisar("Bajaste al final de la pantalla") }
            }

            // 3. Estado: muestra lo último que pasó
            Rectangle {
                property string voz: "Recuadro de estado. Último aviso: " + r.ultimo + ". Contador: " + r.cuenta
                width: col.width
                height: txtEstado.implicitHeight + r.fs * 1.2
                radius: r.fs * 0.4
                color: "#e6ecff"
                border.color: r.cAzul
                Text {
                    id: txtEstado
                    x: r.fs * 0.6; y: r.fs * 0.6
                    width: parent.width - r.fs * 1.2
                    wrapMode: Text.WordWrap
                    text: "3. Último aviso: " + r.ultimo + "\nContador: " + r.cuenta
                    color: r.cTexto
                    font.pixelSize: r.fs * 0.9
                    Accessible.role: Accessible.StaticText
                    Accessible.name: "Último aviso: " + r.ultimo + ". Contador: " + r.cuenta
                }
            }

            Titulo { fs: r.fs; width: col.width; texto: "Componentes hechos a mano (solo QtQuick)" }

            // 4. Botón propio CON accesibilidad
            BotonA {
                fs: r.fs
                texto: "4. Sumar uno"
                ayuda: "Suma uno al contador"
                onActivado: { r.cuenta++; r.avisar("Contador en " + r.cuenta) }
            }

            // 5. Botón propio SIN accesibilidad ni voz (control para comparar)
            Rectangle {
                width: Math.max(t5.implicitWidth + r.fs * 2, r.fs * 8)
                height: r.fs * 3.4
                radius: r.fs * 0.5
                color: ma5.pressed ? "#7a7a7a" : "#8f8f8f"
                Text {
                    id: t5
                    anchors.centerIn: parent
                    text: "5. Botón sin accesibilidad"
                    color: "white"
                    font.pixelSize: r.fs
                }
                MouseArea {
                    id: ma5
                    anchors.fill: parent
                    onClicked: { r.cuenta++; r.avisar("Se activó el botón 5, sin accesibilidad. Contador en " + r.cuenta) }
                }
            }

            // 6. Interruptor propio (casilla)
            Rectangle {
                id: interruptor
                property string voz: "Interruptor, Luz, " + (r.luz ? "encendida" : "apagada")
                function activar() { r.luz = !r.luz; r.avisar(r.luz ? "Luz encendida" : "Luz apagada") }
                width: col.width
                height: r.fs * 3.4
                radius: r.fs * 0.5
                color: "white"
                border.color: r.cBorde
                Text {
                    anchors.left: parent.left; anchors.leftMargin: r.fs
                    anchors.verticalCenter: parent.verticalCenter
                    text: "6. Luz"
                    color: r.cTexto
                    font.pixelSize: r.fs
                    Accessible.ignored: true
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: r.fs
                    anchors.verticalCenter: parent.verticalCenter
                    width: r.fs * 3; height: r.fs * 1.6; radius: height / 2
                    color: r.luz ? "#1f9d55" : "#b0b0b0"
                    Accessible.ignored: true
                    Rectangle {
                        width: parent.height - 6; height: width; radius: width / 2
                        y: 3; x: r.luz ? parent.width - width - 3 : 3
                        color: "white"
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: interruptor.activar() }
                Accessible.role: Accessible.CheckBox
                Accessible.name: "Luz"
                Accessible.description: "Interruptor. Tocá dos veces para encender o apagar"
                Accessible.checkable: true
                Accessible.checked: r.luz
                Accessible.focusable: true
                Accessible.onPressAction: interruptor.activar()
                Accessible.onToggleAction: interruptor.activar()
            }

            // 7. Control deslizante propio
            Rectangle {
                id: barra
                property string voz: "Control deslizante, Volumen " + r.volumen + " de 10. Tocá dos veces para subirlo"
                function activar() {
                    if (r.volumen >= 10) { r.volumen = 0; r.avisar("Volumen 0 de 10") }
                    else r.cambiarVolumen(1)
                }
                width: col.width
                height: r.fs * 4.2
                radius: r.fs * 0.5
                color: "white"
                border.color: r.cBorde
                Text {
                    x: r.fs; y: r.fs * 0.4
                    text: "7. Volumen: " + r.volumen
                    color: r.cTexto
                    font.pixelSize: r.fs * 0.9
                    Accessible.ignored: true
                }
                Rectangle {
                    id: riel
                    x: r.fs; width: parent.width - r.fs * 2
                    y: parent.height - r.fs * 1.5
                    height: r.fs * 0.35; radius: height / 2
                    color: "#c8c8c8"
                    Accessible.ignored: true
                    Rectangle { width: parent.width * r.volumen / 10; height: parent.height; radius: parent.radius; color: r.cAzul }
                    Rectangle {
                        width: r.fs * 1.3; height: width; radius: width / 2
                        x: parent.width * r.volumen / 10 - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        color: r.cAzul
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    function poner(mx) {
                        let v = Math.round(Math.max(0, Math.min(1, (mx - riel.x) / riel.width)) * 10)
                        if (v !== r.volumen) { r.volumen = v; r.ultimo = "Volumen " + v + " de 10" }
                    }
                    onPressed: (m) => poner(m.x)
                    onPositionChanged: (m) => poner(m.x)
                    onReleased: r.avisar("Volumen " + r.volumen + " de 10")
                }
                Accessible.role: Accessible.Slider
                Accessible.name: "Volumen " + r.volumen + " de 10"
                Accessible.description: "Control deslizante. Deslizá hacia arriba o hacia abajo con un dedo para cambiarlo"
                Accessible.focusable: true
                Accessible.onIncreaseAction: r.cambiarVolumen(1)
                Accessible.onDecreaseAction: r.cambiarVolumen(-1)
            }
            Row {
                spacing: r.fs * 0.6
                BotonA { fs: r.fs; texto: "Bajar volumen"; onActivado: r.cambiarVolumen(-1) }
                BotonA { fs: r.fs; texto: "Subir volumen"; onActivado: r.cambiarVolumen(1) }
            }

            // 8. Botones de opción propios (grupo de radio)
            Text {
                text: "8. Color preferido"
                color: r.cTexto
                font.pixelSize: r.fs * 0.9
            }
            Repeater {
                model: r.opciones
                delegate: Rectangle {
                    id: op
                    required property int index
                    required property string modelData
                    property string voz: "Opción " + (index + 1) + " de " + r.opciones.length + ", " + modelData + (r.opcion === index ? ", elegida" : ", sin elegir")
                    function activar() { r.opcion = index; r.avisar("Elegiste " + modelData) }
                    width: col.width
                    height: r.fs * 3
                    radius: r.fs * 0.5
                    color: "white"
                    border.color: r.opcion === index ? r.cAzul : r.cBorde
                    border.width: r.opcion === index ? 3 : 1
                    Rectangle {
                        anchors.left: parent.left; anchors.leftMargin: r.fs
                        anchors.verticalCenter: parent.verticalCenter
                        width: r.fs * 1.2; height: width; radius: width / 2
                        border.color: r.cAzul; border.width: 2
                        color: "white"
                        Accessible.ignored: true
                        Rectangle { anchors.centerIn: parent; width: parent.width * 0.5; height: width; radius: width / 2; color: r.cAzul; visible: r.opcion === op.index }
                    }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: r.fs * 3
                        anchors.verticalCenter: parent.verticalCenter
                        text: op.modelData
                        color: r.cTexto
                        font.pixelSize: r.fs
                        Accessible.ignored: true
                    }
                    MouseArea { anchors.fill: parent; onClicked: op.activar() }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: op.modelData
                    Accessible.description: "Opción " + (op.index + 1) + " de " + r.opciones.length
                    Accessible.checkable: true
                    Accessible.checked: r.opcion === op.index
                    Accessible.focusable: true
                    Accessible.onPressAction: op.activar()
                }
            }

            // 9. Imagen con descripción y adorno ignorado
            Row {
                spacing: r.fs
                Rectangle {
                    property string voz: "Imagen: dibujo de un sol amarillo"
                    width: r.fs * 3.4; height: width; radius: width / 2
                    color: "#ffcc22"
                    border.color: "#e09a00"; border.width: 3
                    Accessible.role: Accessible.Graphic
                    Accessible.name: "9. Dibujo de un sol amarillo"
                }
                // Este cuadrado es solo adorno: no se debería leer
                Rectangle {
                    width: r.fs * 3.4; height: width
                    color: "#d0d6e0"
                    Accessible.ignored: true
                    Text { anchors.centerIn: parent; text: "adorno"; color: r.cSuave; font.pixelSize: r.fs * 0.7; Accessible.ignored: true }
                }
            }

            // 10. Campo de texto
            Text {
                text: "10. Tu nombre"
                color: r.cTexto
                font.pixelSize: r.fs * 0.9
                Accessible.ignored: true
            }
            Rectangle {
                id: cajaNombre
                property string voz: "Campo de texto, Tu nombre, " + (nombre.text === "" ? "vacío" : nombre.text) + ". Tocá dos veces para escribir"
                function activar() { nombre.forceActiveFocus(); Qt.inputMethod.show(); r.hablar("Escribiendo en Tu nombre") }
                width: col.width
                height: r.fs * 3
                radius: r.fs * 0.4
                color: "white"
                border.color: nombre.activeFocus ? r.cAzul : r.cBorde
                border.width: nombre.activeFocus ? 2 : 1
                TextInput {
                    id: nombre
                    anchors.fill: parent
                    anchors.leftMargin: r.fs * 0.6
                    anchors.rightMargin: r.fs * 0.6
                    verticalAlignment: TextInput.AlignVCenter
                    color: r.cTexto
                    font.pixelSize: r.fs
                    clip: true
                    Accessible.role: Accessible.EditableText
                    Accessible.name: "Tu nombre"
                    Accessible.description: "Campo de texto. Tocá dos veces para escribir"
                    Accessible.onPressAction: { nombre.forceActiveFocus(); Qt.inputMethod.show() }
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: r.fs * 0.6
                    anchors.verticalCenter: parent.verticalCenter
                    visible: nombre.text === "" && !nombre.activeFocus
                    text: "Escribí tu nombre"
                    color: "#999999"
                    font.pixelSize: r.fs
                    Accessible.ignored: true
                }
            }
            BotonA {
                fs: r.fs
                texto: "Saludar"
                ayuda: "Dice un saludo con el nombre escrito"
                onActivado: {
                    nombre.focus = false
                    Qt.inputMethod.hide()
                    r.avisar(nombre.text.trim() === "" ? "Primero escribí tu nombre en el campo 10" : "Hola, " + nombre.text.trim())
                }
            }

            Titulo { fs: r.fs; width: col.width; texto: "Controles de Qt Quick Controls" }

            // 11 a 18: controles estándar (archivo aparte)
            Loader {
                id: controles
                width: col.width
                height: item ? item.implicitHeight : 0
                source: "ControlesQt.qml"
                onLoaded: {
                    item.fs = Qt.binding(function() { return r.fs })
                    item.aviso.connect(r.avisar)
                }
            }
            Text {
                id: errorTxt
                visible: controles.status === Loader.Error
                width: col.width
                wrapMode: Text.WordWrap
                text: "No se pudo cargar QtQuick.Controls, así que los controles 11 a 18 no están disponibles. Tocá el botón log para ver el error."
                color: "#b00020"
                font.pixelSize: r.fs * 0.85
            }

            Titulo { fs: r.fs; width: col.width; texto: "Fin" }

            BotonA {
                fs: r.fs
                texto: "Restablecer todo"
                ayuda: "Vuelve todos los controles a su valor inicial"
                onActivado: r.restablecer()
            }
            BotonA {
                fs: r.fs
                texto: "Ir al principio"
                ayuda: "Mueve la pantalla hasta arriba"
                onActivado: { flick.contentY = 0; r.avisar("Volviste al principio de la pantalla") }
            }
        }
    }

    // ---------- Capa del modo exploración ----------
    // Tapa toda la pantalla mientras el modo está activo: los toques no
    // activan nada, solo hacen hablar. Doble toque activa.
    MouseArea {
        id: explorador
        anchors.fill: parent
        z: 50
        enabled: r.explorar
        visible: r.explorar
        hoverEnabled: true
        property var actual: null   // elemento bajo el dedo / puntero
        property var foco: null     // último elemento que se dijo
        property real px: 0
        property real py: 0

        function tocar(mx, my) {
            px = mx; py = my
            let it = r.itemEn(mx, my)
            if (it === actual) return
            actual = it
            if (it) { foco = it; r.hablar(r.describir(it)) }
            marcar()
        }
        function marcar() {
            if (!foco || !r.explorar) { marco.visible = false; return }
            let p = foco.mapToItem(r, 0, 0)
            marco.x = p.x - 4; marco.y = p.y - 4
            marco.width = foco.width + 8; marco.height = foco.height + 8
            marco.visible = true
        }

        onPressed: (m) => { actual = null; tocar(m.x, m.y) }   // cada toque nuevo vuelve a leer
        onPositionChanged: (m) => tocar(m.x, m.y)
        onExited: actual = null
        onDoubleClicked: (m) => {
            let it = r.itemEn(m.x, m.y)
            r.activarItem(it ? it : foco)   // en un lugar vacío: activa el último que se dijo
        }
        onEnabledChanged: marcar()

        // Dejar el dedo cerca del borde de arriba o de abajo desplaza la pantalla
        Timer {
            interval: 50
            repeat: true
            running: explorador.pressed
            onTriggered: {
                let borde = r.height * 0.1
                let paso = 0
                if (explorador.py > r.height - borde - r.SafeArea.margins.bottom) paso = r.fs * 0.6
                else if (explorador.py < borde + r.SafeArea.margins.top) paso = -r.fs * 0.6
                if (paso === 0) return
                let max = Math.max(0, flick.contentHeight - flick.height)
                let y = Math.max(0, Math.min(max, flick.contentY + paso))
                if (y === flick.contentY) return
                flick.contentY = y
                explorador.tocar(explorador.px, explorador.py)
            }
        }
    }

    // Marco alrededor del último elemento que se dijo
    Rectangle {
        id: marco
        z: 51
        visible: false
        color: "transparent"
        border.color: "#ff8800"
        border.width: 4
        radius: 6
    }

    // Lo último que se dijo (sirve para ver qué se habría dicho si no hay voz)
    Rectangle {
        z: 52
        visible: r.explorar && r.dicho !== ""
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.fs * 3
        anchors.leftMargin: r.fs; anchors.rightMargin: r.fs * 3
        height: tDicho.implicitHeight + r.fs
        radius: r.fs * 0.4
        color: "#e0202020"
        Accessible.ignored: true
        Text {
            id: tDicho
            x: r.fs * 0.5; y: r.fs * 0.5
            width: parent.width - r.fs
            wrapMode: Text.WordWrap
            text: "🔊 " + r.dicho
            color: "white"
            font.pixelSize: r.fs * 0.8
            Accessible.ignored: true
        }
    }

    // ---------- Componentes ----------

    // Botón hecho a mano, accesible
    component BotonA: Rectangle {
        id: b
        property string texto: ""
        property string ayuda: ""
        property real fs: 16
        property string voz: "Botón, " + b.texto
        signal activado()
        function activar() { b.activado() }
        width: Math.max(tb.implicitWidth + b.fs * 2, b.fs * 8)
        height: b.fs * 3.4
        radius: b.fs * 0.5
        color: "#1e4fd8"
        opacity: mab.pressed ? 0.8 : 1
        Text {
            id: tb
            anchors.centerIn: parent
            width: Math.min(implicitWidth, b.width - b.fs)
            elide: Text.ElideRight
            text: b.texto
            color: "white"
            font.pixelSize: b.fs
            Accessible.ignored: true
        }
        MouseArea { id: mab; anchors.fill: parent; onClicked: b.activado() }
        Accessible.role: Accessible.Button
        Accessible.name: b.texto
        Accessible.description: b.ayuda
        Accessible.focusable: true
        Accessible.onPressAction: b.activado()
    }

    // Separador de sección
    component Titulo: Column {
        id: ti
        property string texto: ""
        property real fs: 16
        property string voz: "Sección: " + ti.texto
        topPadding: ti.fs * 0.6
        spacing: ti.fs * 0.3
        Rectangle { width: parent.width; height: 2; color: "#9aa0aa"; Accessible.ignored: true }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: ti.texto
            color: "#1e4fd8"
            font.pixelSize: ti.fs * 1.1
            font.bold: true
            Accessible.role: Accessible.StaticText
            Accessible.name: "Sección: " + ti.texto
        }
    }
}

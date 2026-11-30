import QtQuick

// Prueba de TalkBack para Runik.
// Solo usa QtQuick. Los controles de QtQuick.Controls están aparte
// (ControlesQt.qml) y se cargan con un Loader: si ese módulo falta,
// el resto de la prueba sigue funcionando.
//
// Cada componente lleva un número para poder decir fácilmente
// "el 4 no lo detecta", "el 7 no se activa con doble toque", etc.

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

    readonly property color cFondo: "#f5f5f0"
    readonly property color cTexto: "#1a1a1a"
    readonly property color cSuave: "#555555"
    readonly property color cAzul: "#1e4fd8"
    readonly property color cBorde: "#9aa0aa"

    // Muestra el aviso en pantalla y además lo hace decir a TalkBack
    // (Accessible.announce existe desde Qt 6.8).
    function avisar(t) {
        ultimo = t
        try { Accessible.announce(t) } catch (e) { console.log("announce no disponible: " + e) }
        console.log("Aviso: " + t)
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
        contentHeight: col.implicitHeight + r.SafeArea.margins.top + r.SafeArea.margins.bottom + r.fs * 4
        clip: true

        Column {
            id: col
            x: r.fs
            y: r.SafeArea.margins.top + r.fs
            width: flick.width - r.fs * 2
            spacing: r.fs * 0.9

            // 1. Título
            Text {
                width: col.width
                wrapMode: Text.WordWrap
                text: "Prueba de TalkBack"
                color: r.cTexto
                font.pixelSize: r.fs * 1.6
                font.bold: true
                Accessible.role: Accessible.StaticText
                Accessible.name: "Prueba de TalkBack. Título"
            }

            // 2. Texto común, SIN propiedades de accesibilidad
            Text {
                width: col.width
                wrapMode: Text.WordWrap
                text: "2. Este es un texto común, sin ninguna propiedad de accesibilidad. Deslizá a la derecha para pasar al siguiente elemento y tocá dos veces para activarlo."
                color: r.cTexto
                font.pixelSize: r.fs * 0.9
            }

            BotonA {
                fs: r.fs
                texto: "Ir al final"
                ayuda: "Mueve la pantalla hasta abajo"
                onActivado: { flick.contentY = Math.max(0, flick.contentHeight - flick.height); r.avisar("Bajaste al final de la pantalla") }
            }

            // 3. Estado: muestra lo último que pasó
            Rectangle {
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

            // 5. Botón propio SIN accesibilidad (control para comparar)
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
                width: col.width
                height: r.fs * 3.4
                radius: r.fs * 0.5
                color: "white"
                border.color: r.cBorde
                function cambiar() { r.luz = !r.luz; r.avisar(r.luz ? "Luz encendida" : "Luz apagada") }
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
                MouseArea { anchors.fill: parent; onClicked: interruptor.cambiar() }
                Accessible.role: Accessible.CheckBox
                Accessible.name: "Luz"
                Accessible.description: "Interruptor. Tocá dos veces para encender o apagar"
                Accessible.checkable: true
                Accessible.checked: r.luz
                Accessible.focusable: true
                Accessible.onPressAction: interruptor.cambiar()
                Accessible.onToggleAction: interruptor.cambiar()
            }

            // 7. Control deslizante propio
            Rectangle {
                id: barra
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
                    width: col.width
                    height: r.fs * 3
                    radius: r.fs * 0.5
                    color: "white"
                    border.color: r.opcion === index ? r.cAzul : r.cBorde
                    border.width: r.opcion === index ? 3 : 1
                    function elegir() { r.opcion = index; r.avisar("Elegiste " + modelData) }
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
                    MouseArea { anchors.fill: parent; onClicked: op.elegir() }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: op.modelData
                    Accessible.description: "Opción " + (op.index + 1) + " de " + r.opciones.length
                    Accessible.checkable: true
                    Accessible.checked: r.opcion === op.index
                    Accessible.focusable: true
                    Accessible.onPressAction: op.elegir()
                }
            }

            // 9. Imagen con descripción y adorno ignorado
            Row {
                spacing: r.fs
                Rectangle {
                    width: r.fs * 3.4; height: width; radius: width / 2
                    color: "#ffcc22"
                    border.color: "#e09a00"; border.width: 3
                    Accessible.role: Accessible.Graphic
                    Accessible.name: "9. Dibujo de un sol amarillo"
                }
                // Este cuadrado es solo adorno: TalkBack NO debería leerlo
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
                height: item ? item.implicitHeight : (errorTxt.visible ? errorTxt.implicitHeight : 0)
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

    // ---------- Componentes ----------

    // Botón hecho a mano, accesible
    component BotonA: Rectangle {
        id: b
        property string texto: ""
        property string ayuda: ""
        property real fs: 16
        signal activado()
        width: Math.max(tb.implicitWidth + b.fs * 2, b.fs * 8)
        height: b.fs * 3.4
        radius: b.fs * 0.5
        color: mab.pressed ? "#163aa3" : "#1e4fd8"
        Text {
            id: tb
            anchors.centerIn: parent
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

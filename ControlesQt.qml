import QtQuick
import QtQuick.Controls

// Controles estándar de Qt Quick Controls (11 a 18).
// Para TalkBack ya traen accesibilidad propia: no se les agrega casi nada.
// Para el modo exploración de la app, cada uno tiene "voz" y "activar()".

Column {
    id: c
    property real fs: 16
    property var rb1: null
    signal aviso(string t)
    spacing: fs * 0.7

    function restablecer() {
        chk.checked = false
        sw.checked = false
        sl.value = 50
        if (rb1) rb1.checked = true
        campo.text = ""
        combo.currentIndex = 0
        spin.value = 1
    }

    function siNo(b, si, no) { return b ? si : no }

    // 11. Button
    Button {
        id: btn
        property string voz: "Botón, " + text
        function activar() { c.aviso("Tocaste el botón de Qt") }
        text: "11. Botón de Qt"
        font.pixelSize: c.fs
        onClicked: activar()
    }

    // 12. CheckBox
    CheckBox {
        id: chk
        property string voz: "Casilla, Acepto las condiciones, " + c.siNo(checked, "marcada", "sin marcar")
        function activar() { checked = !checked; toggled() }
        text: "12. Acepto las condiciones"
        font.pixelSize: c.fs
        onToggled: c.aviso(checked ? "Casilla marcada" : "Casilla desmarcada")
    }

    // 13. Switch
    Switch {
        id: sw
        property string voz: "Interruptor, Modo oscuro, " + c.siNo(checked, "activado", "desactivado")
        function activar() { checked = !checked; toggled() }
        text: "13. Modo oscuro"
        font.pixelSize: c.fs
        onToggled: c.aviso(checked ? "Modo oscuro activado" : "Modo oscuro desactivado")
    }

    // 14. Slider
    Text { text: "14. Brillo: " + Math.round(sl.value); font.pixelSize: c.fs * 0.9; color: "#1a1a1a"; Accessible.ignored: true }
    Slider {
        id: sl
        property string voz: "Control deslizante, Brillo " + Math.round(value) + " de 100. Tocá dos veces para subirlo"
        function activar() { value = value >= to ? from : value + stepSize; moved() }
        width: c.width
        from: 0; to: 100; stepSize: 10
        value: 50
        Accessible.name: "Brillo"
        onMoved: c.aviso("Brillo " + Math.round(value))
    }

    // 15. RadioButton
    Text { text: "15. Tamaño"; font.pixelSize: c.fs * 0.9; color: "#1a1a1a" }
    Repeater {
        model: ["Chico", "Mediano", "Grande"]
        delegate: RadioButton {
            id: rb
            required property int index
            required property string modelData
            property string voz: "Opción " + (index + 1) + " de 3, " + modelData + ", " + c.siNo(checked, "elegida", "sin elegir")
            function activar() { checked = true; c.aviso("Elegiste " + modelData.toLowerCase()) }
            text: modelData
            checked: index === 0
            font.pixelSize: c.fs
            onClicked: c.aviso("Elegiste " + modelData.toLowerCase())
            Component.onCompleted: if (index === 0) c.rb1 = rb
        }
    }

    // 16. TextField
    TextField {
        id: campo
        property string voz: "Campo de texto, Tu ciudad, " + (text === "" ? "vacío" : text) + ". Tocá dos veces para escribir"
        function activar() { forceActiveFocus(); Qt.inputMethod.show(); c.aviso("Escribiendo en Tu ciudad") }
        width: c.width
        placeholderText: "16. Tu ciudad"
        font.pixelSize: c.fs
        Accessible.name: "Tu ciudad"
        onAccepted: { focus = false; c.aviso("Escribiste " + text) }
    }

    // 17. ComboBox
    Text { text: "17. Día"; font.pixelSize: c.fs * 0.9; color: "#1a1a1a"; Accessible.ignored: true }
    ComboBox {
        id: combo
        property string voz: "Lista desplegable, Día, " + currentText + ". Tocá dos veces para pasar al siguiente"
        function activar() { currentIndex = (currentIndex + 1) % count; c.aviso("Elegiste " + currentText) }
        width: c.width
        font.pixelSize: c.fs
        model: ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes"]
        Accessible.name: "Día: " + currentText
        onActivated: c.aviso("Elegiste " + currentText)
    }

    // 18. SpinBox
    Text { text: "18. Cantidad"; font.pixelSize: c.fs * 0.9; color: "#1a1a1a"; Accessible.ignored: true }
    SpinBox {
        id: spin
        property string voz: "Selector numérico, Cantidad " + value + ". Tocá dos veces para sumar uno"
        function activar() { value = value >= to ? from : value + 1; c.aviso("Cantidad " + value) }
        from: 0; to: 10; value: 1
        font.pixelSize: c.fs
        Accessible.name: "Cantidad"
        onValueModified: c.aviso("Cantidad " + value)
    }
}

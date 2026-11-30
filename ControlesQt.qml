import QtQuick
import QtQuick.Controls

// Controles estándar de Qt Quick Controls (11 a 18).
// Estos ya traen accesibilidad propia: no se les agrega casi nada,
// para ver qué detecta TalkBack "de fábrica".

Column {
    id: c
    property real fs: 16
    signal aviso(string t)
    spacing: fs * 0.7

    function restablecer() {
        chk.checked = false
        sw.checked = false
        sl.value = 50
        rb1.checked = true
        campo.text = ""
        combo.currentIndex = 0
        spin.value = 1
    }

    // 11. Button
    Button {
        text: "11. Botón de Qt"
        font.pixelSize: c.fs
        onClicked: c.aviso("Tocaste el botón de Qt")
    }

    // 12. CheckBox
    CheckBox {
        id: chk
        text: "12. Acepto las condiciones"
        font.pixelSize: c.fs
        onToggled: c.aviso(checked ? "Casilla marcada" : "Casilla desmarcada")
    }

    // 13. Switch
    Switch {
        id: sw
        text: "13. Modo oscuro"
        font.pixelSize: c.fs
        onToggled: c.aviso(checked ? "Modo oscuro activado" : "Modo oscuro desactivado")
    }

    // 14. Slider
    Text { text: "14. Brillo: " + Math.round(sl.value); font.pixelSize: c.fs * 0.9; color: "#1a1a1a"; Accessible.ignored: true }
    Slider {
        id: sl
        width: c.width
        from: 0; to: 100; stepSize: 10
        value: 50
        Accessible.name: "Brillo"
        onMoved: c.aviso("Brillo " + Math.round(value))
    }

    // 15. RadioButton
    Text { text: "15. Tamaño"; font.pixelSize: c.fs * 0.9; color: "#1a1a1a" }
    RadioButton { id: rb1; text: "Chico"; checked: true; font.pixelSize: c.fs; onClicked: c.aviso("Elegiste chico") }
    RadioButton { text: "Mediano"; font.pixelSize: c.fs; onClicked: c.aviso("Elegiste mediano") }
    RadioButton { text: "Grande"; font.pixelSize: c.fs; onClicked: c.aviso("Elegiste grande") }

    // 16. TextField
    TextField {
        id: campo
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
        from: 0; to: 10; value: 1
        font.pixelSize: c.fs
        Accessible.name: "Cantidad"
        onValueModified: c.aviso("Cantidad " + value)
    }
}

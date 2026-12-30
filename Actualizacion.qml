import QtQuick

// Atajo de actualización de las apps de Runik. F5 pregunta si se quiere actualizar la aplicación. Con "Sí", Runik descarga de GitHub
// la aplicación que se está ejecutando y la vuelve a abrir con el código nuevo.
//
// Para usarlo en otra app alcanza con copiar este archivo y poner, al final del elemento principal:
//     Actualizacion { fs: 20 }
// El repositorio sale solo del nombre de la carpeta ("judo-main" -> github.com/nextsigner/judo).
Item {
    id: cuadro
    property real fs: 20
    property string cuenta: "nextsigner"
    property bool permitido: true            // false: F5 no hace nada (por ejemplo, mientras se graba un video)
    property bool abierto: false
    readonly property string repositorio: {
        let c = decodeURIComponent(Qt.resolvedUrl(".").toString()).replace(/\/+$/, "")
        let n = c.substring(c.lastIndexOf("/") + 1)
        return /^[A-Za-z0-9._-]+-main$/.test(n) ? "https://github.com/" + cuenta + "/" + n.slice(0, -5) : ""
    }
    readonly property string nombre: repositorio.substring(repositorio.lastIndexOf("/") + 1)

    property bool eligeSi: true
    property bool yendo: false               // ya se pidió: Runik se está por reiniciar
    property string problema: ""
    property var focoAntes: null

    anchors.fill: parent
    z: 10000
    visible: abierto

    function abrir() {
        if (abierto || !permitido) return
        eligeSi = true
        yendo = false
        problema = ""
        focoAntes = cuadro.Window.window ? cuadro.Window.window.activeFocusItem : null
        abierto = true
        teclas.forceActiveFocus()
        anunciar("¿Actualizar la aplicación? Sí, elegido")
    }
    function cerrar() {
        if (yendo) return
        abierto = false
        teclas.focus = false
        if (focoAntes) focoAntes.forceActiveFocus()
        focoAntes = null
    }
    function elegir(si) {
        if (yendo || problema !== "") return
        eligeSi = si
        anunciar(si ? "Sí" : "No")
    }
    function aceptar() {
        if (yendo) return
        if (problema !== "" || !eligeSi) { cerrar(); return }
        if (repositorio === "") problema = "No se puede saber de qué repositorio es esta aplicación."
        else if (typeof unik === "undefined" || typeof unik.reiniciar !== "function") problema = "Esta versión de Runik no puede actualizar desde acá. Instalá la última."
        if (problema !== "") { anunciar(problema); return }
        yendo = true
        anunciar("Actualizando")
        unik.reiniciar("git=" + repositorio)
    }
    function anunciar(texto) { if (typeof accesibilidad !== "undefined") accesibilidad.anunciar(texto) }

    Shortcut { sequence: "F5"; autoRepeat: false; enabled: cuadro.permitido && !cuadro.abierto; onActivated: cuadro.abrir() }

    Item {
        id: teclas
        // Mientras está abierto, todas las teclas son del cuadro: los atajos de la app no se enteran
        Keys.onShortcutOverride: (e) => e.accepted = cuadro.abierto
        Keys.onPressed: (e) => {
            if (!cuadro.abierto) return
            e.accepted = true
            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!e.isAutoRepeat) cuadro.aceptar() }      // Enter: la del teclado numérico
            else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Back) cuadro.cerrar()
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) cuadro.elegir(true)
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) cuadro.elegir(false)
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) cuadro.elegir(!cuadro.eligeSi)
            else if (e.key === Qt.Key_S) cuadro.elegir(true)
            else if (e.key === Qt.Key_N) cuadro.elegir(false)
        }
    }

    Rectangle { anchors.fill: parent; color: "#d0000000" }
    MouseArea { anchors.fill: parent; preventStealing: true; onWheel: (w) => w.accepted = true }

    component Opcion: Rectangle {
        id: o
        property string texto: ""
        property bool elegida: false
        signal tocada()
        height: cuadro.fs * 3.4
        radius: cuadro.fs * 0.4
        color: elegida ? "white" : "black"
        border.width: Math.max(2, cuadro.fs * 0.15)
        border.color: "white"
        Accessible.role: Accessible.Button
        Accessible.name: texto + (elegida ? ", elegido" : "")
        Accessible.onPressAction: o.tocada()
        Text {
            anchors.centerIn: parent
            text: o.texto
            color: o.elegida ? "black" : "white"
            font.bold: true
            font.pixelSize: cuadro.fs * 1.6
            Accessible.ignored: true
        }
        MouseArea { anchors.fill: parent; onClicked: o.tocada() }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, cuadro.fs * 26)
        height: col.height + cuadro.fs * 2.8
        radius: cuadro.fs * 0.5
        color: "black"
        border.width: Math.max(2, cuadro.fs * 0.15)
        border.color: "white"
        Column {
            id: col
            anchors.centerIn: parent
            width: parent.width - cuadro.fs * 2.4
            spacing: cuadro.fs * 1.2
            Text {
                width: parent.width
                text: cuadro.problema !== "" ? cuadro.problema : cuadro.yendo ? "Actualizando " + cuadro.nombre + "…\nRunik se va a cerrar y volver a abrir." : "¿Actualizar la aplicación" + (cuadro.nombre !== "" ? " " + cuadro.nombre : "") + "?"
                color: "white"
                font.bold: true
                font.pixelSize: cuadro.fs * 1.5
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            Row {
                visible: !cuadro.yendo && cuadro.problema === ""
                width: parent.width
                spacing: cuadro.fs
                Opcion { width: (parent.width - parent.spacing) / 2; texto: "Sí"; elegida: cuadro.eligeSi; onTocada: { cuadro.eligeSi = true; cuadro.aceptar() } }
                Opcion { width: (parent.width - parent.spacing) / 2; texto: "No"; elegida: !cuadro.eligeSi; onTocada: { cuadro.eligeSi = false; cuadro.aceptar() } }
            }
            Opcion { visible: cuadro.problema !== ""; width: parent.width; texto: "Aceptar"; elegida: true; onTocada: cuadro.cerrar() }
        }
    }
}

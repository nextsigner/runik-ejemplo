import QtQuick
import "guion.js" as Guion
import "tecnicas.js" as Tecnicas

// Graba en Descargas el video de una técnica. El orden está en guion.js; la pantalla y la voz las graba el plugin runik-stream-plugin.
// Tapa todo mientras trabaja: así ningún toque cambia lo que se está grabando.
Item {
    id: g
    property var escena: null                // Escena.qml
    property real fs: 20
    property real velocidadVoz: -0.1
    property string tecnica: ""
    property bool activo: false              // desde Ctrl+G hasta que el archivo queda guardado
    property bool filmando: false            // ya se ve como en el video, sin botones ni carteles
    property bool lenta: false
    property var placas: []                  // ver placas(), en guion.js
    property int placa: -1                   // la que se ve, o -1
    property string cartel: ""               // qué está haciendo, antes de empezar
    property var plugin: null
    property var guion: null
    readonly property string nombrePlugin: "runik-stream-plugin"
    signal pasoFase(int fase)
    signal aviso(string texto, bool malo)

    visible: activo

    function empezar(id) {
        if (activo) return
        tecnica = id
        activo = true
        filmando = false
        placa = -1
        lenta = false
        cartel = "Preparando la grabación…"
        fijarPantalla(true)
        if (plugin) { prepararVoz(); return }
        if (typeof plugins === "undefined") { fallar("Esta versión de Runik no puede grabar. Instalá la última."); return }
        if (plugins.cargar(nombrePlugin) && crear()) { prepararVoz(); return }
        // No está, o es una versión anterior, sin grabación
        cartel = "Descargando lo que hace falta para grabar…"
        plugins.instalar(nombrePlugin)
    }
    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        function onInstalado(nombre, ok, error) {
            if (nombre !== g.nombrePlugin || !g.activo || g.plugin) return
            if (!ok) g.fallar("No se pudo descargar el plugin para grabar. " + error)
            else if (g.crear()) g.prepararVoz()
            else g.fallar("El plugin para grabar se actualizó. Cerrá Runik del todo, volvé a abrirlo y probá otra vez. Si sigue igual, falta compilar la versión nueva de " + g.nombrePlugin + ".")
        }
    }
    function crear() {
        let p = null
        try { p = Qt.createQmlObject("import runik.Stream; Grabacion { }", g, "grabacion") }
        catch (e) { console.log("judo, grabar: " + e); return false }
        p.vozLista.connect(function (error) {
            if (!g.activo) return
            if (error !== "") g.fallar(error)
            else g.pedirPantalla()
        })
        p.estadoChanged.connect(function () {
            if (!g.activo || p.estado !== "preparando") return
            g.cartel = ""
            g.placa = 0                  // el video ya empieza en negro
            g.filmando = true
        })
        p.iniciada.connect(function () { if (g.activo) g.guion.empezar() })
        p.dicho.connect(function (i) { if (g.guion) g.guion.hecho("voz") })
        p.terminada.connect(function (archivo, error) { if (g.activo) g.terminar(archivo, error) })
        plugin = p
        return true
    }
    function prepararVoz() {
        cartel = "Preparando la voz…"
        plugin.velocidad = velocidadVoz
        plugin.prepararVoz(Guion.textos({ T: Tecnicas.T, dicho: Tecnicas.dicho, paraVoz: Tecnicas.paraVoz }, tecnica))
    }
    function pedirPantalla() {
        guion = Guion.crear({
            fase: function (f, quieta) { g.mostrar(false, f, quieta) },
            entera: function (quieta) { g.mostrar(true, 0, quieta) },
            decir: function (i) { g.plugin.decir(i) },
            esperar: function (ms) { tiempo.interval = ms; tiempo.restart() },
            alFinal: function () { return g.escena.enPausa() },
            placa: function (n) { g.placa = n },
            terminar: function () { g.plugin.detener() }
        })
        placas = Guion.placas({ T: Tecnicas.T, CINTURONES: Tecnicas.CINTURONES, lista: Tecnicas.lista }, tecnica)
        mostrar(false, 0, true)
        cartel = "Aceptá el cartel de Android para grabar la pantalla."
        // El video tiene la forma de la pantalla
        plugin.ancho = 1080
        plugin.alto = Math.min(2560, Math.round(1080 * Math.max(Screen.width, Screen.height) / Math.min(Screen.width, Screen.height) / 16) * 16)
        plugin.cuadros = 30
        plugin.kbps = 9000
        if (!plugin.iniciar(Tecnicas.T[tecnica][0])) fallar(plugin.error)
    }
    function mostrar(entera, f, quieta) {
        lenta = entera
        escena.enderezar()
        escena.completa = entera
        escena.repite = !entera
        escena.quieta = quieta
        escena.mostrar(tecnica, f)
        escena.girando = entera && !quieta ? Guion.giroPorSegundo(escena.peli.dura) : 0
        pasoFase(f)
    }
    Timer { id: tiempo; onTriggered: if (g.guion) g.guion.hecho("tiempo") }
    Connections {
        target: g.escena
        enabled: g.activo
        function onLlego() {
            if (!g.guion) return
            if (g.lenta) g.escena.girando = 0
            g.guion.hecho("movimiento")
        }
    }

    function cancelar() {
        if (!activo) return
        if (plugin && plugin.activa) plugin.cancelar()      // sigue en terminada()
        else {
            if (plugin) plugin.cancelar()
            terminar("", "Se canceló la grabación")
        }
    }
    function fallar(texto) { terminar("", texto) }
    function terminar(archivo, error) {
        tiempo.stop()
        if (guion) guion.parar()
        guion = null
        activo = false
        filmando = false
        placa = -1
        lenta = false
        cartel = ""
        escena.girando = 0
        escena.enderezar()
        escena.quieta = false
        escena.repite = true
        fijarPantalla(false)
        if (error !== "") aviso(error, true)
        else aviso("Video guardado en Descargas: " + archivo.substring(archivo.lastIndexOf("/") + 1), false)
    }
    // Que no gire ni se apague mientras graba
    function fijarPantalla(si) {
        if (typeof dispositivo === "undefined") return
        if (typeof dispositivo.orientacion === "function") dispositivo.orientacion(si ? "vertical" : "libre")
        if (dispositivo.pantallaEncendida !== undefined) dispositivo.pantallaEncendida = si
    }
    Component.onDestruction: if (activo) { if (plugin) plugin.cancelar(); fijarPantalla(false) }
    Connections {
        target: Qt.application
        function onStateChanged() {
            // Si se pasa a otra aplicación, el video mostraría otra cosa
            if (g.filmando && Qt.application.state === Qt.ApplicationSuspended) g.cancelar()
        }
    }

    MouseArea { anchors.fill: parent; preventStealing: true; onWheel: (w) => w.accepted = true }

    Rectangle {
        anchors.centerIn: parent
        visible: g.cartel !== ""
        width: Math.min(parent.width * 0.88, g.fs * 26)
        height: tCartel.height + g.fs * 2.4
        radius: g.fs * 0.5
        color: "black"
        border.width: Math.max(2, g.fs * 0.15)
        border.color: "white"
        Text {
            id: tCartel
            anchors.centerIn: parent
            width: parent.width - g.fs * 2
            text: g.cartel
            color: "white"
            font.bold: true
            font.pixelSize: g.fs * 1.3
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
    // Las placas del principio y del final
    Rectangle {
        id: fondo
        readonly property var datos: g.placas[g.placa] || { renglones: [], pie: "" }
        anchors.fill: parent
        visible: g.placa >= 0
        color: "black"
        Column {
            anchors.centerIn: parent
            width: parent.width * 0.88
            spacing: g.fs * 1.4
            Repeater {
                model: fondo.datos.renglones
                Text {
                    required property var modelData
                    width: parent.width
                    text: modelData[0]
                    color: "white"
                    font.bold: true
                    font.pixelSize: g.fs * modelData[1]
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
        Text {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: g.fs * 3
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.88
            text: fondo.datos.pie
            color: "white"
            font.bold: true
            font.pixelSize: g.fs * 1.3
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}

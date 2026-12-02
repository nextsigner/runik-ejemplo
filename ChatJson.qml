import QtQuick
import QtQuick.Controls
import QtCore
import QtWebSockets

// Chat de JSON para Runik.
// Se conecta a un servidor jsonwss (https://github.com/nextsigner/jsonwss):
// cada JSON que se manda rebota a todos los clientes de la misma sala.
//
// - Modo "Chat": se escribe texto y se manda {"tipo":"chat","de":...,"texto":...}
// - Modo "JSON": lo escrito se manda tal cual (tiene que ser JSON válido)
//
// La caja de escribir está arriba y los mensajes nuevos aparecen arriba,
// así el teclado de Android nunca tapa lo importante.

Item {
    id: r
    anchors.fill: parent

    property real fs: 16
    property bool quiereConectar: false
    property int clientesEnSala: 0
    property int miId: 0
    property string miSala: ""
    property bool modoJson: false
    property bool configAbierta: true

    readonly property bool conectado: ws.status === WebSocket.Open
    readonly property bool hayTalkback: typeof accesibilidad !== "undefined" && accesibilidad.talkback

    readonly property color cFondo: "#10141c"
    readonly property color cPanel: "#1b2230"
    readonly property color cTexto: "#eef1f6"
    readonly property color cSuave: "#93a0b5"
    readonly property color cMio: "#1f4f8f"
    readonly property color cOtro: "#2a3344"
    readonly property color cServidor: "#3a3324"
    readonly property color cVerde: "#3ccf7a"
    readonly property color cRojo: "#ff6b6b"

    Settings {
        id: cfg
        category: "runik-chat-json"
        property string url: "ws://192.168.0.10:8765/general"
        property string nombre: ""
        property bool reconectar: true
    }

    // ---------- WebSocket ----------
    WebSocket {
        id: ws
        active: false
        onStatusChanged: {
            if (status === WebSocket.Open) {
                agregarSistema("Conectado a " + url)
                hablar("Conectado")
                r.configAbierta = false
            } else if (status === WebSocket.Closed) {
                agregarSistema("Desconectado")
                r.clientesEnSala = 0
            } else if (status === WebSocket.Error) {
                agregarSistema("Error: " + errorString)
                hablar("Error de conexión")
            }
        }
        onTextMessageReceived: (msg) => r.recibir(msg)
    }

    // Reconexión automática
    Timer {
        interval: 4000
        repeat: true
        running: r.quiereConectar && cfg.reconectar && !r.conectado && ws.status !== WebSocket.Connecting
        onTriggered: { ws.active = false; ws.active = true }
    }

    function conectar() {
        let u = campoUrl.text.trim()
        if (u.indexOf("ws://") !== 0 && u.indexOf("wss://") !== 0) u = "ws://" + u
        campoUrl.text = u
        cfg.url = u
        cfg.nombre = campoNombre.text.trim()
        quiereConectar = true
        ws.active = false
        ws.url = u
        ws.active = true
    }

    function desconectar() {
        quiereConectar = false
        ws.active = false
    }

    function miNombre() {
        let n = campoNombre.text.trim()
        return n !== "" ? n : (Qt.platform.os === "android" ? "Android" : "PC")
    }

    function hora() {
        return Qt.formatTime(new Date(), "hh:mm:ss")
    }

    function hablar(t) {
        if (hayTalkback) { try { accesibilidad.anunciar(t) } catch (e) {} }
    }

    // ---------- Mensajes ----------
    function agregar(obj) {
        modelo.insert(0, obj)
        if (modelo.count > 500) modelo.remove(500, modelo.count - 500)
    }

    function agregarSistema(t) {
        agregar({ clase: "sistema", de: "", texto: t, crudo: "", hora: hora() })
    }

    function recibir(msg) {
        let d
        try { d = JSON.parse(msg) } catch (e) {
            agregar({ clase: "otro", de: "?", texto: msg, crudo: msg, hora: hora() })
            return
        }
        if (d && typeof d === "object" && d.jsonwss !== undefined) {
            // Mensajes del propio servidor
            if (d.jsonwss === "bienvenida") {
                miId = d.id; miSala = d.sala; clientesEnSala = d.clientes
                agregarSistema("Bienvenida a la sala '" + d.sala + "' (sos el #" + d.id + ")")
            } else if (d.jsonwss === "clientes") {
                clientesEnSala = d.clientes
                if (d.id !== miId)
                    agregarSistema("#" + d.id + (d.evento === "entra" ? " entró" : " salió") + " · " + d.clientes + " en la sala")
            } else if (d.jsonwss === "error") {
                agregarSistema("Error del servidor: " + d.detalle)
            }
            return
        }
        let esMio = d && d._id_cliente !== undefined && d._id_cliente === miId
        let de = (d && d.de !== undefined) ? String(d.de) : "?"
        let texto = (d && d.texto !== undefined) ? String(d.texto) : ""
        let crudo = JSON.stringify(d, null, 1)
        agregar({ clase: esMio ? "mio" : "otro", de: de, texto: texto, crudo: crudo, hora: hora() })
        if (!esMio) hablar(de + " dice: " + (texto !== "" ? texto : "un JSON"))
    }

    function enviar() {
        let t = campoMensaje.text.trim()
        if (t === "" || !conectado) return
        let obj
        if (modoJson) {
            try { obj = JSON.parse(t) } catch (e) {
                agregarSistema("No es JSON válido: " + e.message)
                hablar("No es JSON válido")
                return
            }
            if (obj === null || typeof obj !== "object" || Array.isArray(obj)) {
                // Arrays o valores sueltos se mandan tal cual
                ws.sendTextMessage(t)
                campoMensaje.text = ""
                return
            }
        } else {
            obj = { tipo: "chat", de: miNombre(), texto: t }
        }
        obj._id_cliente = miId      // para reconocer los mensajes propios al rebotar
        obj.app = "runik-ejemplo"
        ws.sendTextMessage(JSON.stringify(obj))
        campoMensaje.text = ""
    }

    // ---------- Interfaz ----------
    Rectangle { anchors.fill: parent; color: r.cFondo }

    Column {
        id: arriba
        x: r.fs * 0.6
        y: r.SafeArea.margins.top + r.fs * 0.5
        width: r.width - r.fs * 1.2
        spacing: r.fs * 0.5

        // Barra de estado
        Rectangle {
            width: parent.width
            height: r.fs * 2.6
            radius: r.fs * 0.4
            color: r.cPanel
            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: r.fs * 0.6
                spacing: r.fs * 0.5
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: r.fs * 0.8; height: width; radius: width / 2
                    color: r.conectado ? r.cVerde : (ws.status === WebSocket.Connecting ? "#f0c040" : r.cRojo)
                    Accessible.ignored: true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: r.cTexto
                    font.pixelSize: r.fs * 0.85
                    text: r.conectado ? ("Sala '" + r.miSala + "' · " + r.clientesEnSala + (r.clientesEnSala === 1 ? " conectado" : " conectados"))
                                      : (ws.status === WebSocket.Connecting ? "Conectando…" : "Sin conexión")
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
            }
            Button {
                anchors.right: parent.right
                anchors.rightMargin: r.fs * 0.3
                anchors.verticalCenter: parent.verticalCenter
                height: r.fs * 2.1
                font.pixelSize: r.fs * 0.75
                text: r.configAbierta ? "Ocultar ajustes" : "Ajustes"
                onClicked: r.configAbierta = !r.configAbierta
                Accessible.name: r.configAbierta ? "Ocultar ajustes de conexión" : "Mostrar ajustes de conexión"
            }
        }

        // Ajustes de conexión
        Rectangle {
            visible: r.configAbierta
            width: parent.width
            height: colCfg.height + r.fs
            radius: r.fs * 0.4
            color: r.cPanel
            Column {
                id: colCfg
                x: r.fs * 0.5; y: r.fs * 0.5
                width: parent.width - r.fs
                spacing: r.fs * 0.4
                Text { text: "Servidor (ws://IP:puerto/sala)"; color: r.cSuave; font.pixelSize: r.fs * 0.7 }
                TextField {
                    id: campoUrl
                    width: parent.width
                    font.pixelSize: r.fs * 0.85
                    text: cfg.url
                    placeholderText: "ws://192.168.0.10:8765/general"
                    inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    enabled: !r.quiereConectar
                    Accessible.name: "Dirección del servidor"
                }
                Text { text: "Tu nombre"; color: r.cSuave; font.pixelSize: r.fs * 0.7 }
                TextField {
                    id: campoNombre
                    width: parent.width
                    font.pixelSize: r.fs * 0.85
                    text: cfg.nombre
                    placeholderText: "Ej: Ricardo"
                    onEditingFinished: cfg.nombre = text.trim()
                    Accessible.name: "Tu nombre"
                }
                Row {
                    spacing: r.fs * 0.5
                    Button {
                        font.pixelSize: r.fs * 0.8
                        text: r.quiereConectar ? "Desconectar" : "Conectar"
                        onClicked: r.quiereConectar ? r.desconectar() : r.conectar()
                    }
                    CheckBox {
                        font.pixelSize: r.fs * 0.75
                        text: "Reconectar solo"
                        checked: cfg.reconectar
                        onToggled: cfg.reconectar = checked
                    }
                }
            }
        }

        // Escribir y mandar
        Row {
            width: parent.width
            spacing: r.fs * 0.4
            TextField {
                id: campoMensaje
                width: parent.width - btnEnviar.width - btnModo.width - parent.spacing * 2
                font.pixelSize: r.fs * 0.9
                placeholderText: r.modoJson ? "{\"tipo\":\"algo\",\"valor\":1}" : "Escribí un mensaje"
                inputMethodHints: r.modoJson ? (Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText) : Qt.ImhNone
                enabled: r.conectado
                onAccepted: r.enviar()
                Accessible.name: r.modoJson ? "JSON a enviar" : "Mensaje a enviar"
            }
            Button {
                id: btnModo
                font.pixelSize: r.fs * 0.75
                text: r.modoJson ? "JSON" : "Chat"
                onClicked: r.modoJson = !r.modoJson
                Accessible.name: r.modoJson ? "Modo JSON crudo. Tocar para pasar a modo chat" : "Modo chat. Tocar para pasar a modo JSON crudo"
            }
            Button {
                id: btnEnviar
                font.pixelSize: r.fs * 0.8
                text: "Enviar"
                enabled: r.conectado && campoMensaje.text.trim() !== ""
                onClicked: r.enviar()
            }
        }
    }

    // Lista de mensajes (el más nuevo arriba)
    ListView {
        id: lista
        anchors.top: arriba.bottom
        anchors.topMargin: r.fs * 0.5
        anchors.bottom: parent.bottom
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.fs * 0.5
        x: r.fs * 0.6
        width: r.width - r.fs * 1.2
        clip: true
        spacing: r.fs * 0.35
        model: ListModel { id: modelo }
        Accessible.name: "Mensajes"

        delegate: Rectangle {
            id: burbuja
            required property string clase
            required property string de
            required property string texto
            required property string crudo
            required property string hora
            property bool verCrudo: false

            width: lista.width * (clase === "sistema" ? 1 : 0.88)
            x: clase === "mio" ? lista.width - width : 0
            height: col.height + r.fs * 0.7
            radius: r.fs * 0.5
            color: clase === "mio" ? r.cMio : (clase === "sistema" ? r.cServidor : r.cOtro)

            Column {
                id: col
                x: r.fs * 0.5; y: r.fs * 0.35
                width: parent.width - r.fs
                spacing: r.fs * 0.15
                Text {
                    visible: burbuja.clase !== "sistema"
                    text: burbuja.de + "  ·  " + burbuja.hora
                    color: r.cSuave
                    font.pixelSize: r.fs * 0.65
                }
                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    visible: burbuja.texto !== "" && !burbuja.verCrudo
                    text: burbuja.clase === "sistema" ? (burbuja.hora + "  " + burbuja.texto) : burbuja.texto
                    color: burbuja.clase === "sistema" ? "#e8d9a8" : r.cTexto
                    font.pixelSize: r.fs * (burbuja.clase === "sistema" ? 0.7 : 0.9)
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WrapAnywhere
                    visible: burbuja.crudo !== "" && (burbuja.texto === "" || burbuja.verCrudo)
                    text: burbuja.crudo
                    color: "#b8e0ff"
                    font.family: "monospace"
                    font.pixelSize: r.fs * 0.65
                }
            }
            // Tocar un mensaje muestra/oculta el JSON completo
            MouseArea {
                anchors.fill: parent
                enabled: burbuja.crudo !== "" && burbuja.texto !== ""
                onClicked: burbuja.verCrudo = !burbuja.verCrudo
            }
            Accessible.role: Accessible.StaticText
            Accessible.name: clase === "sistema" ? texto
                             : (de + " a las " + hora + ": " + (texto !== "" ? texto : "JSON " + crudo))
        }

        Text {
            visible: modelo.count === 0
            anchors.centerIn: parent
            width: parent.width * 0.85
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: r.cSuave
            font.pixelSize: r.fs * 0.8
            text: "Poné la dirección de tu servidor jsonwss y tocá Conectar.\nTodo JSON que mande cualquier cliente de la sala va a aparecer acá."
        }
    }

    Component.onCompleted: {
        if (cfg.url !== "" && cfg.nombre !== "") conectar()
    }
}

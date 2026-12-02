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
    // Tamaño de letra general: subir o bajar este número para agrandar o achicar todo
    property real escala: 1.9
    readonly property real f: fs * escala
    property bool quiereConectar: false
    property int clientesEnSala: 0
    property int miId: 0
    property string miSala: ""
    property bool modoJson: false
    property bool configAbierta: true

    readonly property bool conectado: ws.status === WebSocket.Open
    readonly property bool hayTalkback: typeof accesibilidad !== "undefined" && accesibilidad.talkback

    readonly property color cFondo: "#000000"
    readonly property color cPanel: "#141414"
    readonly property color cTexto: "#ffffff"
    readonly property color cSuave: "#e0e0e0"
    readonly property color cMio: "#0b3d91"
    readonly property color cOtro: "#262626"
    readonly property color cServidor: "#000000"
    readonly property color cVerde: "#3ccf7a"
    readonly property color cRojo: "#ff6b6b"

    Settings {
        id: cfg
        category: "runik-chat-json"
        property string url: "ws://192.168.1.12:8765/general"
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
            } else if (status === WebSocket.Connecting) {
                agregarSistema("Conectando a " + url + " …")
            } else if (status === WebSocket.Closed) {
                agregarSistema("Desconectado" + (errorString !== "" ? " (" + errorString + ")" : ""))
                r.clientesEnSala = 0
            } else if (status === WebSocket.Error) {
                agregarSistema("Error: " + errorString)
                hablar("Error de conexión")
            }
        }
        onTextMessageReceived: (msg) => r.recibir(msg)
    }

    // Si en 10 segundos no conecta, avisa y corta (la reconexión vuelve a probar)
    Timer {
        id: tiempoEspera
        interval: 10000
        running: ws.status === WebSocket.Connecting
        onTriggered: {
            agregarSistema("El servidor " + ws.url + " no responde en 10 segundos. "
                           + "Revisá que el celular esté en la misma Wi-Fi, que jsonwss esté corriendo "
                           + "y que el firewall del servidor deje pasar el puerto.")
            hablar("El servidor no responde")
            ws.active = false
        }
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
        x: r.f * 0.6
        y: r.SafeArea.margins.top + r.f * 0.5
        width: r.width - r.f * 1.2
        spacing: r.f * 0.5

        // Barra de estado
        Rectangle {
            width: parent.width
            height: Math.max(txtEstado.paintedHeight, btnAjustes.height) + r.f * 0.6
            radius: r.f * 0.4
            color: r.cPanel
            border.color: "#ffffff"
            border.width: 1
            Rectangle {
                id: luz
                x: r.f * 0.5
                anchors.verticalCenter: parent.verticalCenter
                width: r.f * 0.8; height: width; radius: width / 2
                color: r.conectado ? r.cVerde : (ws.status === WebSocket.Connecting ? "#f0c040" : r.cRojo)
                Accessible.ignored: true
            }
            Text {
                id: txtEstado
                anchors.left: luz.right
                anchors.leftMargin: r.f * 0.4
                anchors.right: btnAjustes.left
                anchors.rightMargin: r.f * 0.4
                anchors.verticalCenter: parent.verticalCenter
                wrapMode: Text.WordWrap
                color: r.cTexto
                font.pixelSize: r.f * 0.8
                font.bold: true
                text: r.conectado ? ("Sala " + r.miSala + " · " + r.clientesEnSala + (r.clientesEnSala === 1 ? " conectado" : " conectados"))
                                  : (ws.status === WebSocket.Connecting ? "Conectando…" : "Sin conexión")
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
            BotonG {
                id: btnAjustes
                anchors.right: parent.right
                anchors.rightMargin: r.f * 0.3
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: r.f * 0.7
                font.bold: true
                text: r.configAbierta ? "Ocultar" : "Ajustes"
                onClicked: r.configAbierta = !r.configAbierta
                Accessible.name: r.configAbierta ? "Ocultar ajustes de conexión" : "Mostrar ajustes de conexión"
            }
        }

        // Ajustes de conexión
        Rectangle {
            visible: r.configAbierta
            width: parent.width
            height: colCfg.height + r.f
            radius: r.f * 0.4
            color: r.cPanel
            border.color: "#ffffff"
            border.width: 1
            Column {
                id: colCfg
                x: r.f * 0.5; y: r.f * 0.5
                width: parent.width - r.f
                spacing: r.f * 0.4
                Text { width: parent.width; wrapMode: Text.WordWrap; text: "Servidor (ws://IP:puerto/sala)"; color: r.cSuave; font.pixelSize: r.f * 0.75; font.bold: true }
                CampoG {
                    id: campoUrl
                    width: parent.width
                    font.pixelSize: r.f * 0.85
                    font.bold: true
                    text: cfg.url
                    placeholderText: "ws://192.168.1.12:8765/general"
                    inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    enabled: !r.quiereConectar
                    Accessible.name: "Dirección del servidor"
                }
                Text { text: "Tu nombre"; color: r.cSuave; font.pixelSize: r.f * 0.75; font.bold: true }
                CampoG {
                    id: campoNombre
                    width: parent.width
                    font.pixelSize: r.f * 0.85
                    font.bold: true
                    text: cfg.nombre
                    placeholderText: "Ej: Ricardo"
                    onEditingFinished: cfg.nombre = text.trim()
                    Accessible.name: "Tu nombre"
                }
                Column {
                    width: parent.width
                    spacing: r.f * 0.4
                    BotonG {
                        width: parent.width
                        font.pixelSize: r.f * 0.85
                        font.bold: true
                        text: r.quiereConectar ? "Desconectar" : "Conectar"
                        onClicked: r.quiereConectar ? r.desconectar() : r.conectar()
                    }
                    BotonG {
                        width: parent.width
                        font.pixelSize: r.f * 0.75
                        font.bold: true
                        text: "Reconectar solo: " + (cfg.reconectar ? "Sí" : "No")
                        onClicked: cfg.reconectar = !cfg.reconectar
                        Accessible.name: "Reconectar automáticamente: " + (cfg.reconectar ? "activado" : "desactivado")
                    }
                }
            }
        }

        // Escribir y mandar
        CampoG {
            id: campoMensaje
            width: parent.width
            font.pixelSize: r.f * 0.9
            font.bold: true
            placeholderText: r.modoJson ? "{\"tipo\":\"algo\",\"valor\":1}" : "Escribí un mensaje"
            inputMethodHints: r.modoJson ? (Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText) : Qt.ImhNone
            enabled: r.conectado
            onAccepted: r.enviar()
            Accessible.name: r.modoJson ? "JSON a enviar" : "Mensaje a enviar"
        }
        Row {
            width: parent.width
            spacing: r.f * 0.4
            BotonG {
                id: btnEnviar
                width: (parent.width - parent.spacing) * 0.6
                font.pixelSize: r.f * 0.85
                font.bold: true
                text: "Enviar"
                enabled: r.conectado && campoMensaje.text.trim() !== ""
                onClicked: r.enviar()
            }
            BotonG {
                id: btnModo
                width: (parent.width - parent.spacing) * 0.4
                font.pixelSize: r.f * 0.75
                font.bold: true
                text: r.modoJson ? "Modo JSON" : "Modo chat"
                onClicked: r.modoJson = !r.modoJson
                Accessible.name: r.modoJson ? "Modo JSON crudo. Tocar para pasar a modo chat" : "Modo chat. Tocar para pasar a modo JSON crudo"
            }
        }
    }

    // Lista de mensajes (el más nuevo arriba)
    ListView {
        id: lista
        anchors.top: arriba.bottom
        anchors.topMargin: r.f * 0.5
        anchors.bottom: parent.bottom
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.f * 0.5
        x: r.f * 0.6
        width: r.width - r.f * 1.2
        clip: true
        spacing: r.f * 0.35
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
            height: col.height + r.f * 0.7
            radius: r.f * 0.5
            color: clase === "mio" ? r.cMio : (clase === "sistema" ? r.cServidor : r.cOtro)

            Column {
                id: col
                x: r.f * 0.5; y: r.f * 0.35
                width: parent.width - r.f
                spacing: r.f * 0.15
                Text {
                    visible: burbuja.clase !== "sistema"
                    text: burbuja.de + "  ·  " + burbuja.hora
                    color: r.cSuave
                    font.pixelSize: r.f * 0.75
                    font.bold: true
                }
                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    visible: burbuja.texto !== "" && !burbuja.verCrudo
                    text: burbuja.clase === "sistema" ? (burbuja.hora + "  " + burbuja.texto) : burbuja.texto
                    color: burbuja.clase === "sistema" ? "#ffe14d" : r.cTexto
                    font.pixelSize: r.f * (burbuja.clase === "sistema" ? 0.8 : 0.95)
                    font.bold: true
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WrapAnywhere
                    visible: burbuja.crudo !== "" && (burbuja.texto === "" || burbuja.verCrudo)
                    text: burbuja.crudo
                    color: "#9fe2ff"
                    font.family: "monospace"
                    font.pixelSize: r.f * 0.75
                    font.bold: true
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
            font.pixelSize: r.f * 0.8
            font.bold: true
            text: "Poné la dirección de tu servidor jsonwss y tocá Conectar.\nTodo JSON que mande cualquier cliente de la sala va a aparecer acá."
        }
    }

    // ---------- Controles grandes y de alto contraste ----------
    component BotonG: Button {
        id: bg
        padding: r.f * 0.35
        leftPadding: r.f * 0.6
        rightPadding: r.f * 0.6
        contentItem: Text {
            text: bg.text
            font: bg.font
            color: bg.enabled ? "#ffffff" : "#808080"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            Accessible.ignored: true
        }
        background: Rectangle {
            implicitHeight: r.f * 2.2
            radius: r.f * 0.3
            color: bg.down ? "#404040" : "#000000"
            border.color: bg.enabled ? "#ffffff" : "#606060"
            border.width: Math.max(2, r.f * 0.12)
        }
    }

    component CampoG: TextField {
        id: cg
        color: "#ffffff"
        placeholderTextColor: "#a0a0a0"
        selectionColor: "#ffffff"
        selectedTextColor: "#000000"
        padding: r.f * 0.35
        background: Rectangle {
            implicitHeight: r.f * 2.2
            radius: r.f * 0.25
            color: "#000000"
            border.color: cg.activeFocus ? "#ffe14d" : (cg.enabled ? "#ffffff" : "#606060")
            border.width: cg.activeFocus ? Math.max(3, r.f * 0.18) : Math.max(2, r.f * 0.1)
        }
    }

    Component.onCompleted: {
        if (cfg.url !== "" && cfg.nombre !== "") conectar()
    }
}

import QtQuick
import QtMultimedia

// Muestra la cámara frontal (la que te mira) a pantalla completa.

Item {
    id: r
    anchors.fill: parent

    property real fs: 16
    property bool espejo: true      // como un espejo: tu derecha queda a la derecha
    property bool usarFrontal: true
    property string errorCam: ""

    // TalkBack (objeto que agrega Runik; si no existe, no pasa nada)
    function decir(t) {
        if (t !== "" && typeof accesibilidad !== "undefined") accesibilidad.anunciar(t)
    }
    onEspejoChanged: decir(espejo ? "Espejo activado" : "Espejo desactivado")

    // ---------- Permiso ----------
    // 1 = concedido. Si Permiso.qml no carga (sin QtCore), se intenta igual.
    property int permiso: lPerm.status === Loader.Ready ? lPerm.item.estado
                        : (lPerm.status === Loader.Error ? 1 : 0)

    Loader { id: lPerm; source: "Permiso.qml" }

    // ---------- Elegir cámara ----------
    MediaDevices { id: md }

    function buscarCamara(frontal) {
        let L = md.videoInputs
        let pos = frontal ? CameraDevice.FrontFace : CameraDevice.BackFace
        for (let i = 0; i < L.length; i++) {
            if (L[i].position === pos) return L[i]
        }
        return null
    }

    property bool hayFrontal: { md.videoInputs; return buscarCamara(true) !== null }
    property int reintentos: 0
    property string paso: "inicio"
    property string formato: ""
    property bool verDiag: true
    property string nombreCam: cam.cameraDevice ? cam.cameraDevice.description : ""

    // Elige un formato de video moderado (hasta 1280x720) que la cámara soporte.
    function elegirFormato(d) {
        let F = d.videoFormats
        let mejor = null
        for (let i = 0; i < F.length; i++) {
            let f = F[i]
            if (!f.pixelFormat) continue   // 0 = formato inválido
            let w = f.resolution.width, h = f.resolution.height
            if (w > 1280 || h > 1280) continue
            if (!mejor || w * h > mejor.resolution.width * mejor.resolution.height) mejor = f
        }
        return mejor
    }

    // Abre la cámara paso a paso: primero apaga, después elige equipo y formato,
    // y recién ahí enciende (abrirla dos veces seguidas en Android da error).
    function abrir() {
        cam.active = false
        r.errorCam = ""
        tAbrir.restart()
    }
    Timer {
        id: tAbrir
        interval: 400
        onTriggered: {
            try {
                if (r.permiso !== 1) { r.paso = "esperando permiso"; return }
                if (md.videoInputs.length === 0) { r.paso = "sin cámaras en la lista"; return }
                let d = r.buscarCamara(r.usarFrontal)
                if (!d) d = md.defaultVideoInput
                cam.cameraDevice = d
                let f = null
                try { f = r.elegirFormato(d) } catch (e) { console.log("formato: " + e) }
                if (f) cam.cameraFormat = f
                r.formato = f ? (f.resolution.width + "x" + f.resolution.height) : "por defecto"
                r.paso = "encendiendo"
                cam.active = true
                r.paso = cam.active ? "encendida" : "no encendió"
            } catch (e) {
                r.errorCam = "Error en QML: " + e
                r.paso = "falló"
            }
        }
    }
    onPermisoChanged: if (permiso === 1) abrir()
    onUsarFrontalChanged: { decir(usarFrontal ? "Cámara frontal" : "Cámara trasera"); reintentos = 0; abrir() }
    Connections { target: md; function onVideoInputsChanged() { if (!cam.active) r.abrir() } }
    Component.onCompleted: { decir("Cámara frontal"); if (permiso === 1) abrir() }

    Camera {
        id: cam
        active: false
        onErrorOccurred: function(error, errorString) {
            r.errorCam = (errorString !== "" ? errorString : "Error de cámara") + " (código " + error + ")"
            console.log("Error de cámara: " + r.errorCam)
            // Un reintento automático: a veces la cámara sigue ocupada un instante.
            if (r.reintentos < 1) { r.reintentos++; r.abrir() }
        }
        onActiveChanged: if (active) r.errorCam = ""
    }

    CaptureSession {
        camera: cam
        videoOutput: vo
    }

    VideoOutput {
        id: vo
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        transform: Scale {
            origin.x: vo.width / 2
            xScale: (r.espejo && r.usarFrontal) ? -1 : 1
        }
    }

    // ---------- Mensajes ----------
    Rectangle {
        visible: txtMsj.text !== ""
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.85, txtMsj.implicitWidth + r.fs * 2)
        height: txtMsj.paintedHeight + r.fs * 2
        radius: r.fs * 0.5
        color: "#c0101018"
        border.color: "#6070a0"
        Text {
            id: txtMsj
            onTextChanged: r.decir(text)
            anchors.centerIn: parent
            width: parent.width - r.fs * 2
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "white"
            font.pixelSize: r.fs * 0.85
            text: {
                if (r.permiso === 2) return "Runik no tiene permiso para usar la cámara.\nActivalo en Ajustes → Apps → Runik → Permisos."
                if (r.permiso === 0) return "Pidiendo permiso para la cámara…"
                if (md.videoInputs.length === 0) return "No se encontró ninguna cámara."
                if (r.errorCam !== "") return "⚠ " + r.errorCam + (r.nombreCam !== "" ? "\nCámara: " + r.nombreCam : "")
                if (r.usarFrontal && !r.hayFrontal) return "No hay cámara frontal, se muestra la disponible."
                return ""
            }
        }
    }

    // ---------- Diagnóstico (tocar para ocultar) ----------
    Rectangle {
        visible: r.verDiag
        x: r.fs * 0.5
        y: r.SafeArea.margins.top + r.fs * 0.5
        width: Math.min(parent.width - r.fs, txtDiag.implicitWidth + r.fs)
        height: txtDiag.implicitHeight + r.fs
        radius: r.fs * 0.3
        color: "#b0000000"
        Text {
            id: txtDiag
            x: r.fs * 0.5; y: r.fs * 0.5
            width: Math.min(implicitWidth, r.width - r.fs * 2)
            wrapMode: Text.WrapAnywhere
            color: "#a0ffa0"
            font.pixelSize: r.fs * 0.55
            text: {
                let L = ["Permiso: " + ["sin decidir", "concedido", "denegado"][r.permiso],
                         "Paso: " + r.paso,
                         "Activa: " + cam.active,
                         "Cámara: " + r.nombreCam + "  " + r.formato]
                let V = md.videoInputs
                L.push("Cámaras: " + V.length)
                for (let i = 0; i < V.length; i++)
                    L.push("  " + V[i].description + " (pos " + V[i].position + ")")
                if (r.errorCam !== "") L.push("Error: " + r.errorCam)
                return L.join("\n")
            }
        }
        MouseArea { anchors.fill: parent; onClicked: r.verDiag = false }
    }

    // ---------- Botones ----------
    Flow {
        id: barra
        x: r.fs * 0.5
        anchors.bottom: parent.bottom
        // SafeArea: que la barra de navegación de Android no tape los botones
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.fs * 1.2
        width: parent.width - r.fs
        spacing: r.fs * 0.6

        Boton {
            fs: r.fs
            texto: r.usarFrontal ? "Cámara trasera" : "Cámara frontal"
            visible: md.videoInputs.length > 1
            onClick: r.usarFrontal = !r.usarFrontal
        }
        Boton {
            fs: r.fs
            texto: r.espejo ? "Espejo: sí" : "Espejo: no"
            visible: r.usarFrontal
            onClick: r.espejo = !r.espejo
        }
        Boton {
            fs: r.fs
            texto: "Reintentar"
            visible: r.errorCam !== ""
            onClick: { r.reintentos = 0; r.abrir() }
        }
        Boton {
            fs: r.fs
            texto: "Permiso"
            visible: r.permiso === 2 && lPerm.status === Loader.Ready
            onClick: lPerm.item.pedir()
        }
        Boton { fs: r.fs; texto: "Diag."; visible: !r.verDiag; onClick: r.verDiag = true }
        Boton { fs: r.fs; texto: "Salir"; onClick: Qt.quit() }
    }

    component Boton: Rectangle {
        id: b
        property string texto: ""
        property real fs: 16
        signal click()
        width: t.implicitWidth + fs * 1.4
        height: fs * 2.4
        radius: height / 2
        color: ma.pressed ? "#c03a4060" : "#a02a3050"
        border.color: "#6070a0"
        // TalkBack: lo lee como botón y el doble toque llama a click()
        Accessible.role: Accessible.Button
        Accessible.name: b.texto
        Accessible.focusable: true
        Accessible.onPressAction: b.click()
        Text { id: t; anchors.centerIn: parent; text: b.texto; color: "white"; font.pixelSize: b.fs * 0.8; Accessible.ignored: true }
        MouseArea { id: ma; anchors.fill: parent; onClicked: b.click() }
    }
}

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
    property bool verDiag: false
    property string version: "8 (acercar y alejar)"   // para saber qué versión bajó Runik

    // Muestra el diagnóstico y lo copia al portapapeles de Runik para pegarlo en el chat.
    function copiarDiag() {
        r.verDiag = true
        let ok = false
        try { clipboard.setText(txtDiag.text); ok = true } catch (e) { console.log("Portapapeles: " + e) }
        r.avisoCopia = ok ? "Diagnóstico copiado" : "No se pudo copiar"
        decir(r.avisoCopia)
        tAviso.restart()
    }
    property string avisoCopia: ""
    Timer { id: tAviso; interval: 2500; onTriggered: r.avisoCopia = "" }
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
            r.evento("error: " + r.errorCam)
            // Un reintento automático: a veces la cámara sigue ocupada un instante.
            if (r.reintentos < 1) { r.reintentos++; r.abrir() }
        }
        onActiveChanged: {
            if (active) {
                r.errorCam = ""
                // Volver a aplicar el acercamiento (al cambiar de cámara o reiniciarla)
                if (r.zoomCamara) zoomFactor = Math.min(maximumZoomFactor, Math.max(1, r.zoom))
            }
            r.evento("cámara activa=" + active)
        }
    }

    CaptureSession {
        camera: cam
        videoOutput: vo
    }

    // ---------- Visor: pantalla completa o flotante ----------
    property bool flotante: false
    property bool redondo: false
    property bool hayPip: typeof ventana !== "undefined" && ventana.pipDisponible
    property bool enPip: typeof ventana !== "undefined" && ventana.pip
    property bool completo: !flotante || enPip

    // ---------- Acercar / alejar ----------
    // zoom > 1 acerca; zoom < 1 aleja (se ve más de la imagen, con bordes).
    property real zoom: 1.0
    property bool zoomCamara: cam.maximumZoomFactor > 1.01     // la cámara tiene zoom propio
    property real zoomDigital: (zoomCamara && zoom >= 1) ? 1.0 : zoom
    onZoomChanged: {
        if (zoomCamara) cam.zoomFactor = Math.min(cam.maximumZoomFactor, Math.max(1, zoom))
    }
    function acercar() { zoom = Math.min(4, Math.round(zoom * 125) / 100); decir("Acercar, " + zoom.toFixed(1) + " veces") }
    function alejar()  { zoom = Math.max(0.5, Math.round(zoom / 1.25 * 100) / 100); decir("Alejar, " + zoom.toFixed(1) + " veces") }
    // Tamaño real de la ventanita (Runik lo informa en ventana.ancho / ventana.alto)
    property int pipAncho: (typeof ventana !== "undefined" && ventana.ancho) ? ventana.ancho : 0
    property int pipAlto: (typeof ventana !== "undefined" && ventana.alto) ? ventana.alto : 0
    property bool pipOk: enPip && pipAncho > 0 && pipAlto > 0

    // Cambia el tamaño del visor flotante sin que se salga de la pantalla.
    function tamanio(w) {
        let maxW = Math.min(r.width - r.fs, r.redondo ? r.height - r.fs : (r.height - r.fs) * 3 / 4)
        marco.width = Math.max(r.fs * 5, Math.min(w, maxW))
        marco.x = Math.max(0, Math.min(marco.x, r.width - marco.width))
        marco.y = Math.max(0, Math.min(marco.y, r.height - marco.height))
    }

    // Ventanita sobre otras apps (imagen en imagen de Android, lo agrega Runik).
    function pedirPip() {
        if (r.hayPip) ventana.entrarPiP(r.redondo ? 1 : 3, r.redondo ? 1 : 4)
    }
    // Con el visor flotante, al tocar Inicio Runik pasa sola a la ventanita.
    function actualizarAutoPip() {
        if (typeof ventana !== "undefined") ventana.autoPiP(r.flotante, r.redondo ? 1 : 3, r.redondo ? 1 : 4)
    }
    onFlotanteChanged: {
        decir(flotante ? "Visor flotante" : "Pantalla completa")
        if (flotante) tamanio(marco.width)
        actualizarAutoPip()
    }
    onRedondoChanged: { decir(redondo ? "Forma redonda" : "Forma rectangular"); tamanio(marco.width); actualizarAutoPip() }
    Component.onDestruction: if (typeof ventana !== "undefined") ventana.autoPiP(false)

    // Mantener la cámara viva al pasar a la ventanita o al volver:
    // se apaga y se vuelve a encender (reinicio), porque Android/Qt pueden pausarla.
    function nombreEstado(st) {
        if (st === Qt.ApplicationActive) return "activa"
        if (st === Qt.ApplicationInactive) return "inactiva"
        if (st === Qt.ApplicationHidden) return "oculta"
        if (st === Qt.ApplicationSuspended) return "suspendida"
        return "?" + st
    }
    function reiniciarCamara(motivo) {
        // Solo si la cámara ya se abrió alguna vez y no hay otra apertura en curso
        if (r.permiso !== 1 || !cam.cameraDevice || tAbrir.running || r.paso !== "encendida") return
        evento("reinicio por " + motivo)
        cam.active = false
        tReactivar.restart()
    }
    Timer {
        id: tReactivar
        interval: 350
        onTriggered: {
            let enFrente = Qt.application.state === Qt.ApplicationActive
            if (!cam.active && r.permiso === 1 && (enFrente || r.enPip)) {
                cam.active = true
                r.evento("cámara encendida (activa=" + cam.active + ")")
            }
        }
    }
    Connections {
        target: Qt.application
        function onStateChanged() {
            r.evento("estado app " + r.nombreEstado(Qt.application.state))
            if (r.enPip || Qt.application.state === Qt.ApplicationActive) r.reiniciarCamara("estado")
        }
    }
    onEnPipChanged: { evento(enPip ? "entró a la ventanita" : "salió de la ventanita"); reiniciarCamara("ventanita") }

    // ---------- Registro y pulso (para diagnosticar la ventanita) ----------
    property var eventos: []
    function evento(t) {
        let d = new Date()
        let e = r.eventos.slice(-11)
        e.push(Qt.formatTime(d, "hh:mm:ss") + " " + t)
        r.eventos = e
    }
    property int pulso: 0          // sube cada medio segundo si la app sigue dibujando
    property int cuadros: 0        // cuadros que llegan de la cámara
    property int cuadrosSeg: 0
    property int cuadrosAnt: 0
    property bool verPulso: true
    Timer {
        interval: 500; running: true; repeat: true
        onTriggered: {
            r.pulso++
            if (r.pulso % 2 === 0) { r.cuadrosSeg = r.cuadros - r.cuadrosAnt; r.cuadrosAnt = r.cuadros }
        }
    }
    Connections {
        target: vo.videoSink
        function onVideoFrameChanged() { r.cuadros++ }
    }

    // Fondo cuando el visor flota dentro de la app
    Rectangle {
        anchors.fill: parent
        visible: !r.completo
        gradient: Gradient {
            GradientStop { position: 0; color: "#1a2238" }
            GradientStop { position: 1; color: "#06080f" }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Arrastrá el visor para moverlo.\nPellizcá o usá la esquina para cambiar el tamaño.\nDoble toque: pantalla completa."
            color: "#506080"
            font.pixelSize: r.fs * 0.7
            Accessible.ignored: true
        }
    }

    // Lugar y tamaño del visor flotante (lo mueven los gestos)
    Item {
        id: marco
        visible: false
        width: Math.min(r.width, r.height) * 0.45
        height: r.redondo ? width : width * 4 / 3
        x: r.width - width - r.fs
        y: r.SafeArea.margins.top + r.fs * 3
    }

    Item {
        id: visor
        // En la ventanita, Android muestra solo la esquina inferior izquierda de la
        // ventana de Qt (si Qt no la achica): el visor se pone justo ahí.
        x: r.completo ? 0 : marco.x
        y: r.pipOk ? Math.max(0, r.height - r.pipAlto) : (r.completo ? 0 : marco.y)
        width: r.pipOk ? Math.min(r.width, r.pipAncho) : (r.completo ? r.width : marco.width)
        height: r.pipOk ? Math.min(r.height, r.pipAlto) : (r.completo ? r.height : marco.height)
        Accessible.role: Accessible.Graphic
        Accessible.name: r.completo ? "Vista de la cámara" : "Visor flotante de la cámara"

        Item {
            id: contenido
            anchors.fill: parent
            clip: true
            layer.enabled: lMascara.status === Loader.Ready
            visible: lMascara.status !== Loader.Ready
            VideoOutput {
                id: vo
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                // Acercamiento digital (si la cámara no tiene zoom propio, o para alejar < 1)
                scale: r.zoomDigital
                Behavior on scale { NumberAnimation { duration: 150 } }
                transform: Scale {
                    origin.x: vo.width / 2
                    xScale: (r.espejo && r.usarFrontal) ? -1 : 1
                }
            }
        }
        // Recorte redondo (QtQuick.Effects). Si no está disponible, queda rectangular.
        Loader {
            id: lMascara
            anchors.fill: parent
            active: r.redondo && !r.completo
            source: "Mascara.qml"
            onLoaded: item.fuente = contenido
        }
        Rectangle {
            anchors.fill: parent
            visible: !r.completo
            color: "transparent"
            border.color: "#d0ffffff"
            border.width: 2
            radius: lMascara.status === Loader.Ready ? width / 2 : r.fs * 0.4
        }

        DragHandler {
            id: arrastre
            enabled: !r.completo
            target: marco
            xAxis.minimum: 0
            xAxis.maximum: r.width - marco.width
            yAxis.minimum: 0
            yAxis.maximum: r.height - marco.height
        }
        PinchHandler {
            enabled: !r.completo
            target: null
            property real w0: 0
            onActiveChanged: if (active) w0 = marco.width
            onActiveScaleChanged: if (active) r.tamanio(w0 * activeScale)
        }
        WheelHandler {
            enabled: !r.completo
            target: null
            onWheel: function(ev) { r.tamanio(marco.width * (ev.angleDelta.y > 0 ? 1.1 : 0.9)) }
        }
        TapHandler {
            enabled: !r.enPip
            onDoubleTapped: r.flotante = !r.flotante
        }

        // Botoncitos para acercar / alejar (no se ven en la ventanita:
        // ahí Android no deja tocar la app; el acercamiento elegido se mantiene)
        Row {
            visible: !r.enPip
            x: lado * 0.3; y: lado * 0.3
            spacing: lado * 0.3
            property real lado: Math.max(26, Math.min(visor.width, visor.height) * 0.11)
            Repeater {
                model: [{ t: "−", n: "Alejar" }, { t: "+", n: "Acercar" }]
                Rectangle {
                    width: parent.lado; height: width; radius: width / 2
                    color: maZoom.pressed ? "#e0ffffff" : "#90000000"
                    border.color: "#e0ffffff"; border.width: 1.5
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.n
                    Accessible.focusable: true
                    Accessible.onPressAction: modelData.n === "Acercar" ? r.acercar() : r.alejar()
                    Text {
                        anchors.centerIn: parent
                        text: modelData.t
                        color: maZoom.pressed ? "black" : "white"
                        font.pixelSize: parent.width * 0.7
                        font.bold: true
                        Accessible.ignored: true
                    }
                    MouseArea {
                        id: maZoom
                        anchors.fill: parent
                        onClicked: modelData.n === "Acercar" ? r.acercar() : r.alejar()
                    }
                }
            }
            Text {
                visible: Math.abs(r.zoom - 1) > 0.01
                anchors.verticalCenter: parent.verticalCenter
                text: r.zoom.toFixed(1) + "×"
                color: "white"
                style: Text.Outline; styleColor: "black"
                font.pixelSize: parent.lado * 0.5
                Accessible.ignored: true
            }
        }

        // Esquina para cambiar el tamaño
        Rectangle {
            visible: !r.completo
            width: r.fs * 2; height: width; radius: width / 2
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: -width * 0.2
            anchors.bottomMargin: -width * 0.2
            color: "#e0ffffff"
            Accessible.ignored: true
            Text { anchors.centerIn: parent; text: "⤡"; font.pixelSize: r.fs * 1.1; color: "#203050" }
            DragHandler {
                target: null
                property real w0: 0
                onActiveChanged: if (active) w0 = marco.width
                onTranslationChanged: if (active) r.tamanio(w0 + Math.max(translation.x, translation.y * (r.redondo ? 1 : 0.75)))
            }
        }
    }

    // ---------- Mensajes ----------
    Rectangle {
        visible: txtMsj.text !== "" && !r.enPip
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
        visible: r.verDiag && !r.enPip
        x: r.fs * 0.5
        y: r.SafeArea.margins.top + r.fs * 0.5
        width: Math.min(parent.width - r.fs, txtDiag.implicitWidth + r.fs)
        height: txtDiag.implicitHeight + r.fs + (r.avisoCopia !== "" ? r.fs : 0)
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
                let L = ["Versión: " + r.version,
                         "Permiso: " + ["sin decidir", "concedido", "denegado"][r.permiso],
                         "Paso: " + r.paso,
                         "Activa: " + cam.active,
                         "Cámara: " + r.nombreCam + "  " + r.formato]
                let V = md.videoInputs
                L.push("Cámaras: " + V.length)
                for (let i = 0; i < V.length; i++)
                    L.push("  " + V[i].description + " (pos " + V[i].position + ")")
                if (r.errorCam !== "") L.push("Error: " + r.errorCam)
                let sa = r.SafeArea.margins
                L.push("App: " + Math.round(r.width) + "x" + Math.round(r.height)
                       + "  Pantalla: " + Screen.width + "x" + Screen.height
                       + "  Orientación: " + Screen.orientation)
                L.push("Área segura: arr " + Math.round(sa.top) + " abj " + Math.round(sa.bottom)
                       + " izq " + Math.round(sa.left) + " der " + Math.round(sa.right))
                L.push("Botones: x " + Math.round(barra.x) + " y " + Math.round(barra.y)
                       + " ancho " + Math.round(barra.width) + " alto " + Math.round(barra.height))
                L.push("Visor: " + (r.flotante ? "flotante" : "completo") + (r.enPip ? " (imagen en imagen)" : "")
                       + "  Ventana Android: " + r.pipAncho + "x" + r.pipAlto
                       + "  Visor: " + Math.round(visor.x) + "," + Math.round(visor.y) + " " + Math.round(visor.width) + "x" + Math.round(visor.height))
                L.push("Zoom: " + r.zoom.toFixed(2) + (r.zoomCamara ? " (de la cámara, máx " + cam.maximumZoomFactor.toFixed(1) + ")" : " (digital)"))
                L.push("Pulso: " + r.pulso + "  Cuadros: " + r.cuadros + " (" + r.cuadrosSeg + "/s)")
                L.push("Eventos:")
                for (let k = 0; k < r.eventos.length; k++) L.push("  " + r.eventos[k])
                return L.join("\n")
            }
        }
        Text {
            visible: r.avisoCopia !== ""
            anchors.top: txtDiag.bottom
            x: r.fs * 0.5
            text: "✓ " + r.avisoCopia + " (tocar el panel para cerrarlo)"
            color: "white"
            font.pixelSize: r.fs * 0.55
            Accessible.ignored: true
        }
        MouseArea { anchors.fill: parent; onClicked: r.verDiag = false }
    }

    // ---------- Botones ----------
    Flow {
        id: barra
        visible: !r.enPip
        // Ancho visible: lo menor entre la app y la pantalla, menos los bordes seguros
        property real anchoVisible: Math.min(r.width, Screen.width) - r.SafeArea.margins.left - r.SafeArea.margins.right
        width: anchoVisible * 0.92
        x: r.SafeArea.margins.left + (anchoVisible - width) / 2
        anchors.bottom: parent.bottom
        // SafeArea: que la barra de navegación de Android no tape los botones
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.fs * 1.2
        spacing: r.fs * 0.5

        Boton {
            fs: r.fs
            texto: r.flotante ? "Pantalla completa" : "Flotante"
            onClick: r.flotante = !r.flotante
        }
        Boton { fs: r.fs; texto: "Achicar"; visible: r.flotante; onClick: r.tamanio(marco.width * 0.8) }
        Boton { fs: r.fs; texto: "Agrandar"; visible: r.flotante; onClick: r.tamanio(marco.width * 1.25) }
        Boton {
            fs: r.fs
            texto: r.redondo ? "Forma: redonda" : "Forma: rectangular"
            visible: r.flotante
            onClick: r.redondo = !r.redondo
        }
        Boton {
            fs: r.fs
            texto: "Sobre otras apps"
            visible: r.hayPip
            onClick: r.pedirPip()
        }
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
        Boton { fs: r.fs; texto: "Diag."; onClick: r.copiarDiag() }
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

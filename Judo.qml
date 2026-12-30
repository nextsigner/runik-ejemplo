import QtQuick
import QtCore
import "tecnicas.js" as Tecnicas

// Tres pantallas: los cinturones, las técnicas de un cinturón y la técnica, con los dos judocas en 3D y la voz.
Rectangle {
    id: r
    anchors.fill: parent
    color: "black"
    property real fs: 20
    readonly property real m: fs * 0.8
    readonly property bool apaisado: width > height      // acostado (landscape). Si no, vertical (portrait)
    readonly property bool grabando: grabador.activo
    readonly property bool filmando: grabador.filmando    // la pantalla como sale en el video: sin botones
    readonly property color destacado: "#ffd400"

    property int cinturon: -1            // -1: la lista de cinturones
    property string tecnica: ""          // "": la lista de técnicas
    property int fase: 0                 // 0 a 2
    property bool recorrido: false       // se está escuchando la explicación completa
    property bool loop: false            // la técnica entera, repetida, sin voz. Sigue al cambiar de técnica
    property int momento: -1             // qué se está diciendo: -1 presentación, 0 a 2 fases, 3 punto clave

    readonly property var datos: cinturon >= 0 ? Tecnicas.CINTURONES[cinturon] : null
    readonly property var t: tecnica !== "" ? Tecnicas.T[tecnica] : null

    Settings {
        id: ajustes
        category: "judo"
        property int velocidad: 1        // la voz: 0 lenta, 1 normal, 2 rápida
        property bool lenta: false       // cámara lenta
    }

    // ---------- Navegación ----------
    // true si volvió una pantalla; false si ya estaba en la primera (main.qml cierra la app)
    function atras() {
        if (grabando) { grabador.cancelar(); return true }
        callar()
        if (tecnica !== "") { tecnica = ""; return true }
        if (cinturon >= 0) { cinturon = -1; return true }
        return false
    }
    function abrir(id) {
        callar()
        avisoVideo = ""
        tecnica = id
        fase = 0
        if (loop) ponerLoop(true)
        else empezar()
    }
    function vecina(d) {
        let L = Tecnicas.lista(cinturon), i = L.indexOf(tecnica)
        abrir(L[(i + d + L.length) % L.length])
    }
    function irAFase(i) {
        if (i < 0 || i > 2) return
        fase = i
        loop = false
        dibujo.completa = false
        dibujo.mostrar(tecnica, i)
    }

    // ---------- Voz ----------
    property var tts: null
    property bool hablando: false        // hay un texto pedido y todavía no terminó
    property bool empezo: false          // el motor ya avisó que lo está diciendo
    property string pendiente: ""
    property string avisoVoz: ""

    function crearVoz() {
        try {
            tts = Qt.createQmlObject("import QtTextToSpeech; TextToSpeech { }", r, "tts")
            try { tts.locale = Qt.locale("es_AR") } catch (e) { }
            tts.stateChanged.connect(cambioVoz)
            avisoVoz = ""
        } catch (e) {
            tts = null
            avisoVoz = "Esta versión de Runik no trae la voz. Actualizá Runik."
            console.log("judo, voz: " + e)
        }
    }
    function cambioVoz() {
        if (tts.state === 3) {           // error
            avisoVoz = "No se pudo usar la voz del teléfono: " + tts.errorString()
            callar()
        } else if (tts.state === 1) {    // hablando
            if (hablando) empezo = true
        } else if (tts.state === 0) {    // listo
            if (pendiente !== "") tDecir.restart()
            else if (hablando && empezo) { hablando = false; empezo = false; termino() }
        }
    }
    function decir(texto) {
        if (!tts) crearVoz()
        if (!tts) { recorrido = false; return }
        hablando = true
        empezo = false
        pendiente = texto
        if (tts.state === 1 || tts.state === 2) tts.stop()
        tDecir.restart()
    }
    // Un respiro entre frases. También evita confundir el final de lo anterior con el de lo nuevo.
    Timer {
        id: tDecir
        interval: 300
        onTriggered: {
            if (r.pendiente === "" || !r.tts || r.tts.state !== 0) return      // si el motor no está listo, sigue cambioVoz()
            let x = r.pendiente
            r.pendiente = ""
            r.empezo = false
            r.tts.rate = [-0.35, -0.1, 0.2][ajustes.velocidad]
            r.tts.say(x)
        }
    }
    function callar() {
        tDecir.stop()
        recorrido = false
        hablando = false
        empezo = false
        pendiente = ""
        if (tts && (tts.state === 1 || tts.state === 2)) tts.stop()
    }
    // La explicación completa: presentación, las tres fases con su dibujo y el punto clave
    function empezar() {
        recorrido = true
        momento = -1
        irAFase(0)
        decir(Tecnicas.dicho(tecnica, -1))
    }
    function termino() {
        if (!recorrido) return
        momento++
        if (momento > 3) { recorrido = false; return }
        if (momento < 3) irAFase(momento)
        decir(Tecnicas.dicho(tecnica, momento))
    }
    function tocarFase(i) {
        callar()
        momento = i
        irAFase(i)
        decir(Tecnicas.dicho(tecnica, i))
    }
    // La técnica entera, de corrido y repetida, sin voz
    function ponerLoop(si) {
        callar()
        if (!si) { irAFase(fase); return }
        loop = true
        fase = 0
        dibujo.completa = true
        dibujo.mostrar(tecnica, 0)
    }
    function escucharODetener() {
        if (hablando) callar()
        else empezar()
    }
    Component.onCompleted: crearVoz()
    Component.onDestruction: callar()
    Connections {
        target: Qt.application
        function onStateChanged() { if (Qt.application.state !== Qt.ApplicationActive) r.callar() }
    }

    // ---------- Video ----------
    property string avisoVideo: ""
    property bool avisoMalo: false
    // Ctrl+G: graba en Descargas el video de la técnica que se está viendo. Solo con la pantalla en vertical.
    function grabar() {
        if (grabando) { grabador.cancelar(); return }
        callar()
        if (apaisado) { avisar("Para grabar el video, poné el celular en vertical.", true); return }
        avisoVideo = ""
        loop = false
        grabador.empezar(tecnica)
    }
    function avisar(texto, malo) {
        avisoMalo = malo
        avisoVideo = texto
        flTexto.contentY = 0
        if (typeof accesibilidad !== "undefined") accesibilidad.anunciar(texto)
    }

    // ---------- Teclado ----------
    Shortcut { sequence: "Ctrl+G"; autoRepeat: false; enabled: r.tecnica !== ""; onActivated: r.grabar() }
    Shortcut { sequence: "Esc"; onActivated: if (!r.atras()) Qt.quit() }
    Shortcut { sequence: "Space"; enabled: r.tecnica !== "" && !r.grabando; onActivated: r.escucharODetener() }
    Shortcut { sequence: "Right"; enabled: r.tecnica !== "" && !r.grabando; onActivated: if (r.fase < 2) r.tocarFase(r.fase + 1) }
    Shortcut { sequence: "Left"; enabled: r.tecnica !== "" && !r.grabando; onActivated: if (r.fase > 0) r.tocarFase(r.fase - 1) }
    Shortcut { sequence: "Ctrl+L"; autoRepeat: false; enabled: r.tecnica !== "" && !r.grabando; onActivated: r.ponerLoop(!r.loop) }
    Shortcut { sequence: "Ctrl+Right"; enabled: r.tecnica !== "" && !r.grabando; onActivated: dibujo.girar(-15) }
    Shortcut { sequence: "Ctrl+Left"; enabled: r.tecnica !== "" && !r.grabando; onActivated: dibujo.girar(15) }
    Shortcut { sequence: "Ctrl+Up"; enabled: r.tecnica !== "" && !r.grabando; onActivated: dibujo.subir(8) }
    Shortcut { sequence: "Ctrl+Down"; enabled: r.tecnica !== "" && !r.grabando; onActivated: dibujo.subir(-8) }
    Shortcut { sequence: "L"; autoRepeat: false; enabled: r.tecnica !== "" && !r.grabando; onActivated: ajustes.lenta = !ajustes.lenta }
    Shortcut { sequence: "Down"; enabled: r.tecnica !== "" && !r.grabando; onActivated: r.vecina(1) }
    Shortcut { sequence: "Up"; enabled: r.tecnica !== "" && !r.grabando; onActivated: r.vecina(-1) }

    // ---------- Piezas ----------
    component Letra: Text {
        color: "white"
        font.bold: true
        font.pixelSize: r.fs
        wrapMode: Text.WordWrap
    }
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property string leer: texto
        property bool marcado: false
        property bool repite: false          // sigue mientras está apretado
        signal tocado()
        height: r.fs * 2.5
        radius: r.fs * 0.35
        color: ma.pressed ? "#444444" : (marcado ? "white" : "black")
        border.width: Math.max(2, r.fs * 0.12)
        border.color: "white"
        Accessible.role: Accessible.Button
        Accessible.name: leer
        Accessible.onPressAction: b.tocado()
        Letra {
            anchors.centerIn: parent
            width: parent.width - r.fs * 0.4
            height: parent.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.NoWrap
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            text: b.texto
            color: b.marcado && !ma.pressed ? "black" : "white"
            Accessible.ignored: true
        }
        MouseArea { id: ma; anchors.fill: parent; onClicked: if (!b.repite) b.tocado(); onPressed: if (b.repite) b.tocado() }
        Timer { interval: 60; repeat: true; running: b.repite && ma.pressed; onTriggered: b.tocado() }
    }
    // Cinturón dibujado: la cinta con el nudo
    component Cinta: Item {
        id: c
        property color tono: "white"
        Accessible.ignored: true
        Rectangle { y: parent.height * 0.3; width: parent.width; height: parent.height * 0.34; radius: height * 0.2; color: c.tono; border.width: 1; border.color: "#bbbbbb" }
        Rectangle { x: parent.width * 0.36; y: parent.height * 0.42; width: parent.height * 0.26; height: parent.height * 0.6; rotation: 22; color: c.tono; border.width: 1; border.color: "#bbbbbb" }
        Rectangle { x: parent.width * 0.52; y: parent.height * 0.42; width: parent.height * 0.26; height: parent.height * 0.6; rotation: -22; color: c.tono; border.width: 1; border.color: "#bbbbbb" }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.24; width: parent.height * 0.46; height: width; radius: width * 0.25; color: c.tono; border.width: 1; border.color: "#bbbbbb" }
    }

    Item {
        id: zona
        anchors.fill: parent
        anchors.topMargin: r.SafeArea.margins.top + r.m
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.m
        anchors.leftMargin: r.SafeArea.margins.left + r.m
        anchors.rightMargin: r.SafeArea.margins.right + r.m

        // ================= Cinturones =================
        Item {
            anchors.fill: parent
            visible: r.cinturon < 0
            Letra {
                id: titulo
                text: "JUDO"
                font.pixelSize: r.fs * 2
                color: r.destacado
                Accessible.role: Accessible.Heading
                Accessible.name: "Judo. Elegí un cinturón"
            }
            Letra {
                anchors.right: parent.right
                anchors.baseline: titulo.baseline
                text: "Elegí un cinturón"
                Accessible.ignored: true
            }
            ListView {
                id: lvCinturones
                anchors.top: titulo.bottom
                anchors.topMargin: r.m * 0.5
                anchors.bottom: pieCinturones.top
                anchors.bottomMargin: r.m * 0.5
                width: parent.width
                clip: true
                spacing: r.fs * 0.5
                model: Tecnicas.CINTURONES
                // Entran los siete si hay lugar; si no, se desliza
                readonly property real alto: Math.max(r.fs * 3.4, Math.min(r.fs * 6, (height - spacing * 6) / 7))
                delegate: Rectangle {
                    id: dc
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    height: lvCinturones.alto
                    radius: r.fs * 0.4
                    color: maC.pressed ? "#333333" : "black"
                    border.width: Math.max(2, r.fs * 0.12)
                    border.color: "white"
                    Accessible.role: Accessible.Button
                    Accessible.name: "Cinturón " + modelData.nombre + ". " + modelData.detalle + ". " + Tecnicas.lista(index).length + " técnicas"
                    Accessible.onPressAction: abrirCinturon()
                    function abrirCinturon() { r.cinturon = index; lvTecnicas.positionViewAtBeginning() }
                    Cinta {
                        id: cinta
                        x: r.fs * 0.6
                        width: r.fs * 6
                        height: r.fs * 2.6
                        anchors.verticalCenter: parent.verticalCenter
                        tono: dc.modelData.cinta
                    }
                    Column {
                        anchors.left: cinta.right
                        anchors.leftMargin: r.fs * 0.8
                        anchors.right: parent.right
                        anchors.rightMargin: r.fs * 0.5
                        anchors.verticalCenter: parent.verticalCenter
                        Letra { width: parent.width; text: dc.modelData.nombre; font.pixelSize: r.fs * 1.5; Accessible.ignored: true }
                        Letra {
                            width: parent.width
                            text: dc.modelData.detalle + " · " + Tecnicas.lista(dc.index).length
                            font.pixelSize: r.fs * 0.8
                            color: "#dddddd"
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            Accessible.ignored: true
                        }
                    }
                    MouseArea { id: maC; anchors.fill: parent; onClicked: dc.abrirCinturon() }
                }
            }
            Letra {
                id: pieCinturones
                anchors.bottom: parent.bottom
                width: parent.width
                font.pixelSize: r.fs * 0.75
                text: "Tori, de blanco, hace la técnica. Uke, de azul, la recibe. Practicá siempre con un profesor."
            }
        }

        // ================= Técnicas de un cinturón =================
        Item {
            anchors.fill: parent
            visible: r.cinturon >= 0 && r.tecnica === ""
            Boton { id: btnVolver1; width: r.fs * 5.5; texto: "‹ Volver"; leer: "Volver"; onTocado: r.atras() }
            Letra {
                anchors.left: btnVolver1.right
                anchors.leftMargin: r.m
                anchors.right: parent.right
                anchors.verticalCenter: btnVolver1.verticalCenter
                text: r.datos ? "Cinturón " + r.datos.nombre.toLowerCase() : ""
                font.pixelSize: r.fs * 1.4
                color: r.datos && r.datos.nombre !== "Negro" ? r.datos.color : "white"
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            ListView {
                id: lvTecnicas
                anchors.top: btnVolver1.bottom
                anchors.topMargin: r.m
                anchors.bottom: parent.bottom
                width: parent.width
                clip: true
                spacing: r.fs * 0.45
                model: r.cinturon >= 0 ? Tecnicas.renglones(r.cinturon) : []
                delegate: Rectangle {
                    id: dt
                    required property var modelData
                    readonly property bool esTitulo: modelData.titulo !== undefined
                    width: ListView.view.width
                    height: colT.height + r.fs * (esTitulo ? 0.6 : 1)
                    radius: r.fs * 0.35
                    color: maT.pressed ? "#333333" : "black"
                    border.width: esTitulo ? 0 : Math.max(2, r.fs * 0.1)
                    border.color: "white"
                    Accessible.role: esTitulo ? Accessible.Heading : Accessible.Button
                    Accessible.name: esTitulo ? modelData.titulo : modelData.nombre + ". " + modelData.significado
                    Accessible.onPressAction: if (!esTitulo) r.abrir(modelData.id)
                    Column {
                        id: colT
                        anchors.left: parent.left
                        anchors.leftMargin: dt.esTitulo ? 0 : r.fs * 0.7
                        anchors.right: parent.right
                        anchors.rightMargin: r.fs * 0.5
                        anchors.verticalCenter: parent.verticalCenter
                        Letra {
                            width: parent.width
                            text: dt.esTitulo ? dt.modelData.titulo : dt.modelData.nombre
                            font.pixelSize: r.fs * 1.3
                            color: dt.esTitulo ? r.destacado : "white"
                            Accessible.ignored: true
                        }
                        Letra {
                            visible: !dt.esTitulo
                            width: parent.width
                            text: dt.esTitulo ? "" : dt.modelData.significado
                            font.pixelSize: r.fs * 0.85
                            color: "#dddddd"
                            Accessible.ignored: true
                        }
                    }
                    MouseArea { id: maT; anchors.fill: parent; enabled: !dt.esTitulo; onClicked: r.abrir(dt.modelData.id) }
                }
            }
        }

        // ================= La técnica =================
        Item {
            id: xTecnica
            anchors.fill: parent
            visible: r.tecnica !== ""
            readonly property real anchoIzq: r.apaisado ? width * 0.55 : width

            Boton { id: btnVolver2; visible: !r.filmando; width: r.fs * 5.5; texto: "‹ Volver"; leer: "Volver"; onTocado: r.atras() }
            Column {
                id: xNombre
                anchors.left: r.filmando ? parent.left : btnVolver2.right
                anchors.leftMargin: r.filmando ? 0 : r.m
                anchors.right: r.apaisado ? filaVista.left : parent.right
                anchors.rightMargin: r.apaisado ? r.m : 0
                Letra {
                    width: parent.width
                    text: r.t ? r.t[0] : ""
                    font.pixelSize: r.fs * (r.filmando ? 2.2 : 1.5)
                    horizontalAlignment: r.filmando ? Text.AlignHCenter : Text.AlignLeft
                    wrapMode: Text.NoWrap
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: r.fs * 0.8
                    color: r.destacado
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Letra { width: parent.width; text: r.t ? r.t[1] : ""; font.pixelSize: r.fs * (r.filmando ? 1.2 : 0.9); horizontalAlignment: r.filmando ? Text.AlignHCenter : Text.AlignLeft; wrapMode: Text.NoWrap; fontSizeMode: Text.HorizontalFit; minimumPixelSize: r.fs * 0.6 }
            }
            // Cómo se mira: acostado, arriba a la derecha; en vertical, debajo de las fases
            Row {
                id: filaVista
                visible: !r.filmando
                spacing: r.fs * 0.4
                width: r.apaisado ? r.fs * 19 : xTecnica.width
                x: xTecnica.width - width
                y: r.apaisado ? 0 : filaFases.y + filaFases.height + r.fs * 0.4
                readonly property real ancho: (width - spacing * 3) / 4
                Boton { width: filaVista.ancho; texto: "Loop"; leer: "Repetir la técnica entera, sin voz, " + (r.loop ? "sí" : "no"); marcado: r.loop; onTocado: r.ponerLoop(!r.loop) }
                Boton { width: filaVista.ancho; texto: "Lento"; leer: "Cámara lenta, " + (ajustes.lenta ? "sí" : "no"); marcado: ajustes.lenta; onTocado: ajustes.lenta = !ajustes.lenta }
                Boton { width: filaVista.ancho; texto: "‹ Girar"; leer: "Girar la vista a la izquierda"; repite: true; onTocado: dibujo.girar(15) }
                Boton { width: filaVista.ancho; texto: "Girar ›"; leer: "Girar la vista a la derecha"; repite: true; onTocado: dibujo.girar(-15) }
            }

            Escena {
                id: dibujo
                readonly property real arriba: Math.max(btnVolver2.height, xNombre.height) + r.m * 0.6
                y: arriba
                width: xTecnica.anchoIzq
                // En vertical deja lugar para el texto; acostado, usa todo el alto
                height: r.apaisado ? parent.height - y - filaFases.height - r.m * 0.6
                                   : r.filmando ? Math.min(width * 1.25, parent.height * 0.58)
                                   : Math.min(width * 0.8, parent.height * 0.42)
                clip: true
                activa: xTecnica.visible && (Qt.application.state === Qt.ApplicationActive || r.filmando)
                lenta: r.grabando ? grabador.lenta : ajustes.lenta
                onPasoA: (f) => r.fase = f
                Accessible.role: Accessible.Graphic
                Accessible.name: r.t ? "Animación de " + r.t[0] + ", " + Tecnicas.fases(r.tecnica)[r.fase].toLowerCase() : ""
            }
            Row {
                id: filaFases
                anchors.top: dibujo.bottom
                anchors.topMargin: r.m * 0.5
                width: xTecnica.anchoIzq
                spacing: r.fs * 0.4
                Repeater {
                    model: r.tecnica !== "" ? Tecnicas.fases(r.tecnica) : []
                    Boton {
                        required property string modelData
                        required property int index
                        width: (filaFases.width - filaFases.spacing * 2) / 3
                        texto: (index + 1) + " " + modelData
                        leer: modelData.toLowerCase() + (marcado ? ", elegida" : "")
                        marcado: r.fase === index
                        onTocado: r.tocarFase(index)
                    }
                }
            }

            Flickable {
                id: flTexto
                visible: !r.filmando
                x: r.apaisado ? xTecnica.anchoIzq + r.m : 0
                y: r.apaisado ? dibujo.arriba : filaVista.y + filaVista.height + r.m * 0.6
                width: r.apaisado ? parent.width - x : parent.width
                height: botones.y - y - r.m * 0.5
                contentHeight: colTexto.height
                clip: true
                Column {
                    id: colTexto
                    width: flTexto.width
                    spacing: r.fs * 0.6
                    Letra { visible: r.avisoVideo !== ""; width: parent.width; text: r.avisoVideo; color: r.avisoMalo ? "#ff8a80" : "#8dff9a"; font.pixelSize: r.fs * 1.1 }
                    Letra { visible: r.avisoVoz !== ""; width: parent.width; text: r.avisoVoz; color: "#ff8a80"; font.pixelSize: r.fs * 0.85 }
                    Letra { width: parent.width; text: r.t ? r.t[4 + r.fase] : ""; font.pixelSize: r.fs * 1.15; lineHeight: 1.1 }
                    Letra { width: parent.width; text: r.t ? "Para recordar: " + r.t[7] : ""; color: r.destacado }
                    Letra { width: parent.width; text: r.t ? r.t[2] + ". " + r.t[3] : ""; color: "#dddddd"; font.pixelSize: r.fs * 0.9 }
                    Letra { visible: !r.apaisado; width: parent.width; text: "Ctrl + G: grabar un video de esta técnica"; color: "#dddddd"; font.pixelSize: r.fs * 0.9 }
                }
                Connections {
                    target: r
                    function onFaseChanged() { flTexto.contentY = 0 }
                    function onTecnicaChanged() { flTexto.contentY = 0 }
                }
            }

            // En el video, el texto de la fase ocupa lo que queda
            Letra {
                visible: r.filmando
                y: filaFases.y + filaFases.height + r.m
                width: parent.width
                height: parent.height - y
                text: r.t ? r.t[4 + r.fase] : ""
                font.pixelSize: r.fs * 1.5
                fontSizeMode: Text.Fit
                minimumPixelSize: 10
                lineHeight: 1.1
            }

            Column {
                id: botones
                visible: !r.filmando
                anchors.bottom: parent.bottom
                x: flTexto.x
                width: flTexto.width
                spacing: r.fs * 0.4
                Row {
                    width: parent.width
                    spacing: r.fs * 0.4
                    Boton {
                        width: parent.width * 0.62
                        texto: r.hablando ? "■ Detener" : "▶ Escuchar todo"
                        leer: r.hablando ? "Detener" : "Escuchar la explicación completa"
                        marcado: true
                        onTocado: r.escucharODetener()
                    }
                    Boton {
                        width: parent.width * 0.38 - parent.spacing
                        texto: "Voz " + ["lenta", "normal", "rápida"][ajustes.velocidad]
                        onTocado: ajustes.velocidad = (ajustes.velocidad + 1) % 3
                    }
                }
                Row {
                    width: parent.width
                    spacing: r.fs * 0.4
                    Boton { width: (parent.width - parent.spacing) / 2; texto: "‹ Anterior"; leer: "Técnica anterior"; onTocado: r.vecina(-1) }
                    Boton { width: (parent.width - parent.spacing) / 2; texto: "Siguiente ›"; leer: "Técnica siguiente"; onTocado: r.vecina(1) }
                }
            }
        }
    }

    Grabador {
        id: grabador
        anchors.fill: parent
        escena: dibujo
        fs: r.fs
        velocidadVoz: [-0.35, -0.1, 0.2][ajustes.velocidad]
        onPasoFase: (f) => r.fase = f
        onAviso: (texto, malo) => { r.irAFase(0); r.avisar(texto, malo) }
    }
}

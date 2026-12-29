import QtQuick
import QtQuick.Controls
import QtCore
import "listas.js" as Listas
import "m3u.js" as M3u

// TV del mundo: los canales que junta iptv-org, por país, idioma o tema.
//   inicio  -> qué lista ver
//   elegir  -> un país, un idioma o un tema
//   canales -> los canales de la lista, con buscador
//   viendo  -> el canal, a pantalla completa y con los controles encima
Item {
    id: r
    anchors.fill: parent
    focus: true

    property real fs: 16
    readonly property real f: fs * 1.7
    readonly property real m: f * 0.4
    readonly property string plugin: "runik-video-plugin"

    property string pantalla: "inicio"
    property string tipo: ""            // "countries", "languages" o "categories"
    property string titulo: ""
    property string urlLista: ""        // "" en favoritos
    property var todos: []
    property var filtrados: []
    property var opciones: []           // en "elegir": [archivo, nombre]
    property var opcionesF: []
    property bool bajando: false
    property string aviso: ""           // en las listas
    property int pedido: 0
    property var guardadas: ({})        // listas ya bajadas, hasta cerrar la app

    property var favoritos: []
    property var ultimo: null           // {canal, titulo, url}

    property bool viendo: false
    property var canal: null
    property int posicion: -1
    property var video: null
    property bool conMpv: false
    property string uaInicial: ""
    property string problema: ""        // por qué no se ve el canal
    property bool controles: true
    property string estadoPlugin: ""
    property bool bajandoPlugin: false
    property bool faltaPlugin: false
    readonly property bool cargando: viendo && problema === "" && video !== null && (!video.abierto || video.cargando) && !video.pausa

    Settings {
        id: cfg
        category: "runik-iptv"
        property string favoritos: "[]"
        property string ultimo: ""
        property string ajuste: "entero"
        property int volumen: 100
    }

    Component.onCompleted: {
        Listas.TEMAS.forEach(t => M3u.TEMAS[t[0]] = t[1])
        try { favoritos = JSON.parse(cfg.favoritos) || [] } catch (e) { favoritos = [] }
        try { ultimo = cfg.ultimo !== "" ? JSON.parse(cfg.ultimo) : null } catch (e) { ultimo = null }
        Qt.callLater(prepararVideo)
        forceActiveFocus()
    }
    Component.onDestruction: if (typeof dispositivo !== "undefined") dispositivo.pantallaEncendida = false

    // ---------- El reproductor ----------
    function prepararVideo() {
        let hay = typeof plugins !== "undefined"
        if (hay && plugins.descargado(plugin)) {
            if (plugins.cargar(plugin)) {
                try {
                    let v = Qt.createQmlObject("import runik.Video; Reproductor { anchors.fill: parent }", marco, "video")
                    if (v.error === "") { conMpv = true; ponerVideo(v); return }
                    estadoPlugin = v.error
                    v.destroy()
                } catch (e) { estadoPlugin = "No se pudo iniciar " + plugin + ": " + e }
            } else estadoPlugin = plugins.error
        } else faltaPlugin = hay
        conMpv = false
        let c = Qt.createComponent("MotorQt.qml")
        if (c.status !== Component.Ready) { estadoPlugin = "No hay con qué reproducir video: " + c.errorString(); return }
        ponerVideo(c.createObject(marco))
    }
    function ponerVideo(v) {
        if (video) { video.fuente = ""; video.destroy() }
        video = v
        v.volumen = cfg.volumen
        v.ajuste = cfg.ajuste
        uaInicial = v.obtener("user-agent")
        v.listo.connect(() => { if (r.video === v) { tEspera.stop(); r.problema = ""; tOcultar.restart() } })
        v.fallo.connect((e) => { if (r.video === v) r.falla(e) })
        v.fin.connect(() => { if (r.video === v && r.viendo) r.falla("Se cortó la transmisión.") })
    }
    function bajarPlugin() {
        if (bajandoPlugin) return
        bajandoPlugin = true
        estadoPlugin = "Descargando el reproductor…"
        plugins.instalar(plugin)
    }
    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        ignoreUnknownSignals: true
        function onProgreso(nombre, recibido, total) {
            if (nombre === r.plugin) r.estadoPlugin = "Descargando el reproductor… " + (total > 0 ? Math.round(recibido * 100 / total) + " %" : (recibido / 1048576).toFixed(1) + " MB")
        }
        function onInstalado(nombre, ok, error) {
            if (nombre !== r.plugin) return
            r.bajandoPlugin = false
            if (!ok) { r.estadoPlugin = "No se pudo descargar el reproductor: " + error; return }
            r.faltaPlugin = false
            r.estadoPlugin = ""
            let c = r.viendo ? r.canal : null
            r.prepararVideo()
            if (r.conMpv) r.estadoPlugin = "Reproductor instalado"
            if (c) r.ver(c, r.posicion)
        }
    }

    // ---------- Listas ----------
    function irInicio() { pantalla = "inicio"; aviso = ""; pedido++; bajando = false; forceActiveFocus() }
    function elegirDe(t) {
        tipo = t
        opciones = t === "countries" ? Listas.PAISES : t === "languages" ? Listas.IDIOMAS : Listas.TEMAS
        titulo = t === "countries" ? "Países" : t === "languages" ? "Idiomas" : "Temas"
        pantalla = "elegir"
        aviso = ""
        limpiarBusqueda()
    }
    function limpiarBusqueda() {
        buscador.text = ""
        filtrar()
        lista.currentIndex = -1
        lista.positionViewAtBeginning()
        r.forceActiveFocus()
    }
    function filtrar() {
        tFiltrar.stop()
        if (pantalla === "elegir") {
            let P = M3u.sinAcentos(buscador.text).trim()
            opcionesF = P === "" ? opciones : opciones.filter(o => M3u.sinAcentos(o[1]).indexOf(P) >= 0)
        } else filtrados = M3u.filtrar(todos, buscador.text)
    }
    Timer { id: tFiltrar; interval: 300; onTriggered: { r.filtrar(); lista.currentIndex = -1; lista.positionViewAtBeginning() } }

    function mostrar(t, L) {
        titulo = t
        todos = L
        pantalla = "canales"
        limpiarBusqueda()
    }
    function verFavoritos() {
        tipo = ""
        urlLista = ""
        pedido++
        bajando = false
        aviso = favoritos.length ? "" : "Todavía no hay favoritos. Mientras mirás un canal, tocá FAVORITO."
        mostrar("Favoritos", favoritos)
    }
    // despues: qué hacer cuando la lista ya está
    function abrirLista(nombre, url, despues) {
        urlLista = url
        aviso = ""
        let p = ++pedido
        if (guardadas[url]) { bajando = false; mostrar(nombre, guardadas[url]); if (despues) despues(); return }
        mostrar(nombre, [])
        bajando = true
        let x = new XMLHttpRequest()
        x.open("GET", url)
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || p !== r.pedido) return
            r.bajando = false
            if (x.status !== 200) {
                r.aviso = x.status === 404 ? "Por ahora no hay canales en esta lista." : "No se pudo descargar la lista. Fijate que haya internet."
                r.decir(r.aviso)
                if (despues) despues()
                return
            }
            let L = M3u.leer(x.responseText)
            r.guardadas[url] = L
            r.todos = L
            r.filtrar()
            r.aviso = L.length ? "" : "Por ahora no hay canales en esta lista."
            r.decir(L.length ? L.length + " canales" : r.aviso)
            if (despues) despues()
        }
        x.send()
    }
    function reintentarLista() { let t = titulo; abrirLista(t, urlLista) }

    // ---------- Favoritos ----------
    function esFavorito(c) { return c !== null && favoritos.some(x => x.u === c.u) }
    function cambiarFavorito(c) {
        if (!c) return
        let esta = esFavorito(c)
        let L = esta ? favoritos.filter(x => x.u !== c.u) : favoritos.concat([c])
        L.sort((a, b) => a.s < b.s ? -1 : a.s > b.s ? 1 : 0)
        favoritos = L
        cfg.favoritos = JSON.stringify(L)
        decir(c.n + (esta ? ", quitado de favoritos" : ", agregado a favoritos"))
    }

    // ---------- Ver un canal ----------
    function ver(c, i) {
        if (!c || !video) { aviso = estadoPlugin; return }
        Qt.inputMethod.hide()
        r.forceActiveFocus()
        canal = c
        posicion = i
        viendo = true
        problema = ""
        controles = true
        tOcultar.stop()
        ultimo = { canal: c, titulo: titulo, url: urlLista }
        cfg.ultimo = JSON.stringify(ultimo)
        video.fuente = ""
        // Algunos servidores solo contestan si se les dice desde qué página o programa se mira
        video.poner("user-agent", c.ua || uaInicial || "libmpv")
        video.poner("referrer", c.ref || "")
        video.pausa = false
        video.fuente = c.u
        tEspera.restart()
    }
    function verOtro(n) {
        if (!filtrados.length) return
        let i = posicion < 0 ? (n > 0 ? 0 : filtrados.length - 1) : (posicion + n + filtrados.length) % filtrados.length
        ver(filtrados[i], i)
        decir(canal.n)
    }
    function seguirConUltimo() {
        let q = ultimo
        if (!q) return
        tipo = ""
        let entrar = () => {
            let i = filtrados.findIndex(x => x.u === q.canal.u)
            ver(i >= 0 ? filtrados[i] : q.canal, i)
        }
        if (q.url === "") { verFavoritos(); entrar() }
        else abrirLista(q.titulo, q.url, entrar)
    }
    function falla(e) {
        if (!viendo || !canal) return
        tEspera.stop()
        problema = (e || "El canal no contesta.")
            + (canal.b ? "\nEste canal suele estar bloqueado fuera de su país." : canal.i ? "\nEste canal no emite todo el día." : "")
            + (!conMpv && (canal.ua || canal.ref) ? "\nEste canal necesita el reproductor recomendado, que se descarga desde el inicio." : "")
        controles = true
        decir("No se puede ver " + canal.n)
    }
    function cerrarCanal() {
        tEspera.stop()
        tOcultar.stop()
        viendo = false
        problema = ""
        if (video) video.fuente = ""
        if (posicion >= 0) { lista.currentIndex = posicion; lista.positionViewAtIndex(posicion, ListView.Center) }
        // Si se quitó un favorito mientras se miraba
        if (urlLista === "" && pantalla === "canales") { todos = favoritos; filtrar() }
        r.forceActiveFocus()
    }
    function tocarPantalla() {
        controles = !controles || problema !== ""
        if (controles) tOcultar.restart()
    }
    function alternarPausa() { if (video) { video.pausa = !video.pausa; decir(video.pausa ? "Pausa" : "Sigue") } }
    function cambiarVolumen(n) { cfg.volumen = Math.max(0, Math.min(conMpv ? 150 : 100, cfg.volumen + n)); video.volumen = cfg.volumen }
    function cambiarAjuste() {
        let A = ["entero", "llenar", "estirar"]
        cfg.ajuste = A[(A.indexOf(cfg.ajuste) + 1) % 3]
        video.ajuste = cfg.ajuste
    }
    Timer { id: tEspera; interval: 30000; onTriggered: if (r.viendo && r.video && !r.video.abierto) r.falla("El canal no contesta.") }
    Timer { id: tOcultar; interval: 6000; onTriggered: if (r.problema === "" && !(r.video && r.video.pausa) && !r.conTalkback) r.controles = false }

    readonly property bool mirando: viendo && video !== null && !video.pausa && problema === ""
    onMirandoChanged: if (typeof dispositivo !== "undefined") dispositivo.pantallaEncendida = mirando
    // Al salir de Runik se corta el canal, para no seguir gastando datos; al volver se abre otra vez, en vivo
    property bool cortado: false
    Connections {
        target: Qt.application
        function onStateChanged() {
            let s = Qt.application.state
            if ((s === Qt.ApplicationSuspended || s === Qt.ApplicationHidden) && r.viendo && !r.cortado) {
                r.cortado = true
                tEspera.stop()
                r.video.fuente = ""
            } else if (s === Qt.ApplicationActive && r.cortado) {
                r.cortado = false
                if (r.viendo) r.ver(r.canal, r.posicion)
            }
        }
    }

    readonly property bool conTalkback: typeof accesibilidad !== "undefined" && accesibilidad.talkback === true
    function decir(t) { if (conTalkback) accesibilidad.anunciar(t) }

    // Devuelve true si había a dónde volver. Lo llama main.qml con el botón Atrás
    function atras() {
        if (viendo) { cerrarCanal(); return true }
        if (pantalla === "canales" && tipo !== "") { elegirDe(tipo); pedido++; bajando = false; return true }
        if (pantalla !== "inicio") { irInicio(); return true }
        return false
    }

    // ---------- Teclado (también el del TV) ----------
    Keys.onPressed: (e) => {
        let k = e.key
        e.accepted = true
        if (viendo) {
            if (k === Qt.Key_Up || k === Qt.Key_PageUp || k === Qt.Key_ChannelUp) verOtro(-1)
            else if (k === Qt.Key_Down || k === Qt.Key_PageDown || k === Qt.Key_ChannelDown) verOtro(1)
            else if (k === Qt.Key_Left || k === Qt.Key_Minus) cambiarVolumen(-10)
            else if (k === Qt.Key_Right || k === Qt.Key_Plus) cambiarVolumen(10)
            else if (k === Qt.Key_Space) alternarPausa()
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) tocarPantalla()
            else if (k === Qt.Key_F) cambiarFavorito(canal)
            else if (k === Qt.Key_A) cambiarAjuste()
            else if (k === Qt.Key_Escape) atras()
            else e.accepted = false
            return
        }
        if (k === Qt.Key_Escape && pantalla !== "inicio") { atras(); return }
        if (pantalla === "inicio" && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            let a = r.Window.activeFocusItem || r
            let sig = a.nextItemInFocusChain(k === Qt.Key_Down)
            if (sig) sig.forceActiveFocus()
            return
        }
        let L = pantalla === "inicio" ? null : lista
        if (L && k === Qt.Key_Down) L.currentIndex = Math.min(L.count - 1, L.currentIndex + 1)
        else if (L && k === Qt.Key_Up) {
            if (L.currentIndex <= 0) { L.currentIndex = -1; buscador.forceActiveFocus() }
            else L.currentIndex--
        }
        else if (L && k === Qt.Key_PageDown) L.currentIndex = Math.min(L.count - 1, L.currentIndex + 8)
        else if (L && k === Qt.Key_PageUp) L.currentIndex = Math.max(0, L.currentIndex - 8)
        else if (L && (k === Qt.Key_Return || k === Qt.Key_Enter) && L.currentIndex >= 0) abrirRenglon(L.currentIndex)
        else e.accepted = false
    }
    function abrirRenglon(i) {
        if (pantalla === "elegir") {
            let o = opcionesF[i]
            if (o) abrirLista(o[1], Listas.BASE + tipo + "/" + o[0] + ".m3u")
        } else if (filtrados[i]) ver(filtrados[i], i)
    }

    // ================== PANTALLAS ==================
    Rectangle { anchors.fill: parent; color: "#000000" }

    component Texto: Text {
        color: "#ffffff"
        font.pixelSize: r.f
        font.bold: true
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property string voz: texto
        property color borde: "#ffffff"
        signal tocado()
        width: parent ? parent.width : 100
        height: Math.max(r.f * 2.3, tb.contentHeight + r.f)
        radius: r.f * 0.3
        color: zb.pressed || activeFocus ? "#404040" : "#000000"
        border.color: activeFocus ? "#ffe14d" : borde
        border.width: activeFocus ? 5 : 3
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus && parent === colInicio)
            flInicio.contentY = Math.max(0, Math.min(y - flInicio.height / 3, flInicio.contentHeight - flInicio.height))
        Keys.onReturnPressed: tocado()
        Keys.onEnterPressed: tocado()
        Text {
            id: tb
            anchors.centerIn: parent
            width: parent.width - r.f * 0.6
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: b.texto
            color: "#ffffff"
            font.pixelSize: r.f
            font.bold: true
            Accessible.ignored: true
        }
        MouseArea { id: zb; anchors.fill: parent; onClicked: b.tocado() }
        Accessible.role: Accessible.Button
        Accessible.name: voz
        Accessible.focusable: true
        Accessible.onPressAction: b.tocado()
    }

    Item {
        id: zona
        anchors.fill: parent
        anchors.topMargin: r.SafeArea.margins.top + r.m
        anchors.bottomMargin: r.SafeArea.margins.bottom + r.m
        anchors.leftMargin: r.SafeArea.margins.left + r.m
        anchors.rightMargin: r.SafeArea.margins.right + r.m
        visible: !r.viendo

        // ---------- Inicio ----------
        Flickable {
            id: flInicio
            visible: r.pantalla === "inicio"
            anchors.fill: parent
            contentHeight: colInicio.height
            clip: true
            Column {
                id: colInicio
                width: parent.width
                spacing: r.m
                Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "TV DEL MUNDO"; font.pixelSize: r.f * 1.8 }
                Boton { visible: r.ultimo !== null; borde: "#3ccf7a"; texto: r.ultimo ? "SEGUIR CON " + r.ultimo.canal.n : ""; onTocado: r.seguirConUltimo() }
                Boton { borde: "#ffe14d"; texto: "★ FAVORITOS (" + r.favoritos.length + ")"; voz: "Favoritos, " + r.favoritos.length; onTocado: r.verFavoritos() }
                Boton { texto: "PAÍSES"; onTocado: r.elegirDe("countries") }
                Boton { texto: "IDIOMAS"; onTocado: r.elegirDe("languages") }
                Boton { texto: "TEMAS"; voz: "Temas: noticias, deportes, películas y otros"; onTocado: r.elegirDe("categories") }
                Boton { texto: "BUSCAR EN TODO EL MUNDO"; onTocado: { r.tipo = ""; r.abrirLista("Todo el mundo", Listas.BASE + "index.m3u") } }
                Boton {
                    visible: r.faltaPlugin && !r.bajandoPlugin
                    borde: "#ffe14d"
                    texto: "DESCARGAR EL REPRODUCTOR RECOMENDADO (23 MB)"
                    onTocado: r.bajarPlugin()
                }
                Texto {
                    visible: r.faltaPlugin && !r.bajandoPlugin
                    width: parent.width
                    text: "Sin él también se ven canales, pero algunos no abren. Se descarga una sola vez."
                    font.pixelSize: r.f * 0.8
                }
                Texto { visible: r.estadoPlugin !== ""; width: parent.width; text: r.estadoPlugin; color: "#ffe14d" }
                Boton { borde: "#ff6b6b"; texto: "SALIR"; onTocado: Qt.quit() }
                Texto {
                    width: parent.width
                    font.pixelSize: r.f * 0.7
                    text: "Las listas son de iptv-org, que junta enlaces públicos. Es normal que varios canales no anden: están apagados, cambiaron de dirección o solo se ven en su país."
                }
            }
        }

        // ---------- Países, idiomas, temas y canales ----------
        Item {
            visible: r.pantalla !== "inicio"
            anchors.fill: parent
            Row {
                id: cabeza
                width: parent.width
                spacing: r.m
                Boton { id: bVolver; width: r.f * 6; texto: "VOLVER"; onTocado: r.atras() }
                Texto {
                    width: parent.width - bVolver.width - parent.spacing
                    height: bVolver.height
                    verticalAlignment: Text.AlignVCenter
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: r.titulo + (r.pantalla === "canales" && !r.bajando ? " (" + r.filtrados.length + ")" : "")
                }
            }
            TextField {
                id: buscador
                anchors.top: cabeza.bottom
                anchors.topMargin: r.m
                width: parent.width
                color: "#ffffff"
                font.pixelSize: r.f
                font.bold: true
                placeholderText: "Buscar"
                placeholderTextColor: "#b0b0b0"
                inputMethodHints: Qt.ImhNoPredictiveText
                background: Rectangle {
                    implicitHeight: r.f * 2.2
                    color: "#000000"
                    radius: r.f * 0.3
                    border.width: 3
                    border.color: buscador.activeFocus ? "#ffe14d" : "#808080"
                }
                onTextChanged: tFiltrar.restart()
                onAccepted: { r.filtrar(); Qt.inputMethod.hide(); r.forceActiveFocus(); if (lista.count) lista.currentIndex = 0 }
                Keys.onDownPressed: accepted()
                Keys.onEscapePressed: r.atras()
                Accessible.name: "Buscar"
            }
            Texto {
                id: txtAviso
                anchors.top: buscador.bottom
                anchors.topMargin: r.m
                width: parent.width
                visible: text !== ""
                height: visible ? implicitHeight : 0
                color: "#ffe14d"
                text: r.bajando ? "Descargando la lista…" : r.aviso !== "" ? r.aviso
                      : lista.count === 0 ? "Nada con ese nombre." : ""
            }
            Boton {
                id: bReintentar
                anchors.top: txtAviso.bottom
                anchors.topMargin: r.m
                visible: r.pantalla === "canales" && !r.bajando && r.aviso !== "" && r.urlLista !== ""
                texto: "REINTENTAR"
                onTocado: r.reintentarLista()
            }
            ListView {
                id: lista
                anchors.top: txtAviso.visible ? txtAviso.bottom : buscador.bottom
                anchors.topMargin: r.m
                anchors.bottom: parent.bottom
                width: parent.width
                visible: !bReintentar.visible
                clip: true
                spacing: r.m * 0.6
                currentIndex: -1
                highlightMoveDuration: 0
                // Solo la cantidad: así buscar entre miles de canales es rápido
                model: r.pantalla === "elegir" ? r.opcionesF.length : r.pantalla === "canales" ? r.filtrados.length : 0
                ScrollBar.vertical: ScrollBar { width: r.f * 0.5; policy: ScrollBar.AsNeeded }
                delegate: Rectangle {
                    id: ren
                    required property int index
                    readonly property var opcion: r.pantalla === "elegir" ? r.opcionesF[index] : undefined
                    readonly property var c: r.pantalla === "canales" ? r.filtrados[index] : undefined
                    readonly property string detalle: !c ? "" : [c.c, c.g, c.b ? "Puede estar bloqueado fuera de su país" : "", c.i ? "No emite todo el día" : ""]
                                                                 .filter(x => x !== "").join(" · ")
                    width: ListView.view.width - r.f * 0.7
                    height: Math.max(r.f * 2.4, colRen.height + r.f * 0.8)
                    radius: r.f * 0.3
                    color: zr.pressed ? "#404040" : "#000000"
                    border.color: ListView.isCurrentItem ? "#ffe14d" : "#ffffff"
                    border.width: ListView.isCurrentItem ? 5 : 2
                    Image {
                        id: logo
                        visible: status === Image.Ready
                        x: r.m
                        anchors.verticalCenter: parent.verticalCenter
                        width: visible ? r.f * 2.6 : 0
                        height: r.f * 1.8
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        sourceSize.width: 160
                        source: ren.c && ren.c.l ? ren.c.l : ""
                    }
                    Column {
                        id: colRen
                        anchors.left: logo.right
                        anchors.right: estrella.left
                        anchors.margins: r.m
                        anchors.verticalCenter: parent.verticalCenter
                        Text { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: "#ffffff"; font.pixelSize: r.f; font.bold: true
                               text: ren.opcion ? ren.opcion[1] : ren.c ? ren.c.n : ""; Accessible.ignored: true }
                        Text { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: "#d0d0d0"; font.pixelSize: r.f * 0.65; font.bold: true
                               visible: text !== ""; text: ren.detalle; Accessible.ignored: true }
                    }
                    Text {
                        id: estrella
                        anchors.right: parent.right
                        anchors.rightMargin: r.m
                        anchors.verticalCenter: parent.verticalCenter
                        text: ren.c && r.esFavorito(ren.c) ? "★" : ""
                        color: "#ffe14d"; font.pixelSize: r.f * 1.2; font.bold: true
                        Accessible.ignored: true
                    }
                    MouseArea { id: zr; anchors.fill: parent; onClicked: r.abrirRenglon(ren.index) }
                    Accessible.role: Accessible.Button
                    Accessible.name: (ren.opcion ? ren.opcion[1] : ren.c ? ren.c.n : "") + (ren.detalle !== "" ? ". " + ren.detalle : "") + (estrella.text !== "" ? ". Favorito" : "")
                    Accessible.focusable: true
                    Accessible.onPressAction: r.abrirRenglon(ren.index)
                }
            }
        }
    }

    // ---------- El canal ----------
    Rectangle { anchors.fill: parent; visible: r.viendo; color: "#000000" }
    Item { id: marco; anchors.fill: parent; visible: r.viendo }     // acá adentro se crea el reproductor
    MouseArea {
        anchors.fill: parent
        visible: r.viendo
        onClicked: r.tocarPantalla()
        Accessible.role: Accessible.Button
        Accessible.name: r.controles ? "Ocultar los controles" : "Mostrar los controles"
        Accessible.onPressAction: r.tocarPantalla()
    }
    Rectangle {
        visible: r.viendo && r.controles && r.canal !== null
        width: parent.width
        height: txtCanal.height + r.SafeArea.margins.top + r.m * 2
        color: "#d0000000"
        Texto {
            id: txtCanal
            x: r.SafeArea.margins.left + r.m
            y: r.SafeArea.margins.top + r.m
            width: parent.width - x - r.SafeArea.margins.right - r.m
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: r.f * 1.2
            text: r.canal ? (r.esFavorito(r.canal) ? "★ " : "") + r.canal.n : ""
        }
    }
    Rectangle {
        visible: txtEstado.text !== ""
        anchors.centerIn: parent
        width: Math.min(parent.width - r.f, r.f * 22)
        height: txtEstado.height + r.f
        radius: r.f * 0.3
        color: "#d0000000"
        Texto {
            id: txtEstado
            anchors.centerIn: parent
            width: parent.width - r.f
            horizontalAlignment: Text.AlignHCenter
            color: r.problema !== "" ? "#ffe14d" : "#ffffff"
            text: !r.viendo ? "" : r.problema !== "" ? r.problema : r.cargando ? "Cargando…" : ""
        }
    }
    Rectangle {
        visible: r.viendo && r.controles
        anchors.bottom: parent.bottom
        width: parent.width
        height: gBotones.height + r.SafeArea.margins.bottom + r.m * 2
        color: "#d0000000"
        MouseArea { anchors.fill: parent; onClicked: tOcultar.restart() }
        Grid {
            id: gBotones
            x: r.SafeArea.margins.left + r.m
            y: r.m
            width: parent.width - x - r.SafeArea.margins.right - r.m
            columns: r.width > r.height ? 4 : 2
            spacing: r.m
            readonly property real ancho: (width - spacing * (columns - 1)) / columns
            Boton { width: gBotones.ancho; texto: "◀ ANTERIOR"; voz: "Canal anterior"; onTocado: r.verOtro(-1) }
            Boton { width: gBotones.ancho; texto: "SIGUIENTE ▶"; voz: "Canal siguiente"; onTocado: r.verOtro(1) }
            Boton {
                width: gBotones.ancho
                texto: r.problema !== "" ? "REINTENTAR" : r.video && r.video.pausa ? "SEGUIR" : "PAUSA"
                onTocado: r.problema !== "" ? r.ver(r.canal, r.posicion) : r.alternarPausa()
            }
            Boton { width: gBotones.ancho; borde: "#ffe14d"; texto: r.esFavorito(r.canal) ? "★ QUITAR" : "☆ FAVORITO"
                    voz: r.esFavorito(r.canal) ? "Quitar de favoritos" : "Agregar a favoritos"; onTocado: { r.cambiarFavorito(r.canal); tOcultar.restart() } }
            Boton { width: gBotones.ancho; texto: "VOL −  " + cfg.volumen; voz: "Bajar el volumen. Está en " + cfg.volumen; onTocado: { r.cambiarVolumen(-10); tOcultar.restart() } }
            Boton { width: gBotones.ancho; texto: "VOL +  " + cfg.volumen; voz: "Subir el volumen. Está en " + cfg.volumen; onTocado: { r.cambiarVolumen(10); tOcultar.restart() } }
            Boton { width: gBotones.ancho; texto: "IMAGEN: " + cfg.ajuste; onTocado: { r.cambiarAjuste(); tOcultar.restart() } }
            Boton { width: gBotones.ancho; borde: "#ff6b6b"; texto: "VOLVER"; voz: "Volver a la lista"; onTocado: r.cerrarCanal() }
        }
    }
}

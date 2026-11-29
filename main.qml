import QtQuick
import QtQuick.Controls
import QtQuick3D
import swe 1.0

// Cielo Astrológico 3D para Runik.
// Cargás fecha, hora, GMT y lugar, y te parás en ese punto de la Tierra
// a mirar el cielo: la banda zodiacal (20° de ancho), las casas, los
// ángulos (ASC, DSC, MC, FC) y los cuerpos, calculados con Swiss Ephemeris.
// El suelo es semitransparente para ver lo que está debajo del horizonte.

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 1280
    height: Qt.platform.os === 'android' ? Screen.height : 720
    color: "black"
    title: "Cielo Astrológico 3D"

    property bool retrato: height > width
    property real fs: Math.max(12, Math.min(width, height) * 0.03)
    property real fsB: retrato ? Math.max(fs, width * 0.038) : fs

    Swe { id: swe }

    // ---------- Datos de entrada ----------
    property int dia: 1
    property int mes: 1
    property int anio: 2026
    property int hora: 12
    property int minuto: 0
    property real gmt: -3
    property string lugar: "Buenos Aires, Argentina"
    property real lat: -34.6037
    property real lon: -58.3816
    property real alt: 25
    property string hsys: "T"

    // ---------- Resultados ----------
    property real lst: 0          // tiempo sidéreo local (grados) = RAMC
    property real eps: 23.4393    // oblicuidad de la eclíptica
    property var cusps: []        // 12 cúspides (longitud eclíptica)
    property real asc: 0
    property real mc: 0
    property var calc: []         // cuerpos calculados
    property var etiquetas: []
    property bool listo: false
    property string error: ""

    // ---------- Cámara (el observador está en el origen) ----------
    readonly property real radio: 900
    property real camYaw: 90      // azimut hacia donde mirás (0 = Norte, 90 = Este)
    property real camPitch: 10    // altura de la mirada
    property real tYaw: 90
    property real tPitch: 10
    property bool apuntando: false
    property real fov: 90
    property int camTick: 0

    readonly property var signos: ["Aries", "Tauro", "Géminis", "Cáncer", "Leo", "Virgo",
                                   "Libra", "Escorpio", "Sagitario", "Capricornio", "Acuario", "Piscis"]
    readonly property var glifosSigno: ["♈", "♉", "♊", "♋", "♌", "♍", "♎", "♏", "♐", "♑", "♒", "♓"]
    // Fuego, Tierra, Aire, Agua
    readonly property var colElem: ["#e2553b", "#6aa84f", "#e6c84a", "#4a86e8"]

    // id: número de cuerpo en Swiss Ephemeris (-1 = Nodo Sur, calculado)
    readonly property var defCuerpos: [
        { n: "Sol", g: "☉", id: 0, col: "#ffd23f", t: 1.7 },
        { n: "Luna", g: "☽", id: 1, col: "#eef0ff", t: 1.5 },
        { n: "Mercurio", g: "☿", id: 2, col: "#c9c9c9", t: 1 },
        { n: "Venus", g: "♀", id: 3, col: "#7fe0a8", t: 1.1 },
        { n: "Marte", g: "♂", id: 4, col: "#ff5a3c", t: 1 },
        { n: "Júpiter", g: "♃", id: 5, col: "#ffb26b", t: 1.3 },
        { n: "Saturno", g: "♄", id: 6, col: "#d9c27a", t: 1.2 },
        { n: "Urano", g: "♅", id: 7, col: "#7fe7f2", t: 1 },
        { n: "Neptuno", g: "♆", id: 8, col: "#6f8cff", t: 1 },
        { n: "Plutón", g: "♇", id: 9, col: "#c48bff", t: 0.9 },
        { n: "Nodo Norte", g: "☊", id: 11, col: "#9fe8d0", t: 0.8 },
        { n: "Nodo Sur", g: "☋", id: -1, col: "#7fb8a6", t: 0.8 },
        { n: "Quirón", g: "⚷", id: 15, col: "#ff9fd0", t: 0.8 },
        { n: "Lilith", g: "⚸", id: 12, col: "#b07ad6", t: 0.8 }
    ]
    readonly property var sistemas: [
        ["T", "Topocéntrico"], ["P", "Placidus"], ["K", "Koch"], ["C", "Campanus"],
        ["R", "Regiomontano"], ["E", "Casas iguales"], ["W", "Signos enteros"]
    ]

    // ---------- Utilidades ----------
    function norm(g) { g = g % 360; return g < 0 ? g + 360 : g }
    function tx(g) { return g + "︎" }     // fuerza glifo de texto (no emoji)

    function fmt(g) {
        g = norm(g)
        let s = Math.floor(g / 30)
        let resto = g - s * 30
        let d = Math.floor(resto)
        let m = Math.round((resto - d) * 60)
        if (m === 60) { m = 0; d++ }
        if (d === 30) { d = 0; s = (s + 1) % 12 }
        return { s: s, txt: d + "°" + (m < 10 ? "0" : "") + m + "' " + tx(glifosSigno[s]) + " " + signos[s] }
    }

    function casaDe(g) {
        if (cusps.length !== 12) return 0
        g = norm(g)
        for (let i = 0; i < 12; i++) {
            let a = cusps[i], b = cusps[(i + 1) % 12]
            if (a <= b ? (g >= a && g < b) : (g >= a || g < b)) return i + 1
        }
        return 1
    }

    // Eclíptica (longitud, latitud) → dirección en el cielo local.
    // Ejes 3D: Este = +X, Arriba = +Y, Norte = −Z
    function dirEcl(lam, bet) {
        const r = Math.PI / 180
        let l = lam * r, b = bet * r, e = eps * r, ph = lat * r
        let d = Math.asin(Math.sin(b) * Math.cos(e) + Math.cos(b) * Math.sin(e) * Math.sin(l))
        let ra = Math.atan2(Math.sin(l) * Math.cos(e) - Math.tan(b) * Math.sin(e), Math.cos(l))
        let H = lst * r - ra
        let x = -Math.sin(H) * Math.cos(d)                                                // cos(alt)·sin(az)
        let y = Math.sin(d) * Math.cos(ph) - Math.cos(d) * Math.cos(H) * Math.sin(ph)     // cos(alt)·cos(az)
        let z = Math.sin(d) * Math.sin(ph) + Math.cos(d) * Math.cos(H) * Math.cos(ph)     // sin(alt)
        return Qt.vector3d(x, z, -y)
    }

    function apuntarA(v) {
        tYaw = Math.atan2(v.x, -v.z) * 180 / Math.PI
        tPitch = Math.asin(Math.max(-1, Math.min(1, v.y))) * 180 / Math.PI
        apuntando = true
    }
    function apuntarEcl(g) { apuntarA(dirEcl(g, 0)) }

    function ahora() {
        let d = new Date()
        dia = d.getDate(); mes = d.getMonth() + 1; anio = d.getFullYear()
        hora = d.getHours(); minuto = d.getMinutes()
        gmt = -d.getTimezoneOffset() / 60
        cargarCampos()
    }

    // ---------- Cálculo con Swiss Ephemeris ----------
    function calcular() {
        error = ""
        if (Qt.platform.os === 'android') swe.setSwePath(unik.getPath(4) + "/ephe")

        // Hora local → UT (así funciona también con GMT fraccionario, ej. 5.5)
        let ms = Date.UTC(anio, mes - 1, dia, hora, minuto) - gmt * 3600000
        let u = new Date(ms)
        let ua = u.getUTCFullYear(), um = u.getUTCMonth() + 1, ud = u.getUTCDate()
        let uh = u.getUTCHours(), umin = u.getUTCMinutes()

        let jc
        try {
            jc = JSON.parse(swe.getHousesPos(ua, um, ud, uh, umin, 0, lat, lon, Math.round(alt), hsys))
        } catch (e) { jc = {} }
        if (!jc.ph) { error = "No se pudieron calcular las casas para esos datos."; return }

        let c = []
        for (let i = 1; i <= 12; i++) c.push(jc.ph["h" + i].gdec)
        cusps = c
        asc = jc.asc
        mc = jc.mc

        // Oblicuidad media y tiempo sidéreo local
        let jd = ms / 86400000 + 2440587.5
        let T = (jd - 2451545) / 36525
        eps = 23.439291 - 0.0130042 * T
        // El RAMC sale del MC de Swiss Ephemeris (así casas y cielo coinciden exacto)
        let r = Math.PI / 180
        lst = norm(Math.atan2(Math.sin(mc * r) * Math.cos(eps * r), Math.cos(mc * r)) / r)

        let res = []
        let nodoN = null
        for (let i = 0; i < defCuerpos.length; i++) {
            let dc = defCuerpos[i]
            let jb = null
            if (dc.id >= 0) {
                try { jb = JSON.parse(swe.getBodiePosJson(dc.id, ua, um, ud, uh, umin, 0, lon, lat, alt)) } catch (e) { jb = null }
                if (!jb || jb.gdec === undefined) continue
                if (dc.id === 11) nodoN = jb
            } else {
                if (!nodoN) continue
                jb = { gdec: norm(nodoN.gdec + 180), isRetro: nodoN.isRetro, lat: 0 }
            }
            res.push({ n: dc.n, g: dc.g, col: dc.col, t: dc.t,
                       gdec: jb.gdec,
                       blat: jb.lat !== undefined ? jb.lat : 0,   // si Runik devuelve latitud eclíptica, se usa
                       retro: jb.isRetro === true,
                       casa: casaDe(jb.gdec) })
        }
        calc = res
        armarEtiquetas()
        listo = true

        // Arrancar mirando al Ascendente (horizonte Este)
        apuntarEcl(asc)
    }

    function armarEtiquetas() {
        let L = []
        function add(tipo, v, txt, sub, col, k, foco) {
            L.push({ tipo: tipo, x: v.x * radio * 0.96, y: v.y * radio * 0.96, z: v.z * radio * 0.96,
                     txt: txt, sub: sub, col: col, k: k, fx: v.x, fy: v.y, fz: v.z })
        }
        // Signos (en el centro de cada signo)
        for (let s = 0; s < 12; s++)
            add("signo", dirEcl(s * 30 + 15, 0), tx(glifosSigno[s]) + " " + signos[s], "", colElem[s % 4], 0)
        // Ángulos
        let ang = [["ASC", asc, "#ff6b6b", "Ascendente"], ["DSC", asc + 180, "#ffa94d", "Descendente"],
                   ["MC", mc, "#ffd43b", "Medio Cielo"], ["FC", mc + 180, "#74c0fc", "Fondo del Cielo"]]
        for (let a of ang)
            add("angulo", dirEcl(a[1], 0), a[0] + " · " + a[3], fmt(a[1]).txt, a[2], 0)
        // Cúspides de casas (las que coinciden con un ángulo ya están rotuladas)
        for (let i = 0; i < 12; i++) {
            let g = cusps[i]
            let esAng = false
            for (let a of ang) if (Math.abs(((g - a[1]) % 360 + 540) % 360 - 180) < 0.05) esAng = true
            add("casa", dirEcl(g, 0), "Casa " + (i + 1) + (esAng ? " (ángulo)" : ""), fmt(g).txt, "#dfe6ff", i)
        }
        // Cuerpos
        for (let i = 0; i < calc.length; i++) {
            let cb = calc[i]
            add("cuerpo", dirEcl(cb.gdec, cb.blat), tx(cb.g) + " " + cb.n + (cb.retro ? " ℞" : ""),
                fmt(cb.gdec).txt + " · Casa " + cb.casa, cb.col, i)
        }
        // Puntos cardinales
        add("card", Qt.vector3d(0, 0.01, -1), "N", "", "#ffffff", 0)
        add("card", Qt.vector3d(1, 0.01, 0), "E", "", "#ffffff", 0)
        add("card", Qt.vector3d(0, 0.01, 1), "S", "", "#ffffff", 0)
        add("card", Qt.vector3d(-1, 0.01, 0), "O", "", "#ffffff", 0)
        etiquetas = L
    }

    // Altura del Sol (para el color del cielo)
    property real altSol: {
        for (let i = 0; i < calc.length; i++)
            if (calc[i].n === "Sol") return Math.asin(dirEcl(calc[i].gdec, 0).y) * 180 / Math.PI
        return -30
    }
    property color colorCielo: altSol > 0 ? "#22507f" : altSol > -6 ? "#173055" : altSol > -12 ? "#0c1830" : "#04060f"

    Component.onCompleted: { ahora(); calcular() }

    // ---------- Animación de la cámara ----------
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            if (app.apuntando) {
                let dy = ((app.tYaw - app.camYaw) % 360 + 540) % 360 - 180
                app.camYaw += dy * 0.12
                app.camPitch += (app.tPitch - app.camPitch) * 0.12
                if (Math.abs(dy) < 0.05 && Math.abs(app.tPitch - app.camPitch) < 0.05) app.apuntando = false
            }
            app.camTick++
        }
    }

    // ========== Escena 3D ==========
    View3D {
        id: vista
        anchors.fill: parent
        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Color
            clearColor: app.colorCielo
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium
        }

        PerspectiveCamera {
            id: camara
            position: Qt.vector3d(0, 0, 0)
            eulerRotation: Qt.vector3d(app.camPitch, -app.camYaw, 0)
            fieldOfView: app.fov
            fieldOfViewOrientation: PerspectiveCamera.Horizontal
            clipNear: 1
            clipFar: 5000
        }

        // Suelo plano semitransparente (deja ver lo que está bajo el horizonte)
        Model {
            source: "#Cylinder"
            y: -3
            scale: Qt.vector3d(22, 0.002, 22)
            materials: PrincipledMaterial {
                baseColor: Qt.rgba(0.10, 0.20, 0.12, 0.55)
                alphaMode: PrincipledMaterial.Blend
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.NoCulling
            }
        }
        // Anillos guía en el suelo
        Repeater3D {
            model: 3
            delegate: Model {
                source: "#Cylinder"
                y: -2.5
                property real rr: (index + 1) * 260
                scale: Qt.vector3d(rr / 50, 0.001, rr / 50)
                materials: PrincipledMaterial {
                    baseColor: Qt.rgba(0.6, 0.8, 0.6, 0.06)
                    alphaMode: PrincipledMaterial.Blend
                    lighting: PrincipledMaterial.NoLighting
                    cullMode: Material.NoCulling
                }
            }
        }

        // Banda zodiacal: 120 tramos de 3° × 20° de ancho, coloreados por elemento
        Repeater3D {
            model: app.listo ? 120 : 0
            delegate: Model {
                property real lam: index * 3 + 1.5
                property vector3d d: app.dirEcl(lam, 0)
                property vector3d arriba: app.dirEcl(lam, 1).minus(app.dirEcl(lam, -1)).normalized()
                source: "#Rectangle"
                position: d.times(app.radio)
                rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), arriba)
                scale: Qt.vector3d(app.radio * 0.0545 / 100, app.radio * 0.349 / 100, 1)
                materials: PrincipledMaterial {
                    baseColor: {
                        let c = Qt.color(app.colElem[Math.floor(lam / 30) % 4])
                        return Qt.rgba(c.r, c.g, c.b, Math.floor(lam / 30) % 2 === 0 ? 0.30 : 0.22)
                    }
                    alphaMode: PrincipledMaterial.Blend
                    lighting: PrincipledMaterial.NoLighting
                    cullMode: Material.NoCulling
                }
            }
        }

        // Líneas: límites de signos (k = 0..11), cúspides (12..23) y ángulos (24..27)
        Repeater3D {
            model: app.listo ? 28 : 0
            delegate: Model {
                property int tipo: index < 12 ? 0 : index < 24 ? 1 : 2
                property real lam: tipo === 0 ? index * 30
                                 : tipo === 1 ? (app.cusps.length === 12 ? app.cusps[index - 12] : 0)
                                 : [app.asc, app.asc + 180, app.mc, app.mc + 180][index - 24]
                property vector3d d: app.dirEcl(lam, 0)
                property vector3d arriba: app.dirEcl(lam, 1).minus(app.dirEcl(lam, -1)).normalized()
                source: "#Rectangle"
                position: d.times(app.radio * (tipo === 0 ? 0.999 : 0.995))
                rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), arriba)
                scale: Qt.vector3d(app.radio * (tipo === 2 ? 0.006 : tipo === 1 ? 0.003 : 0.0025) / 100,
                                   app.radio * (tipo === 0 ? 0.349 : tipo === 1 ? 0.52 : 0.70) / 100, 1)
                materials: PrincipledMaterial {
                    baseColor: tipo === 0 ? Qt.rgba(1, 1, 1, 0.45)
                             : tipo === 1 ? Qt.rgba(0.85, 0.9, 1, 0.75)
                             : Qt.color(["#ff6b6b", "#ffa94d", "#ffd43b", "#74c0fc"][index - 24])
                    alphaMode: PrincipledMaterial.Blend
                    lighting: PrincipledMaterial.NoLighting
                    cullMode: Material.NoCulling
                }
            }
        }

        // Cuerpos astrológicos
        Repeater3D {
            model: app.calc.length
            delegate: Model {
                property var cb: app.calc[index]
                source: "#Sphere"
                position: app.dirEcl(cb.gdec, cb.blat).times(app.radio * 0.96)
                scale: Qt.vector3d(cb.t * 0.17, cb.t * 0.17, cb.t * 0.17)
                materials: PrincipledMaterial {
                    baseColor: cb.col
                    lighting: PrincipledMaterial.NoLighting
                }
            }
        }

        // Gestos: arrastrar = mirar alrededor · pellizcar / rueda = zoom
        PinchArea {
            anchors.fill: parent
            property real fovInicial: 90
            onPinchStarted: fovInicial = app.fov
            onPinchUpdated: (p) => { app.fov = Math.max(20, Math.min(120, fovInicial / p.scale)) }
            MouseArea {
                anchors.fill: parent
                property real ux: 0
                property real uy: 0
                onPressed: (m) => { ux = m.x; uy = m.y; app.apuntando = false }
                onPositionChanged: (m) => {
                    let k = app.fov / vista.width
                    app.camYaw -= (m.x - ux) * k
                    app.camPitch = Math.max(-89, Math.min(89, app.camPitch + (m.y - uy) * k))
                    ux = m.x; uy = m.y
                }
                onWheel: (w) => { app.fov = Math.max(20, Math.min(120, app.fov * (w.angleDelta.y > 0 ? 0.9 : 1.1))) }
            }
        }
    }

    // ========== Etiquetas (2D sobre la escena) ==========
    Item {
        anchors.fill: parent
        Repeater {
            model: app.etiquetas
            delegate: Item {
                id: et
                property var e: modelData
                property vector3d p: { app.camTick; return vista.mapFrom3DScene(Qt.vector3d(e.x, e.y, e.z)) }
                // Escalonado para que no se pisen cuerpos cercanos
                property real sep: e.tipo === "cuerpo" ? app.fs * (1.4 + (e.k % 3) * 2.3)
                                 : e.tipo === "angulo" ? app.fs * 4.2
                                 : e.tipo === "casa" ? -app.fs * (2.6 + (e.k % 2) * 1.2) : 0
                visible: app.listo && p.z > 0 && p.x > -app.width * 0.2 && p.x < app.width * 1.2
                         && p.y > -app.height * 0.2 && p.y < app.height * 1.2
                x: p.x
                y: p.y
                z: e.tipo === "angulo" ? 3 : e.tipo === "cuerpo" ? 2 : 1

                Rectangle {     // línea guía
                    visible: et.sep !== 0
                    width: Math.max(1, app.fs * 0.08)
                    height: Math.abs(et.sep)
                    x: -width / 2
                    y: et.sep > 0 ? -height : 0
                    color: et.e.col
                    opacity: 0.7
                }
                Rectangle {
                    id: caja
                    visible: et.e.tipo !== "signo" && et.e.tipo !== "card"
                    property real w: Math.max(t1.implicitWidth, t2.implicitWidth) + app.fs * 0.9
                    width: w
                    height: t1.implicitHeight + (t2.text ? t2.implicitHeight : 0) + app.fs * 0.5
                    x: -width / 2
                    y: et.sep > 0 ? -et.sep - height : -et.sep
                    radius: app.fs * 0.35
                    color: "#d0101626"
                    border.color: et.e.col
                    border.width: et.e.tipo === "angulo" ? 2 : 1
                    Column {
                        anchors.centerIn: parent
                        Text {
                            id: t1
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: et.e.txt
                            color: et.e.col
                            font.pixelSize: app.fs * (et.e.tipo === "angulo" ? 0.95 : 0.8)
                            font.bold: true
                        }
                        Text {
                            id: t2
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: et.e.sub
                            visible: text !== ""
                            color: "white"
                            font.pixelSize: app.fs * 0.72
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: app.apuntarA(Qt.vector3d(et.e.fx, et.e.fy, et.e.fz))
                    }
                }
                Text {       // signos y puntos cardinales: texto suelto
                    visible: et.e.tipo === "signo" || et.e.tipo === "card"
                    text: et.e.txt
                    x: -width / 2
                    y: -height / 2
                    color: et.e.col
                    font.pixelSize: app.fs * (et.e.tipo === "card" ? 1.4 : 1.0)
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#000"
                    opacity: et.e.tipo === "signo" ? 0.9 : 1
                }
            }
        }
    }

    // ========== Interfaz ==========
    property bool verForm: false
    property bool verLista: false
    property var resultados: []
    property string estadoBusqueda: ""

    function cargarCampos() {
        fDia.text = dia; fMes.text = mes; fAnio.text = anio
        fHora.text = hora; fMin.text = minuto; fGmt.text = gmt
        fLat.text = lat; fLon.text = lon; fAlt.text = alt
        fLugar.text = lugar
    }

    function aplicarCampos() {
        let n = (t) => parseFloat(String(t).replace(",", "."))
        let v = { d: parseInt(fDia.text), m: parseInt(fMes.text), a: parseInt(fAnio.text),
                  h: parseInt(fHora.text), mi: parseInt(fMin.text), g: n(fGmt.text),
                  la: n(fLat.text), lo: n(fLon.text), al: n(fAlt.text) }
        if (isNaN(v.d) || isNaN(v.m) || isNaN(v.a) || isNaN(v.h) || isNaN(v.mi) || isNaN(v.g)
            || isNaN(v.la) || isNaN(v.lo) || v.m < 1 || v.m > 12 || v.d < 1 || v.d > 31
            || v.h < 0 || v.h > 23 || v.mi < 0 || v.mi > 59 || Math.abs(v.la) > 90 || Math.abs(v.lo) > 180) {
            error = "Revisá los datos: hay algún campo vacío o fuera de rango."
            return false
        }
        dia = v.d; mes = v.m; anio = v.a; hora = v.h; minuto = v.mi; gmt = v.g
        lat = v.la; lon = v.lo; alt = isNaN(v.al) ? 0 : v.al
        lugar = fLugar.text
        return true
    }

    // Búsqueda de lugar: geocodificación gratuita de Open-Meteo (da lat, lon y altitud)
    function buscarLugar() {
        let q = fLugar.text.split(",")[0].trim()
        if (q.length < 2) { estadoBusqueda = "Escribí al menos 2 letras."; return }
        estadoBusqueda = "Buscando…"
        resultados = []
        let xhr = new XMLHttpRequest()
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=8&language=es&format=json&name=" + encodeURIComponent(q))
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status === 200) {
                let j = {}
                try { j = JSON.parse(xhr.responseText) } catch (e) {}
                resultados = j.results || []
                estadoBusqueda = resultados.length ? "Elegí un resultado:" : "Sin resultados. Probá con el nombre de la ciudad solo."
            } else {
                estadoBusqueda = "No se pudo buscar (¿hay internet?). Podés cargar latitud y longitud a mano."
            }
        }
        xhr.send()
    }

    function elegirLugar(r) {
        fLugar.text = r.name + (r.admin1 ? ", " + r.admin1 : "") + (r.country ? ", " + r.country : "")
        fLat.text = r.latitude.toFixed(4)
        fLon.text = r.longitude.toFixed(4)
        fAlt.text = r.elevation !== undefined ? Math.round(r.elevation) : 0
        estadoBusqueda = "Lugar elegido" + (r.timezone ? " · zona horaria: " + r.timezone + " (revisá el GMT)" : "")
        resultados = []
    }

    Item {
        id: ui
        anchors.fill: parent
        property real mTop: SafeArea.margins.top + app.fs * 0.5
        property real mBot: Math.max(SafeArea.margins.bottom, app.retrato ? app.height * 0.05 : 0) + app.fs * 0.5
        property real mIzq: SafeArea.margins.left + app.fs * 0.8
        property real mDer: SafeArea.margins.right + app.fs * 0.8

        // --- Encabezado ---
        Column {
            id: cab
            x: ui.mIzq
            y: ui.mTop
            width: ui.width - ui.mIzq - ui.mDer
            spacing: app.fs * 0.2
            Text {
                width: parent.width
                text: app.lugar
                color: "white"
                font.pixelSize: app.fs * 1.25
                font.bold: true
                elide: Text.ElideRight
                style: Text.Outline
                styleColor: "#000"
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: (app.dia < 10 ? "0" : "") + app.dia + "/" + (app.mes < 10 ? "0" : "") + app.mes + "/" + app.anio
                      + "  " + (app.hora < 10 ? "0" : "") + app.hora + ":" + (app.minuto < 10 ? "0" : "") + app.minuto
                      + "  GMT " + (app.gmt >= 0 ? "+" : "") + app.gmt
                      + "  ·  " + app.lat.toFixed(2) + "°, " + app.lon.toFixed(2) + "°, " + Math.round(app.alt) + " m"
                      + "  ·  " + app.sistemas.find(s => s[0] === app.hsys)[1]
                color: "#c8d2ee"
                font.pixelSize: app.fs * 0.75
                style: Text.Outline
                styleColor: "#000"
            }
            Text {
                visible: app.listo
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Mirando: azimut " + Math.round(app.norm(app.camYaw)) + "° · altura " + Math.round(app.camPitch) + "°"
                      + (app.camPitch < 0 ? "  (bajo el horizonte)" : "")
                color: "#8fa0c8"
                font.pixelSize: app.fs * 0.65
            }
            Text {
                visible: app.error !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                text: app.error
                color: "#ff8080"
                font.pixelSize: app.fs * 0.8
            }
            Flow {
                width: parent.width
                spacing: app.fs * 0.4
                Chip { fs: app.fsB; texto: "✎ Datos"; activo: app.verForm; onClick: { app.verForm = !app.verForm; app.verLista = false; if (app.verForm) app.cargarCampos() } }
                Chip { fs: app.fsB; texto: "☰ Lista"; activo: app.verLista; onClick: { app.verLista = !app.verLista; app.verForm = false } }
                Chip { fs: app.fsB; texto: "－"; onClick: app.fov = Math.min(120, app.fov * 1.2) }
                Chip { fs: app.fsB; texto: "＋"; onClick: app.fov = Math.max(20, app.fov / 1.2) }
                Chip { fs: app.fsB; texto: "Salir"; onClick: Qt.quit() }
            }
        }

        // --- Accesos rápidos: ángulos y cuerpos ---
        Flickable {
            id: barra
            anchors.bottom: parent.bottom
            anchors.bottomMargin: ui.mBot
            x: ui.mIzq
            width: ui.width - ui.mIzq - ui.mDer
            height: filaRapida.height
            contentWidth: filaRapida.width
            clip: true
            visible: app.listo
            Flow {
                id: filaRapida
                width: app.retrato ? barra.width : implicitWidth
                flow: Flow.LeftToRight
                spacing: app.fs * 0.35
                Repeater {
                    model: [["ASC", 0, "#ff6b6b"], ["MC", 2, "#ffd43b"], ["DSC", 1, "#ffa94d"], ["FC", 3, "#74c0fc"]]
                    delegate: Chip {
                        fs: app.fsB
                        texto: modelData[0]
                        conPunto: true
                        punto: modelData[2]
                        onClick: app.apuntarEcl([app.asc, app.asc + 180, app.mc, app.mc + 180][modelData[1]])
                    }
                }
                Repeater {
                    model: app.calc.length
                    delegate: Chip {
                        fs: app.fsB
                        texto: app.tx(app.calc[index].g)
                        conPunto: false
                        onClick: app.apuntarA(app.dirEcl(app.calc[index].gdec, app.calc[index].blat))
                    }
                }
            }
        }

        // --- Lista de posiciones ---
        Rectangle {
            visible: app.verLista && app.listo
            x: ui.mIzq
            y: cab.y + cab.height + app.fs * 0.5
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : Math.min(ui.width * 0.45, app.fs * 24)
            height: Math.min(colLista.height + app.fs, barra.y - y - app.fs * 0.5)
            radius: app.fs * 0.5
            color: "#e0101626"
            border.color: "#33405f"
            Flickable {
                anchors.fill: parent
                anchors.margins: app.fs * 0.5
                contentHeight: colLista.height
                clip: true
                Column {
                    id: colLista
                    width: parent.width
                    spacing: app.fs * 0.25
                    Repeater {
                        model: app.listo ? [["ASC", app.asc, "#ff6b6b"], ["MC", app.mc, "#ffd43b"],
                                            ["DSC", app.asc + 180, "#ffa94d"], ["FC", app.mc + 180, "#74c0fc"]] : []
                        delegate: Fila { fs: app.fs; c1: modelData[0]; c2: app.fmt(modelData[1]).txt; c3: ""; col: modelData[2] }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.calc
                        delegate: Fila { fs: app.fs; c1: app.tx(modelData.g) + " " + modelData.n + (modelData.retro ? " ℞" : ""); c2: app.fmt(modelData.gdec).txt; c3: "Casa " + modelData.casa; col: modelData.col }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.cusps
                        delegate: Fila { fs: app.fs; c1: "Casa " + (index + 1); c2: app.fmt(modelData).txt; c3: ""; col: "#dfe6ff" }
                    }
                }
            }
        }

        // --- Formulario de datos ---
        Rectangle {
            visible: app.verForm
            x: ui.mIzq
            y: cab.y + cab.height + app.fs * 0.5
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : Math.min(ui.width * 0.5, app.fs * 26)
            height: Math.min(colForm.height + app.fs * 1.2, ui.height - y - ui.mBot)
            radius: app.fs * 0.5
            color: "#f0101626"
            border.color: "#3d4a72"
            Flickable {
                anchors.fill: parent
                anchors.margins: app.fs * 0.6
                contentHeight: colForm.height
                clip: true
                Column {
                    id: colForm
                    width: parent.width
                    spacing: app.fs * 0.5

                    Etq { fs: app.fs; texto: "Fecha (día / mes / año)" }
                    Row {
                        spacing: app.fs * 0.4
                        Campo { fs: app.fs; id: fDia; width: colForm.width * 0.22; numerico: true }
                        Campo { fs: app.fs; id: fMes; width: colForm.width * 0.22; numerico: true }
                        Campo { fs: app.fs; id: fAnio; width: colForm.width * 0.32; numerico: true }
                    }
                    Etq { fs: app.fs; texto: "Hora (hora / minutos) y GMT" }
                    Row {
                        spacing: app.fs * 0.4
                        Campo { fs: app.fs; id: fHora; width: colForm.width * 0.22; numerico: true }
                        Campo { fs: app.fs; id: fMin; width: colForm.width * 0.22; numerico: true }
                        Campo { fs: app.fs; id: fGmt; width: colForm.width * 0.32; numerico: true; placeholder: "ej. -3" }
                    }
                    Chip { fs: app.fsB; texto: "🕒 Usar fecha y hora actuales"; onClick: app.ahora() }

                    Etq { fs: app.fs; texto: "Lugar" }
                    Row {
                        spacing: app.fs * 0.4
                        Campo { fs: app.fs; id: fLugar; width: colForm.width - btnBuscar.width - app.fs * 0.4; placeholder: "Ciudad"; onAccepted: app.buscarLugar() }
                        Chip { id: btnBuscar; fs: app.fsB; texto: "Buscar"; onClick: app.buscarLugar() }
                    }
                    Text {
                        visible: app.estadoBusqueda !== ""
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: app.estadoBusqueda
                        color: "#aab4cc"
                        font.pixelSize: app.fs * 0.72
                    }
                    Repeater {
                        model: app.resultados
                        delegate: Chip {
                            fs: app.fsB
                            ancho: colForm.width
                            texto: modelData.name + (modelData.admin1 ? ", " + modelData.admin1 : "") + (modelData.country ? ", " + modelData.country : "")
                            onClick: app.elegirLugar(modelData)
                        }
                    }
                    Etq { fs: app.fs; texto: "Latitud / Longitud (grados decimales, Sur y Oeste negativos) / Altitud (m)" }
                    Row {
                        spacing: app.fs * 0.4
                        Campo { fs: app.fs; id: fLat; width: colForm.width * 0.33; numerico: true }
                        Campo { fs: app.fs; id: fLon; width: colForm.width * 0.33; numerico: true }
                        Campo { fs: app.fs; id: fAlt; width: colForm.width * 0.25; numerico: true }
                    }
                    Etq { fs: app.fs; texto: "Sistema de casas" }
                    Flow {
                        width: parent.width
                        spacing: app.fs * 0.35
                        Repeater {
                            model: app.sistemas
                            delegate: Chip {
                                fs: app.fsB * 0.9
                                texto: modelData[1]
                                activo: app.hsys === modelData[0]
                                onClick: app.hsys = modelData[0]
                            }
                        }
                    }
                    Item { width: 1; height: app.fs * 0.3 }
                    Chip {
                        fs: app.fsB
                        ancho: colForm.width
                        activo: true
                        texto: "✦ Ver el cielo"
                        onClick: {
                            if (app.aplicarCampos()) {
                                app.calcular()
                                if (app.error === "") app.verForm = false
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- Componentes ----------
    component Chip: Rectangle {
        id: ch
        property string texto: ""
        property color punto: "white"
        property bool conPunto: false
        property bool activo: false
        property real fs: 14
        property real ancho: 0
        signal click()
        width: ancho > 0 ? ancho : filaChip.width + fs * 1.3
        height: fs * 2.3
        radius: height / 2
        color: activo ? "#3355aa" : (maCh.pressed ? "#2a3350" : "#c0182036")
        border.color: activo ? "#7fa2ff" : "#33405f"
        border.width: 2
        Row {
            id: filaChip
            anchors.centerIn: parent
            spacing: ch.fs * 0.35
            Rectangle {
                visible: ch.conPunto
                width: ch.fs * 0.7; height: width; radius: width / 2
                color: ch.punto
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: ch.texto
                color: "white"
                font.pixelSize: ch.fs * 0.85
                font.bold: ch.activo
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                width: ch.ancho > 0 ? Math.min(implicitWidth, ch.ancho - ch.fs * 1.6) : implicitWidth
            }
        }
        MouseArea {
            id: maCh
            anchors.fill: parent
            onClicked: ch.click()
        }
    }

    component Campo: TextField {
        property real fs: 14
        property bool numerico: false
        property string placeholder: ""
        placeholderText: placeholder
        font.pixelSize: fs * 0.9
        color: "white"
        placeholderTextColor: "#6f7ca0"
        inputMethodHints: numerico ? Qt.ImhFormattedNumbersOnly : Qt.ImhNone
        leftPadding: fs * 0.5
        rightPadding: fs * 0.5
        background: Rectangle {
            radius: fs * 0.3
            color: "#1c2338"
            border.color: parent.activeFocus ? "#7fa2ff" : "#33405f"
        }
    }

    component Etq: Text {
        property real fs: 14
        property string texto: ""
        text: texto
        width: parent ? parent.width : 100
        wrapMode: Text.WordWrap
        color: "#8fa0c8"
        font.pixelSize: fs * 0.72
        font.bold: true
    }

    component Fila: Row {
        property real fs: 14
        property string c1: ""
        property string c2: ""
        property string c3: ""
        property color col: "white"
        width: parent ? parent.width : 100
        Text { width: parent.width * 0.36; text: c1; color: col; font.pixelSize: fs * 0.78; font.bold: true; elide: Text.ElideRight }
        Text { width: parent.width * 0.44; text: c2; color: "white"; font.pixelSize: fs * 0.78; elide: Text.ElideRight }
        Text { width: parent.width * 0.2; text: c3; color: "#aab4cc"; font.pixelSize: fs * 0.78; horizontalAlignment: Text.AlignRight }
    }
}

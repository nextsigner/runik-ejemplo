import QtQuick
import QtQuick.Controls
import QtQuick3D
import QtCore
import swe 1.0

// Zool 3D para Runik (Qt 6).
// Adaptación a Qt 6 / QtQuick3D de la rueda zodiacal 3D de nextsigner/zool3d.
// Los datos se piden a Swiss Ephemeris (Swe de Runik) igual que en nextsigner/zoolandv2:
// getSweJson() arma el mismo JSON (ph = casas, pc = cuerpos, params).

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 1280
    height: Qt.platform.os === 'android' ? Screen.height : 720
    color: "black"
    title: "Zool 3D"
    onClosing: if (etapaActual !== "ok") marcar("ok")

    property bool retrato: height > width
    property real fs: Math.max(12, Math.min(width, height) * 0.03)
    property real fsB: retrato ? Math.max(fs, width * 0.036) : fs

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

    // ---------- Igual que zoolandv2 ----------
    property var aSigns: ['Aries', 'Tauro', 'Géminis', 'Cáncer', 'Leo', 'Virgo', 'Libra', 'Escorpio', 'Sagitario', 'Capricornio', 'Acuario', 'Piscis']
    property var aBodies: ['Sol', 'Luna', 'Mercurio', 'Venus', 'Marte', 'Júpiter', 'Saturno', 'Urano', 'Neptuno', 'Plutón', 'N.Sur', 'N.Norte', 'Quirón', 'Selena', 'Lilith', 'Pholus', 'Ceres', 'Pallas', 'Juno', 'Vesta']
    property var aIndexSweBodies: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 11, 15, 57, 12, 16, 17, 18, 19, 20]
    property var cJson: ({})
    property bool listo: false
    property string error: ""

    // ---------- Aspecto (como zool3d) ----------
    readonly property real d: 1000                       // radio de la banda de signos
    readonly property real anchoBanda: 100               // ancho radial de la banda
    readonly property real profBanda: 40                 // espesor: cilindro hueco sólido
    readonly property var coloresSigno: ['red', '#FBE103', '#09F4E2', '#1976D2']   // fuego, tierra, aire, agua
    readonly property var glifosSigno: ["♈", "♉", "♊", "♋", "♌", "♍", "♎", "♏", "♐", "♑", "♒", "♓"]
    // Para cada cuerpo (mismo orden que aBodies): textura, tamaño, radio y altura (z) en la rueda
    readonly property var vis: [
        { g: "☉", col: "#ffd23f", tipo: "p", tex: "sol", s: 1.5, r: 850, z: 0 },
        { g: "☽", col: "#eef0ff", tipo: "p", tex: "luna", s: 0.8, r: 730, z: 0 },
        { g: "☿", col: "#cfcfcf", tipo: "p", tex: "mercurio", s: 0.6, r: 670, z: 0 },
        { g: "♀", col: "#7fe0a8", tipo: "p", tex: "venus", s: 1.0, r: 600, z: 0 },
        { g: "♂", col: "#ff5a3c", tipo: "p", tex: "marte", s: 0.75, r: 515, z: 0 },
        { g: "♃", col: "#ffb26b", tipo: "p", tex: "jupiter", s: 1.0, r: 770, z: -80 },
        { g: "♄", col: "#d9c27a", tipo: "p", tex: "saturno", s: 0.8, r: 690, z: -80, anillo: true },
        { g: "♅", col: "#7fe7f2", tipo: "p", tex: "urano", s: 0.8, r: 610, z: -160, anillo: true },
        { g: "♆", col: "#6f8cff", tipo: "p", tex: "neptuno", s: 0.8, r: 530, z: -160 },
        { g: "♇", col: "#c48bff", tipo: "p", tex: "pluton", s: 0.6, r: 450, z: -160 },
        { g: "☋", col: "#9fd8c4", tipo: "e", tex: "ns", s: 0.5, r: 820, z: 100 },
        { g: "☊", col: "#9fe8d0", tipo: "e", tex: "nn", s: 0.5, r: 820, z: 100 },
        { g: "⚷", col: "#ff9fd0", tipo: "e", tex: "hiron", s: 0.5, r: 870, z: 100 },
        { g: "◯", col: "#f0f0f0", tipo: "e", tex: "selena", s: 0.5, r: 720, z: 100 },
        { g: "⚸", col: "#b07ad6", tipo: "e", tex: "lilith", s: 0.5, r: 770, z: 100 },
        { g: "⯛", col: "#c8a0ff", tipo: "e", tex: "pholus", s: 0.5, r: 670, z: 100 },
        { g: "⚳", col: "#a8e070", tipo: "e", tex: "ceres", s: 0.5, r: 620, z: 100 },
        { g: "⚴", col: "#70c8e0", tipo: "e", tex: "pallas", s: 0.5, r: 570, z: 100 },
        { g: "⚵", col: "#e0a070", tipo: "e", tex: "juno", s: 0.5, r: 520, z: 100 },
        { g: "⚶", col: "#e07090", tipo: "e", tex: "vesta", s: 0.5, r: 470, z: 100 }
    ]
    readonly property var sistemas: [["T", "Topocéntrico"], ["P", "Placidus"], ["K", "Koch"], ["C", "Campanus"],
                                     ["R", "Regiomontano"], ["E", "Casas iguales"], ["W", "Signos enteros"]]
    readonly property var angulos: [["ASC", "Ascendente", "#ff6b6b"], ["FC", "Fondo del Cielo", "#74c0fc"],
                                    ["DSC", "Descendente", "#ffa94d"], ["MC", "Medio Cielo", "#ffd43b"]]

    // Datos derivados del JSON
    property var cusps: []
    property real asc: 0
    property real mc: 0
    property var cuerpos: []          // solo los que se pudieron calcular
    property int cbi: -1              // cuerpo elegido (índice en aBodies)
    property int cai: -1              // ángulo elegido (0 ASC, 1 FC, 2 DSC, 3 MC)
    property real gdecSel: cbi >= 0 && cJson.pc && cJson.pc['c' + cbi] ? cJson.pc['c' + cbi].gdec
                         : cai >= 0 ? lonAngulo(cai) : asc
    property int ihSel: cbi >= 0 && cJson.pc && cJson.pc['c' + cbi] ? cJson.pc['c' + cbi].ih : -1

    // Giro animado de la rueda al cargar una carta (como zool3d)
    // (se gira el nodo "rueda" completo: es mucho más liviano que recalcular cada pieza)
    property real giroRueda: 0
    NumberAnimation { id: animGiro; target: app; property: "giroRueda"; duration: 2000; easing.type: Easing.InOutQuad; to: 0 }

    // ---------- Diagnóstico: si Runik se cierra, la próxima vez se sabe en qué paso fue ----------
    Settings {
        id: diag
        location: StandardPaths.writableLocation(StandardPaths.AppDataLocation) + "/runik_ejemplo_diag.ini"
        property string etapa: ""
        property string saltear: ""
    }
    property string avisoDiag: ""
    property string etapaActual: ""
    property bool verTierra: false
    property bool verBanda: false
    property bool verCasas: false
    property bool verCuerpos: false
    readonly property var etapasEscena: ["tierra", "banda", "casas", "cuerpos"]
    function marcar(e) { etapaActual = e; diag.etapa = e; try { diag.sync() } catch (x) {} }
    function salteado(e) { return ("," + diag.saltear + ",").indexOf("," + e + ",") >= 0 }
    function nombreEtapa(e) {
        let n = { "swe:casas": "cálculo de casas", "escena:tierra": "dibujo de la Tierra", "escena:banda": "dibujo de la banda de signos",
                  "escena:casas": "dibujo de las casas", "escena:cuerpos": "dibujo de los cuerpos" }
        if (n[e]) return n[e]
        if (e.indexOf("swe:") === 0) return "cálculo de " + e.substring(4)
        return e
    }
    function iniciar() {
        if (diag.etapa !== "" && diag.etapa !== "ok") {
            if (!salteado(diag.etapa)) diag.saltear = diag.saltear ? diag.saltear + "," + diag.etapa : diag.etapa
            avisoDiag = "La vez anterior Runik se cerró en: «" + nombreEtapa(diag.etapa) + "». Lo desactivé para que la app funcione."
        } else if (diag.saltear !== "") {
            avisoDiag = "Pasos desactivados por cierres anteriores: " + diag.saltear.split(",").map(nombreEtapa).join(", ") + "."
        }
        ahora()
        cargar()
        pasoEscena.k = 0
        pasoEscena.start()
    }
    function reintentarTodo() {
        diag.saltear = ""
        marcar("")
        avisoDiag = ""
        verTierra = false; verBanda = false; verCasas = false; verCuerpos = false
        cargar()
        pasoEscena.k = 0
        pasoEscena.start()
    }
    // Arma la escena de a una parte por vez, anotando cada paso
    Timer {
        id: pasoEscena
        interval: 1200
        repeat: true
        property int k: 0
        onTriggered: {
            if (k >= app.etapasEscena.length) { app.marcar("ok"); stop(); return }
            let e = app.etapasEscena[k]
            if (!app.salteado("escena:" + e)) {
                app.marcar("escena:" + e)
                if (e === "tierra") app.verTierra = true
                else if (e === "banda") app.verBanda = true
                else if (e === "casas") app.verCasas = true
                else app.verCuerpos = true
            }
            k++
        }
    }

    // ---------- Cámara ----------
    property string modo: "frente"    // frente · giro · cuerpo · libre
    property real libYaw: 0
    property real libPitch: 0
    property real zoom: 1
    readonly property real distBase: 3300
    property vector3d camPos: Qt.vector3d(0, 0, 3300)
    property vector3d camObj: Qt.vector3d(0, 0, 0)
    property vector3d camUp: Qt.vector3d(0, 1, 0)
    property int camTick: 0
    property bool verEtiquetas: true
    property color colorParpadeo: "white"

    // ---------- Utilidades ----------
    function norm(g) { g = g % 360; return g < 0 ? g + 360 : g }
    function tx(g) { return g + "︎" }
    // Longitud eclíptica → ángulo en la rueda: Ascendente a la izquierda, sentido antihorario
    function ang(lam) { return 180 + lam - asc }
    function escena(v) { return rueda.mapPositionToScene(v) }
    function pol(lam, r, z) {
        let a = ang(lam) * Math.PI / 180
        return Qt.vector3d(Math.cos(a) * r, Math.sin(a) * r, z)
    }
    function lonAngulo(i) { return [asc, mc + 180, asc + 180, mc][i] }
    function fmt(g, conSeg) {
        g = norm(g)
        let s = Math.floor(g / 30)
        let resto = (g - s * 30) * 3600
        let dd = Math.floor(resto / 3600)
        let mm = Math.floor((resto % 3600) / 60)
        let ss = Math.round(resto % 60)
        if (ss === 60) { ss = 0; mm++ }
        if (mm === 60) { mm = 0; dd++ }
        if (dd === 30) { dd = 0; s = (s + 1) % 12 }
        return dd + "°" + (mm < 10 ? "0" : "") + mm + "'" + (conSeg ? (ss < 10 ? "0" : "") + ss + "\"" : "")
               + " " + tx(glifosSigno[s]) + " " + aSigns[s]
    }

    // ===== Pedido de datos a Swiss Ephemeris: mismo esquema que zoolandv2 =====
    function getSweJson(a, m, dd, h, min, gmtLocal, la, lo, al, hs) {
        if (Qt.platform.os === 'android') swe.setSwePath(unik.getPath(4) + "/ephe")
        // Hora local → UT (así acepta GMT con fracciones, por ejemplo 5.5)
        let u = new Date(Date.UTC(a, m - 1, dd, h, min) - gmtLocal * 3600000)
        let ua = u.getUTCFullYear(), um = u.getUTCMonth() + 1, ud = u.getUTCDate(), uh = u.getUTCHours(), umin = u.getUTCMinutes()

        if (salteado("swe:casas")) return null
        marcar("swe:casas")
        let j = JSON.parse(swe.getHousesPos(ua, um, ud, uh, umin, 0, la, lo, Math.round(al), hs))
        if (!j.ph) return null
        j.pc = {}
        let aHousesPos = getJsonPhToArray(j.ph)
        for (let i = 0; i < aIndexSweBodies.length; i++) {
            let jb = {}
            let et = "swe:" + aBodies[i]
            if (i === 10 || salteado(et)) { jb.nom = aBodies[i]; j.pc['c' + i] = jb; continue }
            marcar(et)
            try { jb = JSON.parse(swe.getBodiePosJson(aIndexSweBodies[i], ua, um, ud, uh, umin, 0, lo, la, al)) } catch (e) { jb = {} }
            jb.nom = aBodies[i]
            if (jb.gdec !== undefined) jb.ih = getHouseIndexFromArrayDegs(jb.gdec, aHousesPos) + 1
            j.pc['c' + i] = jb
        }
        // Nodo Sur = opuesto al Nodo Norte (como en zoolandv2)
        if (j.pc.c11.gdec !== undefined) {
            let g = norm(j.pc.c11.gdec + 180)
            j.pc.c10 = { nom: aBodies[10], gdec: g, gdeg: g, is: Math.floor(g / 30),
                         rsgdeg: Math.floor(g % 30), mdeg: Math.floor((g % 1) * 60), sdeg: 0,
                         isRetro: j.pc.c11.isRetro, ih: getHouseIndexFromArrayDegs(g, aHousesPos) + 1 }
        }
        j.params = { sd: dd + '/' + m + '/' + a + ' ' + h + ':' + min, d: dd, m: m, a: a, h: h, min: min,
                     gmt: gmtLocal, lat: la, lon: lo, alt: al, hsys: hs }
        return j
    }
    function getJsonPhToArray(jsonPh) {
        let a = []
        for (let i = 1; i < 13; i++) a.push(jsonPh['h' + i].gdec)
        return a
    }
    function getHouseIndexFromArrayDegs(planetDegree, cusps_degrees) {
        let degree = norm(planetDegree)
        for (let i = 0; i < 12; i++) {
            let s = cusps_degrees[i], e = cusps_degrees[(i + 1) % 12]
            if (s <= e ? (degree >= s && degree < e) : (degree >= s || degree < e)) return i
        }
        return 0
    }

    function cargar() {
        error = ""
        let j = null
        try { j = getSweJson(anio, mes, dia, hora, minuto, gmt, lat, lon, alt, hsys) } catch (e) { j = null }
        if (!j) { error = "No se pudieron calcular las casas para esos datos."; return }
        cJson = j
        cusps = getJsonPhToArray(j.ph)
        asc = j.asc !== undefined ? j.asc : j.ph.h1.gdec
        mc = j.mc !== undefined ? j.mc : j.ph.h10.gdec
        let L = []
        for (let i = 0; i < aBodies.length; i++) {
            let b = j.pc['c' + i]
            if (!b || b.gdec === undefined) continue
            L.push({ i: i, n: aBodies[i], gdec: b.gdec, ih: b.ih, retro: b.isRetro === true })
        }
        cuerpos = L
        cbi = -1
        cai = -1
        // La rueda arranca con Aries a la izquierda y gira hasta dejar el Ascendente ahí
        animGiro.stop()
        giroRueda = asc
        animGiro.start()
        listo = true
    }

    function elegirCuerpo(i) {
        cai = -1
        cbi = (cbi === i) ? -1 : i
        if (cbi >= 0 && modo === "frente") modo = "giro"
    }
    function elegirAngulo(i) {
        cbi = -1
        cai = (cai === i) ? -1 : i
    }
    function ahora() {
        let dt = new Date()
        dia = dt.getDate(); mes = dt.getMonth() + 1; anio = dt.getFullYear()
        hora = dt.getHours(); minuto = dt.getMinutes()
        gmt = -dt.getTimezoneOffset() / 60
        cargarCampos()
    }
    function posCuerpo(i) {
        let b = cJson.pc ? cJson.pc['c' + i] : null
        if (!b || b.gdec === undefined) return Qt.vector3d(0, 0, 0)
        let v = vis[i]
        let elegido = cbi === i
        return pol(b.gdec, elegido ? v.r - 60 : v.r, v.z + (elegido ? 160 : 0))
    }

    Component.onCompleted: iniciar()

    // Parpadeo del grado elegido (blanco → rojo → amarillo, como zool3d)
    Timer {
        interval: 200; running: true; repeat: true
        property int k: 0
        onTriggered: { k = (k + 1) % 3; app.colorParpadeo = ["white", "red", "yellow"][k] }
    }

    // ---------- Cámara ----------
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            let pos, obj, up
            let a = (app.ang(app.gdecSel) + app.giroRueda) * Math.PI / 180
            let u = Qt.vector3d(Math.cos(a), Math.sin(a), 0)
            let n = Qt.vector3d(0, 0, 1)
            if (app.modo === "frente") {
                pos = Qt.vector3d(0, 0, app.distBase * app.zoom); obj = Qt.vector3d(0, 0, 0); up = Qt.vector3d(0, 1, 0)
            } else if (app.modo === "giro") {
                // Detrás del centro, inclinada, mirando hacia lo elegido (como cameraGiro de zool3d)
                pos = u.times(-1550 * app.zoom).plus(n.times(950 * app.zoom)); obj = u.times(450); up = n
            } else if (app.modo === "cuerpo") {
                let p = app.cbi >= 0 ? app.escena(app.posCuerpo(app.cbi)) : u.times(app.d)
                pos = p.plus(n.times(520 * app.zoom)).minus(u.times(420 * app.zoom)); obj = p; up = n
            } else {   // libre
                const r = Math.PI / 180
                let dist = app.distBase * app.zoom
                pos = Qt.vector3d(dist * Math.cos(app.libPitch * r) * Math.sin(app.libYaw * r),
                                  dist * Math.sin(app.libPitch * r),
                                  dist * Math.cos(app.libPitch * r) * Math.cos(app.libYaw * r))
                obj = Qt.vector3d(0, 0, 0); up = Qt.vector3d(0, 1, 0)
            }
            let k = app.modo === "libre" ? 0.35 : 0.07
            app.camPos = app.camPos.plus(pos.minus(app.camPos).times(k))
            app.camObj = app.camObj.plus(obj.minus(app.camObj).times(k))
            app.camUp = app.camUp.plus(up.minus(app.camUp).times(k)).normalized()
            camara.position = app.camPos
            camara.rotation = Quaternion.lookAt(app.camPos, app.camObj, Qt.vector3d(0, 0, -1), app.camUp)
            app.camTick++
        }
    }

    // ========== Escena 3D ==========
    View3D {
        id: vista
        anchors.fill: parent
        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Color
            clearColor: "#000"
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium
        }

        PerspectiveCamera {
            id: camara
            position: Qt.vector3d(0, 0, 3300)
            fieldOfView: 50
            fieldOfViewOrientation: app.retrato ? PerspectiveCamera.Horizontal : PerspectiveCamera.Vertical
            clipNear: 5
            clipFar: 20000
        }

        // Luces (como el módulo Luces de zool3d: 4 direccionales alrededor del frente)
        DirectionalLight { eulerRotation: Qt.vector3d(-50, 0, 0); brightness: 0.55; ambientColor: Qt.rgba(0.18, 0.18, 0.2, 1) }
        DirectionalLight { eulerRotation: Qt.vector3d(50, 0, 0); brightness: 0.55 }
        DirectionalLight { eulerRotation: Qt.vector3d(0, 50, 0); brightness: 0.55 }
        DirectionalLight { eulerRotation: Qt.vector3d(0, -50, 0); brightness: 0.55 }

        // ---- La Tierra en el centro ----
        Model {
            visible: app.verTierra
            source: "#Sphere"
            scale: Qt.vector3d(2, 2, 2)
            property real rotTierra: 0
            eulerRotation.y: rotTierra
            NumberAnimation on rotTierra { from: 0; to: 360; duration: 20000; loops: Animation.Infinite }
            materials: PrincipledMaterial { baseColorMap: Texture { source: "imgs/mundo.jpg" }; roughness: 0.6 }
        }

        // ===== Rueda: todo lo que gira junto =====
        Node {
        id: rueda
        eulerRotation.z: app.giroRueda

        // ---- Banda zodiacal: 72 bloques de 5° (cilindro hueco sólido) ----
        Repeater3D {
            model: app.listo && app.verBanda ? 72 : 0
            delegate: Model {
                source: "#Cube"
                position: app.pol(index * 5 + 2.5, app.d, 0)
                eulerRotation.z: app.ang(index * 5 + 2.5)
                scale: Qt.vector3d(app.anchoBanda / 100, 2 * (app.d + app.anchoBanda / 2) * Math.sin(2.5 * Math.PI / 180) * 1.03 / 100, app.profBanda / 100)
                materials: PrincipledMaterial {
                    baseColor: app.coloresSigno[Math.floor(index / 6) % 4]
                    roughness: 0.45
                    metalness: 0.1
                }
            }
        }
        // Grado elegido: sobresale y parpadea (blanco → rojo → amarillo)
        Model {
            visible: app.listo && app.verBanda && (app.cbi >= 0 || app.cai >= 0)
            property real g: Math.floor(app.norm(app.gdecSel)) + 0.5
            source: "#Cube"
            position: app.pol(g, app.d, 0)
            eulerRotation.z: app.ang(g)
            scale: Qt.vector3d(app.anchoBanda * 1.02 / 100, 2 * Math.PI * (app.d + app.anchoBanda / 2) / 360 / 100, app.profBanda * 3 / 100)
            materials: PrincipledMaterial { baseColor: app.colorParpadeo; lighting: PrincipledMaterial.NoLighting }
        }
        // Separadores entre signos
        Repeater3D {
            model: app.listo && app.verBanda ? 12 : 0
            delegate: Model {
                source: "#Cube"
                position: app.pol(index * 30, app.d, 0)
                eulerRotation.z: app.ang(index * 30)
                scale: Qt.vector3d(app.anchoBanda * 1.04 / 100, 0.035, app.profBanda * 1.15 / 100)
                materials: PrincipledMaterial { baseColor: "#15171f" }
            }
        }
        // Glifos de los signos (disco blanco con el glifo de zool3d)
        Repeater3D {
            model: app.listo && app.verBanda ? 12 : 0
            delegate: Node {
                position: app.pol(index * 30 + 15, app.d, 0)
                Model {
                    source: "#Cylinder"
                    eulerRotation.x: 90
                    scale: Qt.vector3d(0.8, (app.profBanda + 6) / 100, 0.8)
                    materials: PrincipledMaterial { baseColor: "white"; roughness: 0.5 }
                }
                Model {
                    source: "#Rectangle"
                    z: app.profBanda / 2 + 4
                    scale: Qt.vector3d(0.7, 0.7, 1)
                    materials: PrincipledMaterial {
                        baseColorMap: Texture { source: "imgs/signos/" + index + ".png" }
                        alphaMode: PrincipledMaterial.Blend
                        lighting: PrincipledMaterial.NoLighting
                    }
                }
                Model {   // dorso
                    source: "#Rectangle"
                    z: -app.profBanda / 2 - 4
                    eulerRotation.y: 180
                    scale: Qt.vector3d(0.7, 0.7, 1)
                    materials: PrincipledMaterial {
                        baseColorMap: Texture { source: "imgs/signos/" + index + ".png" }
                        alphaMode: PrincipledMaterial.Blend
                        lighting: PrincipledMaterial.NoLighting
                    }
                }
            }
        }

        // ---- Casas: ejes desde el centro y número al final (como ZM3DHouse) ----
        Repeater3D {
            model: app.listo && app.verCasas && app.cusps.length === 12 ? 12 : 0
            delegate: Node {
                id: casa
                property real g: app.cusps[index]
                property bool sel: app.ihSel === index + 1 || app.ihSel === ((index + 11) % 12) + 1
                property bool esAngulo: index % 3 === 0
                Model {
                    source: "#Cube"
                    position: app.pol(casa.g, (120 + app.d + 130) / 2, 0)
                    eulerRotation.z: app.ang(casa.g)
                    scale: Qt.vector3d((app.d + 130 - 120) / 100, (casa.esAngulo ? 8 : 4) / 100, (casa.esAngulo ? 10 : 6) / 100)
                    materials: PrincipledMaterial {
                        baseColor: casa.sel ? "red" : "#2fae55"
                        opacity: casa.sel ? 1 : 0.7
                        alphaMode: PrincipledMaterial.Blend
                        roughness: 0.6
                    }
                }
                Node {
                    position: app.pol(casa.g, app.d + 175, 0)
                    Model {
                        source: "#Cylinder"
                        eulerRotation.x: 90
                        scale: Qt.vector3d(0.6, 0.08, 0.6)
                        materials: PrincipledMaterial { baseColor: casa.sel ? "red" : "#1e7a3c"; roughness: 0.6 }
                    }
                    Model {
                        source: "#Rectangle"
                        z: 5
                        scale: Qt.vector3d(0.55, 0.55, 1)
                        materials: PrincipledMaterial {
                            baseColorMap: Texture { source: "imgs/casas/h_" + (index + 1) + ".png" }
                            alphaMode: PrincipledMaterial.Blend
                            lighting: PrincipledMaterial.NoLighting
                        }
                    }
                }
            }
        }

        // ---- Ángulos: ASC, FC, DSC, MC (ejes de color por fuera de la rueda) ----
        Repeater3D {
            model: app.listo && app.verCasas ? 4 : 0
            delegate: Node {
                id: angN
                property real g: app.lonAngulo(index)
                property bool sel: app.cai === index
                Model {
                    source: "#Cube"
                    position: app.pol(angN.g, app.d + 330, 0)
                    eulerRotation.z: app.ang(angN.g)
                    scale: Qt.vector3d(1.9, (angN.sel ? 16 : 10) / 100, 0.12)
                    materials: PrincipledMaterial { baseColor: app.angulos[index][2]; lighting: PrincipledMaterial.NoLighting }
                }
                Model {
                    source: "#Cone"
                    position: app.pol(angN.g, app.d + 440, 0)
                    eulerRotation.z: app.ang(angN.g) - 90
                    scale: Qt.vector3d(0.35, 0.45, 0.35)
                    materials: PrincipledMaterial { baseColor: app.angulos[index][2]; lighting: PrincipledMaterial.NoLighting }
                }
            }
        }

        // ---- Cuerpos ----
        Repeater3D {
            model: app.verCuerpos ? app.cuerpos.length : 0
            delegate: Node {
                id: nc
                property var cb: app.cuerpos[index]
                property var v: app.vis[cb.i]
                property bool sel: app.cbi === cb.i
                property vector3d p: app.posCuerpo(cb.i)
                property real giro: 0
                NumberAnimation on giro { from: 0; to: 360; duration: 30000; loops: Animation.Infinite }

                // Planetas: esfera con la textura de zool3d
                Model {
                    property int bi: nc.cb.i
                    visible: nc.v.tipo === "p"
                    pickable: visible
                    source: "#Sphere"
                    position: nc.p
                    eulerRotation: Qt.vector3d(90, nc.giro, 0)
                    scale: Qt.vector3d(nc.v.s * (nc.sel ? 1.25 : 1), nc.v.s * (nc.sel ? 1.25 : 1), nc.v.s * (nc.sel ? 1.25 : 1))
                    materials: PrincipledMaterial {
                        baseColorMap: Texture { source: "imgs/cuerpos/" + nc.v.tex + ".jpg" }
                        emissiveFactor: nc.v.tex === "sol" ? Qt.vector3d(0.6, 0.45, 0.15) : Qt.vector3d(0, 0, 0)
                        roughness: 0.35
                        metalness: 0.1
                    }
                    // Anillos de Saturno y Urano
                    Model {
                        visible: nc.v.anillo === true
                        source: "#Cylinder"
                        scale: Qt.vector3d(1.6, 0.02, 1.6)
                        materials: PrincipledMaterial {
                            baseColorMap: Texture { source: "imgs/cuerpos/" + nc.v.tex + "_anillo.jpg" }
                            opacity: 0.85
                            alphaMode: PrincipledMaterial.Blend
                            cullMode: Material.NoCulling
                        }
                    }
                }
                // Puntos y asteroides: cubo con el glifo (como compExtraBodie de zool3d)
                Model {
                    property int bi: nc.cb.i
                    visible: nc.v.tipo === "e"
                    pickable: visible
                    source: "#Cube"
                    position: nc.p
                    eulerRotation: Qt.vector3d(0, nc.sel ? nc.giro * 2 : 0, 0)
                    scale: Qt.vector3d(nc.v.s * (nc.sel ? 1.3 : 1), nc.v.s * (nc.sel ? 1.3 : 1), nc.v.s * (nc.sel ? 1.3 : 1))
                    materials: PrincipledMaterial {
                        baseColorMap: Texture { source: "imgs/glifos/" + nc.v.tex + ".jpg" }
                        lighting: PrincipledMaterial.NoLighting
                    }
                }
                // Línea al grado exacto en la banda
                Model {
                    id: linea
                    property real ini: (nc.sel ? nc.v.r - 60 : nc.v.r) + 50 * nc.v.s
                    property real fin: app.d - app.anchoBanda / 2
                    source: "#Cube"
                    position: app.pol(nc.cb.gdec, (ini + fin) / 2, nc.p.z)
                    eulerRotation.z: app.ang(nc.cb.gdec)
                    scale: Qt.vector3d(Math.max(0, fin - ini) / 100, (nc.sel ? 5 : 2) / 100, (nc.sel ? 5 : 2) / 100)
                    materials: PrincipledMaterial { baseColor: nc.v.col; lighting: PrincipledMaterial.NoLighting }
                }
                // Eje vertical cuando está elegido (como rootNodeBase de zool3d)
                Model {
                    visible: nc.sel
                    source: "#Cylinder"
                    position: Qt.vector3d(nc.p.x, nc.p.y, nc.p.z / 2)
                    eulerRotation.x: 90
                    scale: Qt.vector3d(0.05, Math.max(0.1, Math.abs(nc.p.z) / 100), 0.05)
                    materials: PrincipledMaterial { baseColor: app.colorParpadeo; lighting: PrincipledMaterial.NoLighting }
                }
            }
        }

        // ---- "Sen": puntero al grado elegido, por fuera de la rueda ----
        Node {
            visible: app.listo && app.verBanda && (app.cbi >= 0 || app.cai >= 0)
            position: app.pol(app.gdecSel, app.d + 95, 0)
            eulerRotation.z: app.ang(app.gdecSel) + 90
            Model {
                source: "#Cone"
                scale: Qt.vector3d(0.3, 0.5, 0.3)
                materials: PrincipledMaterial { baseColor: "white"; lighting: PrincipledMaterial.NoLighting }
            }
            Model {
                y: -55
                source: "#Cube"
                property real senGiro: 0
                eulerRotation.y: senGiro
                SequentialAnimation on senGiro {
                    loops: Animation.Infinite
                    NumberAnimation { to: 15; duration: 250 }
                    NumberAnimation { to: 0; duration: 250 }
                    NumberAnimation { to: -15; duration: 250 }
                    NumberAnimation { to: 0; duration: 250 }
                }
                scale: Qt.vector3d(0.5, 0.12, 0.5)
                materials: PrincipledMaterial { baseColor: "white" }
            }
        }

        }   // fin de la rueda

        // Gestos: tocar un cuerpo = elegirlo · arrastrar = girar · pellizcar = zoom
        PinchArea {
            anchors.fill: parent
            property real zi: 1
            onPinchStarted: zi = app.zoom
            onPinchUpdated: (p) => { app.zoom = Math.max(0.3, Math.min(3, zi / p.scale)) }
            MouseArea {
                anchors.fill: parent
                property real ux: 0
                property real uy: 0
                property real total: 0
                onPressed: (m) => { ux = m.x; uy = m.y; total = 0 }
                onPositionChanged: (m) => {
                    let dx = m.x - ux, dy = m.y - uy
                    ux = m.x; uy = m.y
                    total += Math.abs(dx) + Math.abs(dy)
                    if (total < 12) return
                    if (app.modo !== "libre") {
                        // pasa a vista libre desde donde está la cámara
                        let p = app.camPos
                        let dist = p.length()
                        app.libYaw = Math.atan2(p.x, p.z) * 180 / Math.PI
                        app.libPitch = Math.asin(Math.max(-1, Math.min(1, p.y / dist))) * 180 / Math.PI
                        app.zoom = dist / app.distBase
                        app.modo = "libre"
                    }
                    app.libYaw -= dx * 0.3
                    app.libPitch = Math.max(-85, Math.min(85, app.libPitch + dy * 0.3))
                }
                onClicked: (m) => {
                    if (total >= 12) return
                    let r = vista.pick(m.x, m.y)
                    if (r.objectHit && r.objectHit.bi !== undefined) app.elegirCuerpo(r.objectHit.bi)
                }
                onWheel: (w) => { app.zoom = Math.max(0.3, Math.min(3, app.zoom * (w.angleDelta.y > 0 ? 0.9 : 1.1))) }
            }
        }
    }

    // ========== Etiquetas 2D ==========
    Item {
        anchors.fill: parent
        visible: app.verEtiquetas && app.listo
        Repeater {
            model: app.cuerpos
            delegate: Item {
                id: et
                property var cb: modelData
                property var v: app.vis[cb.i]
                property bool sel: app.cbi === cb.i
                property vector3d p: { app.camTick; return vista.mapFrom3DScene(app.escena(app.posCuerpo(cb.i).plus(Qt.vector3d(0, 0, 60 * v.s)))) }
                visible: p.z > 0 && p.x > -50 && p.x < app.width + 50 && p.y > -50 && p.y < app.height + 50
                x: p.x
                y: p.y
                z: sel ? 10 : 1
                Rectangle {
                    width: tE.implicitWidth + app.fs * 0.5
                    height: tE.implicitHeight + app.fs * 0.2
                    x: -width / 2
                    y: -height - app.fs * 0.6
                    radius: height / 2
                    color: et.sel ? "#e0102040" : "#a0101626"
                    border.color: et.v.col
                    border.width: et.sel ? 2 : 1
                    scale: et.sel ? 1.25 : 1
                    Text {
                        id: tE
                        anchors.centerIn: parent
                        text: app.tx(et.v.g) + " " + et.cb.n + (et.sel ? "  " + app.fmt(et.cb.gdec, false) + " · C" + et.cb.ih : "")
                        color: et.v.col
                        font.pixelSize: app.fs * 0.62
                        font.bold: et.sel
                    }
                    MouseArea { anchors.fill: parent; onClicked: app.elegirCuerpo(et.cb.i) }
                }
            }
        }
        Repeater {
            model: app.listo ? 4 : 0
            delegate: Item {
                property vector3d p: { app.camTick; return vista.mapFrom3DScene(app.escena(app.pol(app.lonAngulo(index), app.d + 540, 0))) }
                visible: p.z > 0
                x: p.x
                y: p.y
                Text {
                    x: -width / 2
                    y: -height / 2
                    text: app.angulos[index][0]
                    color: app.angulos[index][2]
                    font.pixelSize: app.fs * 0.9
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#000"
                    MouseArea { anchors.fill: parent; onClicked: app.elegirAngulo(index) }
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
                font.pixelSize: app.fs * 1.2
                font.bold: true
                elide: Text.ElideRight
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
                font.pixelSize: app.fs * 0.72
            }
            Text {
                visible: app.error !== ""
                width: parent.width
                wrapMode: Text.WordWrap
                text: app.error
                color: "#ff8080"
                font.pixelSize: app.fs * 0.8
            }
            Text {
                visible: app.etapaActual !== "ok" && app.etapaActual !== ""
                width: parent.width
                text: "Cargando: " + app.nombreEtapa(app.etapaActual) + "…"
                color: "#8fa0c8"
                font.pixelSize: app.fs * 0.7
            }
            Rectangle {
                visible: app.avisoDiag !== ""
                width: parent.width
                height: filaAviso.height + app.fs * 0.6
                radius: app.fs * 0.4
                color: "#e0402010"
                border.color: "#ffb060"
                Row {
                    id: filaAviso
                    x: app.fs * 0.5
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: app.fs * 0.5
                    Text {
                        width: parent.parent.width - btnReint.width - btnCerrarAviso.width - app.fs * 2
                        wrapMode: Text.WordWrap
                        text: "⚠ " + app.avisoDiag
                        color: "#ffd8b0"
                        font.pixelSize: app.fs * 0.72
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Chip { id: btnReint; fs: app.fsB * 0.85; texto: "Reintentar todo"; onClick: app.reintentarTodo() }
                    Chip { id: btnCerrarAviso; fs: app.fsB * 0.85; texto: "✕"; onClick: app.avisoDiag = "" }
                }
            }
            Flow {
                width: parent.width
                spacing: app.fs * 0.4
                Chip { fs: app.fsB; texto: "✎ Datos"; activo: app.verForm; onClick: { app.verForm = !app.verForm; app.verLista = false; if (app.verForm) app.cargarCampos() } }
                Chip { fs: app.fsB; texto: "☰ Lista"; activo: app.verLista; onClick: { app.verLista = !app.verLista; app.verForm = false } }
                Chip { fs: app.fsB; texto: "Frente"; activo: app.modo === "frente"; onClick: { app.modo = "frente"; app.zoom = 1 } }
                Chip { fs: app.fsB; texto: "Giro"; activo: app.modo === "giro"; onClick: { app.modo = "giro"; app.zoom = 1 } }
                Chip { fs: app.fsB; texto: "Cuerpo"; activo: app.modo === "cuerpo"; onClick: { app.modo = "cuerpo"; app.zoom = 1 } }
                Chip { fs: app.fsB; texto: "Libre"; activo: app.modo === "libre"; onClick: { app.modo = "libre"; app.libYaw = 0; app.libPitch = -35; app.zoom = 1 } }
                Chip { fs: app.fsB; texto: "－"; onClick: app.zoom = Math.min(3, app.zoom * 1.2) }
                Chip { fs: app.fsB; texto: "＋"; onClick: app.zoom = Math.max(0.3, app.zoom / 1.2) }
                Chip { fs: app.fsB; texto: "Etiquetas"; activo: app.verEtiquetas; onClick: app.verEtiquetas = !app.verEtiquetas }
                Chip { fs: app.fsB; texto: "Salir"; onClick: { if (app.etapaActual !== "ok") app.marcar("ok"); Qt.quit() } }
            }
        }

        // --- Accesos rápidos (grilla a la izquierda en horizontal, abajo en vertical) ---
        Flickable {
            id: barra
            visible: app.listo
            x: ui.mIzq
            y: app.retrato ? ui.height - ui.mBot - height : cab.y + cab.height + app.fs * 0.6
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : grillaRapida.width
            height: app.retrato ? Math.min(grillaRapida.height, ui.height * 0.3)
                                : Math.min(grillaRapida.height, ui.height - y - ui.mBot)
            contentWidth: width
            contentHeight: grillaRapida.height
            clip: true
            Grid {
                id: grillaRapida
                columns: app.retrato ? 6 : 2
                spacing: app.fs * 0.3
                property real celda: app.retrato ? (barra.width - spacing * (columns - 1)) / columns : app.fsB * 5.2
                Repeater {
                    model: app.listo ? 4 : 0
                    delegate: Chip {
                        fs: app.fsB * (app.retrato ? 0.95 : 0.82)
                        ancho: grillaRapida.celda
                        texto: app.angulos[index][0]
                        conPunto: true
                        punto: app.angulos[index][2]
                        activo: app.cai === index
                        onClick: app.elegirAngulo(index)
                    }
                }
                Repeater {
                    model: app.cuerpos
                    delegate: Chip {
                        fs: app.fsB * (app.retrato ? 0.95 : 0.82)
                        ancho: grillaRapida.celda
                        texto: app.tx(app.vis[modelData.i].g) + (app.retrato ? "" : " " + modelData.n)
                        conPunto: true
                        punto: app.vis[modelData.i].col
                        activo: app.cbi === modelData.i
                        onClick: app.elegirCuerpo(modelData.i)
                    }
                }
            }
        }

        // --- Cartel con lo elegido (como el Cartel de zool3d) ---
        Rectangle {
            id: cartel
            visible: app.listo && (app.cbi >= 0 || app.cai >= 0)
            property bool esCuerpo: app.cbi >= 0
            property var b: esCuerpo && app.cJson.pc ? app.cJson.pc['c' + app.cbi] : null
            anchors.right: parent.right
            anchors.rightMargin: ui.mDer
            y: app.retrato ? barra.y - height - app.fs * 0.5 : ui.height - ui.mBot - height
            width: colCartel.implicitWidth + app.fs * 1.4
            height: colCartel.height + app.fs
            radius: app.fs * 0.5
            color: "#e0101626"
            border.color: esCuerpo ? app.vis[app.cbi].col : (app.cai >= 0 ? app.angulos[app.cai][2] : "white")
            border.width: 2
            Column {
                id: colCartel
                x: app.fs * 0.7
                y: app.fs * 0.5
                Text {
                    text: cartel.esCuerpo ? app.tx(app.vis[app.cbi].g) + " " + app.aBodies[app.cbi] + (cartel.b && cartel.b.isRetro ? "  ℞" : "")
                                          : (app.cai >= 0 ? app.angulos[app.cai][0] + " · " + app.angulos[app.cai][1] : "")
                    color: cartel.border.color
                    font.pixelSize: app.fs * 1.0
                    font.bold: true
                }
                Text {
                    text: app.fmt(app.gdecSel, true)
                    color: "white"
                    font.pixelSize: app.fs * 0.85
                }
                Text {
                    visible: cartel.esCuerpo
                    text: cartel.b ? "Casa " + cartel.b.ih : ""
                    color: "#aab4cc"
                    font.pixelSize: app.fs * 0.78
                }
            }
        }

        // --- Lista de posiciones ---
        Rectangle {
            visible: app.verLista && app.listo
            z: 20
            x: ui.mIzq
            y: cab.y + cab.height + app.fs * 0.5
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : Math.min(ui.width * 0.45, app.fs * 24)
            height: Math.min(colLista.height + app.fs, ui.height - y - ui.mBot)
            radius: app.fs * 0.5
            color: "#ee101626"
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
                        model: app.listo ? 4 : 0
                        delegate: Fila { fs: app.fs; c1: app.angulos[index][0]; c2: app.fmt(app.lonAngulo(index), false); c3: ""; col: app.angulos[index][2] }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.cuerpos
                        delegate: Fila { fs: app.fs; c1: app.tx(app.vis[modelData.i].g) + " " + modelData.n + (modelData.retro ? " ℞" : ""); c2: app.fmt(modelData.gdec, false); c3: "Casa " + modelData.ih; col: app.vis[modelData.i].col }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.cusps
                        delegate: Fila { fs: app.fs; c1: "Casa " + (index + 1); c2: app.fmt(modelData, false); c3: ""; col: "#bfe8c8" }
                    }
                }
            }
        }

        // --- Formulario de datos ---
        Rectangle {
            visible: app.verForm
            z: 20
            x: ui.mIzq
            y: cab.y + cab.height + app.fs * 0.5
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : Math.min(ui.width * 0.5, app.fs * 26)
            height: Math.min(colForm.height + app.fs * 1.2, ui.height - y - ui.mBot)
            radius: app.fs * 0.5
            color: "#f4101626"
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
                        texto: "✦ Ver la carta"
                        onClick: {
                            if (app.aplicarCampos()) {
                                app.cargar()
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
                width: ch.fs * 0.6; height: width; radius: width / 2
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

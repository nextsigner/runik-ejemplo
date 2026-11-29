import QtQuick
import QtQuick.Controls
import QtQuick3D
import swe 1.0

// Carta Natal 3D para Runik.
// Una carta astral recreada en 3D y orientada como se ve desde el lugar elegido:
// el suelo es el plano del horizonte (topocéntrico), el anillo zodiacal sigue la
// eclíptica, y un muñeco parado en el lugar de observación mira el cuerpo elegido.
// Tamaños y distancias NO están a escala. Cálculos: Swiss Ephemeris (Swe de Runik).

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 1280
    height: Qt.platform.os === 'android' ? Screen.height : 720
    color: "black"
    title: "Carta Natal 3D"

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

    // ---------- Resultados ----------
    property real lst: 0
    property real eps: 23.4393
    property var cusps: []
    property real asc: 0
    property real mc: 0
    property var calc: []
    property var etiquetas: []
    property bool listo: false
    property string error: ""
    property int selec: -1            // índice en "objetivos" (-1 = ninguno)

    // ---------- Geometría de la escena (no está a escala) ----------
    readonly property real rIn: 400                 // radio interior del anillo
    readonly property real tAn: 36                  // espesor radial del anillo
    readonly property real rMed: rIn + tAn / 2
    readonly property real rOut: rIn + tAn
    readonly property real hAn: 2 * rMed * Math.sin(10 * Math.PI / 180)   // 20° de ancho
    readonly property real rPl: rIn * 0.84          // radio de los cuerpos (adentro del anillo)
    readonly property real r0: rIn * 0.36           // donde arrancan los ejes de casas
    readonly property vector3d cabeza: Qt.vector3d(0, 100, 0)

    // Polo norte de la eclíptica en coordenadas locales (eje del anillo)
    property vector3d polo: dirEcl(0, 0).crossProduct(dirEcl(90, 0)).normalized()

    readonly property var signos: ["Aries", "Tauro", "Géminis", "Cáncer", "Leo", "Virgo",
                                   "Libra", "Escorpio", "Sagitario", "Capricornio", "Acuario", "Piscis"]
    readonly property var glifosSigno: ["♈", "♉", "♊", "♋", "♌", "♍", "♎", "♏", "♐", "♑", "♒", "♓"]
    // Fuego rojo · Tierra amarillo · Aire cian · Agua azul
    readonly property var colElem: ["#d63a2f", "#e8c43a", "#36d6e0", "#2a5fc4"]

    readonly property var defCuerpos: [
        { n: "Sol", g: "☉", id: 0, col: "#ffd23f", t: 1.35 },
        { n: "Luna", g: "☽", id: 1, col: "#eef0ff", t: 1.2 },
        { n: "Mercurio", g: "☿", id: 2, col: "#c9c9c9", t: 0.9 },
        { n: "Venus", g: "♀", id: 3, col: "#7fe0a8", t: 1 },
        { n: "Marte", g: "♂", id: 4, col: "#ff5a3c", t: 0.95 },
        { n: "Júpiter", g: "♃", id: 5, col: "#ffb26b", t: 1.15 },
        { n: "Saturno", g: "♄", id: 6, col: "#d9c27a", t: 1.1 },
        { n: "Urano", g: "♅", id: 7, col: "#7fe7f2", t: 0.95 },
        { n: "Neptuno", g: "♆", id: 8, col: "#6f8cff", t: 0.95 },
        { n: "Plutón", g: "♇", id: 9, col: "#c48bff", t: 0.85 },
        { n: "Nodo Norte", g: "☊", id: 11, col: "#9fe8d0", t: 0.75 },
        { n: "Nodo Sur", g: "☋", id: -1, col: "#7fb8a6", t: 0.75 },
        { n: "Quirón", g: "⚷", id: 15, col: "#ff9fd0", t: 0.75 },
        { n: "Lilith", g: "⚸", id: 12, col: "#b07ad6", t: 0.75 }
    ]
    readonly property var sistemas: [
        ["T", "Topocéntrico"], ["P", "Placidus"], ["K", "Koch"], ["C", "Campanus"],
        ["R", "Regiomontano"], ["E", "Casas iguales"], ["W", "Signos enteros"]
    ]
    readonly property var angulos: [["ASC", "Ascendente", "#ff6b6b"], ["DSC", "Descendente", "#ffa94d"],
                                    ["MC", "Medio Cielo", "#ffd43b"], ["FC", "Fondo del Cielo", "#74c0fc"]]
    function lonAngulo(i) { return [asc, asc + 180, mc, mc + 180][i] }

    // Lista de cosas que se pueden mirar: 4 ángulos + cuerpos
    property var objetivos: {
        let L = []
        for (let i = 0; i < 4; i++)
            L.push({ n: angulos[i][1], g: angulos[i][0], col: angulos[i][2], gdec: lonAngulo(i), blat: 0, pos: posAngulo(i), casa: 0, retro: false, ang: true })
        for (let i = 0; i < calc.length; i++)
            L.push({ n: calc[i].n, g: calc[i].g, col: calc[i].col, gdec: calc[i].gdec, blat: calc[i].blat, pos: calc[i].pos, casa: calc[i].casa, retro: calc[i].retro, ang: false })
        return L
    }

    // ---------- Cámara y muñeco ----------
    property string modo: "general"   // general · hombro · ojos
    property real camYaw: 270         // desde qué azimut mira la cámara (general)
    property real camPitch: 22
    property real tCamYaw: 270
    property bool girarCam: false
    property real zoom: 1
    property real fov: 60
    property real manYaw: 90          // hacia dónde mira el muñeco (90 = Este)
    property real manPitch: 0
    property real tManYaw: 90
    property real tManPitch: 0
    property bool senalando: false
    property vector3d mirando: Qt.vector3d(0, 60, 0)
    property int camTick: 0
    property real tiempo: 0

    // ---------- Utilidades ----------
    function norm(g) { g = g % 360; return g < 0 ? g + 360 : g }
    function difAng(a) { return ((a % 360) + 540) % 360 - 180 }
    function tx(g) { return g + "︎" }
    function vec(az, p) {
        const r = Math.PI / 180
        return Qt.vector3d(Math.cos(p * r) * Math.sin(az * r), Math.sin(p * r), -Math.cos(p * r) * Math.cos(az * r))
    }
    function fmt(g) {
        g = norm(g)
        let s = Math.floor(g / 30)
        let resto = g - s * 30
        let d = Math.floor(resto)
        let m = Math.round((resto - d) * 60)
        if (m === 60) { m = 0; d++ }
        if (d === 30) { d = 0; s = (s + 1) % 12 }
        return d + "°" + (m < 10 ? "0" : "") + m + "' " + tx(glifosSigno[s]) + " " + signos[s]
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

    // Eclíptica (longitud, latitud) → dirección local. Ejes: Este +X, Arriba +Y, Norte −Z
    function dirEcl(lam, bet) {
        const r = Math.PI / 180
        let l = lam * r, b = bet * r, e = eps * r, ph = lat * r
        let d = Math.asin(Math.sin(b) * Math.cos(e) + Math.cos(b) * Math.sin(e) * Math.sin(l))
        let ra = Math.atan2(Math.sin(l) * Math.cos(e) - Math.tan(b) * Math.sin(e), Math.cos(l))
        let H = lst * r - ra
        let x = -Math.sin(H) * Math.cos(d)
        let y = Math.sin(d) * Math.cos(ph) - Math.cos(d) * Math.cos(H) * Math.sin(ph)
        let z = Math.sin(d) * Math.sin(ph) + Math.cos(d) * Math.cos(H) * Math.cos(ph)
        return Qt.vector3d(x, z, -y)
    }
    function azAlt(v) {
        return { az: norm(Math.atan2(v.x, -v.z) * 180 / Math.PI),
                 alt: Math.asin(Math.max(-1, Math.min(1, v.y))) * 180 / Math.PI }
    }
    function posAngulo(i) { return dirEcl(lonAngulo(i), 0).times(rOut + rIn * 0.32) }

    // El muñeco gira para mirar (y señalar) un punto de la escena
    function mirarA(i) {
        if (i < 0 || i >= objetivos.length) return
        selec = i
        let p = objetivos[i].pos
        let d = p.minus(cabeza)
        let aa = azAlt(d.normalized())
        tManYaw = aa.az
        tManPitch = aa.alt
        senalando = true
        if (modo === "general") { tCamYaw = norm(aa.az + 180); girarCam = true }
    }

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

        let ms = Date.UTC(anio, mes - 1, dia, hora, minuto) - gmt * 3600000
        let u = new Date(ms)
        let ua = u.getUTCFullYear(), um = u.getUTCMonth() + 1, ud = u.getUTCDate()
        let uh = u.getUTCHours(), umin = u.getUTCMinutes()

        let jc
        try { jc = JSON.parse(swe.getHousesPos(ua, um, ud, uh, umin, 0, lat, lon, Math.round(alt), hsys)) } catch (e) { jc = {} }
        if (!jc.ph) { error = "No se pudieron calcular las casas para esos datos."; return }

        let c = []
        for (let i = 1; i <= 12; i++) c.push(jc.ph["h" + i].gdec)
        cusps = c
        asc = jc.asc
        mc = jc.mc

        let jd = ms / 86400000 + 2440587.5
        let T = (jd - 2451545) / 36525
        eps = 23.439291 - 0.0130042 * T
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
                jb = { gdec: norm(nodoN.gdec + 180), isRetro: nodoN.isRetro, lat: nodoN.lat !== undefined ? -nodoN.lat : 0 }
            }
            res.push({ n: dc.n, g: dc.g, col: dc.col, t: dc.t, gdec: jb.gdec,
                       blat: jb.lat !== undefined ? jb.lat : 0,
                       retro: jb.isRetro === true, casa: casaDe(jb.gdec), nivel: 0 })
        }
        // Escalonado: cuerpos muy juntos se dibujan en "carriles" más adentro (como en una carta)
        let orden = res.map((x, i) => i).sort((a, b) => res[a].gdec - res[b].gdec)
        let prev = -999, nivel = 0
        for (let k of orden) {
            if (res[k].gdec - prev < 7) nivel = (nivel + 1) % 4
            else nivel = 0
            res[k].nivel = nivel
            prev = res[k].gdec
        }
        for (let cb of res) {
            let rad = rPl - cb.nivel * rIn * 0.1
            cb.rad = rad
            cb.pos = dirEcl(cb.gdec, cb.blat).times(rad)
        }
        calc = res
        armarEtiquetas()
        listo = true
        selec = -1
        senalando = false
        tManYaw = 90; tManPitch = 0       // al comienzo, mirando al Este
        if (modo === "general") { tCamYaw = 270; girarCam = true }
    }

    function armarEtiquetas() {
        let L = []
        function add(tipo, v, txt, sub, col, k, obj) {
            L.push({ tipo: tipo, x: v.x, y: v.y, z: v.z, txt: txt, sub: sub, col: col, k: k, obj: obj })
        }
        for (let s = 0; s < 12; s++)
            add("signo", dirEcl(s * 30 + 15, 0).times(rOut + 30), tx(glifosSigno[s]) + " " + signos[s], "", colElem[s % 4], 0, -1)
        for (let i = 0; i < 4; i++)
            add("angulo", posAngulo(i), angulos[i][0] + " · " + angulos[i][1], fmt(lonAngulo(i)), angulos[i][2], 0, i)
        for (let i = 0; i < 12; i++) {
            let g = cusps[i]
            add("cuspide", dirEcl(g, 0).times(rIn * 0.97), "C" + (i + 1), fmt(g), "#dfe6ff", i, -1)
            let ancho = norm(cusps[(i + 1) % 12] - g)
            add("ncasa", dirEcl(g + ancho / 2, 0).times(rIn * 0.55), String(i + 1), "", "#aab8e0", i, -1)
        }
        for (let i = 0; i < calc.length; i++) {
            let cb = calc[i]
            add("cuerpo", cb.pos, tx(cb.g) + " " + cb.n + (cb.retro ? " ℞" : ""), fmt(cb.gdec) + " · Casa " + cb.casa, cb.col, i, i + 4)
        }
        let rc = rOut + 110
        add("card", Qt.vector3d(0, 2, -rc), "N", "", "#ffffff", 0, -1)
        add("card", Qt.vector3d(rc, 2, 0), "E", "", "#ffffff", 0, -1)
        add("card", Qt.vector3d(0, 2, rc), "S", "", "#ffffff", 0, -1)
        add("card", Qt.vector3d(-rc, 2, 0), "O", "", "#ffffff", 0, -1)
        add("observador", Qt.vector3d(0, 330, 0), "📍 Observando desde acá", lugar, "#ff5050", 0, -1)
        etiquetas = L
    }

    property real altSol: {
        for (let i = 0; i < calc.length; i++)
            if (calc[i].n === "Sol") return azAlt(dirEcl(calc[i].gdec, 0)).alt
        return -30
    }
    property color colorCielo: altSol > 0 ? "#2b5c8f" : altSol > -6 ? "#1a3560" : altSol > -12 ? "#0e1c38" : "#060a18"

    Component.onCompleted: { ahora(); calcular() }

    // ---------- Animación ----------
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            app.tiempo += 0.016
            app.manYaw += app.difAng(app.tManYaw - app.manYaw) * 0.08
            app.manPitch += (app.tManPitch - app.manPitch) * 0.08
            if (app.girarCam) {
                let dy = app.difAng(app.tCamYaw - app.camYaw)
                app.camYaw += dy * 0.06
                if (Math.abs(dy) < 0.1) app.girarCam = false
            }

            let mirada = app.vec(app.manYaw, app.manPitch)
            let pos, obj
            if (app.modo === "general") {
                obj = Qt.vector3d(0, 60, 0)
                let dist = (app.retrato ? 1750 : 1250) * app.zoom
                pos = obj.plus(app.vec(app.camYaw, app.camPitch).times(dist))
            } else if (app.modo === "hombro") {
                obj = app.cabeza.plus(mirada.times(420))
                pos = app.cabeza.minus(mirada.times(190)).plus(Qt.vector3d(0, 55, 0))
            } else {   // ojos
                obj = app.cabeza.plus(mirada.times(500))
                pos = app.cabeza.plus(mirada.times(14))
            }
            let k = app.modo === "general" ? 0.25 : 0.15
            camara.position = camara.position.plus(pos.minus(camara.position).times(k))
            app.mirando = app.mirando.plus(obj.minus(app.mirando).times(k))
            camara.lookAt(app.mirando)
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
            position: Qt.vector3d(-1250, 520, 0)
            fieldOfView: app.modo === "general" ? 50 : app.fov
            clipNear: 2
            clipFar: 10000
        }

        DirectionalLight {
            eulerRotation: Qt.vector3d(-55, 35, 0)
            brightness: 1.1
            ambientColor: Qt.rgba(0.38, 0.38, 0.44, 1)
        }
        DirectionalLight {
            eulerRotation: Qt.vector3d(30, 210, 0)
            brightness: 0.35
        }

        // ---- Plano del horizonte (suelo semitransparente) ----
        Model {
            source: "#Cylinder"
            y: -0.5
            scale: Qt.vector3d((app.rOut + 140) / 50, 0.01, (app.rOut + 140) / 50)
            materials: PrincipledMaterial {
                baseColor: Qt.rgba(0.16, 0.30, 0.18, 0.45)
                alphaMode: PrincipledMaterial.Blend
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.NoCulling
            }
        }
        // Línea Norte-Sur y Este-Oeste sobre el suelo
        Model {
            source: "#Cube"; y: 0.5
            scale: Qt.vector3d(0.015, 0.002, (app.rOut + 110) * 2 / 100)
            materials: PrincipledMaterial { baseColor: Qt.rgba(1, 1, 1, 0.35); alphaMode: PrincipledMaterial.Blend; lighting: PrincipledMaterial.NoLighting }
        }
        Model {
            source: "#Cube"; y: 0.5
            scale: Qt.vector3d((app.rOut + 110) * 2 / 100, 0.002, 0.015)
            materials: PrincipledMaterial { baseColor: Qt.rgba(1, 1, 1, 0.35); alphaMode: PrincipledMaterial.Blend; lighting: PrincipledMaterial.NoLighting }
        }

        // ---- Plano de la eclíptica (disco tenue dentro del anillo) ----
        Model {
            visible: app.listo
            source: "#Cylinder"
            rotation: Quaternion.lookAt(Qt.vector3d(0, 0, 0), app.polo, Qt.vector3d(0, 1, 0), app.dirEcl(0, 0))
            scale: Qt.vector3d(app.rIn / 50, 0.003, app.rIn / 50)
            materials: PrincipledMaterial {
                baseColor: Qt.rgba(0.75, 0.8, 1, 0.07)
                alphaMode: PrincipledMaterial.Blend
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.NoCulling
            }
        }

        // ---- Anillo zodiacal: cilindro hueco de 12 sectores de 30° ----
        Repeater3D {
            model: app.listo ? 120 : 0     // 10 bloques de 3° por signo
            delegate: Model {
                property real lam: index * 3 + 1.5
                property int sg: Math.floor(lam / 30)
                source: "#Cube"
                position: app.dirEcl(lam, 0).times(app.rMed)
                rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), app.polo)
                scale: Qt.vector3d(2 * app.rOut * Math.sin(1.5 * Math.PI / 180) * 1.04 / 100, app.hAn / 100, app.tAn / 100)
                materials: PrincipledMaterial {
                    baseColor: app.colElem[sg % 4]
                    roughness: 0.55
                    metalness: 0.05
                }
            }
        }
        // Separadores entre signos
        Repeater3D {
            model: app.listo ? 12 : 0
            delegate: Model {
                source: "#Cube"
                position: app.dirEcl(index * 30, 0).times(app.rMed)
                rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), app.polo)
                scale: Qt.vector3d(0.04, app.hAn * 1.06 / 100, app.tAn * 1.15 / 100)
                materials: PrincipledMaterial { baseColor: "#1b1e27"; roughness: 0.8 }
            }
        }

        // ---- Ejes de casas (en el plano de la eclíptica) ----
        Repeater3D {
            model: app.listo && app.cusps.length === 12 ? 12 : 0
            delegate: Model {
                property real lam: app.cusps[index]
                source: "#Cube"
                position: app.dirEcl(lam, 0).times((app.r0 + app.rIn) / 2)
                rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), app.polo)
                scale: Qt.vector3d(0.035, 0.02, (app.rIn - app.r0) / 100)
                materials: PrincipledMaterial { baseColor: Qt.rgba(0.88, 0.92, 1, 0.8); alphaMode: PrincipledMaterial.Blend; lighting: PrincipledMaterial.NoLighting }
            }
        }

        // ---- Ángulos: ASC, DSC, MC, FC (atraviesan el anillo y terminan en flecha) ----
        Repeater3D {
            model: app.listo ? 4 : 0
            delegate: Node {
                property vector3d d: app.dirEcl(app.lonAngulo(index), 0)
                property real largo: app.rOut + app.rIn * 0.3 - app.r0
                Model {
                    source: "#Cube"
                    position: parent.d.times(app.r0 + parent.largo / 2)
                    rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), app.polo)
                    scale: Qt.vector3d(0.08, 0.05, parent.largo / 100)
                    materials: PrincipledMaterial { baseColor: app.angulos[index][2]; lighting: PrincipledMaterial.NoLighting }
                }
                Model {
                    source: "#Cone"
                    position: parent.d.times(app.r0 + parent.largo)
                    rotation: Quaternion.lookAt(position, position.plus(parent.d), Qt.vector3d(0, 1, 0), app.polo)
                    scale: Qt.vector3d(0.22, 0.32, 0.22)
                    materials: PrincipledMaterial { baseColor: app.angulos[index][2]; lighting: PrincipledMaterial.NoLighting }
                }
            }
        }

        // ---- Cuerpos (no a escala) con su línea hacia el grado exacto en el anillo ----
        Repeater3D {
            model: app.calc.length
            delegate: Node {
                property var cb: app.calc[index]
                property bool elegido: app.selec === index + 4
                Model {
                    source: "#Sphere"
                    position: cb.pos
                    scale: Qt.vector3d(cb.t * 0.28 * (elegido ? 1.35 : 1), cb.t * 0.28 * (elegido ? 1.35 : 1), cb.t * 0.28 * (elegido ? 1.35 : 1))
                    materials: PrincipledMaterial {
                        baseColor: cb.col
                        emissiveFactor: cb.n === "Sol" ? Qt.vector3d(1, 0.8, 0.2) : Qt.vector3d(0, 0, 0)
                        roughness: 0.4
                    }
                }
                Model {
                    property real largo: app.rIn - cb.rad
                    source: "#Cube"
                    position: app.dirEcl(cb.gdec, 0).times(cb.rad + largo / 2)
                    rotation: Quaternion.lookAt(position, Qt.vector3d(0, 0, 0), Qt.vector3d(0, 0, -1), app.polo)
                    scale: Qt.vector3d(0.012, 0.012, largo / 100)
                    materials: PrincipledMaterial { baseColor: cb.col; lighting: PrincipledMaterial.NoLighting }
                }
            }
        }

        // ---- Muñeco observador (mira al Este al comienzo y gira hacia lo elegido) ----
        Node {
            id: muneco
            visible: app.modo !== "ojos"
            eulerRotation.y: -app.manYaw
            property color piel: "#d9b48f"
            property color ropa: "#3b5b8c"
            // piernas
            Model { source: "#Cylinder"; position: Qt.vector3d(-7, 22, 0); scale: Qt.vector3d(0.11, 0.44, 0.11)
                    materials: PrincipledMaterial { baseColor: "#2d3446" } }
            Model { source: "#Cylinder"; position: Qt.vector3d(7, 22, 0); scale: Qt.vector3d(0.11, 0.44, 0.11)
                    materials: PrincipledMaterial { baseColor: "#2d3446" } }
            // torso
            Model { source: "#Cube"; position: Qt.vector3d(0, 62, 0); scale: Qt.vector3d(0.26, 0.38, 0.14)
                    materials: PrincipledMaterial { baseColor: muneco.ropa } }
            // brazo izquierdo (colgando)
            Node {
                position: Qt.vector3d(-17, 78, 0)
                eulerRotation.z: -6
                Model { source: "#Cylinder"; y: -18; scale: Qt.vector3d(0.08, 0.36, 0.08)
                        materials: PrincipledMaterial { baseColor: muneco.ropa } }
            }
            // brazo derecho: señala lo que mira
            Node {
                position: Qt.vector3d(17, 78, 0)
                eulerRotation.x: app.senalando ? 90 + app.manPitch : 0
                eulerRotation.z: app.senalando ? 0 : 6
                Model { source: "#Cylinder"; y: -18; scale: Qt.vector3d(0.08, 0.36, 0.08)
                        materials: PrincipledMaterial { baseColor: muneco.ropa } }
                Model { source: "#Sphere"; y: -37; scale: Qt.vector3d(0.09, 0.09, 0.09)
                        materials: PrincipledMaterial { baseColor: muneco.piel } }
            }
            // cabeza (se inclina hacia arriba/abajo según lo que mira)
            Node {
                position: Qt.vector3d(0, 92, 0)
                eulerRotation.x: Math.max(-45, Math.min(60, app.manPitch * 0.6))
                Model { source: "#Sphere"; y: 8; scale: Qt.vector3d(0.2, 0.22, 0.2)
                        materials: PrincipledMaterial { baseColor: muneco.piel } }
                // ojos y nariz: indican hacia dónde mira (frente = −Z)
                Model { source: "#Sphere"; position: Qt.vector3d(-3.8, 11, -9); scale: Qt.vector3d(0.035, 0.035, 0.035)
                        materials: PrincipledMaterial { baseColor: "#101010" } }
                Model { source: "#Sphere"; position: Qt.vector3d(3.8, 11, -9); scale: Qt.vector3d(0.035, 0.035, 0.035)
                        materials: PrincipledMaterial { baseColor: "#101010" } }
                Model { source: "#Cone"; position: Qt.vector3d(0, 7, -10); eulerRotation.x: -90; scale: Qt.vector3d(0.04, 0.06, 0.04)
                        materials: PrincipledMaterial { baseColor: muneco.piel } }
                // gorra con visera
                Model { source: "#Cylinder"; y: 17; scale: Qt.vector3d(0.2, 0.06, 0.2)
                        materials: PrincipledMaterial { baseColor: "#c0392b" } }
                Model { source: "#Cube"; position: Qt.vector3d(0, 15, -10); scale: Qt.vector3d(0.16, 0.012, 0.1)
                        materials: PrincipledMaterial { baseColor: "#c0392b" } }
            }
        }

        // ---- Flecha aérea tipo cartel: "observando desde acá" ----
        Node {
            y: 200 + Math.sin(app.tiempo * 2.5) * 10
            Model { source: "#Cylinder"; y: 75; scale: Qt.vector3d(0.12, 1.1, 0.12)
                    materials: PrincipledMaterial { baseColor: "#ff4040"; emissiveFactor: Qt.vector3d(0.3, 0, 0) } }
            Model { source: "#Cone"; y: 0; eulerRotation.x: 180; scale: Qt.vector3d(0.4, 0.5, 0.4)
                    materials: PrincipledMaterial { baseColor: "#ff4040"; emissiveFactor: Qt.vector3d(0.3, 0, 0) } }
        }

        // Gestos
        PinchArea {
            anchors.fill: parent
            property real zi: 1
            property real fi: 60
            onPinchStarted: { zi = app.zoom; fi = app.fov }
            onPinchUpdated: (p) => {
                if (app.modo === "general") app.zoom = Math.max(0.3, Math.min(3, zi / p.scale))
                else app.fov = Math.max(20, Math.min(110, fi / p.scale))
            }
            MouseArea {
                anchors.fill: parent
                property real ux: 0
                property real uy: 0
                onPressed: (m) => { ux = m.x; uy = m.y; app.girarCam = false }
                onPositionChanged: (m) => {
                    let dx = m.x - ux, dy = m.y - uy
                    ux = m.x; uy = m.y
                    if (app.modo === "general") {
                        app.camYaw -= dx * 0.3
                        app.camPitch = Math.max(-80, Math.min(85, app.camPitch + dy * 0.3))
                    } else {
                        // en "hombro" y "ojos" el dedo mueve la mirada del muñeco
                        let k = app.fov / vista.width
                        app.tManYaw = app.norm(app.tManYaw - dx * k)
                        app.tManPitch = Math.max(-85, Math.min(85, app.tManPitch + dy * k))
                        app.manYaw = app.tManYaw
                        app.manPitch = app.tManPitch
                    }
                }
                onWheel: (w) => {
                    if (app.modo === "general") app.zoom = Math.max(0.3, Math.min(3, app.zoom * (w.angleDelta.y > 0 ? 0.9 : 1.1)))
                    else app.fov = Math.max(20, Math.min(110, app.fov * (w.angleDelta.y > 0 ? 0.9 : 1.1)))
                }
            }
        }
    }

    // ========== Etiquetas 2D sobre la escena ==========
    Item {
        anchors.fill: parent
        Repeater {
            model: app.etiquetas
            delegate: Item {
                id: et
                property var e: modelData
                property vector3d p: {
                    app.camTick
                    let y = e.tipo === "observador" ? e.y + Math.sin(app.tiempo * 2.5) * 10 : e.y
                    return vista.mapFrom3DScene(Qt.vector3d(e.x, y, e.z))
                }
                property bool elegido: e.obj >= 0 && app.selec === e.obj
                property real sep: e.tipo === "cuerpo" ? app.fs * (1.2 + (e.k % 3) * 2.2)
                                 : e.tipo === "angulo" ? app.fs * 1.2
                                 : e.tipo === "cuspide" ? -app.fs * 1.0 : 0
                visible: app.listo && p.z > 0 && p.x > -app.width * 0.2 && p.x < app.width * 1.2
                         && p.y > -app.height * 0.2 && p.y < app.height * 1.2
                         && !(app.modo === "ojos" && e.tipo === "observador")
                x: p.x
                y: p.y
                z: elegido ? 10 : e.tipo === "angulo" ? 4 : e.tipo === "cuerpo" ? 3 : e.tipo === "observador" ? 5 : 1

                Rectangle {
                    visible: et.sep !== 0
                    width: Math.max(1, app.fs * 0.07)
                    height: Math.abs(et.sep)
                    x: -width / 2
                    y: et.sep > 0 ? -height : 0
                    color: et.e.col
                    opacity: 0.75
                }
                Rectangle {
                    visible: ["cuerpo", "angulo", "cuspide", "observador"].indexOf(et.e.tipo) >= 0
                    width: Math.max(t1.implicitWidth, t2.implicitWidth) + app.fs * 0.8
                    height: t1.implicitHeight + (t2.visible ? t2.implicitHeight : 0) + app.fs * 0.4
                    x: -width / 2
                    y: et.sep > 0 ? -et.sep - height : et.sep < 0 ? -et.sep : -height - app.fs * 0.3
                    radius: app.fs * 0.3
                    color: et.e.tipo === "observador" ? "#e0401010" : "#d0101626"
                    border.color: et.e.col
                    border.width: et.elegido ? 3 : (et.e.tipo === "angulo" ? 2 : 1)
                    scale: et.elegido ? 1.15 : 1
                    Column {
                        anchors.centerIn: parent
                        Text {
                            id: t1
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: et.e.txt
                            color: et.e.tipo === "observador" ? "white" : et.e.col
                            font.pixelSize: app.fs * (et.e.tipo === "cuspide" ? 0.65 : 0.8)
                            font.bold: true
                        }
                        Text {
                            id: t2
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: et.e.sub
                            visible: text !== ""
                            color: "white"
                            font.pixelSize: app.fs * (et.e.tipo === "cuspide" ? 0.58 : 0.7)
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: et.e.obj >= 0
                        onClicked: app.mirarA(et.e.obj)
                    }
                }
                Text {
                    visible: ["signo", "card", "ncasa"].indexOf(et.e.tipo) >= 0
                    text: et.e.txt
                    x: -width / 2
                    y: -height / 2
                    color: et.e.col
                    font.pixelSize: app.fs * (et.e.tipo === "card" ? 1.4 : et.e.tipo === "ncasa" ? 0.9 : 1.0)
                    font.bold: true
                    style: Text.Outline
                    styleColor: "#000"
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
                font.pixelSize: app.fs * 0.72
                style: Text.Outline
                styleColor: "#000"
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
                Chip { fs: app.fsB; texto: "🌐 General"; activo: app.modo === "general"; onClick: { app.modo = "general"; app.zoom = 1 } }
                Chip { fs: app.fsB; texto: "🧍 Detrás"; activo: app.modo === "hombro"; onClick: { app.modo = "hombro"; app.fov = 60 } }
                Chip { fs: app.fsB; texto: "👁 Sus ojos"; activo: app.modo === "ojos"; onClick: { app.modo = "ojos"; app.fov = 75 } }
                Chip { fs: app.fsB; texto: "－"; onClick: { if (app.modo === "general") app.zoom = Math.min(3, app.zoom * 1.2); else app.fov = Math.min(110, app.fov * 1.15) } }
                Chip { fs: app.fsB; texto: "＋"; onClick: { if (app.modo === "general") app.zoom = Math.max(0.3, app.zoom / 1.2); else app.fov = Math.max(20, app.fov / 1.15) } }
                Chip { fs: app.fsB; texto: "Salir"; onClick: Qt.quit() }
            }
        }

        // --- Accesos rápidos: en horizontal, grilla a la izquierda; en vertical, abajo ---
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
                columns: app.retrato ? 5 : 2
                spacing: app.fs * 0.3
                property real celda: app.retrato ? (barra.width - spacing * (columns - 1)) / columns : app.fsB * 5.6
                Repeater {
                    model: app.objetivos
                    delegate: Chip {
                        fs: app.fsB * (app.retrato ? 0.95 : 0.85)
                        ancho: grillaRapida.celda
                        texto: modelData.ang ? modelData.g : app.tx(modelData.g) + (app.retrato ? "" : " " + modelData.n)
                        conPunto: true
                        punto: modelData.col
                        activo: app.selec === index
                        onClick: app.mirarA(index)
                    }
                }
            }
        }

        // --- Lo que está mirando el muñeco ---
        Rectangle {
            visible: app.listo && app.selec >= 0 && app.selec < app.objetivos.length
            property var o: visible ? app.objetivos[app.selec] : null
            property var aa: o ? app.azAlt(app.dirEcl(o.gdec, o.blat)) : null
            anchors.right: parent.right
            anchors.rightMargin: ui.mDer
            y: app.retrato ? barra.y - height - app.fs * 0.5 : ui.height - ui.mBot - height
            width: Math.min(ui.width - ui.mIzq - ui.mDer, colMira.implicitWidth + app.fs * 1.4)
            height: colMira.height + app.fs
            radius: app.fs * 0.5
            color: "#d8101626"
            border.color: o ? o.col : "white"
            border.width: 2
            Column {
                id: colMira
                x: app.fs * 0.7
                y: app.fs * 0.5
                Text {
                    text: parent.parent.o ? "Mirando: " + (parent.parent.o.ang ? parent.parent.o.g + " · " + parent.parent.o.n
                                                                              : app.tx(parent.parent.o.g) + " " + parent.parent.o.n + (parent.parent.o.retro ? " ℞" : "")) : ""
                    color: parent.parent.o ? parent.parent.o.col : "white"
                    font.pixelSize: app.fs * 0.9
                    font.bold: true
                }
                Text {
                    text: parent.parent.o ? app.fmt(parent.parent.o.gdec) + (parent.parent.o.ang ? "" : " · Casa " + parent.parent.o.casa) : ""
                    color: "white"
                    font.pixelSize: app.fs * 0.78
                }
                Text {
                    text: parent.parent.aa ? "En el cielo: azimut " + Math.round(parent.parent.aa.az) + "° · altura " + Math.round(parent.parent.aa.alt) + "°"
                                             + (parent.parent.aa.alt < 0 ? " (bajo el horizonte)" : "") : ""
                    color: "#aab4cc"
                    font.pixelSize: app.fs * 0.7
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
                        delegate: Fila { fs: app.fs; c1: app.angulos[index][0]; c2: app.fmt(app.lonAngulo(index)); c3: ""; col: app.angulos[index][2] }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.calc
                        delegate: Fila { fs: app.fs; c1: app.tx(modelData.g) + " " + modelData.n + (modelData.retro ? " ℞" : ""); c2: app.fmt(modelData.gdec); c3: "Casa " + modelData.casa; col: modelData.col }
                    }
                    Rectangle { width: parent.width; height: 1; color: "#33405f" }
                    Repeater {
                        model: app.cusps
                        delegate: Fila { fs: app.fs; c1: "Casa " + (index + 1); c2: app.fmt(modelData); c3: ""; col: "#dfe6ff" }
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

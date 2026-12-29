import QtQuick
import QtQuick3D
import "esqueleto.js" as Esq
import "movimientos.js" as Mov

// Los dos judocas en 3D, en movimiento. Se gira con un dedo y se acerca con dos.
// Repite la fase elegida; con "completa" pasa las tres seguidas.
Item {
    id: e
    property string tecnica: ""
    property int fase: 0
    property bool completa: false
    property bool lenta: false
    property color cinto: "white"            // el cinturón de tori
    property bool activa: true
    signal pasoA(int fase)                   // en modo completa, empezó otra fase

    property var peli: null                  // las tres fases
    property real reloj: 0                   // segundos dentro de la fase
    property real duracion: 1
    readonly property real espera: completa ? (fase === 2 ? 1.8 : 0.25) : 1.6
    property real giro: 0                    // lo que giró y acercó el dedo, además de la cámara de cada técnica
    property real altura: 0
    property real acerca: 1
    property var cam: [18, 13, 400, 80]
    property vector3d centro: Qt.vector3d(0, 80, 0)

    function mostrar(id, f) {
        if (id !== tecnica) {
            tecnica = id
            peli = id !== "" ? Mov.fases3D(id) : null
            if (peli) cam = Mov.camara(id)
            enderezar()
        }
        if (!peli) return
        fase = f
        reloj = 0
        duracion = Esq.dura(peli[f].c)
        ponerFlechas()
        dibujar(true)
    }
    function enderezar() { animGiro.stop(); giro = 0; altura = 0; acerca = 1 }

    property var memoria: ({})
    function dibujar(deGolpe) {
        if (!peli || rep.count === 0) return
        if (deGolpe) memoria = {}
        let F = peli[fase], s = Esq.cuadro(F.c, reloj, memoria)
        for (let i = 0; i < rep.count; i++) {
            let m = rep.objectAt(i)
            if (!m) continue
            let cuerpo = s[m.quien]
            if (!cuerpo) { m.visible = false; continue }
            let h = cuerpo[m.pieza[0]]
            m.visible = m.pieza[3] === undefined || m.pieza[3] === (h.a > 0.5 ? 1 : 0)
            if (!m.visible) continue
            let q = Esq.cuaternion(h.R)
            m.position = Qt.vector3d(h.p[0], h.p[1], h.p[2])
            m.rotation = Qt.quaternion(q[0], q[1], q[2], q[3])
        }
        // la cámara acompaña a los dos
        let a = s.t.pelvis.p, b = s.u ? s.u.pelvis.p : a, k = deGolpe ? 1 : 0.08
        let c = Qt.vector3d((a[0] + b[0]) / 2, cam[3], (a[2] + b[2]) / 2)
        centro = Qt.vector3d(centro.x + (c.x - centro.x) * k, c.y, centro.z + (c.z - centro.z) * k)
        // los contactos se marcan cuando ya se está llegando a la posición
        let marca = reloj > duracion * 0.45
        for (let i = 0; i < aros.count; i++) {
            let o = aros.objectAt(i), n = F.pt[i], p = marca && n ? Esq.punto(s, n) : null
            if (!o) continue
            o.visible = !!p
            if (p) o.position = Qt.vector3d(p[0], p[1], p[2]).plus(haciaCamara.times(26))
        }
    }

    // El recorrido de las partes que importan: puntos que crecen y una punta
    function ponerFlechas() {
        let F = peli[fase], n = 14
        for (let j = 0; j < 2; j++) {
            let L = F.fl[j] ? Esq.recorrido(F.c, F.fl[j], 60) : [], largo = 0, ac = [0]
            for (let i = 1; i < L.length; i++) { largo += Esq.largo(Esq.menos(L[i], L[i - 1])); ac.push(largo) }
            let rojo = !!F.fl[j] && F.fl[j].indexOf("mano") < 0, sirve = largo > 18
            for (let i = 0; i < n; i++) {
                let o = puntos.objectAt(j * n + i)
                if (!o) continue
                o.visible = sirve
                o.rojo = rojo
                if (!sirve) continue
                let d = largo * i / n, k = 1
                while (k < ac.length - 1 && ac[k] < d) k++
                let p = Esq.entre(L[k - 1], L[k], (d - ac[k - 1]) / Math.max(0.001, ac[k] - ac[k - 1])), t = 0.018 + 0.022 * i / n
                o.position = Qt.vector3d(p[0], p[1], p[2])
                o.scale = Qt.vector3d(t, t, t)
            }
            let c = conos.objectAt(j)
            if (!c) continue
            c.visible = sirve
            c.rojo = rojo
            if (!sirve) continue
            let k = L.length - 1, f = L[k]
            while (k > 0 && ac[k] > largo - 9) k--
            let Y = Esq.uni(Esq.menos(f, L[k])), X = Esq.uni(Esq.cruz(Y, Math.abs(Y[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), q = Esq.cuaternion([X, Y, Esq.cruz(X, Y)])
            c.position = Qt.vector3d(f[0] - Y[0] * 6, f[1] - Y[1] * 6, f[2] - Y[2] * 6)
            c.rotation = Qt.quaternion(q[0], q[1], q[2], q[3])
        }
    }

    FrameAnimation {
        running: e.activa && e.visible && e.peli !== null
        onTriggered: {
            e.reloj += Math.min(0.1, frameTime) * (e.lenta ? 0.35 : 1)
            if (e.reloj > e.duracion + e.espera) {
                if (e.completa) {
                    let f = (e.fase + 1) % 3
                    e.mostrar(e.tecnica, f)
                    e.pasoA(f)
                } else {
                    e.reloj = 0
                    e.dibujar(true)
                }
            } else e.dibujar(false)
        }
    }

    readonly property real angulo: (cam[0] + giro) * Math.PI / 180
    readonly property real elevacion: Math.max(2, Math.min(85, cam[1] + altura)) * Math.PI / 180
    readonly property vector3d haciaCamara: Qt.vector3d(Math.sin(angulo) * Math.cos(elevacion), Math.sin(elevacion), Math.cos(angulo) * Math.cos(elevacion))
    // si el cuadro es angosto, la cámara se aleja para que entren los dos
    readonly property real distancia: cam[2] * acerca * Math.max(1, 1.2 / Math.max(0.3, width / Math.max(1, height)))

    View3D {
        id: vista
        anchors.fill: parent
        camera: camara
        environment: SceneEnvironment {
            clearColor: "#000000"
            backgroundMode: SceneEnvironment.Color
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
        }
        PerspectiveCamera {
            id: camara
            fieldOfView: 34
            clipNear: 20
            clipFar: 2500
            position: e.centro.plus(e.haciaCamara.times(e.distancia))
            eulerRotation: Qt.vector3d(-e.elevacion * 180 / Math.PI, e.angulo * 180 / Math.PI, 0)
        }
        // Las luces giran con la cámara: desde cualquier lado se ve bien iluminado
        Node {
            eulerRotation.y: e.angulo * 180 / Math.PI
            DirectionalLight {
                eulerRotation.x: -48; eulerRotation.y: 35
                brightness: 0.95
                ambientColor: Qt.rgba(0.27, 0.27, 0.29, 1)
                castsShadow: true
                shadowFactor: 55
                shadowMapQuality: Light.ShadowMapQualityMedium
                shadowMapFar: 1200
            }
            DirectionalLight { eulerRotation.x: -15; eulerRotation.y: -60; brightness: 0.3 }
        }

        component Tela: PrincipledMaterial { roughness: 0.92; metalness: 0; cullMode: Material.NoCulling }
        component Piel: PrincipledMaterial { roughness: 0.6; metalness: 0; cullMode: Material.NoCulling }
        Tela { id: tGi; baseColor: "#3a7dff" }
        Tela { id: tSolapa; baseColor: "#2560dd" }
        Tela { id: tCinto; baseColor: e.cinto }
        Tela { id: uGi; baseColor: "#ecece8" }
        Tela { id: uSolapa; baseColor: "#cdd1d8" }
        Tela { id: uCinto; baseColor: "#b3261e" }
        Piel { id: piel; baseColor: "#e6ae86" }
        Piel { id: tPelo; baseColor: "#4a2e1c" }
        Piel { id: uPelo; baseColor: "#1c1613" }
        Piel { id: cara; baseColor: "#2a1810" }
        Piel { id: ojo; baseColor: "#ffffff" }
        PrincipledMaterial { id: matAmarillo; baseColor: "#ffd400"; lighting: PrincipledMaterial.NoLighting }
        PrincipledMaterial { id: matRojo; baseColor: "#ff4b3e"; lighting: PrincipledMaterial.NoLighting }

        Model { source: Qt.resolvedUrl("cuerpo/tatami.mesh"); castsShadows: false; materials: [ PrincipledMaterial { baseColor: "#1d7a57"; roughness: 0.95; cullMode: Material.NoCulling } ] }

        Repeater3D {
            id: rep
            model: Mov.PIEZAS.length * 2
            Model {
                required property int index
                readonly property string quien: index < Mov.PIEZAS.length ? "t" : "u"
                readonly property var pieza: Mov.PIEZAS[index % Mov.PIEZAS.length]
                source: Qt.resolvedUrl("cuerpo/" + pieza[1] + ".mesh")
                materials: [ quien === "t" ? { gi: tGi, solapa: tSolapa, cinto: tCinto, piel: piel, pelo: tPelo, cara: cara, ojo: ojo }[pieza[2]]
                                           : { gi: uGi, solapa: uSolapa, cinto: uCinto, piel: piel, pelo: uPelo, cara: cara, ojo: ojo }[pieza[2]] ]
            }
        }
        Repeater3D {
            id: aros
            model: 2
            Model { source: Qt.resolvedUrl("cuerpo/aro.mesh"); visible: false; castsShadows: false; eulerRotation: camara.eulerRotation; materials: [ matRojo ] }
        }
        Repeater3D {
            id: puntos
            model: 28
            Model { property bool rojo: false; source: "#Sphere"; visible: false; castsShadows: false; materials: [ rojo ? matRojo : matAmarillo ] }
        }
        Repeater3D {
            id: conos
            model: 2
            Model { property bool rojo: false; source: "#Cone"; visible: false; castsShadows: false; scale: Qt.vector3d(0.13, 0.15, 0.13); materials: [ rojo ? matRojo : matAmarillo ] }
        }
    }
    Component.onCompleted: if (peli) { ponerFlechas(); dibujar(true) }

    // Un dedo gira, dos acercan. Con mouse: arrastrar y la rueda.
    MultiPointTouchArea {
        anchors.fill: parent
        minimumTouchPoints: 1
        maximumTouchPoints: 2
        touchPoints: [ TouchPoint { id: d1 }, TouchPoint { id: d2 } ]
        property real antes: 0
        function separacion() { return Math.sqrt(Math.pow(d1.x - d2.x, 2) + Math.pow(d1.y - d2.y, 2)) }
        onPressed: { animGiro.stop(); antes = d1.pressed && d2.pressed ? separacion() : 0 }
        onReleased: antes = 0
        onUpdated: {
            if (d1.pressed && d2.pressed) {
                let s = separacion()
                if (antes > 10 && s > 10) e.acerca = Math.max(0.4, Math.min(1.8, e.acerca * antes / s))
                antes = s
            } else {
                let d = d1.pressed ? d1 : d2
                e.giro -= (d.x - d.previousX) * 220 / Math.max(1, e.width)
                e.altura = Math.max(2 - e.cam[1], Math.min(85 - e.cam[1], e.altura + (d.y - d.previousY) * 120 / Math.max(1, e.height)))
            }
        }
    }
    WheelHandler { onWheel: (w) => e.acerca = Math.max(0.4, Math.min(1.8, e.acerca * (w.angleDelta.y > 0 ? 0.9 : 1.11))) }
    NumberAnimation { id: animGiro; target: e; property: "giro"; duration: 500; easing.type: Easing.InOutQuad }
    function otroLado() { animGiro.stop(); animGiro.from = giro; animGiro.to = giro + 60; animGiro.start() }
}

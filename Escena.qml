import QtQuick
import QtQuick3D
import "esqueleto.js" as Esq
import "movimientos.js" as Mov
import "flechas.js" as Flechas
import "ajustes.js" as Ajustes
import "contactos.js" as Contactos

// Los dos judocas en 3D, en movimiento: tori de blanco con cinturón negro y uke de azul con cinturón naranja, los dos con el eri rojo.
// Las esferas rojas marcan dónde se toca, se apoya o se hace palanca. Se gira con un dedo y se acerca con dos.
// Repite la fase elegida; con "completa" repite la técnica entera, de corrido.
Item {
    id: e
    property string tecnica: ""
    property int fase: 0
    property bool completa: false
    property bool lenta: false
    property bool activa: true
    signal pasoA(int fase)                   // en la técnica completa, empezó otra fase
    // Para grabar el video (Grabador.qml)
    property bool quieta: false              // se queda en la primera pose
    property bool repite: true               // si no, se queda en la última
    property real girando: 0                 // la cámara gira sola: grados por segundo
    signal llego()                           // terminó el movimiento
    function enPausa() { return !!peli && !quieta && reloj >= peli.dura + 0.5 * velocidad }

    property var fases: null                 // las tres fases de la técnica
    property var peli: null                  // lo que se está pasando: ver rodar(), en esqueleto.js
    property var guardadas: ({})             // las películas de esta técnica que ya se pasaron
    property real reloj: 0                   // segundos de película
    readonly property real espera: 1.2       // cuánto queda quieta al final, antes de repetir
    property real giro: 0                    // lo que giró y acercó el dedo, además de la cámara de cada técnica
    property real altura: 0
    property real acerca: 1
    property var cam: [18, 13, 400, 80]
    property vector3d centro: Qt.vector3d(0, 80, 0)

    function mostrar(id, f) {
        if (id !== tecnica) {
            tecnica = id
            guardadas = {}
            fases = id !== "" ? Mov.fases3D(id) : null
            if (fases) cam = Mov.camara(id)
            enderezar()
        }
        if (!fases) { peli = null; return }
        let cual = completa ? "entera" : String(f)
        if (!guardadas[cual]) {
            let p
            if (completa) {
                let u = Esq.unir(fases)
                p = Esq.rodar(u.F)
                p.cortes = u.cortes
            } else p = Esq.rodar(fases[f].c)
            guardadas[cual] = p
        }
        peli = guardadas[cual]
        fase = completa ? 0 : f
        reloj = 0
        ponerFlechas()
        dibujar(true)
    }
    function enderezar() { animGiro.stop(); animAltura.stop(); giro = 0; altura = 0; acerca = 1 }

    function dibujar(deGolpe) {
        if (!peli || rep.count === 0) return
        let v = Esq.ver(peli, reloj)
        for (let i = 0; i < rep.count; i++) {
            let o = rep.objectAt(i)
            if (!o) continue
            let L = v[o.quien], k = o.hueso
            if (!L) { o.visible = false; continue }
            o.visible = o.pieza[3] === undefined || o.pieza[3] === (L[k + 7] > 0.5 ? 1 : 0)
            if (!o.visible) continue
            o.position = Qt.vector3d(L[k], L[k + 1], L[k + 2])
            o.rotation = Qt.quaternion(L[k + 3], L[k + 4], L[k + 5], L[k + 6])
        }
        // la cámara acompaña a los dos
        let a = v.t, b = v.u ? v.u : a, k = deGolpe ? 1 : 0.08 * ritmo
        let c = Qt.vector3d((a[0] + b[0]) / 2, cam[3], (a[2] + b[2]) / 2)
        centro = Qt.vector3d(centro.x + (c.x - centro.x) * k, c.y, centro.z + (c.z - centro.z) * k)
        // Las esferas de contacto. La del punto de palanca es más grande, más intensa y late.
        let C = Contactos.K[tecnica] ? Contactos.K[tecnica][fase] : []
        for (let i = 0; i < esferas.count; i++) {
            let o = esferas.objectAt(i), c = C[i] ? Esq.contacto(v, C[i]) : null
            if (!o) continue
            let quiere = c ? c.f : 0
            o.brillo = deGolpe ? 0 : o.brillo + (quiere - o.brillo) * Math.min(1, 0.14 * ritmo)
            o.visible = o.brillo > 0.03
            if (!c) continue
            let t = c.tipo, late = t === 3 ? 1 + 0.12 * Math.sin(latido * 5) : 1
            o.position = Qt.vector3d(c.p[0], c.p[1], c.p[2])
            o.fuerza = t
            o.radio = [0, 5, 7, 11.5][t] * (0.55 + 0.45 * o.brillo) * late
        }
    }

    // El recorrido de las partes que importan: puntos que crecen y una punta. Vienen calculados en flechas.js
    function ponerFlechas() {
        let F = fases[fase], todas = Flechas.F[tecnica]
        for (let j = 0; j < 2; j++) {
            let L = completa || !todas ? null : todas[fase][j], esRojo = !!F.fl[j] && F.fl[j].indexOf("mano") < 0
            for (let i = 0; i < 14; i++) {
                let o = puntos.objectAt(j * 14 + i)
                if (!o) continue
                o.visible = !!L
                o.rojo = esRojo
                if (!L) continue
                let t = 0.018 + 0.022 * i / 14
                o.position = Qt.vector3d(L[i * 3], L[i * 3 + 1], L[i * 3 + 2])
                o.scale = Qt.vector3d(t, t, t)
            }
            let c = conos.objectAt(j)
            if (!c) continue
            c.visible = !!L
            c.rojo = esRojo
            if (!L) continue
            let f = [L[42], L[43], L[44]], Y = Esq.uni(Esq.menos(f, [L[39], L[40], L[41]]))
            let X = Esq.uni(Esq.cruz(Y, Math.abs(Y[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), q = Esq.cuaternion([X, Y, Esq.cruz(X, Y)])
            c.position = Qt.vector3d(f[0] - Y[0] * 6, f[1] - Y[1] * 6, f[2] - Y[2] * 6)
            c.rotation = Qt.quaternion(q[0], q[1], q[2], q[3])
        }
    }

    readonly property real velocidad: lenta ? 0.25 : 1
    property real latido: 0
    property real ritmo: 1                   // cuántos cuadros de 1/60 pasaron desde el anterior
    FrameAnimation {
        running: e.activa && e.visible && e.peli !== null
        onTriggered: {
            let dt = Math.min(0.1, frameTime)
            e.latido += dt
            e.ritmo = Math.min(4, dt * 60)
            let antes = e.reloj
            if (!e.quieta) e.reloj += dt * e.velocidad
            if (e.girando !== 0) e.giro += dt * e.girando
            // la pausa del final dura lo mismo en cámara lenta
            if (e.repite && e.reloj > e.peli.dura + e.espera * e.velocidad) {
                e.reloj = 0
                if (e.completa) { e.fase = 0; e.pasoA(0) }
                e.dibujar(true)
                return
            }
            if (e.completa) {
                let c = e.peli.cortes, f = e.reloj >= c[2] ? 2 : e.reloj >= c[1] ? 1 : 0
                if (f !== e.fase) { e.fase = f; e.pasoA(f) }
            }
            e.dibujar(false)
            // Al final: quien escucha puede poner otra película
            let fin = e.peli.dura + 0.5 * e.velocidad
            if (antes < fin && e.reloj >= fin) e.llego()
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
        Tela { id: tGi; baseColor: "#ecece8" }
        Tela { id: tCinto; baseColor: "#17171a" }
        Tela { id: uGi; baseColor: "#2f6ff0" }
        Tela { id: uCinto; baseColor: "#ff8c1a" }
        Tela { id: eri; baseColor: "#d3171e"; roughness: 0.8 }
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
                readonly property int hueso: Esq.HUESOS.indexOf(pieza[0]) * 8
                source: Qt.resolvedUrl("cuerpo/" + pieza[1] + ".mesh")
                materials: [ quien === "t" ? { gi: tGi, solapa: eri, cinto: tCinto, piel: piel, pelo: tPelo, cara: cara, ojo: ojo }[pieza[2]]
                                           : { gi: uGi, solapa: eri, cinto: uCinto, piel: piel, pelo: uPelo, cara: cara, ojo: ojo }[pieza[2]] ]
            }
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
    // Las esferas van en una segunda capa, transparente y encima de todo, con la misma cámara: así se ven aunque el contacto quede
    // tapado por los cuerpos.
    View3D {
        anchors.fill: parent
        camera: camara2
        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            clearColor: "transparent"
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium
        }
        PerspectiveCamera {
            id: camara2
            fieldOfView: camara.fieldOfView
            clipNear: camara.clipNear
            clipFar: camara.clipFar
            position: camara.position
            eulerRotation: camara.eulerRotation
        }
        DirectionalLight { eulerRotation: Qt.vector3d(camara.eulerRotation.x - 30, camara.eulerRotation.y + 25, 0); brightness: 0.9; ambientColor: Qt.rgba(0.55, 0.55, 0.55, 1) }
        Repeater3D {
            id: esferas
            model: 4
            Node {
                id: esf
                property real brillo: 0
                property real radio: 8
                property int fuerza: 1
                visible: false
                // el centro, más intenso, y un halo alrededor
                Model {
                    source: "#Sphere"
                    scale: Qt.vector3d(esf.radio / 50, esf.radio / 50, esf.radio / 50)
                    materials: [ PrincipledMaterial { baseColor: "#ff1a10"; roughness: 0.5; alphaMode: PrincipledMaterial.Blend; opacity: esf.brillo * [0, 0.3, 0.42, 0.55][esf.fuerza] } ]
                }
                Model {
                    source: "#Sphere"
                    visible: esf.fuerza === 3
                    scale: Qt.vector3d(esf.radio / 90, esf.radio / 90, esf.radio / 90)
                    materials: [ PrincipledMaterial { baseColor: "#ff4030"; lighting: PrincipledMaterial.NoLighting; alphaMode: PrincipledMaterial.Blend; opacity: esf.brillo * 0.6 } ]
                }
            }
        }
    }
    Component.onCompleted: Mov.ponerAjustes(Ajustes.A)

    // Un dedo gira, dos acercan. Con mouse: arrastrar y la rueda.
    MultiPointTouchArea {
        anchors.fill: parent
        minimumTouchPoints: 1
        maximumTouchPoints: 2
        touchPoints: [ TouchPoint { id: d1 }, TouchPoint { id: d2 } ]
        property real antes: 0
        function separacion() { return Math.sqrt(Math.pow(d1.x - d2.x, 2) + Math.pow(d1.y - d2.y, 2)) }
        onPressed: { animGiro.stop(); animAltura.stop(); antes = d1.pressed && d2.pressed ? separacion() : 0 }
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
    // Girar de a poco. Si la tecla o el botón siguen apretados, el giro sigue parejo.
    NumberAnimation { id: animGiro; target: e; property: "giro"; duration: 220; easing.type: Easing.OutQuad }
    NumberAnimation { id: animAltura; target: e; property: "altura"; duration: 220; easing.type: Easing.OutQuad }
    function girar(d) {
        let hasta = animGiro.running ? animGiro.to : giro
        if (Math.abs(hasta - giro) > 25) return
        animGiro.stop(); animGiro.from = giro; animGiro.to = hasta + d; animGiro.start()
    }
    function subir(d) {
        let hasta = animAltura.running ? animAltura.to : altura
        if (Math.abs(hasta - altura) > 18) return
        animAltura.stop(); animAltura.from = altura; animAltura.to = Math.max(2 - cam[1], Math.min(85 - cam[1], hasta + d)); animAltura.start()
    }
}

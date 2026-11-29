import QtQuick
import QtQuick.Controls
import QtQuick3D

// Sistema Solar 3D para Runik (QtQuick3D).
// Tocá un cuerpo (o su botón) para viajar hasta él. Arrastrá para girar la
// vista y pellizcá para acercar/alejar. Tamaños y distancias NO están a escala.
// Texturas: Solar System Scope (CC BY 4.0), salvo Plutón (textura propia).

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 1280
    height: Qt.platform.os === 'android' ? Screen.height : 720
    color: "black"
    title: "Sistema Solar 3D"

    property real fs: Math.max(12, Math.min(width, height) * 0.032)
    property real t: 0                 // tiempo de simulación (s)
    property real velocidad: 1
    property bool pausa: false
    property int sel: -1               // -1 vista general · 0 Sol · 1..9 cuerpos
    property bool recorrido: false

    // Cámara: gira alrededor del objetivo (yaw/pitch en grados, distancia)
    property string modo: "seguir"     // seguir · manual · arriba · costado
    property real camYaw: 0
    property real camPitch: 32
    property real camDist: 1400
    property real zoom: 1
    property vector3d mirando: Qt.vector3d(0, 0, 0)

    onSelChanged: zoom = 1

    // r: radio visual · d: distancia visual · per: período orbital (años) · inc: inclinación de la órbita
    readonly property var cuerpos: [
        { n: "Sol", r: 60, d: 0, per: 1, inc: 0, col: "#ffcc33", tex: "sol.jpg",
          dato: [["Tipo", "Estrella enana amarilla (G2V)"], ["Diámetro", "1.392.700 km"], ["Edad", "Unos 4.600 millones de años"], ["Masa", "El 99,8 % de todo el sistema solar"]],
          curio: "Su luz tarda unos 8 minutos y 20 segundos en llegar a la Tierra." },
        { n: "Mercurio", r: 6, d: 110, per: 0.241, inc: 0, col: "#a8a39d", tex: "mercurio.jpg",
          dato: [["Diámetro", "4.879 km"], ["Distancia al Sol", "57,9 millones de km"], ["Rotación", "59 días terrestres"], ["Año", "88 días"], ["Lunas", "0"]],
          curio: "Es el planeta más chico y el más cercano al Sol, pero no el más caliente." },
        { n: "Venus", r: 10, d: 150, per: 0.615, inc: 0, col: "#e8c27a", tex: "venus.jpg",
          dato: [["Diámetro", "12.104 km"], ["Distancia al Sol", "108,2 millones de km"], ["Rotación", "243 días (al revés)"], ["Año", "225 días"], ["Lunas", "0"]],
          curio: "Es el más caliente por su atmósfera densa, y su día dura más que su año." },
        { n: "Tierra", r: 11, d: 200, per: 1, inc: 0, col: "#3b7ddd", tex: "tierra.jpg",
          dato: [["Diámetro", "12.742 km"], ["Distancia al Sol", "149,6 millones de km"], ["Rotación", "24 horas"], ["Año", "365,25 días"], ["Lunas", "1 (la Luna)"]],
          curio: "El único lugar conocido con vida. El 71 % de su superficie es agua." },
        { n: "Marte", r: 8, d: 250, per: 1.881, inc: 0, col: "#c1440e", tex: "marte.jpg",
          dato: [["Diámetro", "6.779 km"], ["Distancia al Sol", "227,9 millones de km"], ["Rotación", "24 h 37 min"], ["Año", "687 días"], ["Lunas", "2 (Fobos y Deimos)"]],
          curio: "Tiene el Monte Olimpo, el volcán más grande del sistema solar." },
        { n: "Júpiter", r: 30, d: 360, per: 11.86, inc: 0, col: "#d2a679", tex: "jupiter.jpg",
          dato: [["Diámetro", "139.820 km"], ["Distancia al Sol", "778,5 millones de km"], ["Rotación", "9 h 56 min"], ["Año", "11,9 años"], ["Lunas", "Más de 90"]],
          curio: "La Gran Mancha Roja es una tormenta más grande que la Tierra." },
        { n: "Saturno", r: 25, d: 470, per: 29.46, inc: 0, col: "#e3cf96", tex: "saturno.jpg",
          dato: [["Diámetro", "116.460 km"], ["Distancia al Sol", "1.434 millones de km"], ["Rotación", "10 h 33 min"], ["Año", "29,5 años"], ["Lunas", "Más de 140"]],
          curio: "Es tan poco denso que, en una pileta gigante, flotaría." },
        { n: "Urano", r: 17, d: 560, per: 84.01, inc: 0, col: "#9fe3e8", tex: "urano.jpg",
          dato: [["Diámetro", "50.724 km"], ["Distancia al Sol", "2.871 millones de km"], ["Rotación", "17 h 14 min"], ["Año", "84 años"], ["Lunas", "Más de 25"]],
          curio: "Gira acostado: su eje está inclinado casi 98 grados." },
        { n: "Neptuno", r: 16, d: 640, per: 164.8, inc: 0, col: "#3f5fe0", tex: "neptuno.jpg",
          dato: [["Diámetro", "49.244 km"], ["Distancia al Sol", "4.495 millones de km"], ["Rotación", "16 h 6 min"], ["Año", "165 años"], ["Lunas", "Más de 14"]],
          curio: "Tiene los vientos más rápidos del sistema solar: más de 2.000 km/h." },
        { n: "Plutón", r: 5, d: 730, per: 248, inc: 17, col: "#d9bfa0", tex: "pluton.jpg",
          dato: [["Tipo", "Planeta enano (desde 2006)"], ["Diámetro", "2.377 km"], ["Distancia al Sol", "5.906 millones de km (media)"], ["Rotación", "6,4 días (al revés)"], ["Año", "248 años"], ["Lunas", "5 (la mayor es Caronte)"]],
          curio: "Su órbita está inclinada 17° y es tan alargada que a veces queda más cerca del Sol que Neptuno. En 2015 la sonda New Horizons fotografió su gran «corazón» de hielo." }
    ]

    function posDe(i) {
        if (i <= 0) return Qt.vector3d(0, 0, 0)
        let o = planetas.objectAt(i - 1)
        return o ? o.planeta.scenePosition : Qt.vector3d(0, 0, 0)
    }

    function distBase() {
        if (sel < 0) return 1450 * (height > width ? 1.5 : 1)
        let c = cuerpos[sel]
        let d = c.r * (sel === 0 ? 4.5 : 5.5) + 20
        if (c.n === "Saturno") d *= 1.4          // que entren los anillos
        if (c.n === "Plutón") d += 15
        return d
    }

    function siguiente(paso) {
        let n = cuerpos.length
        sel = sel < 0 ? (paso > 0 ? 0 : n - 1) : (sel + paso + n) % n
    }

    function difAng(a) { return ((a % 360) + 540) % 360 - 180 }

    function ponerModo(m) {
        modo = m
        zoom = 1
    }

    // Animación: órbitas + cámara
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            if (!app.pausa) app.t += 0.016 * app.velocidad

            let objetivo = app.posDe(app.sel)
            app.mirando = app.mirando.plus(objetivo.minus(app.mirando).times(0.12))

            // Ángulo "del lado iluminado": desde el planeta mirando hacia el Sol
            let yawSol = app.sel > 0 ? Math.atan2(-objetivo.x, -objetivo.z) * 180 / Math.PI : 17
            let tDist = app.distBase() * app.zoom

            if (app.modo === "manual") {
                app.camDist += (tDist - app.camDist) * 0.15
            } else {
                let tYaw, tPitch
                if (app.modo === "seguir") {
                    tYaw = app.sel < 0 ? app.t * 3 : yawSol
                    tPitch = app.sel < 0 ? 32 : 19
                } else if (app.modo === "arriba") {
                    tYaw = app.camYaw
                    tPitch = 85
                    tDist *= 1.3
                } else {   // costado
                    tYaw = app.sel < 0 ? app.camYaw : yawSol
                    tPitch = 4
                    tDist *= 1.2
                }
                app.camYaw += app.difAng(tYaw - app.camYaw) * 0.06
                app.camPitch += (tPitch - app.camPitch) * 0.06
                app.camDist += (tDist - app.camDist) * 0.06
            }

            let ry = app.camYaw * Math.PI / 180
            let rp = app.camPitch * Math.PI / 180
            let off = Qt.vector3d(Math.cos(rp) * Math.sin(ry), Math.sin(rp), Math.cos(rp) * Math.cos(ry)).times(app.camDist)
            camara.position = app.mirando.plus(off)
            camara.lookAt(app.mirando)
        }
    }

    // Recorrido automático: cambia de cuerpo cada 12 s
    Timer {
        interval: 12000
        repeat: true
        running: app.recorrido
        onTriggered: app.siguiente(1)
    }

    View3D {
        id: vista
        anchors.fill: parent
        environment: SceneEnvironment {
            clearColor: "black"
            backgroundMode: SceneEnvironment.Color
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium
        }

        PerspectiveCamera {
            id: camara
            position: Qt.vector3d(0, 750, 1200)
            clipNear: 1
            clipFar: 30000
            fieldOfView: 50
        }

        // Cielo de estrellas: esfera gigante vista desde adentro
        Model {
            source: "#Sphere"
            scale: Qt.vector3d(200, 200, 200)
            position: camara.position
            materials: PrincipledMaterial {
                baseColorMap: Texture { source: "texturas/estrellas.jpg" }
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.FrontFaceCulling
            }
        }

        // La luz sale del Sol
        PointLight {
            position: Qt.vector3d(0, 0, 0)
            brightness: 3
            constantFade: 1
            linearFade: 0
            quadraticFade: 0
            ambientColor: Qt.rgba(0.07, 0.07, 0.09, 1)
        }

        // Sol
        Model {
            property int idx: 0
            source: "#Sphere"
            pickable: true
            scale: Qt.vector3d(1.2, 1.2, 1.2)
            eulerRotation.y: app.t * 5
            materials: PrincipledMaterial {
                baseColorMap: Texture { source: "texturas/sol.jpg" }
                lighting: PrincipledMaterial.NoLighting
            }
        }
        // Halo del Sol
        Model {
            source: "#Sphere"
            scale: Qt.vector3d(1.42, 1.42, 1.42)
            materials: PrincipledMaterial {
                baseColor: Qt.rgba(1, 0.6, 0.1, 0.16)
                lighting: PrincipledMaterial.NoLighting
                alphaMode: PrincipledMaterial.Blend
            }
        }

        Repeater3D {
            id: planetas
            model: app.cuerpos.length - 1
            delegate: Node {
                id: plano
                property var c: app.cuerpos[index + 1]
                property alias planeta: p
                eulerRotation.x: c.inc          // inclinación de la órbita

                Node {
                    id: orbita
                    // Fase inicial distinta para cada cuerpo
                    eulerRotation.y: (index * 47) + app.t * 18 / plano.c.per

                    Node {
                        id: p
                        x: plano.c.d
                        eulerRotation.x: -plano.c.inc   // el planeta queda derecho

                        Model {
                            property int idx: index + 1
                            source: "#Sphere"
                            pickable: true
                            scale: Qt.vector3d(plano.c.r / 50, plano.c.r / 50, plano.c.r / 50)
                            eulerRotation.z: plano.c.n === "Urano" ? 98 : 0
                            eulerRotation.y: app.t * 40
                            materials: PrincipledMaterial {
                                baseColorMap: Texture { source: "texturas/" + plano.c.tex }
                                roughness: 0.85
                                metalness: 0
                            }
                        }

                        // Anillos de Saturno
                        Node {
                            visible: plano.c.n === "Saturno"
                            eulerRotation.z: 22
                            Model {
                                property int idx: index + 1
                                pickable: parent.visible
                                source: "#Rectangle"
                                eulerRotation.x: -90
                                scale: Qt.vector3d(plano.c.r * 4.7 / 100, plano.c.r * 4.7 / 100, 1)
                                materials: PrincipledMaterial {
                                    baseColorMap: Texture { source: "texturas/anillos.png" }
                                    alphaMode: PrincipledMaterial.Blend
                                    cullMode: Material.NoCulling
                                    roughness: 1
                                }
                            }
                        }

                        // La Luna
                        Node {
                            visible: plano.c.n === "Tierra"
                            eulerRotation.y: app.t * 120
                            Model {
                                x: 22
                                source: "#Sphere"
                                scale: Qt.vector3d(0.06, 0.06, 0.06)
                                materials: PrincipledMaterial {
                                    baseColorMap: Texture { source: "texturas/luna.jpg" }
                                    roughness: 1
                                }
                            }
                        }
                    }
                }
            }
        }

        // Gestos: tocar = visitar · arrastrar = girar · pellizcar/rueda = zoom
        PinchArea {
            anchors.fill: parent
            property real zoomInicial: 1
            onPinchStarted: zoomInicial = app.zoom
            onPinchUpdated: (pinch) => {
                app.zoom = Math.max(0.25, Math.min(4, zoomInicial / pinch.scale))
            }

            MouseArea {
                anchors.fill: parent
                property real ux: 0
                property real uy: 0
                property real total: 0
                onPressed: (m) => { ux = m.x; uy = m.y; total = 0 }
                onPositionChanged: (m) => {
                    let dx = m.x - ux
                    let dy = m.y - uy
                    ux = m.x; uy = m.y
                    total += Math.abs(dx) + Math.abs(dy)
                    if (total < 12) return
                    if (app.modo !== "manual") app.modo = "manual"
                    app.camYaw -= dx * 0.3
                    app.camPitch = Math.max(-85, Math.min(85, app.camPitch + dy * 0.3))
                }
                onClicked: (m) => {
                    if (total >= 12) return
                    let r = vista.pick(m.x, m.y)
                    if (r.objectHit && r.objectHit.idx !== undefined) {
                        app.recorrido = false
                        app.sel = r.objectHit.idx
                    }
                }
                onWheel: (w) => {
                    app.zoom = Math.max(0.25, Math.min(4, app.zoom * (w.angleDelta.y > 0 ? 0.9 : 1.1)))
                }
            }
        }
    }

    // Teclado (PC)
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (ev) => {
            if (ev.key === Qt.Key_Right) app.siguiente(1)
            else if (ev.key === Qt.Key_Left) app.siguiente(-1)
            else if (ev.key === Qt.Key_Space) app.pausa = !app.pausa
            else if (ev.key === Qt.Key_Plus) app.zoom = Math.max(0.25, app.zoom * 0.9)
            else if (ev.key === Qt.Key_Minus) app.zoom = Math.min(4, app.zoom * 1.1)
            else if (ev.key === Qt.Key_Escape) { if (app.sel >= 0) app.sel = -1; else Qt.quit() }
        }
    }

    // ===== Interfaz 2D =====
    // Respeta las barras del sistema (SafeArea, Qt 6.9+) y se reacomoda en vertical.
    property bool retrato: height > width
    property real fsB: retrato ? Math.max(fs, width * 0.04) : fs    // botones más grandes en vertical
    property bool fichaAbierta: true

    Item {
        id: ui
        anchors.fill: parent
        property real mTop: SafeArea.margins.top + app.fs * 0.6
        // En vertical deja lugar extra por si la barra de navegación no se informa
        property real mBot: Math.max(SafeArea.margins.bottom, app.retrato ? app.height * 0.05 : 0) + app.fs * 0.6
        property real mIzq: SafeArea.margins.left + app.fs
        property real mDer: SafeArea.margins.right + app.fs

        // --- Título ---
        Column {
            id: titulo
            x: ui.mIzq
            y: ui.mTop
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : ui.width * 0.38
            Text {
                text: app.sel < 0 ? "Sistema Solar" : app.cuerpos[app.sel].n
                color: "white"
                font.pixelSize: app.fs * 2
                font.bold: true
                style: Text.Outline
                styleColor: "#000"
            }
            Text {
                text: app.sel < 0 ? "Tocá un planeta para visitarlo" : "Visitando · " + (app.sel + 1) + " de " + app.cuerpos.length
                color: "#aab4cc"
                font.pixelSize: app.fs * 0.9
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Tamaños y distancias no están a escala · Texturas: Solar System Scope (CC BY 4.0)"
                color: "#556080"
                font.pixelSize: app.fs * 0.55
            }
        }

        // --- Controles generales ---
        Flow {
            id: controles
            x: app.retrato ? ui.mIzq : ui.width - ui.mDer - width
            y: app.retrato ? titulo.y + titulo.height + app.fs * 0.5 : ui.mTop
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : ui.width * 0.55
            layoutDirection: app.retrato ? Qt.LeftToRight : Qt.RightToLeft
            spacing: app.fs * 0.5
            Chip { fs: app.fsB; texto: "Salir"; onClick: Qt.quit() }
            Chip { fs: app.fsB; texto: "General"; activo: app.sel < 0; onClick: { app.sel = -1; app.recorrido = false } }
            Chip { fs: app.fsB; texto: "Recorrido"; activo: app.recorrido; onClick: { app.recorrido = !app.recorrido; if (app.recorrido && app.sel < 0) app.sel = 0 } }
            Chip { fs: app.fsB; texto: "x" + app.velocidad; onClick: app.velocidad = app.velocidad >= 8 ? 0.5 : app.velocidad * 2 }
            Chip { fs: app.fsB; texto: app.pausa ? "▶" : "⏸"; onClick: app.pausa = !app.pausa }
        }

        // --- Modos de vista (derecha) ---
        Column {
            anchors.right: parent.right
            anchors.rightMargin: ui.mDer
            y: app.retrato ? controles.y + controles.height + app.fs
                           : Math.max(controles.y + controles.height + app.fs, (ui.height - height) / 2)
            spacing: app.fs * 0.4
            Text {
                text: "VISTA"
                color: "#8fa0c8"
                font.pixelSize: app.fs * 0.7
                font.bold: true
                anchors.right: parent.right
            }
            Chip { fs: app.fsB; anchors.right: parent.right; texto: "🎥 Seguir"; activo: app.modo === "seguir"; onClick: app.ponerModo("seguir") }
            Chip { fs: app.fsB; anchors.right: parent.right; texto: "✋ Manual"; activo: app.modo === "manual"; onClick: app.ponerModo("manual") }
            Chip { fs: app.fsB; anchors.right: parent.right; texto: "⬇ Arriba"; activo: app.modo === "arriba"; onClick: app.ponerModo("arriba") }
            Chip { fs: app.fsB; anchors.right: parent.right; texto: "➡ Costado"; activo: app.modo === "costado"; onClick: app.ponerModo("costado") }
            Row {
                anchors.right: parent.right
                spacing: app.fs * 0.4
                Chip { fs: app.fsB; texto: "－"; onClick: app.zoom = Math.min(4, app.zoom * 1.25) }
                Chip { fs: app.fsB; texto: "＋"; onClick: app.zoom = Math.max(0.25, app.zoom * 0.8) }
            }
            Text {
                text: "Arrastrá para girar\nPellizcá para zoom"
                color: "#6f7ca0"
                font.pixelSize: app.fs * 0.6
                horizontalAlignment: Text.AlignRight
                anchors.right: parent.right
            }
        }

        // --- Barra / grilla de cuerpos ---
        Flickable {
            id: barra
            anchors.bottom: parent.bottom
            anchors.bottomMargin: ui.mBot
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(ui.width - ui.mIzq - ui.mDer, grilla.width)
            height: grilla.height
            contentWidth: grilla.width
            clip: true
            Grid {
                id: grilla
                // En vertical: 4 columnas de botones grandes y parejos
                columns: app.retrato ? 4 : app.cuerpos.length
                spacing: app.fs * 0.4
                property real anchoCelda: app.retrato ? (ui.width - ui.mIzq - ui.mDer - spacing * (columns - 1)) / columns : 0
                Repeater {
                    model: app.cuerpos.length
                    delegate: Chip {
                        fs: app.fsB
                        ancho: grilla.anchoCelda
                        texto: app.cuerpos[index].n
                        punto: app.cuerpos[index].col
                        conPunto: true
                        activo: app.sel === index
                        onClick: { app.recorrido = false; app.sel = index }
                    }
                }
            }
        }

        // --- Ficha del cuerpo elegido ---
        Rectangle {
            visible: app.sel >= 0
            x: ui.mIzq
            y: app.retrato ? barra.y - height - app.fs * 0.6 : titulo.y + titulo.height + app.fs * 0.6
            width: app.retrato ? ui.width - ui.mIzq - ui.mDer : Math.min(ui.width * 0.38, app.fs * 20)
            height: colFicha.height + app.fs * 1.6
            radius: app.fs * 0.6
            color: "#c0101626"
            border.color: app.sel >= 0 ? app.cuerpos[app.sel].col : "white"
            border.width: 2
            MouseArea {
                anchors.fill: parent
                onClicked: app.fichaAbierta = !app.fichaAbierta
            }
            Column {
                id: colFicha
                x: app.fs * 0.8
                y: app.fs * 0.8
                width: parent.width - app.fs * 1.6
                spacing: app.fs * 0.35
                Text {
                    width: parent.width
                    text: app.fichaAbierta ? "Datos  ▾" : "Ver datos  ▸"
                    color: "#8fa0c8"
                    font.pixelSize: app.fs * 0.75
                    font.bold: true
                }
                Repeater {
                    model: app.sel >= 0 && app.fichaAbierta ? app.cuerpos[app.sel].dato : []
                    delegate: Row {
                        width: colFicha.width
                        Text {
                            width: parent.width * 0.42
                            text: modelData[0]
                            color: "#8fa0c8"
                            font.pixelSize: app.fs * 0.85
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            width: parent.width * 0.58
                            text: modelData[1]
                            color: "white"
                            font.pixelSize: app.fs * 0.85
                            font.bold: true
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                Rectangle { visible: app.fichaAbierta; width: parent.width; height: 1; color: "#33405f" }
                Text {
                    visible: app.fichaAbierta
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: app.sel >= 0 ? app.cuerpos[app.sel].curio : ""
                    color: "#ffe8a3"
                    font.pixelSize: app.fs * 0.85
                }
            }
        }
    }

    // Botón tipo "chip" (recibe todo por propiedades)
    component Chip: Rectangle {
        id: ch
        property string texto: ""
        property color punto: "white"
        property bool conPunto: false
        property bool activo: false
        property real fs: 14
        property real ancho: 0
        signal click()
        width: ancho > 0 ? ancho : filaChip.width + fs * 1.4
        height: fs * 2.4
        radius: height / 2
        color: activo ? "#3355aa" : (maCh.pressed ? "#2a3350" : "#c0182036")
        border.color: activo ? "#7fa2ff" : "#33405f"
        border.width: 2
        Row {
            id: filaChip
            anchors.centerIn: parent
            spacing: ch.fs * 0.4
            Rectangle {
                visible: ch.conPunto
                width: ch.fs * 0.8; height: width; radius: width / 2
                color: ch.punto
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: ch.texto
                color: "white"
                font.pixelSize: ch.fs * 0.85
                font.bold: ch.activo
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: maCh
            anchors.fill: parent
            onClicked: ch.click()
        }
    }
}

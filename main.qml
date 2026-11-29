import QtQuick
import QtQuick.Controls
import QtQuick3D

// Sistema Solar 3D para Runik (QtQuick3D).
// Tocá un planeta (o su botón) para viajar hasta él. Pensado para verse
// en pantalla grande. Tamaños y distancias NO están a escala real.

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
    property int sel: -1               // -1 vista general · 0 Sol · 1..8 planetas
    property bool recorrido: false
    property vector3d mirando: Qt.vector3d(0, 0, 0)

    // r: radio visual · d: distancia visual · per: período orbital en años
    readonly property var cuerpos: [
        { n: "Sol", r: 60, d: 0, per: 1, col: "#ffcc33",
          dato: [["Tipo", "Estrella enana amarilla (G2V)"], ["Diámetro", "1.392.700 km"], ["Edad", "Unos 4.600 millones de años"], ["Masa", "El 99,8 % de todo el sistema solar"]],
          curio: "Su luz tarda unos 8 minutos y 20 segundos en llegar a la Tierra." },
        { n: "Mercurio", r: 6, d: 110, per: 0.241, col: "#a8a39d",
          dato: [["Diámetro", "4.879 km"], ["Distancia al Sol", "57,9 millones de km"], ["Rotación", "59 días terrestres"], ["Año", "88 días"], ["Lunas", "0"]],
          curio: "Es el planeta más chico y el más cercano al Sol, pero no el más caliente." },
        { n: "Venus", r: 10, d: 150, per: 0.615, col: "#e8c27a",
          dato: [["Diámetro", "12.104 km"], ["Distancia al Sol", "108,2 millones de km"], ["Rotación", "243 días (al revés)"], ["Año", "225 días"], ["Lunas", "0"]],
          curio: "Es el más caliente por su atmósfera densa, y su día dura más que su año." },
        { n: "Tierra", r: 11, d: 200, per: 1, col: "#3b7ddd",
          dato: [["Diámetro", "12.742 km"], ["Distancia al Sol", "149,6 millones de km"], ["Rotación", "24 horas"], ["Año", "365,25 días"], ["Lunas", "1 (la Luna)"]],
          curio: "El único lugar conocido con vida. El 71 % de su superficie es agua." },
        { n: "Marte", r: 8, d: 250, per: 1.881, col: "#c1440e",
          dato: [["Diámetro", "6.779 km"], ["Distancia al Sol", "227,9 millones de km"], ["Rotación", "24 h 37 min"], ["Año", "687 días"], ["Lunas", "2 (Fobos y Deimos)"]],
          curio: "Tiene el Monte Olimpo, el volcán más grande del sistema solar." },
        { n: "Júpiter", r: 30, d: 360, per: 11.86, col: "#d2a679",
          dato: [["Diámetro", "139.820 km"], ["Distancia al Sol", "778,5 millones de km"], ["Rotación", "9 h 56 min"], ["Año", "11,9 años"], ["Lunas", "Más de 90"]],
          curio: "La Gran Mancha Roja es una tormenta más grande que la Tierra." },
        { n: "Saturno", r: 25, d: 470, per: 29.46, col: "#e3cf96",
          dato: [["Diámetro", "116.460 km"], ["Distancia al Sol", "1.434 millones de km"], ["Rotación", "10 h 33 min"], ["Año", "29,5 años"], ["Lunas", "Más de 140"]],
          curio: "Es tan poco denso que, en una pileta gigante, flotaría." },
        { n: "Urano", r: 17, d: 560, per: 84.01, col: "#9fe3e8",
          dato: [["Diámetro", "50.724 km"], ["Distancia al Sol", "2.871 millones de km"], ["Rotación", "17 h 14 min"], ["Año", "84 años"], ["Lunas", "Más de 25"]],
          curio: "Gira acostado: su eje está inclinado casi 98 grados." },
        { n: "Neptuno", r: 16, d: 640, per: 164.8, col: "#3f5fe0",
          dato: [["Diámetro", "49.244 km"], ["Distancia al Sol", "4.495 millones de km"], ["Rotación", "16 h 6 min"], ["Año", "165 años"], ["Lunas", "Más de 14"]],
          curio: "Tiene los vientos más rápidos del sistema solar: más de 2.000 km/h." }
    ]

    function posDe(i) {
        if (i <= 0) return Qt.vector3d(0, 0, 0)
        let o = planetas.objectAt(i - 1)
        return o ? o.planeta.scenePosition : Qt.vector3d(0, 0, 0)
    }

    function siguiente(paso) {
        let n = cuerpos.length
        sel = sel < 0 ? (paso > 0 ? 0 : n - 1) : (sel + paso + n) % n
    }

    // Animación: órbitas + cámara que sigue al cuerpo elegido
    Timer {
        interval: 16
        running: true
        repeat: true
        onTriggered: {
            if (!app.pausa) app.t += 0.016 * app.velocidad

            let objetivo, deseada
            if (app.sel < 0) {
                objetivo = Qt.vector3d(0, 0, 0)
                let lejos = app.height > app.width ? 1.6 : 1.0
                deseada = Qt.vector3d(0, 650 * lejos, 1050 * lejos)
            } else {
                objetivo = app.posDe(app.sel)
                let c = app.cuerpos[app.sel]
                let dist = c.r * (app.sel === 0 ? 4.5 : 5.5) + 20
                if (app.sel === 6) dist *= 1.4          // Saturno: que entren los anillos
                // La cámara se pone del lado iluminado (entre el Sol y el planeta)
                let haciaSol = app.sel === 0 ? Qt.vector3d(0.3, 0, 1).normalized() : objetivo.times(-1).normalized()
                deseada = objetivo.plus(haciaSol.times(dist)).plus(Qt.vector3d(0, dist * 0.35, 0))
            }
            camara.position = camara.position.plus(deseada.minus(camara.position).times(0.06))
            app.mirando = app.mirando.plus(objetivo.minus(app.mirando).times(0.12))
            camara.lookAt(app.mirando)
        }
    }

    // Recorrido automático: cambia de planeta cada 12 s
    Timer {
        interval: 12000
        repeat: true
        running: app.recorrido
        onTriggered: app.siguiente(1)
    }

    // Estrellas de fondo
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            let ctx = getContext("2d")
            ctx.fillStyle = "#03040a"
            ctx.fillRect(0, 0, width, height)
            for (let i = 0; i < 350; i++) {
                ctx.fillStyle = Qt.rgba(1, 1, 1, 0.3 + Math.random() * 0.7)
                let s = Math.random() < 0.08 ? 2 : 1
                ctx.fillRect(Math.random() * width, Math.random() * height, s, s)
            }
        }
    }

    View3D {
        id: vista
        anchors.fill: parent
        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium
        }

        PerspectiveCamera {
            id: camara
            position: Qt.vector3d(0, 650, 1050)
            clipNear: 1
            clipFar: 20000
            fieldOfView: 50
        }

        // La luz sale del Sol
        PointLight {
            position: Qt.vector3d(0, 0, 0)
            brightness: 3
            constantFade: 1
            linearFade: 0
            quadraticFade: 0
            ambientColor: Qt.rgba(0.06, 0.06, 0.08, 1)
        }

        // Sol
        Model {
            property int idx: 0
            source: "#Sphere"
            pickable: true
            scale: Qt.vector3d(1.2, 1.2, 1.2)
            eulerRotation.y: app.t * 5
            materials: PrincipledMaterial {
                baseColor: "#ffcc33"
                lighting: PrincipledMaterial.NoLighting
            }
        }
        // Halo del Sol
        Model {
            source: "#Sphere"
            scale: Qt.vector3d(1.45, 1.45, 1.45)
            materials: PrincipledMaterial {
                baseColor: Qt.rgba(1, 0.6, 0.1, 0.18)
                lighting: PrincipledMaterial.NoLighting
                alphaMode: PrincipledMaterial.Blend
            }
        }

        Repeater3D {
            id: planetas
            model: app.cuerpos.length - 1
            delegate: Node {
                id: orbita
                property var c: app.cuerpos[index + 1]
                property alias planeta: p
                // Fase inicial distinta para cada planeta
                eulerRotation.y: (index * 47) + app.t * 18 / c.per

                Node {
                    id: p
                    x: orbita.c.d

                    Model {
                        property int idx: index + 1
                        source: "#Sphere"
                        pickable: true
                        scale: Qt.vector3d(orbita.c.r / 50, orbita.c.r / 50, orbita.c.r / 50)
                        eulerRotation.z: orbita.c.n === "Urano" ? 98 : 0
                        eulerRotation.y: app.t * 40
                        materials: PrincipledMaterial {
                            baseColor: orbita.c.col
                            roughness: 0.85
                            metalness: 0
                        }
                    }

                    // Anillos de Saturno
                    Model {
                        property int idx: index + 1
                        visible: orbita.c.n === "Saturno"
                        pickable: visible
                        source: "#Cylinder"
                        eulerRotation.z: 22
                        scale: Qt.vector3d(orbita.c.r * 2.3 / 50, 0.003, orbita.c.r * 2.3 / 50)
                        materials: PrincipledMaterial {
                            baseColor: Qt.rgba(0.85, 0.78, 0.6, 0.55)
                            alphaMode: PrincipledMaterial.Blend
                            cullMode: Material.NoCulling
                            roughness: 1
                        }
                    }

                    // La Luna
                    Node {
                        visible: orbita.c.n === "Tierra"
                        eulerRotation.y: app.t * 120
                        Model {
                            x: 22
                            source: "#Sphere"
                            scale: Qt.vector3d(0.06, 0.06, 0.06)
                            materials: PrincipledMaterial { baseColor: "#cfcfcf"; roughness: 1 }
                        }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: (m) => {
                let r = vista.pick(m.x, m.y)
                if (r.objectHit && r.objectHit.idx !== undefined) {
                    app.recorrido = false
                    app.sel = r.objectHit.idx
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
            else if (ev.key === Qt.Key_Escape) { if (app.sel >= 0) app.sel = -1; else Qt.quit() }
        }
    }

    // --- Título ---
    Column {
        x: app.fs
        y: app.fs * 0.8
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
    }

    // --- Controles arriba a la derecha ---
    Flow {
        anchors.right: parent.right
        anchors.rightMargin: app.fs
        y: app.fs * 0.8
        width: app.width * 0.6
        layoutDirection: Qt.RightToLeft
        spacing: app.fs * 0.5
        Chip { fs: app.fs; texto: app.pausa ? "▶ Seguir" : "⏸ Pausa"; onClick: app.pausa = !app.pausa }
        Chip { fs: app.fs; texto: "Velocidad x" + app.velocidad; onClick: app.velocidad = app.velocidad >= 8 ? 0.5 : app.velocidad * 2 }
        Chip { fs: app.fs; texto: "Recorrido"; activo: app.recorrido; onClick: { app.recorrido = !app.recorrido; if (app.recorrido && app.sel < 0) app.sel = 0 } }
        Chip { fs: app.fs; texto: "Vista general"; activo: app.sel < 0; onClick: { app.sel = -1; app.recorrido = false } }
        Chip { fs: app.fs; texto: "Salir"; onClick: Qt.quit() }
    }

    // --- Ficha del cuerpo elegido ---
    Rectangle {
        visible: app.sel >= 0
        x: app.fs
        y: app.fs * 4.5
        width: Math.min(app.width * 0.38, app.fs * 20)
        height: colFicha.height + app.fs * 1.6
        radius: app.fs * 0.6
        color: "#c0101626"
        border.color: app.sel >= 0 ? app.cuerpos[app.sel].col : "white"
        border.width: 2
        Column {
            id: colFicha
            x: app.fs * 0.8
            y: app.fs * 0.8
            width: parent.width - app.fs * 1.6
            spacing: app.fs * 0.35
            Repeater {
                model: app.sel >= 0 ? app.cuerpos[app.sel].dato : []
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
            Rectangle { width: parent.width; height: 1; color: "#33405f" }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: app.sel >= 0 ? app.cuerpos[app.sel].curio : ""
                color: "#ffe8a3"
                font.pixelSize: app.fs * 0.85
            }
        }
    }

    // --- Barra de planetas ---
    Flickable {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: app.fs * 0.8
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - app.fs * 2, filaPlanetas.width)
        height: filaPlanetas.height
        contentWidth: filaPlanetas.width
        clip: true
        Row {
            id: filaPlanetas
            spacing: app.fs * 0.4
            Repeater {
                model: app.cuerpos.length
                delegate: Chip {
                    fs: app.fs
                    texto: app.cuerpos[index].n
                    punto: app.cuerpos[index].col
                    conPunto: true
                    activo: app.sel === index
                    onClick: { app.recorrido = false; app.sel = index }
                }
            }
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: app.fs
        anchors.bottom: parent.bottom
        anchors.bottomMargin: app.fs * 4
        text: "Tamaños y distancias no están a escala"
        color: "#556080"
        font.pixelSize: app.fs * 0.6
    }

    // Botón tipo "chip" (recibe todo por propiedades)
    component Chip: Rectangle {
        id: ch
        property string texto: ""
        property color punto: "white"
        property bool conPunto: false
        property bool activo: false
        property real fs: 14
        signal click()
        width: filaChip.width + fs * 1.4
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

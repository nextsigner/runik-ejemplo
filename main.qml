import QtQuick
import QtQuick.Controls

// Laberinto Runik: juego sencillo de laberinto con joystick en pantalla.
// Comé todos los puntos y escapá de los enemigos.
// Las pastillas grandes los asustan por un rato y te los podés comer.

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 480
    height: Qt.platform.os === 'android' ? Screen.height : 860
    color: "#0b0e1a"
    title: "Laberinto Runik"

    // # pared · . punto · o pastilla · P jugador · G enemigos
    readonly property var mapa: [
        "###############",
        "#o....#.#....o#",
        "#.##.##.##.##.#",
        "#.............#",
        "#.##.#####.##.#",
        "#....#...#....#",
        "####.#.#.#.####",
        "#......G......#",
        "####.##.##.####",
        "#.##.......##.#",
        "#....#.#.#....#",
        "##.#.#.#.#.#.##",
        "#.............#",
        "#.##.##.##.##.#",
        "#o.....P.....o#",
        "###############"
    ]
    property int cols: 15
    property int rows: mapa.length
    property int fs: Math.max(14, width * 0.045)
    property real tile: Math.floor(Math.min((width - fs) / cols, (height * 0.6) / rows))

    property var grid: []
    property int puntos: 0
    property int record: 0
    property int vidas: 3
    property int nivel: 1
    property int restantes: 0
    property int miedo: 0
    property int ticks: 0
    property bool animar: true
    property string estado: "listo"   // listo · jugando · perdiste · ganaste

    // Jugador: posición, dirección actual y dirección pedida
    property int px: 0
    property int py: 0
    property int pdx: 0
    property int pdy: 0
    property int wdx: 0
    property int wdy: 0
    property int sx: 0
    property int sy: 0
    property int gsx: 0
    property int gsy: 0

    readonly property var colores: ["#ff4d6d", "#ff9f1c", "#c77dff"]
    readonly property var dirs: [[1, 0], [-1, 0], [0, 1], [0, -1]]

    ListModel { id: enemigos }

    function libre(x, y) {
        if (y < 0 || y >= rows || x < 0 || x >= cols) return false
        return grid[y][x] !== '#'
    }

    function nuevoJuego() {
        puntos = 0
        vidas = 3
        nivel = 1
        iniciarNivel()
    }

    function iniciarNivel() {
        let g = []
        restantes = 0
        for (let y = 0; y < rows; y++) {
            let fila = mapa[y].split('')
            for (let x = 0; x < cols; x++) {
                let c = fila[x]
                if (c === 'P') { sx = x; sy = y; fila[x] = ' ' }
                else if (c === 'G') { gsx = x; gsy = y; fila[x] = ' ' }
                else if (c === '.' || c === 'o') restantes++
            }
            g.push(fila)
        }
        grid = g
        reubicar()
        estado = "listo"
        tablero.requestPaint()
    }

    function reubicar() {
        animar = false
        px = sx; py = sy
        pdx = 0; pdy = 0; wdx = 0; wdy = 0
        miedo = 0
        enemigos.clear()
        for (let i = 0; i < 3; i++) {
            enemigos.append({ gx: gsx, gy: gsy, dx: 0, dy: 0, espera: i * 10 + 4, color: colores[i] })
        }
        animar = true
    }

    function paso() {
        if (estado !== "jugando") return
        ticks++

        // Jugador: gira si puede, si no sigue derecho
        if ((wdx !== 0 || wdy !== 0) && libre(px + wdx, py + wdy)) { pdx = wdx; pdy = wdy }
        if (libre(px + pdx, py + pdy)) { px += pdx; py += pdy }

        comer()
        if (estado !== "jugando") return
        if (choque()) return

        // Enemigos: más lentos que el jugador; asustados, todavía más
        let mover = miedo > 0 ? (ticks % 2 === 0) : (ticks % 4 !== 0 || nivel >= 4)
        if (mover) moverEnemigos()
        choque()

        if (miedo > 0) miedo--
    }

    function comer() {
        let c = grid[py][px]
        if (c === '.' || c === 'o') {
            grid[py][px] = ' '
            restantes--
            if (c === '.') {
                puntos += 10
            } else {
                puntos += 50
                miedo = Math.max(15, 50 - nivel * 5)
            }
            if (puntos > record) record = puntos
            tablero.requestPaint()
            if (restantes <= 0) estado = "ganaste"
        }
    }

    function moverEnemigos() {
        for (let i = 0; i < enemigos.count; i++) {
            let e = enemigos.get(i)
            if (e.espera > 0) { enemigos.setProperty(i, "espera", e.espera - 1); continue }

            let opciones = []
            for (let d of dirs) {
                if (!libre(e.gx + d[0], e.gy + d[1])) continue
                if (d[0] === -e.dx && d[1] === -e.dy && (e.dx !== 0 || e.dy !== 0)) continue
                opciones.push(d)
            }
            if (opciones.length === 0) opciones.push([-e.dx, -e.dy])

            let elegida = opciones[Math.floor(Math.random() * opciones.length)]
            let persigue = Math.random() < Math.min(0.9, 0.6 + nivel * 0.08)
            if (miedo > 0 || persigue) {
                let mejor = miedo > 0 ? -1 : 1e9
                for (let d of opciones) {
                    let dist = Math.abs(e.gx + d[0] - px) + Math.abs(e.gy + d[1] - py)
                    if ((miedo > 0 && dist > mejor) || (miedo === 0 && dist < mejor)) {
                        mejor = dist
                        elegida = d
                    }
                }
            }
            enemigos.setProperty(i, "dx", elegida[0])
            enemigos.setProperty(i, "dy", elegida[1])
            enemigos.setProperty(i, "gx", e.gx + elegida[0])
            enemigos.setProperty(i, "gy", e.gy + elegida[1])
        }
    }

    function choque() {
        for (let i = 0; i < enemigos.count; i++) {
            let e = enemigos.get(i)
            if (e.gx !== px || e.gy !== py) continue
            if (miedo > 0) {
                puntos += 200
                if (puntos > record) record = puntos
                enemigos.setProperty(i, "gx", gsx)
                enemigos.setProperty(i, "gy", gsy)
                enemigos.setProperty(i, "dx", 0)
                enemigos.setProperty(i, "dy", 0)
                enemigos.setProperty(i, "espera", 12)
            } else {
                vidas--
                estado = vidas <= 0 ? "perdiste" : "listo"
                if (vidas > 0) reubicar()
                return true
            }
        }
        return false
    }

    function pedirDireccion(dx, dy) {
        wdx = dx
        wdy = dy
        if (estado === "listo") estado = "jugando"
    }

    Timer {
        interval: Math.max(85, 170 - app.nivel * 12)
        running: app.estado === "jugando"
        repeat: true
        onTriggered: app.paso()
    }

    Component.onCompleted: nuevoJuego()

    // Teclado (para probar en la PC)
    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: (ev) => {
            if (ev.key === Qt.Key_Left) app.pedirDireccion(-1, 0)
            else if (ev.key === Qt.Key_Right) app.pedirDireccion(1, 0)
            else if (ev.key === Qt.Key_Up) app.pedirDireccion(0, -1)
            else if (ev.key === Qt.Key_Down) app.pedirDireccion(0, 1)
            else if (ev.key === Qt.Key_Escape) Qt.quit()
        }
    }

    // --- Marcador ---
    Item {
        id: hud
        width: parent.width
        height: app.fs * 3
        Text {
            text: "Puntos " + app.puntos + "\nRécord " + app.record
            color: "white"
            font.pixelSize: app.fs * 0.8
            anchors.left: parent.left
            anchors.leftMargin: app.fs * 0.6
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: "Nivel " + app.nivel + "\n" + "● ".repeat(Math.max(0, app.vidas))
            color: "#7CFF6B"
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: app.fs * 0.8
            anchors.centerIn: parent
        }
        Button {
            text: "Salir"
            font.pixelSize: app.fs * 0.7
            anchors.right: parent.right
            anchors.rightMargin: app.fs * 0.6
            anchors.verticalCenter: parent.verticalCenter
            onClicked: Qt.quit()
        }
    }

    // --- Laberinto ---
    Item {
        id: zona
        width: app.cols * app.tile
        height: app.rows * app.tile
        anchors.top: hud.bottom
        anchors.horizontalCenter: parent.horizontalCenter

        Canvas {
            id: tablero
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                let ctx = getContext("2d")
                let t = app.tile
                ctx.clearRect(0, 0, width, height)
                for (let y = 0; y < app.grid.length; y++) {
                    for (let x = 0; x < app.cols; x++) {
                        let c = app.grid[y][x]
                        if (c === '#') {
                            ctx.fillStyle = "#24368f"
                            ctx.fillRect(x * t + 1, y * t + 1, t - 2, t - 2)
                        } else if (c === '.' || c === 'o') {
                            ctx.fillStyle = c === '.' ? "#ffe8a3" : "#ffffff"
                            ctx.beginPath()
                            ctx.arc(x * t + t / 2, y * t + t / 2, c === '.' ? t * 0.1 : t * 0.27, 0, Math.PI * 2)
                            ctx.fill()
                        }
                    }
                }
            }
        }

        // Enemigos
        Repeater {
            model: enemigos
            delegate: Rectangle {
                id: ene
                property int egx: model.gx
                property int egy: model.gy
                width: app.tile * 0.86
                height: width
                radius: width * 0.35
                x: model.gx * app.tile + (app.tile - width) / 2
                y: model.gy * app.tile + (app.tile - height) / 2
                color: app.miedo > 0 ? ((app.miedo < 10 && app.miedo % 2 === 0) ? "white" : "#3b5bdb") : model.color
                Behavior on x { enabled: app.animar; NumberAnimation { duration: 120 } }
                Behavior on y { enabled: app.animar; NumberAnimation { duration: 120 } }
                Row {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -parent.height * 0.08
                    spacing: parent.width * 0.12
                    Repeater {
                        model: 2
                        Rectangle {
                            width: app.tile * 0.24; height: width; radius: width / 2
                            color: "white"
                            Rectangle {
                                width: parent.width * 0.5; height: width; radius: width / 2
                                color: "#111"
                                x: parent.width * 0.25 + px2 * parent.width * 0.2
                                y: parent.height * 0.25 + py2 * parent.height * 0.2
                                property int px2: Math.sign(app.px - ene.egx)
                                property int py2: Math.sign(app.py - ene.egy)
                            }
                        }
                    }
                }
            }
        }

        // Jugador
        Rectangle {
            id: jugador
            width: app.tile * 0.86
            height: width
            radius: width / 2
            color: "#7CFF6B"
            border.color: "#3fbf35"
            border.width: Math.max(1, app.tile * 0.06)
            x: app.px * app.tile + (app.tile - width) / 2
            y: app.py * app.tile + (app.tile - height) / 2
            Behavior on x { enabled: app.animar; NumberAnimation { duration: 110 } }
            Behavior on y { enabled: app.animar; NumberAnimation { duration: 110 } }
            Row {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: app.pdx * parent.width * 0.12
                anchors.verticalCenterOffset: app.pdy * parent.height * 0.12 - parent.height * 0.06
                spacing: parent.width * 0.16
                Repeater {
                    model: 2
                    Rectangle { width: app.tile * 0.14; height: width * 1.4; radius: width / 2; color: "#102010" }
                }
            }
        }

        // Mensajes
        Rectangle {
            anchors.fill: parent
            color: "#b0000000"
            visible: app.estado !== "jugando"
            Text {
                anchors.centerIn: parent
                width: parent.width * 0.9
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: "white"
                font.pixelSize: app.fs
                text: app.estado === "listo" ? "Mové el joystick\npara empezar"
                    : app.estado === "ganaste" ? "¡Nivel " + app.nivel + " superado!\nTocá para seguir"
                    : "¡Perdiste!\n" + app.puntos + " puntos\nTocá para reiniciar"
            }
            MouseArea {
                anchors.fill: parent
                enabled: app.estado !== "listo"
                onClicked: {
                    if (app.estado === "ganaste") { app.nivel++; app.iniciarNivel() }
                    else if (app.estado === "perdiste") app.nuevoJuego()
                }
            }
        }
    }

    // --- Joystick ---
    Item {
        id: joy
        width: Math.min(app.width * 0.5, (app.height - zona.y - zona.height) * 0.85)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: (zona.y + zona.height) / 2
        property real kx: 0
        property real ky: 0

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "#161c30"
            border.color: "#2f3a5c"
            border.width: 3
        }
        Repeater {
            model: [[0, -1], [0, 1], [-1, 0], [1, 0]]
            Text {
                text: "▲"
                rotation: modelData[0] === 1 ? 90 : modelData[0] === -1 ? -90 : modelData[1] === 1 ? 180 : 0
                color: "#3d4a72"
                font.pixelSize: joy.width * 0.1
                x: joy.width / 2 - width / 2 + modelData[0] * joy.width * 0.38
                y: joy.height / 2 - height / 2 + modelData[1] * joy.height * 0.38
            }
        }
        Rectangle {
            width: joy.width * 0.42
            height: width
            radius: width / 2
            color: ma.pressed ? "#7CFF6B" : "#4a5a8c"
            x: joy.width / 2 - width / 2 + joy.kx
            y: joy.height / 2 - height / 2 + joy.ky
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            function mover(m) {
                let dx = m.x - joy.width / 2
                let dy = m.y - joy.height / 2
                let r = joy.width * 0.3
                let d = Math.sqrt(dx * dx + dy * dy)
                if (d > r) { dx = dx * r / d; dy = dy * r / d }
                joy.kx = dx
                joy.ky = dy
                if (d < joy.width * 0.08) return
                if (Math.abs(dx) > Math.abs(dy)) app.pedirDireccion(dx > 0 ? 1 : -1, 0)
                else app.pedirDireccion(0, dy > 0 ? 1 : -1)
            }
            onPressed: (m) => mover(m)
            onPositionChanged: (m) => mover(m)
            onReleased: { joy.kx = 0; joy.ky = 0 }
        }
    }
}

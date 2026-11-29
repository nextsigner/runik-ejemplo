import QtQuick
import QtQuick.Controls
import QtCore
import swe 1.0

// App de ejemplo para Runik.
// Runik descarga el zip de la rama "main", entra en la carpeta <repo>-main
// y carga este main.qml con engine.load(). Por eso la raíz es un Window.

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 480
    height: Qt.platform.os === 'android' ? Screen.height : 860
    title: "Runik Ejemplo"
    color: "#141824"

    property int fs: Math.max(14, width * 0.04)
    property int gmt: -3   // Argentina
    property var signos: ["Aries", "Tauro", "Géminis", "Cáncer", "Leo", "Virgo",
                          "Libra", "Escorpio", "Sagitario", "Capricornio", "Acuario", "Piscis"]
    property var cuerpos: ["Sol", "Luna", "Mercurio", "Venus", "Marte",
                           "Júpiter", "Saturno", "Urano", "Neptuno", "Plutón"]

    // Se guarda entre ejecuciones
    Settings {
        id: cfg
        category: "runik-ejemplo"
        property int toques: 0
    }

    // Motor Swiss Ephemeris que trae Runik
    Swe { id: swe }

    ListModel { id: planetas }

    function calcularPlanetas() {
        planetas.clear()
        let d = new Date()
        for (let i = 0; i < cuerpos.length; i++) {
            // Orden real en el C++: (cuerpo, año, mes, día, hora, min, gmt, lon, lat, alt)
            let s = swe.getBodiePosJson(i, d.getFullYear(), d.getMonth() + 1, d.getDate(),
                                        d.getHours(), d.getMinutes(), app.gmt,
                                        -58.38, -34.60, 25)   // Buenos Aires
            let j = {}
            try { j = JSON.parse(s) } catch (e) { j = {} }
            if (j.is === undefined) {
                planetas.append({ nombre: cuerpos[i], pos: "sin datos", retro: false })
                continue
            }
            planetas.append({
                nombre: cuerpos[i],
                pos: j.rsgdeg + "° " + j.mdeg + "' " + signos[j.is],
                retro: j.isRetro
            })
        }
        lblAct.text = "Actualizado: " + Qt.formatTime(d, "hh:mm:ss")
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: reloj.text = Qt.formatDateTime(new Date(), "dd/MM/yyyy  hh:mm:ss")
    }

    Component.onCompleted: calcularPlanetas()

    Flickable {
        anchors.fill: parent
        contentHeight: col.height + app.fs * 2
        clip: true

        Column {
            id: col
            width: parent.width - app.fs * 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: app.fs
            spacing: app.fs * 0.8

            Text {
                text: "¡Hola desde Runik!"
                color: "white"
                font.pixelSize: app.fs * 1.6
                font.bold: true
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                id: reloj
                color: "#9fb3ff"
                font.pixelSize: app.fs
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: "Plataforma: " + Qt.platform.os + "  ·  " + app.width + "x" + app.height
                color: "#8890a0"
                font.pixelSize: app.fs * 0.75
                anchors.horizontalCenter: parent.horizontalCenter
            }

            // --- Contador que persiste ---
            Rectangle {
                width: parent.width
                height: app.fs * 5
                radius: app.fs * 0.6
                color: ma.pressed ? "#2f3a5c" : "#222a40"
                border.color: "#3d4a72"
                Column {
                    anchors.centerIn: parent
                    Text {
                        text: cfg.toques
                        color: "white"
                        font.pixelSize: app.fs * 2
                        font.bold: true
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Text {
                        text: "toques (se guardan al cerrar)"
                        color: "#8890a0"
                        font.pixelSize: app.fs * 0.7
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    onClicked: cfg.toques++
                    onPressAndHold: cfg.toques = 0
                }
            }

            // --- Planetas ahora (Swiss Ephemeris) ---
            Row {
                width: parent.width
                Text {
                    text: "Planetas ahora"
                    color: "white"
                    font.pixelSize: app.fs * 1.1
                    font.bold: true
                    width: parent.width - btn.width
                    anchors.verticalCenter: parent.verticalCenter
                }
                Button {
                    id: btn
                    text: "Recalcular"
                    font.pixelSize: app.fs * 0.8
                    onClicked: app.calcularPlanetas()
                }
            }

            Repeater {
                model: planetas
                delegate: Rectangle {
                    width: col.width
                    height: app.fs * 2.2
                    radius: app.fs * 0.3
                    color: index % 2 === 0 ? "#1b2133" : "#1f263a"
                    Text {
                        text: model.nombre
                        color: "white"
                        font.pixelSize: app.fs
                        anchors.left: parent.left
                        anchors.leftMargin: app.fs * 0.5
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: model.pos + (model.retro ? "  ℞" : "")
                        color: model.retro ? "#ff9f80" : "#cfd8ff"
                        font.pixelSize: app.fs
                        anchors.right: parent.right
                        anchors.rightMargin: app.fs * 0.5
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Text {
                id: lblAct
                color: "#8890a0"
                font.pixelSize: app.fs * 0.7
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Button {
                text: "Cerrar"
                font.pixelSize: app.fs
                anchors.horizontalCenter: parent.horizontalCenter
                onClicked: Qt.quit()
            }
        }
    }
}

import QtQuick

// Aviso para quien abra este repositorio en Runik mientras no hay una app de prueba
Window {
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 1280
    height: Qt.platform.os === 'android' ? Screen.height : 720
    color: "black"
    title: "runik-ejemplo"
    Text {
        anchors.centerIn: parent
        width: parent.width * 0.9
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        color: "white"
        font.bold: true
        font.pixelSize: Math.max(20, Math.min(parent.width, parent.height) * 0.06)
        text: "TV del mundo se mudó.\n\nAbrila en Runik con:\ngithub.com/nextsigner/runik-iptv"
    }
}

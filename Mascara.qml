import QtQuick
import QtQuick.Effects

// Recorta el visor en círculo. Va aparte: si Runik no trae QtQuick.Effects,
// el Loader falla y el visor queda rectangular, sin romper la app.

Item {
    id: m
    property Item fuente: null
    anchors.fill: parent

    MultiEffect {
        anchors.fill: parent
        source: m.fuente
        maskEnabled: true
        maskSource: forma
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Item {
        id: forma
        anchors.fill: parent
        layer.enabled: true
        visible: false
        Rectangle {
            anchors.fill: parent
            radius: Math.min(width, height) / 2
            color: "black"
        }
    }
}

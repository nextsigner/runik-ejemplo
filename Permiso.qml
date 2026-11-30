import QtQuick
import QtCore

// Pide el permiso de cámara de Android (Qt 6.5+).
// Va en un archivo aparte: si el módulo QtCore no está en Runik,
// Camara.qml sigue funcionando e intenta abrir la cámara igual.

Item {
    id: p
    // 0 = sin decidir, 1 = concedido, 2 = denegado
    property int estado: perm.status === Qt.PermissionStatus.Granted ? 1
                       : (perm.status === Qt.PermissionStatus.Denied ? 2 : 0)

    function pedir() { perm.request() }

    CameraPermission { id: perm }

    Component.onCompleted: {
        if (perm.status !== Qt.PermissionStatus.Granted) perm.request()
    }
}

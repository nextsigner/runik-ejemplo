import QtQuick
import QtMultimedia

// Reproductor de reserva, con Qt Multimedia, que ya viene en Runik. Tiene lo que usa Iptv.qml de
// "Reproductor" (runik-video-plugin), con los mismos nombres. No puede mandar user-agent ni referrer.
Item {
    id: m
    anchors.fill: parent
    property string fuente: ""
    property bool pausa: false
    property int volumen: 100
    property string ajuste: "entero"
    property string error: ""
    readonly property bool abierto: mp.hasVideo || mp.hasAudio
    readonly property bool cargando: fuente !== "" && (mp.mediaStatus === MediaPlayer.LoadingMedia || mp.mediaStatus === MediaPlayer.StalledMedia)
    readonly property bool reproduciendo: mp.playbackState === MediaPlayer.PlayingState
    signal listo()
    signal fin()
    signal fallo(string error)
    function poner(propiedad, valor) {}
    function obtener(propiedad) { return "" }

    onFuenteChanged: {
        error = ""
        mp.stop()
        mp.source = fuente
        if (fuente !== "") mp.play()
    }
    onPausaChanged: { if (fuente === "") return; if (pausa) mp.pause(); else mp.play() }
    MediaPlayer {
        id: mp
        videoOutput: salida
        audioOutput: AudioOutput { volume: Math.min(1, m.volumen / 100) }
        onMediaStatusChanged: {
            if (m.fuente === "") return
            if (mediaStatus === MediaPlayer.BufferedMedia || mediaStatus === MediaPlayer.LoadedMedia) m.listo()
            else if (mediaStatus === MediaPlayer.EndOfMedia) m.fin()
        }
        onErrorOccurred: (codigo, texto) => { if (m.fuente !== "") { m.error = texto; m.fallo(texto) } }
    }
    VideoOutput {
        id: salida
        anchors.fill: parent
        fillMode: m.ajuste === "llenar" ? VideoOutput.PreserveAspectCrop : m.ajuste === "estirar" ? VideoOutput.Stretch : VideoOutput.PreserveAspectFit
    }
}

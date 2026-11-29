import QtQuick
import QtQuick.Controls

// Test de IQ orientativo para Runik.
// 25 preguntas de razonamiento con tiempo límite. El resultado es una
// estimación de entretenimiento, no un test psicométrico validado.

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 480
    height: Qt.platform.os === 'android' ? Screen.height : 860
    color: "#10141f"
    title: "Test de IQ"

    // Texto 30 % más chico que en la trivia (antes: max(14, width * 0.042))
    property real fs: Math.max(10, width * 0.0294)
    property string pantalla: "inicio"   // inicio · pregunta · final
    property var orden: []
    property var opcionesOrden: []
    property var respuestas: []          // índice real elegido por pregunta (-1 = sin responder)
    property int actual: 0
    property int elegida: -1
    property int segundos: 0
    readonly property int tiempoTotal: 20 * 60

    // En cada pregunta, la opción 0 es la correcta (se mezclan al mostrarlas)
    readonly property var preguntas: [
        { t: "Series numéricas", p: "¿Qué número sigue?\n2, 4, 8, 16, …", o: ["32", "24", "30", "64"], e: "Cada número es el doble del anterior." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n3, 6, 11, 18, 27, …", o: ["38", "36", "35", "40"], e: "Las diferencias son 3, 5, 7, 9 y luego 11." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n1, 1, 2, 3, 5, 8, …", o: ["13", "12", "11", "15"], e: "Cada número es la suma de los dos anteriores." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n2, 6, 12, 20, 30, …", o: ["42", "40", "36", "44"], e: "Son 1×2, 2×3, 3×4, 4×5, 5×6 y luego 6×7." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n81, 27, 9, 3, …", o: ["1", "0", "2", "1/3"], e: "Cada número es el anterior dividido 3." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n7, 10, 8, 11, 9, 12, …", o: ["10", "13", "8", "11"], e: "Se alterna +3 y −2." },
        { t: "Series numéricas", p: "¿Qué número sigue?\n1, 4, 9, 16, 25, …", o: ["36", "30", "35", "49"], e: "Son los cuadrados: 1², 2², 3²… y luego 6²." },
        { t: "Series de letras", p: "¿Qué letra sigue?\nA, C, F, J, …", o: ["O", "N", "P", "M"], e: "Los saltos son de 2, 3, 4 y luego 5 letras." },
        { t: "Códigos", p: "Si CASA se escribe DBTB, ¿cómo se escribe SOL?", o: ["TPM", "RNK", "TPL", "SPM"], e: "Cada letra se reemplaza por la siguiente del abecedario." },
        { t: "Analogías", p: "Libro es a leer como tenedor es a…", o: ["Comer", "Cocinar", "Cuchillo", "Plato"], e: "Es la acción para la que se usa el objeto." },
        { t: "Analogías", p: "Médico es a hospital como maestro es a…", o: ["Escuela", "Alumno", "Libro", "Pizarrón"], e: "Es el lugar donde trabaja." },
        { t: "Analogías", p: "Ciego es a vista como sordo es a…", o: ["Oído", "Voz", "Ruido", "Oreja"], e: "Es el sentido que falta." },
        { t: "El que no encaja", p: "¿Cuál no pertenece al grupo?", o: ["Águila", "Perro", "Gato", "Caballo"], e: "Los otros tres son mamíferos." },
        { t: "El que no encaja", p: "¿Cuál no pertenece al grupo?\n2, 3, 5, 9, 11", o: ["9", "2", "5", "11"], e: "Los demás son números primos; 9 = 3 × 3." },
        { t: "Lógica", p: "Todos los Zups son Lars. Algunos Lars son Mips.\n¿Se puede asegurar que algunos Zups son Mips?", o: ["No, no se puede asegurar", "Sí, siempre", "Sí, todos los Zups son Mips", "Ningún Zup es Mip"], e: "Los Lars que son Mips podrían no ser Zups." },
        { t: "Lógica", p: "Ana es más alta que Beto. Beto es más alto que Carla.\n¿Quién es la persona más baja?", o: ["Carla", "Ana", "Beto", "No se puede saber"], e: "Ana > Beto > Carla." },
        { t: "Lógica", p: "El padre de María tiene cinco hijas: Lala, Lele, Lili, Lolo y…", o: ["María", "Lulu", "Lala", "No se puede saber"], e: "La quinta hija es la propia María." },
        { t: "Problemas", p: "Un ladrillo pesa 1 kg más medio ladrillo.\n¿Cuánto pesa el ladrillo?", o: ["2 kg", "1,5 kg", "1 kg", "3 kg"], e: "Si L = 1 + L/2, entonces L/2 = 1 y L = 2 kg." },
        { t: "Problemas", p: "5 máquinas hacen 5 piezas en 5 minutos.\n¿Cuánto tardan 100 máquinas en hacer 100 piezas?", o: ["5 minutos", "100 minutos", "20 minutos", "1 minuto"], e: "Cada máquina hace una pieza en 5 minutos." },
        { t: "Problemas", p: "Un bate y una pelota cuestan $1,10 en total. El bate cuesta $1 más que la pelota.\n¿Cuánto cuesta la pelota?", o: ["$0,05", "$0,10", "$0,15", "$0,01"], e: "Pelota = 0,05 y bate = 1,05; la suma da 1,10." },
        { t: "Problemas", p: "Unos nenúfares duplican su superficie cada día y cubren todo el lago en 48 días.\n¿En cuántos días cubren la mitad?", o: ["47", "24", "46", "36"], e: "Un día antes de cubrir todo, cubren la mitad." },
        { t: "Problemas", p: "Si hoy es miércoles, ¿qué día será dentro de 100 días?", o: ["Viernes", "Jueves", "Sábado", "Miércoles"], e: "100 = 14 semanas + 2 días: miércoles + 2 = viernes." },
        { t: "Espacial", p: "Un cubo pintado de rojo por fuera se corta en 27 cubitos iguales (3×3×3).\n¿Cuántos cubitos tienen exactamente 2 caras pintadas?", o: ["12", "8", "6", "24"], e: "Son los del medio de cada arista: 12 aristas × 1." },
        { t: "Espacial", p: "¿Qué ángulo forman las agujas de un reloj a las 3:00?", o: ["90°", "45°", "120°", "180°"], e: "Las agujas quedan en las 12 y en las 3: un cuarto de vuelta." },
        { t: "Verbal", p: "Si reordenás las letras de «AMRO», obtenés el nombre de…", o: ["Una ciudad", "Un animal", "Una fruta", "Un color"], e: "AMRO → ROMA." }
    ]

    property var q: pantalla === "pregunta" && orden.length > 0 ? preguntas[orden[actual]] : null
    property int correctas: {
        let c = 0
        for (let i = 0; i < respuestas.length; i++) if (respuestas[i] === 0) c++
        return c
    }
    property int respondidas: {
        let c = 0
        for (let i = 0; i < respuestas.length; i++) if (respuestas[i] >= 0) c++
        return c
    }
    // Estimación simple: 0 % → 70, 50 % → 100, 100 % → 130
    property int iq: Math.round(70 + (correctas / preguntas.length) * 60)

    function mezclar(a) {
        let b = a.slice()
        for (let i = b.length - 1; i > 0; i--) {
            let j = Math.floor(Math.random() * (i + 1))
            let tmp = b[i]; b[i] = b[j]; b[j] = tmp
        }
        return b
    }

    function empezar() {
        let idx = []
        let r = []
        for (let i = 0; i < preguntas.length; i++) { idx.push(i); r.push(-1) }
        orden = mezclar(idx)
        respuestas = r
        actual = 0
        segundos = tiempoTotal
        cargar()
        pantalla = "pregunta"
    }

    function cargar() {
        opcionesOrden = mezclar([0, 1, 2, 3])
        elegida = -1
        flick.contentY = 0
    }

    function elegir(i) {
        elegida = i
    }

    function avanzar(guardar) {
        let r = respuestas.slice()
        r[orden[actual]] = (guardar && elegida >= 0) ? opcionesOrden[elegida] : -1
        respuestas = r
        if (actual + 1 >= preguntas.length) { terminar(); return }
        actual++
        cargar()
    }

    function terminar() {
        pantalla = "final"
        flick.contentY = 0
    }

    function nivel(v) {
        if (v >= 130) return "Muy superior al promedio"
        if (v >= 115) return "Por encima del promedio"
        if (v >= 85) return "Dentro del promedio"
        return "Por debajo del promedio"
    }

    function reloj(s) {
        let m = Math.floor(s / 60)
        let ss = s % 60
        return m + ":" + (ss < 10 ? "0" : "") + ss
    }

    Timer {
        interval: 1000
        repeat: true
        running: app.pantalla === "pregunta"
        onTriggered: {
            app.segundos--
            if (app.segundos <= 0) app.terminar()
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.height + app.fs * 3
        clip: true

        Column {
            id: col
            width: parent.width - app.fs * 2.4
            x: app.fs * 1.2
            y: app.fs * 1.2
            spacing: app.fs * 0.9

            // ---------- Inicio ----------
            Column {
                width: parent.width
                spacing: app.fs * 1.1
                visible: app.pantalla === "inicio"
                Item { width: 1; height: app.fs * 3 }
                Text {
                    width: parent.width
                    text: "Test de IQ"
                    color: "white"
                    font.pixelSize: app.fs * 1.8
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    color: "#aab4cc"
                    font.pixelSize: app.fs
                    lineHeight: 1.2
                    text: app.preguntas.length + " preguntas de razonamiento: series, analogías, lógica, problemas y visión espacial.\n\n"
                          + "Tenés " + (app.tiempoTotal / 60) + " minutos. Podés saltear preguntas, pero cuentan como incorrectas.\n\n"
                          + "El resultado es una estimación orientativa y de entretenimiento: no reemplaza un test psicométrico hecho por un profesional."
                }
                Boton { texto: "Empezar"; fs: app.fs; onClick: app.empezar() }
                Boton { texto: "Salir"; fs: app.fs; secundario: true; onClick: Qt.quit() }
            }

            // ---------- Pregunta ----------
            Column {
                width: parent.width
                spacing: app.fs * 0.9
                visible: app.pantalla === "pregunta"

                Row {
                    width: parent.width
                    Text {
                        width: parent.width / 2
                        text: "Pregunta " + (app.actual + 1) + " de " + app.preguntas.length
                        color: "#aab4cc"
                        font.pixelSize: app.fs * 0.8
                    }
                    Text {
                        width: parent.width / 2
                        horizontalAlignment: Text.AlignRight
                        text: "⏱ " + app.reloj(app.segundos)
                        color: app.segundos < 60 ? "#ff4d6d" : "#7CFF6B"
                        font.pixelSize: app.fs * 0.8
                        font.bold: true
                    }
                }
                Rectangle {
                    width: parent.width
                    height: app.fs * 0.35
                    radius: height / 2
                    color: "#222a40"
                    Rectangle {
                        width: parent.width * app.actual / app.preguntas.length
                        height: parent.height
                        radius: height / 2
                        color: "#9b5cff"
                    }
                }
                Text {
                    text: app.q ? app.q.t.toUpperCase() : ""
                    color: "#c49bff"
                    font.pixelSize: app.fs * 0.75
                    font.bold: true
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: app.q ? app.q.p : ""
                    color: "white"
                    font.pixelSize: app.fs * 1.15
                    font.bold: true
                    lineHeight: 1.2
                }

                Repeater {
                    model: 4
                    delegate: Rectangle {
                        id: op
                        property int idxReal: app.opcionesOrden.length === 4 ? app.opcionesOrden[index] : 0
                        property bool marcada: app.elegida === index
                        width: col.width
                        height: txtOp.implicitHeight + app.fs * 1.8
                        radius: app.fs * 0.6
                        color: marcada ? "#3a2a66" : (maOp.pressed ? "#2a3150" : "#1c2338")
                        border.color: marcada ? "#9b5cff" : "#2f3a5c"
                        border.width: 2
                        Text {
                            id: txtOp
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: app.fs * 0.9
                            anchors.verticalCenter: parent.verticalCenter
                            wrapMode: Text.WordWrap
                            color: "white"
                            font.pixelSize: app.fs
                            text: app.q ? app.q.o[op.idxReal] : ""
                        }
                        MouseArea {
                            id: maOp
                            anchors.fill: parent
                            onClicked: app.elegir(index)
                        }
                    }
                }

                Item { width: 1; height: app.fs * 0.4 }
                Boton {
                    fs: app.fs
                    texto: app.actual + 1 >= app.preguntas.length ? "Terminar" : "Siguiente"
                    enabled: app.elegida >= 0
                    opacity: enabled ? 1 : 0.4
                    onClick: app.avanzar(true)
                }
                Boton {
                    fs: app.fs
                    secundario: true
                    texto: "Saltear"
                    onClick: app.avanzar(false)
                }
            }

            // ---------- Final ----------
            Column {
                width: parent.width
                spacing: app.fs * 0.9
                visible: app.pantalla === "final"
                Item { width: 1; height: app.fs * 1.5 }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "IQ estimado"
                    color: "#aab4cc"
                    font.pixelSize: app.fs * 1.1
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: app.iq
                    color: "#c49bff"
                    font.pixelSize: app.fs * 3
                    font.bold: true
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "white"
                    font.pixelSize: app.fs * 1.25
                    font.bold: true
                    text: app.nivel(app.iq)
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#aab4cc"
                    font.pixelSize: app.fs
                    lineHeight: 1.2
                    text: app.correctas + " correctas de " + app.preguntas.length
                          + " · " + (app.preguntas.length - app.respondidas) + " sin responder"
                          + " · tiempo usado " + app.reloj(app.tiempoTotal - Math.max(0, app.segundos))
                          + "\n\nEstimación orientativa: no es un test psicométrico validado."
                }
                Text {
                    text: "Revisión"
                    color: "#c49bff"
                    font.pixelSize: app.fs * 1.1
                    font.bold: true
                }
                Repeater {
                    model: app.pantalla === "final" ? app.preguntas.length : 0
                    delegate: Rectangle {
                        property bool bien: app.respuestas[index] === 0
                        width: col.width
                        height: txtR.implicitHeight + app.fs * 1.2
                        radius: app.fs * 0.5
                        color: "#1c2338"
                        border.color: bien ? "#2e7d3e" : "#7d2e3a"
                        border.width: 2
                        Text {
                            id: txtR
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: app.fs * 0.8
                            anchors.verticalCenter: parent.verticalCenter
                            wrapMode: Text.WordWrap
                            color: "#d6ddf0"
                            font.pixelSize: app.fs * 0.85
                            textFormat: Text.StyledText
                            text: (parent.bien ? "✔ " : "✘ ") + "<b>" + app.preguntas[index].p.replace(/\n/g, " ") + "</b><br>"
                                  + "Respuesta: " + app.preguntas[index].o[0] + ". " + app.preguntas[index].e
                        }
                    }
                }
                Boton { texto: "Volver a empezar"; fs: app.fs; onClick: app.empezar() }
                Boton { texto: "Salir"; fs: app.fs; secundario: true; onClick: Qt.quit() }
            }
        }
    }

    // Botón reutilizable (recibe todo por propiedades)
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property bool secundario: false
        property real fs: 12
        signal click()
        width: parent ? parent.width : 200
        height: fs * 3
        radius: fs * 0.7
        color: secundario ? (mab.pressed ? "#2a3150" : "#1c2338") : (mab.pressed ? "#7a44d6" : "#9b5cff")
        Text {
            anchors.centerIn: parent
            text: b.texto
            color: "white"
            font.pixelSize: b.fs * 1.05
            font.bold: true
        }
        MouseArea {
            id: mab
            anchors.fill: parent
            enabled: b.enabled
            onClicked: b.click()
        }
    }
}

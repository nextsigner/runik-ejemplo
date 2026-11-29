import QtQuick
import QtQuick.Controls

// Trivia EA888 Gen2: evaluación para mecánicos que se van a especializar
// en motores VW/Audi EA888 de segunda generación (1.8 / 2.0 TSI).

Window {
    id: app
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 480
    height: Qt.platform.os === 'android' ? Screen.height : 860
    color: "#10141f"
    title: "Trivia EA888 Gen2"

    property int fs: Math.max(14, width * 0.042)
    property string pantalla: "inicio"   // inicio · pregunta · final
    property var orden: []
    property var opcionesOrden: []
    property int actual: 0
    property int correctas: 0
    property int elegida: -1
    property var falladas: []

    // En cada pregunta, la opción 0 es la correcta (se mezclan al mostrarlas)
    readonly property var preguntas: [
        { t: "Identificación", p: "¿Cuál de estos códigos de motor corresponde a un EA888 de 2.ª generación?",
          o: ["CCZA", "CCTA", "CJXA", "BWA"],
          e: "CCZA (2.0 TSI) es Gen2, igual que CDAA (1.8 TSI) y CAEB (Audi). CCTA es Gen1, CJXA es Gen3 y BWA es el EA113." },
        { t: "Construcción", p: "¿De qué material es el bloque del EA888 Gen2?",
          o: ["Hierro fundido gris, de pared delgada", "Aluminio con camisas de acero", "Aluminio sin camisas (Alusil)", "Magnesio"],
          e: "El bloque es de hierro fundido gris de pared delgada; la culata es de aluminio." },
        { t: "Distribución", p: "En un EA888 Gen2 de VW (por ejemplo CCZ), ¿qué árbol de levas tiene variador de fase?",
          o: ["Solo el de admisión", "Solo el de escape", "Ambos", "Ninguno"],
          e: "Gen2 tiene variador solo en admisión. Algunos Audi suman AVS (alzada variable) en escape, que no es un variador de fase. La Gen3 varía ambos." },
        { t: "Distribución", p: "¿Cuántas cadenas tiene el conjunto de distribución del EA888?",
          o: ["Tres: distribución, ejes de balance y bomba de aceite", "Una sola cadena", "Dos: distribución y bomba de agua", "Ninguna, usa correa dentada"],
          e: "Son tres cadenas: la de distribución (árboles de levas), la de los ejes de balance y la de la bomba de aceite." },
        { t: "Construcción", p: "¿Cómo funcionan los ejes de balance del EA888?",
          o: ["Son dos, giran al doble de vueltas que el cigüeñal y en sentidos opuestos", "Es uno solo, a la misma velocidad del cigüeñal", "Son dos, a la mitad de vueltas del cigüeñal", "No tiene ejes de balance"],
          e: "Dos ejes contrarrotantes al doble de rpm del cigüeñal cancelan las vibraciones de segundo orden del 4 cilindros en línea." },
        { t: "Fallas típicas", p: "¿Cuál es la falla conocida del tensor de cadena original en los primeros Gen1/Gen2?",
          o: ["Pierde la retención y deja saltar la cadena, sobre todo al arrancar tras estar parado", "Se tapa el filtro de aceite del tensor", "Se rompe la guía de plástico del cárter", "Pierde el resorte de la bomba de agua"],
          e: "El tensor original podía retraerse sin presión de aceite y la cadena saltaba dientes. Se reemplaza por el tensor revisado (con traba) y se revisa el estiramiento de la cadena." },
        { t: "Fallas típicas", p: "Si la cadena de distribución salta varios dientes, ¿qué es lo más probable?",
          o: ["Contacto entre válvulas y pistones: es un motor de interferencia", "Solo una pérdida de potencia, sin daño", "El motor no arranca pero no hay daño interno", "Se activa el modo de emergencia y se corrige solo"],
          e: "El EA888 es de interferencia: un salto de cadena suele doblar válvulas y puede dañar pistones." },
        { t: "Diagnóstico", p: "¿Qué código de falla suele aparecer con la cadena de distribución estirada?",
          o: ["P0016 (correlación cigüeñal / árbol de levas)", "P0420 (eficiencia del catalizador)", "P0101 (caudalímetro)", "P0700 (transmisión)"],
          e: "P0016 indica que la posición del árbol de levas no se corresponde con la del cigüeñal, típico de cadena estirada o salto de diente." },
        { t: "Fallas típicas", p: "¿Cuál es la causa principal del consumo excesivo de aceite en el EA888 Gen2?",
          o: ["Aros de control de aceite con orificios de drenaje que se tapan con carbonilla", "Retenes del turbo dañados de fábrica", "Juntas de tapa de válvulas", "Bomba de aceite con exceso de presión"],
          e: "El diseño original de pistón y aros acumulaba carbonilla en los drenajes del aro de aceite. La solución de fábrica fue cambiar a pistones y aros revisados." },
        { t: "Fallas típicas", p: "¿Qué síntomas suele dar la falla de la válvula PCV / separador de aceite (en la tapa de válvulas)?",
          o: ["Silbido, ralentí inestable, mezcla pobre (P0171) y succión fuerte al sacar la tapa de aceite", "Humo negro y olor a nafta", "Ruido metálico en la distribución", "Sobrecalentamiento del motor"],
          e: "La membrana rota genera una entrada de aire no medida: mezcla pobre, ralentí irregular, silbido y vacío excesivo en el cárter." },
        { t: "Inyección", p: "¿Por qué el EA888 Gen2 acumula carbonilla en las válvulas de admisión?",
          o: ["Porque es de inyección directa: el combustible no lava las válvulas", "Por usar nafta de bajo octanaje", "Porque el turbo empuja aceite a la admisión siempre", "Por falla del termostato"],
          e: "Con inyección directa, los vapores del PCV y la EGR interna se depositan en las válvulas sin que el combustible los limpie." },
        { t: "Mantenimiento", p: "¿Cuál es el método más usado para limpiar la carbonilla de las válvulas de admisión?",
          o: ["Granallado con cáscara de nuez, con el múltiple de admisión desmontado", "Aditivo en el tanque de combustible", "Cambio de bujías", "Lavado del circuito de refrigeración"],
          e: "Los aditivos en el combustible no llegan a las válvulas en un motor de inyección directa. Se hace limpieza mecánica, por ejemplo con cáscara de nuez." },
        { t: "Inyección", p: "Al desmontar un inyector del EA888 Gen2, ¿qué hay que hacer siempre?",
          o: ["Reemplazar el anillo de teflón de la punta, con la herramienta especial de montaje", "Engrasar la punta con grasa de litio", "Reutilizar el anillo si no está roto", "Sellar con silicona"],
          e: "El anillo de PTFE de la cámara de combustión es de un solo uso y se calibra con herramienta especial para que no haya fugas de compresión." },
        { t: "Inyección", p: "¿Cuál es aproximadamente la presión máxima de la bomba de alta en el EA888 Gen2?",
          o: ["Alrededor de 150 bar", "Alrededor de 5 bar", "Alrededor de 50 bar", "Más de 1000 bar"],
          e: "El circuito de alta de la Gen2 trabaja hasta unos 150 bar. El de baja (bomba del tanque) anda en unos pocos bar." },
        { t: "Sobrealimentación", p: "En el 2.0 TSI CCZ, ¿qué turbo lleva y cómo está montado?",
          o: ["Un K03 integrado al múltiple de escape", "Un twin-scroll integrado en la culata", "Dos turbos en paralelo", "Un compresor volumétrico"],
          e: "El CCZ usa un K03 integrado al múltiple. El múltiple de escape integrado en la culata llegó con la Gen3." },
        { t: "Sobrealimentación", p: "Si se rompe la membrana de la válvula de descarga del turbo (N249 / diverter), ¿qué pasa?",
          o: ["Pérdida de presión de turbo, poca potencia y código de presión baja (P0299)", "El motor se pasa de vueltas", "Exceso de presión de turbo", "Falla de encendido en un cilindro"],
          e: "La válvula queda abierta y recircula el aire comprimido: no se alcanza la presión de turbo pedida." },
        { t: "Armado", p: "Al cambiar la junta de culata, ¿qué se hace con los tornillos de culata?",
          o: ["Se reemplazan siempre: son de estiramiento (torque más ángulo)", "Se reutilizan si las roscas están bien", "Se reutilizan con traba química", "Se ajustan solo con torque, sin ángulo"],
          e: "Son tornillos de estiramiento: después de usarse quedan deformados y se reemplazan por nuevos, ajustando con torque más ángulo." },
        { t: "Armado", p: "El tornillo central (válvula de control) del variador de admisión del EA888, ¿qué rosca tiene?",
          o: ["Rosca izquierda", "Rosca derecha común", "No tiene rosca: es a presión", "Rosca derecha con traba química"],
          e: "Es de rosca izquierda: si se afloja al revés se puede dañar. Usá la herramienta especial y el torque del manual." },
        { t: "Generaciones", p: "¿Cuál de estas características es de la Gen3 y NO de la Gen2?",
          o: ["Múltiple de escape integrado en la culata", "Inyección directa", "Ejes de balance", "Turbo"],
          e: "Inyección directa, ejes de balance y turbo ya estaban en la Gen2. El múltiple integrado en la culata es de la Gen3." },
        { t: "Mantenimiento", p: "¿Qué norma de aceite VW corresponde al EA888 Gen2 nafta?",
          o: ["VW 502 00 (o 504 00 en plan long-life)", "VW 505 01", "VW 507 00 solamente", "VW 508 00"],
          e: "502 00 es la norma para nafteros con intervalo fijo (504 00 para long-life). 505 01 era para diésel PD y 508 00 es para motores más nuevos de baja viscosidad." },
        { t: "Diagnóstico", p: "¿Cuál es el orden de encendido del EA888?",
          o: ["1-3-4-2", "1-2-3-4", "1-4-3-2", "1-2-4-3"],
          e: "Como la mayoría de los 4 cilindros en línea, el orden es 1-3-4-2." },
        { t: "Diagnóstico", p: "Hay una falla de encendido en el cilindro 2 (P0302). ¿Cuál es la primera prueba más eficiente?",
          o: ["Intercambiar la bobina del cilindro 2 con otro cilindro y ver si la falla se traslada", "Cambiar las 4 bobinas y las bujías", "Bajar la culata", "Cambiar el inyector del cilindro 2"],
          e: "Si la falla se mueve con la bobina, la bobina es la culpable. Si no se mueve, seguí con la bujía, el inyector y la compresión." }
    ]

    property var q: pantalla === "pregunta" && orden.length > 0 ? preguntas[orden[actual]] : null
    property int porcentaje: Math.round(correctas * 100 / preguntas.length)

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
        for (let i = 0; i < preguntas.length; i++) idx.push(i)
        orden = mezclar(idx)
        actual = 0
        correctas = 0
        falladas = []
        cargar()
        pantalla = "pregunta"
    }

    function cargar() {
        elegida = -1
        opcionesOrden = mezclar([0, 1, 2, 3])
        flick.contentY = 0
    }

    function responder(i) {
        if (elegida >= 0) return
        elegida = i
        if (opcionesOrden[i] === 0) {
            correctas++
        } else {
            let f = falladas.slice()
            f.push(orden[actual])
            falladas = f
        }
    }

    function siguiente() {
        if (actual + 1 >= preguntas.length) {
            pantalla = "final"
            flick.contentY = 0
            return
        }
        actual++
        cargar()
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.height + app.fs * 3
        clip: true

        Column {
            id: col
            width: parent.width - app.fs * 2
            x: app.fs
            y: app.fs
            spacing: app.fs * 0.8

            // ---------- Inicio ----------
            Column {
                width: parent.width
                spacing: app.fs
                visible: app.pantalla === "inicio"
                Item { width: 1; height: app.fs * 2 }
                Text {
                    width: parent.width
                    text: "Trivia EA888 Gen2"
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
                    text: "Evaluación para mecánicos que se van a especializar en motores 1.8 y 2.0 TSI EA888 de segunda generación.\n\n"
                          + app.preguntas.length + " preguntas de opción múltiple sobre construcción, distribución, inyección, turbo, fallas típicas y diagnóstico.\n\nPara aprobar: 70 % o más."
                }
                Boton { texto: "Empezar"; fs: app.fs; onClick: app.empezar() }
                Boton { texto: "Salir"; fs: app.fs; secundario: true; onClick: Qt.quit() }
            }

            // ---------- Pregunta ----------
            Column {
                width: parent.width
                spacing: app.fs * 0.8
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
                        text: "Correctas: " + app.correctas
                        color: "#7CFF6B"
                        font.pixelSize: app.fs * 0.8
                    }
                }
                Rectangle {
                    width: parent.width
                    height: app.fs * 0.3
                    radius: height / 2
                    color: "#222a40"
                    Rectangle {
                        width: parent.width * (app.actual + (app.elegida >= 0 ? 1 : 0)) / app.preguntas.length
                        height: parent.height
                        radius: height / 2
                        color: "#4c7dff"
                    }
                }
                Text {
                    text: app.q ? app.q.t.toUpperCase() : ""
                    color: "#ff9f1c"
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
                }

                Repeater {
                    model: 4
                    delegate: Rectangle {
                        id: op
                        property int idxReal: app.opcionesOrden.length === 4 ? app.opcionesOrden[index] : 0
                        property bool esCorrecta: idxReal === 0
                        property bool marcada: app.elegida === index
                        width: col.width
                        height: txtOp.implicitHeight + app.fs * 1.4
                        radius: app.fs * 0.5
                        color: app.elegida < 0 ? (maOp.pressed ? "#2f3a5c" : "#1c2338")
                             : esCorrecta ? "#1f5f2e"
                             : marcada ? "#6b1f2a" : "#1c2338"
                        border.color: app.elegida >= 0 && esCorrecta ? "#7CFF6B" : "#2f3a5c"
                        border.width: 2
                        Text {
                            id: txtOp
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: app.fs * 0.7
                            anchors.verticalCenter: parent.verticalCenter
                            wrapMode: Text.WordWrap
                            color: "white"
                            font.pixelSize: app.fs
                            text: (app.q ? app.q.o[op.idxReal] : "")
                                  + (app.elegida >= 0 && op.esCorrecta ? "  ✔" : "")
                                  + (app.elegida >= 0 && op.marcada && !op.esCorrecta ? "  ✘" : "")
                        }
                        MouseArea {
                            id: maOp
                            anchors.fill: parent
                            onClicked: app.responder(index)
                        }
                    }
                }

                Rectangle {
                    visible: app.elegida >= 0
                    width: parent.width
                    height: txtExp.implicitHeight + app.fs * 1.4
                    radius: app.fs * 0.5
                    color: "#161c2c"
                    border.color: "#3d4a72"
                    Text {
                        id: txtExp
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: app.fs * 0.7
                        anchors.verticalCenter: parent.verticalCenter
                        wrapMode: Text.WordWrap
                        color: "#d6ddf0"
                        font.pixelSize: app.fs * 0.9
                        text: app.elegida < 0 || !app.q ? ""
                              : ((app.opcionesOrden[app.elegida] === 0 ? "¡Correcto! " : "Incorrecto. ") + app.q.e)
                    }
                }
                Boton {
                    visible: app.elegida >= 0
                    fs: app.fs
                    texto: app.actual + 1 >= app.preguntas.length ? "Ver resultado" : "Siguiente"
                    onClick: app.siguiente()
                }
            }

            // ---------- Final ----------
            Column {
                width: parent.width
                spacing: app.fs * 0.8
                visible: app.pantalla === "final"
                Item { width: 1; height: app.fs }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: app.porcentaje + " %"
                    color: app.porcentaje >= 70 ? "#7CFF6B" : "#ff4d6d"
                    font.pixelSize: app.fs * 3
                    font.bold: true
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "white"
                    font.pixelSize: app.fs * 1.1
                    text: app.correctas + " de " + app.preguntas.length + " correctas\n"
                          + (app.porcentaje >= 90 ? "Excelente: listo para especializarse en EA888 Gen2."
                           : app.porcentaje >= 70 ? "Aprobado: conviene repasar los temas que falló."
                           : "No aprobado: necesita capacitación antes de especializarse.")
                }
                Text {
                    visible: app.falladas.length > 0
                    text: "Temas para repasar"
                    color: "#ff9f1c"
                    font.pixelSize: app.fs
                    font.bold: true
                }
                Repeater {
                    model: app.pantalla === "final" ? app.falladas : []
                    delegate: Rectangle {
                        width: col.width
                        height: txtF.implicitHeight + app.fs
                        radius: app.fs * 0.4
                        color: "#1c2338"
                        Text {
                            id: txtF
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: app.fs * 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            wrapMode: Text.WordWrap
                            color: "#d6ddf0"
                            font.pixelSize: app.fs * 0.85
                            textFormat: Text.StyledText
                            text: "<b>" + app.preguntas[modelData].p + "</b><br>Respuesta: " + app.preguntas[modelData].o[0]
                        }
                    }
                }
                Boton { texto: "Volver a empezar"; fs: app.fs; onClick: app.empezar() }
                Boton { texto: "Salir"; fs: app.fs; secundario: true; onClick: Qt.quit() }
            }
        }
    }

    // Botón reutilizable (no usa ids de afuera: recibe todo por propiedades)
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property bool secundario: false
        property real fs: 16
        signal click()
        width: parent ? parent.width : 200
        height: fs * 3
        radius: fs * 0.6
        color: secundario ? (mab.pressed ? "#2a3150" : "#1c2338") : (mab.pressed ? "#3a64d6" : "#4c7dff")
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
            onClicked: b.click()
        }
    }
}

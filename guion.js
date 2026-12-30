// El guion del video de una técnica (Ctrl+G), paso por paso. No usa QML: "o" es quien hace las cosas (Grabador.qml, o la prueba
// pruebas/guion.js). Cada cosa que termina avisa con hecho(): la voz, el movimiento o un tiempo.
//
//   placas de presentación (5, 5 y 7 s) -> 2 s quieto -> presentación -> kuzushi -> tsukuri -> kake -> "ahora en cámara lenta" -> entera, lenta y girando -> 3 s -> cierre (7 s)

var PLACAS = [5000, 5000, 7000]      // milisegundos
var ANTES = 2000
var DESPUES = 3000
var CIERRE = 7000
var LENTA = 0.25         // la misma cámara lenta de Escena.qml
var GIRO_MAXIMO = 18     // grados por segundo

// Las placas, letras blancas sobre negro: [texto, tamaño] por renglón. La 3 es el cierre, que además lleva un pie.
function placas(tec, id) {
    var cinturon = ""
    for (var i = 0; i < tec.CINTURONES.length; i++) if (tec.lista(i).indexOf(id) >= 0) cinturon = tec.CINTURONES[i].nombre.toLowerCase()
    return [
        { renglones: [["Ricardo Martín Pizarro", 2.2], ["Presenta", 1.5]], pie: "" },
        { renglones: [["Técnica de Judo", 2.4]], pie: "" },
        { renglones: [["Cinturón " + cinturon, 1.8], [tec.T[id][0], 2.6], [tec.T[id][1], 1.4]], pie: "" },
        { renglones: [["Creado en Runik", 2.4], ["Una aplicación desarrollada por Ricardo Martín Pizarro", 1.4]], pie: "Buenos Aires Argentina 2027" }
    ]
}
// Lo que se dice, en orden: 0 presentación, 1 a 3 las fases, 4 el aviso
function textos(tec, id) {
    return [tec.dicho(id, -1), tec.dicho(id, 0), tec.dicho(id, 1), tec.dicho(id, 2),
            tec.paraVoz("Ahora, " + tec.T[id][0] + ", completa y en cámara lenta.")]
}
// Una vuelta entera mientras dura la muestra lenta; si es corta, lo que entre sin marear
function giroPorSegundo(dura) { return Math.min(GIRO_MAXIMO, 360 / Math.max(1, dura / LENTA)) }

function crear(o) {
    var paso = "", voz = false, mov = false
    function ir(p) {
        paso = p
        voz = false
        mov = false
        if (p === "placa0" || p === "placa1" || p === "placa2") { var n = +p.charAt(5); o.placa(n); o.esperar(PLACAS[n]) }
        else if (p === "antes") { o.placa(-1); o.fase(0, true); o.esperar(ANTES) }
        else if (p === "presenta") { mov = true; o.fase(0, false); o.decir(0) }
        else if (p === "fase0" || p === "fase1" || p === "fase2") { var f = +p.charAt(4); o.fase(f, false); o.decir(f + 1) }
        else if (p === "aviso") { mov = true; o.entera(true); o.decir(4) }
        else if (p === "lenta") { voz = true; o.entera(false) }
        else if (p === "despues") o.esperar(DESPUES)
        else if (p === "cierre") { o.placa(3); o.esperar(CIERRE) }
        else if (p === "fin") o.terminar()
    }
    var SIGUE = { placa0: "placa1", placa1: "placa2", placa2: "antes", antes: "presenta", presenta: "fase0", fase0: "fase1", fase1: "fase2", fase2: "aviso", aviso: "lenta", lenta: "despues", despues: "cierre", cierre: "fin" }
    return {
        paso: function () { return paso },
        empezar: function () { ir("placa0") },
        parar: function () { paso = "" },
        // que: "tiempo", "voz" o "movimiento" (la técnica llegó al final). Una fase pasa a la otra cuando terminaron las dos
        // cosas, para no cortar el movimiento por la mitad.
        hecho: function (que) {
            if (!SIGUE[paso]) return
            if (paso.indexOf("placa") === 0 || paso === "antes" || paso === "despues" || paso === "cierre") { if (que === "tiempo") ir(SIGUE[paso]); return }
            if (que === "voz") {
                voz = true
                if (o.alFinal()) mov = true      // justo está quieta en la última pose
            }
            // un movimiento que termina antes que la voz no cuenta: se repite, y vale el que termine después
            if (que === "movimiento") mov = voz || mov
            if (voz && mov) ir(SIGUE[paso])
        }
    }
}

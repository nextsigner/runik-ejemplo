// Pasa el guion del video (Ctrl+G) de las 91 técnicas con un reloj de mentira y comprueba el orden y los tiempos.
//   node pruebas/guion.js [id]      con un id, muestra el video paso por paso
const fs = require("fs"), path = require("path"), vm = require("vm")
const lee = f => { const c = vm.createContext({}); vm.runInContext(fs.readFileSync(path.join(__dirname, "..", f), "utf8").replace(/^\.(pragma|import).*$/gm, ""), c); return c }
const E = lee("esqueleto.js"), M = lee("movimientos.js"), T = lee("tecnicas.js"), G = lee("guion.js")
M.ajustes = lee("ajustes.js").A

let total = 0, peor = 0, ids = process.argv[2] ? [process.argv[2]] : Object.keys(T.T)
for (const id of ids) {
    const textos = G.textos(T, id), carteles = G.placas(T, id), F = M.fases3D(id), dura = F.map(f => E.rodar(f.c).dura), larga = E.rodar(E.unir(F).F).dura
    let t = 0, peli = { quieta: true }, voz = null, tiempo = null, fin = false, log = [], giro = 0, dicho = 0
    const anotar = x => log.push([t.toFixed(1), x])
    const e = {
        fase: (f, quieta) => { peli = { dura: dura[f], r: 0, quieta, v: 1, repite: true }; anotar("fase " + f + (quieta ? " quieta" : "")) },
        entera: quieta => { peli = { dura: larga, r: 0, quieta, v: 0.25, repite: false }; anotar("entera" + (quieta ? " quieta" : " lenta y girando")) },
        decir: i => { if (i !== dicho) throw id + ": se saltea una frase"; dicho++; voz = { i, hasta: t + textos[i].length / 14 }; anotar("dice: " + textos[i].slice(0, 60)) },
        esperar: ms => { tiempo = t + ms / 1000; anotar("espera " + ms) },
        alFinal: () => !peli.quieta && peli.r >= peli.dura + 0.5 * peli.v,
        placa: n => { if (n >= 0) anotar("placa: " + carteles[n].renglones.map(x => x[0]).concat(carteles[n].pie).join(" / ")) },
        terminar: () => { fin = true; anotar("fin") }
    }
    const g = G.crear(e)
    g.empezar()
    for (; !fin; t += 1 / 60) {
        if (t > 400) throw id + ": no termina"
        if (tiempo !== null && t >= tiempo) { tiempo = null; g.hecho("tiempo") }
        if (voz && t >= voz.hasta) { voz = null; g.hecho("voz") }
        if (!peli.quieta) {
            const a = peli.r, h = peli.dura + 0.5 * peli.v
            peli.r += peli.v / 60
            if (peli.v < 1) giro += G.giroPorSegundo(peli.dura) / 60 * (a < h ? 1 : 0)
            if (peli.repite && peli.r > peli.dura + 1.2 * peli.v) peli.r = 0
            else if (a < h && peli.r >= h) g.hecho("movimiento")
        }
    }
    if (dicho !== 5) throw id + ": faltan frases"
    if (!/^Cinturón \S+$/.test(carteles[2].renglones[0][0])) throw id + ": sin cinturón"
    if (giro > 375) throw id + ": gira de más"
    if (textos.some(x => /undefined|null/.test(x))) throw id + ": texto roto"
    total += t; peor = Math.max(peor, t)
    if (process.argv[2]) log.forEach(l => console.log(l.join("  "))), console.log("giro " + giro.toFixed(0) + "°")
}
console.log(ids.length + " videos: de " + (total / ids.length).toFixed(0) + " s promedio, el más largo de " + peor.toFixed(0) + " s")

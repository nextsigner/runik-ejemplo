// Corrige los movimientos para que los cuerpos no se atraviesen y guarda las correcciones en ajustes.js.
// Correrlo después de tocar movimientos.js, y después herramientas/flechas.js:
//   node herramientas/ajustar.js            las 91, en todos los núcleos (tarda unos minutos)
//   node herramientas/ajustar.js ogoshi     solo esas; las demás quedan como estaban
// Para cada tramo entre dos poses, 12 veces por segundo, mueve de a poco la cadera, la espalda, los codos, las rodillas, las manos y
// los pies de los dos, y se queda con lo que baja el choque sin soltar los agarres ni saltar respecto del momento anterior.
// También junta los puntos de palanca de contactos.js (los de fuerza 3), para que donde hay que apoyar, se apoye.
const fs = require('fs'), path = require('path'), vm = require('vm'), os = require('os'), { fork } = require('child_process'), S = require('./solidos.js'), d = path.join(__dirname, '..')
const lee = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync(path.join(d, f), 'utf8').replace(/^\.(pragma|import).*$/gm, ''), c); return c }
const src = f => fs.readFileSync(path.join(d, f), 'utf8').replace(/^\.(pragma|import).*$/gm, '')
// todo en el mismo contexto: así corre bastante más rápido
const E = new Function(src('esqueleto.js') + ';return {cuadro,tiempos,lugar,AGARRES,AJ,largo,menos,PARTES,cercanos}')(), K = new Function(src('contactos.js') + ';return K')(), M = new Function(src('movimientos.js') + ';return {M,fases3D}')()
const N = E.AJ, FPS = 12
// tope y costo de cada número (en sus unidades: cuartos de cm, medios grados, 3 grados)
function reglas(k0, k1, u) {
    const tope = [], costo = [], paso = []
    for (const yo of u ? ['t', 'u'] : ['t']) {
        const cae = k1[yo].cae || (k1[yo].p[1] < 30 && k0[yo].p[1] < 30)
        tope.push(60, 48, 60); costo.push(.0035, .008, .0035); paso.push(8, 6, 8)
        tope.push(36, 36, 50); costo.push(.006, .006, .004); paso.push(8, 8, 8)
        for (const m of ['pd', 'pi', 'md', 'mi']) {
            const a = k0[yo][m], b = k1[yo][m], pie = m[0] === 'p', fijo = x => x && (x.s || typeof x === 'string' || x.o)
            tope.push(pie ? 14 : 26); costo.push(pie ? .03 : .012); paso.push(4)
            if (pie) { const p = (a && a.s) || (b && b.s); tope.push(40, p ? 0 : 40, 40); costo.push(...(p ? [.012, 1, .012] : [.006, .006, .006])); paso.push(8, p ? 0 : 8, 8) }
            else { const g = fijo(a) || fijo(b); const c = g ? .035 : .006, T = g ? 20 : 60; tope.push(T, T, T); costo.push(c, c, c); paso.push(6, 6, 6) }
        }
    }
    return { tope, costo, paso }
}
// cuánto les falta para tocarse a los contactos de palanca
function hueco(q, c) {
    let menor = 1e9
    for (const a of c[0]) for (const b of c[1]) {
        const [y1, p1] = a.split('.'), [y2, p2] = b.split('.'), A = E.PARTES[p1], B = E.PARTES[p2], h = q[y1][A[0]], g = q[y2][B[0]]
        const k = E.cercanos([E.lugar(h, A[1]), E.lugar(h, A[2])], [E.lugar(g, B[1]), E.lugar(g, B[2])]); menor = Math.min(menor, E.largo(E.menos(k[0], k[1])) - A[3] - B[3])
    }
    return menor
}
let junta = [], pesoJunta = 0
function medir(F, s, x, R, antes, seg) {
    seg.aj = [x]
    const q = E.cuadro(F, s); let c = 0
    S.choques(E, q, (a, i, b, j, p) => { const w = i < 6 && j < 6 ? 1.6 : (i === 5 || j === 5) ? 1.8 : 1; c += w * p * p })
    if (pesoJunta) for (const J of junta) { const h = hueco(q, J); if (h > 0) c += pesoJunta * h * h }
    for (const f of q.fallas) if (/no llega/.test(f[1])) c += (f[2] - 2) * (f[2] - 2) * .8
    for (const yo of ['t', 'u']) if (q[yo]) for (const h of ['antebrazoD', 'antebrazoI', 'piernaD', 'piernaI', 'manoD', 'manoI', 'pieD', 'pieI']) { const y = q[yo][h].p[1], m = /pie/.test(h) && h.length === 4 ? 6.5 : /mano/.test(h) ? 3 : 6; if (y < m) c += (m - y) * (m - y) * 2 }
    for (let i = 0; i < x.length; i++) { c += R.costo[i] * x[i] * x[i]; const D = x[i] - antes[i]; c += R.costo[i] * D * D * 1.6 }
    return c
}
function ajustar(id) {
    const fases = M.fases3D(id), sale = []; let x = null
    fases.forEach((fase, nf) => {
        const F = fase.c, u = !!F[0].u; junta = K[id][nf].filter(t => /~.*:3$/.test(t)).map(t => t.split(':')[0].split('~').map(z => z.split(',')))
        delete F.listo; F.forEach(k => { delete k.en; delete k.aj }); E.tiempos(F)
        const deFase = []
        if (!x) x = new Array(N * (u ? 2 : 1)).fill(0)
        const busca = (F2, s, seg, R, v, vueltas) => {
            let mejor = medir(F2, s, x, R, v, seg)
            const pasos = R.paso.slice()
            for (let w = 0; w < vueltas; w++) {
                let movio = false
                for (let i = 0; i < x.length; i++) {
                    if (!pasos[i] || !R.tope[i]) continue
                    let bien = false
                    for (const g of [1, -1]) {
                        const de = x[i], a = Math.max(-R.tope[i], Math.min(R.tope[i], de + g * pasos[i])); if (a === de) continue
                        x[i] = a; const c = medir(F2, s, x, R, v, seg)
                        if (c < mejor - 1e-3) { mejor = c; bien = movio = true; break }
                        x[i] = de
                    }
                    if (!bien) pasos[i] = Math.floor(pasos[i] / 2)
                }
                if (!movio && pasos.every(p => p < 1)) break
            }
            return mejor
        }
        // cada momento se mide en una copia de la película con el ajuste constante en ese tramo
        for (let i = 1; i < F.length; i++) {
            // en la entrada, al final; en el lanzamiento, hasta que uke cae
            const cayo = u && F.slice(1, i + 1).some(k => k.u.cae), pesoDe = k => cayo || nf === 0 ? 0 : nf === 1 ? (i === F.length - 1 ? k : i === F.length - 2 ? k * .25 : 0) : i <= Math.max(2, F.length - 5) || !F.some(q => u && q.u.cae) ? 1 : 0
            const n = Math.max(1, Math.round(F[i].d * FPS)), L = [], R = reglas(F[i - 1], F[i], u)
            const G = F.map(k => Object.assign({}, k)); G.listo = true
            pesoJunta = 0
            if (i === 1 && !sale.length) { const v = x.slice(), G0 = F.map(k => Object.assign({}, k)); G0.listo = true; busca(G0, 0, G0[1], reglas(F[0], F[0], u), v, 40); deFase.push([x.map(Math.round)]) }
            else if (i === 1) deFase.push(null)
            for (let k = 1; k <= n; k++) {
                const s = F[i - 1].va + F[i].d * k / n + (k === n && F[i].h > .1 ? .1 : 0), v = x.slice(); pesoJunta = 2 * pesoDe(k / n)
                busca(G, s, G[i], R, v, k === n ? 30 : 16); L.push(x.slice())
            }
            deFase.push(L)
        }
        sale.push(deFase)
    })
    // suaviza en el tiempo, de punta a punta
    const plano = []; sale.forEach(f => f.forEach(L => L && L.forEach(v => plano.push(v))))
    for (let z = 0; z < 2; z++) { const c = plano.map(v => v.slice()); for (let i = 1; i < plano.length - 1; i++) for (let j = 0; j < plano[i].length; j++) plano[i][j] = c[i - 1][j] * .22 + c[i][j] * .56 + c[i + 1][j] * .22 }
    plano.forEach(v => { for (let j = 0; j < v.length; j++) v[j] = Math.round(v[j]) })
    return sale
}
// cada número va como una letra: código 300 + valor
const letra = v => String.fromCharCode(300 + v)
const escribir = r => r.map(f => f.map(L => L ? L.map(v => v.map(letra).join('')).join('') : ''))
const destino = path.join(d, 'ajustes.js')
if (process.send) process.on('message', id => { if (id === null) process.exit(0); process.send([id, escribir(ajustar(id))]) })
else {
    const todas = Object.keys(M.M), pedidas = process.argv.slice(2).length ? process.argv.slice(2) : todas, hechas = {}, t0 = Date.now()
    if (fs.existsSync(destino)) Object.assign(hechas, lee('ajustes.js').A)
    const cola = pedidas.slice(); let vivos = 0
    const fin = () => {
        fs.writeFileSync(destino, '.pragma library\n// Hecho con herramientas/ajustar.js: por técnica, fase y pose, lo que se corrige en ese tramo. Cada letra es un número (código - 300)\nvar A = {\n' + todas.filter(i => hechas[i]).map(i => i + ': ' + JSON.stringify(hechas[i])).join(',\n') + '\n}\n')
        console.log(pedidas.length, 'técnicas,', Math.round((Date.now() - t0) / 1000), 's,', fs.statSync(destino).size >> 10, 'KB')
    }
    for (let i = 0; i < Math.min(os.cpus().length, cola.length); i++) {
        const p = fork(__filename); vivos++
        const sigue = () => p.send(cola.length ? cola.shift() : null)
        p.on('message', ([id, r]) => { hechas[id] = r; sigue() }); p.on('exit', () => { if (!--vivos) fin() }); sigue()
    }
}

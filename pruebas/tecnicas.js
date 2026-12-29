// node pruebas/tecnicas.js: cada técnica tiene su explicación y su movimiento, y está en un solo cinturón.
// Recorre las 91 a 60 cuadros por segundo y comprueba el cuerpo: articulaciones dentro del límite, nada bajo el tatami,
// manos que llegan a donde agarran y ninguna parte que salte de un cuadro al siguiente. Con -v, muestra lo que está cerca del límite.
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert')
const lee = (...L) => { const c = {}; vm.createContext(c); for (const f of L) vm.runInContext(fs.readFileSync(path.join(__dirname, '..', f), 'utf8').replace(/^\.(pragma|import).*$/gm, ''), c); return c }
const c = lee('tecnicas.js'), E = lee('esqueleto.js'), M = lee('movimientos.js'), v = process.argv.includes('-v')
const usadas = c.CINTURONES.flatMap((x, i) => c.lista(i))
assert.strictEqual(new Set(usadas).size, usadas.length, 'técnica repetida')
assert.deepStrictEqual([...usadas].sort(), Object.keys(c.T).sort()); assert.deepStrictEqual([...usadas].sort(), Object.keys(M.M).sort())
for (const p of M.PIEZAS) assert(fs.existsSync(path.join(__dirname, '..', 'cuerpo', p[1] + '.mesh')), p[1])
const ang = (a, b) => Math.acos(Math.max(-1, Math.min(1, E.esc(a, b)))) * 180 / Math.PI
let n = 0, malas = 0, t0 = process.hrtime.bigint(); const peor = {}
const anota = (que, id, x, tope) => { if (x > tope && (!peor[que + id] || peor[que + id][2] < x)) peor[que + id] = [que, id, x] }
for (const id of usadas) {
    const t = c.T[id]; assert(t.length === 8 || t.length === 9, id); for (let i = 0; i < 8; i++) assert(typeof t[i] === 'string' && t[i].length > 4, id + ' ' + i)
    assert.strictEqual(c.fases(id).length, 3, id)
    for (let i = -1; i < 4; i++) assert(!/undefined|[§¤¢‡]/.test(c.dicho(id, i)), id)
    const F = M.fases3D(id); assert.strictEqual(F.length, 3, id); assert(M.camara(id).length === 4, id)
    F.forEach((K, f) => {
        let antes = null; const mem = {}
        for (const x of [...K.pt, ...K.fl]) assert(E.punto(E.cuadro(K.c, 0), x), id + ' ' + x)
        for (let s = 0; s <= E.dura(K.c) + 0.02; s += 1 / 60) {
            const S = E.cuadro(K.c, s, mem); n++
            S.fallas.forEach(q => anota(q[0] + ' ' + q[1], id + ' f' + f, q[2], 0))
            for (const yo of ['t', 'u']) {
                const h = S[yo]; if (!h) continue
                for (const k in h) {
                    const p = h[k].p; assert(p.every(Number.isFinite) && h[k].R.every(r => r.every(Number.isFinite)), id + ' ' + k)
                    assert(Math.abs(E.esc(E.cruz(h[k].R[0], h[k].R[1]), h[k].R[2]) - 1) < 1e-3, id + ' giro roto ' + k)
                    if (antes && antes[yo]) { anota(yo + ' ' + k + ' salta', id + ' f' + f, E.largo(E.menos(p, antes[yo][k].p)), 14); anota(yo + ' ' + k + ' gira de golpe', id + ' f' + f, ang(h[k].R[2], antes[yo][k].R[2]), 40) }
                    if (p[1] < 1) anota(yo + ' ' + k + ' bajo el tatami', id + ' f' + f, 1 - p[1], 2)
                }
                for (const L of ['D', 'I']) for (const [a, b, m] of [['muslo', 'pierna', 160], ['brazo', 'antebrazo', 148]]) {
                    // bisagra: el eje es el mismo y el ángulo va siempre para el lado que dobla
                    const A = h[a + L].R, B = h[b + L].R; assert(E.esc(A[0], B[0]) > 0.999, id + ' eje')
                    const d = Math.atan2(E.esc(B[1], A[2]), E.esc(B[1], A[1])) * 180 / Math.PI * (a === 'muslo' ? 1 : -1)
                    assert(d > -1 && d < m, `${id} f${f}: ${yo} ${a}${L} dobla ${d.toFixed(0)}`)
                }
            }
            antes = S
        }
    })
}
const ms = Number(process.hrtime.bigint() - t0) / 1e6
const L = Object.values(peor).sort((a, b) => b[2] - a[2]); if (v) L.forEach(q => console.log(q[1] + ': ' + q[0] + ' ' + q[2].toFixed(1)))
console.log(`${usadas.length} técnicas, ${n} cuadros, ${(ms / n).toFixed(3)} ms por cuadro. Avisos: ${L.length}`)

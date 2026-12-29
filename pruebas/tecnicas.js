// node pruebas/tecnicas.js: cada técnica tiene su explicación y sus tres dibujos, y está en un solo cinturón
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert')
const c = {}; vm.createContext(c)
for (const f of ['figura.js', 'poses.js', 'tecnicas.js']) vm.runInContext(fs.readFileSync(path.join(__dirname, '..', f), 'utf8').replace(/^\.pragma.*$/m, ''), c)
for (const z in c.ORDEN) for (const q of 'tu') for (const n of ['b1', 'b2', 'p1', 'p2', 't', 'c']) assert.strictEqual(c.ORDEN[z].split(' ').filter(x => x === q + n).length, 1, 'orden ' + z + ': ' + q + n)
const usadas = c.CINTURONES.flatMap((x, i) => c.lista(i))
assert.strictEqual(new Set(usadas).size, usadas.length, 'técnica repetida')
assert.deepStrictEqual([...usadas].sort(), Object.keys(c.T).sort()); assert.deepStrictEqual([...usadas].sort(), Object.keys(c.P).sort())
const contexto = new Proxy({}, { get: (o, k) => k in o ? o[k] : (...a) => a.forEach(v => typeof v === 'number' && assert(Number.isFinite(v), k + ' ' + a)), set: (o, k, v) => { o[k] = v; return true } })
for (const id of usadas) {
    const t = c.T[id]; assert(t.length === 8 || t.length === 9, id); for (let i = 0; i < 8; i++) assert(typeof t[i] === 'string' && t[i].length > 4, id + ' ' + i)
    assert.strictEqual(c.P[id].length, 3, id); assert.strictEqual(c.fases(id).length, 3, id)
    const R = c.P[id].map(e => c.resolver(e))
    for (let i = 0; i < 3; i++) for (const q of [0, 0.3, 0.7, 1]) c.dibujar(contexto, c.entre(R[Math.max(0, i - 1)], R[i], q), 640, 440, '#fff')
    for (let i = -1; i < 4; i++) assert(!/undefined|[§¤¢‡]/.test(c.dicho(id, i)), id)
}
if (process.argv[2]) for (const id of usadas) console.log(c.T[id][0], '->', c.paraVoz(c.T[id][0]))
console.log(`${usadas.length} técnicas y ${usadas.length * 3} dibujos: bien (` + c.CINTURONES.map((x, i) => x.nombre + ' ' + c.lista(i).length).join(', ') + ')')

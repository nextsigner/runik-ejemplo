// node pruebas/choques.js [-v] [id ...]: cuánto se atraviesan los cuerpos, técnica por técnica, de peor a mejor.
const fs = require('fs'), path = require('path'), vm = require('vm'), S = require('../herramientas/solidos.js')
const lee = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync(path.join(__dirname, '..', f), 'utf8').replace(/^\.(pragma|import).*$/gm, ''), c); return c }
const E = lee('esqueleto.js'), M = lee('movimientos.js'), v = process.argv.includes('-v'), ids = process.argv.slice(2).filter(x => x[0] !== '-')
if (fs.existsSync(path.join(__dirname, '..', 'ajustes.js')) && !process.argv.includes('-crudo')) M.ajustes = lee('ajustes.js').A
const R = []
for (const id of ids.length ? ids : Object.keys(M.M)) M.fases3D(id).forEach((K, f) => {
    const mem = {}, par = {}; let n = 0, tot = 0, max = 0
    for (let k = 0; k <= E.dura(K.c) * 60; k++) {
        const s = E.cuadro(K.c, k / 60, mem); if (k % 3) continue; n++
        S.choques(E, s, (a, i, b, j, p) => { if (p < 1) return; const q = a + '.' + S.NOM[i] + '×' + b + '.' + S.NOM[j]; par[q] = par[q] || [0, 0, 0]; par[q][0] += p; if (p > par[q][1]) { par[q][1] = p; par[q][2] = k / 60 }; tot += p; max = Math.max(max, p) })
    }
    R.push([id + ' f' + f, tot / n, max, Object.entries(par).sort((a, b) => b[1][0] - a[1][0]).slice(0, v ? 9 : 3).map(([q, x]) => `${q} ${(x[0] / n).toFixed(1)}/${x[1].toFixed(0)}@${x[2].toFixed(2)}`).join('  ')])
})
R.sort((a, b) => b[1] - a[1]); R.slice(0, 300).forEach(r => console.log(r[0].padEnd(20), r[1].toFixed(1).padStart(6), r[2].toFixed(0).padStart(4), ' ', r[3]))
console.log('promedio', (R.reduce((a, r) => a + r[1], 0) / R.length).toFixed(2), 'peor', Math.max(...R.map(r => r[2])).toFixed(0))

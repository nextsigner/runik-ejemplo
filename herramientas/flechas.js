// Calcula los recorridos que se marcan con flecha y los guarda en flechas.js. Correrlo después de tocar movimientos.js o esqueleto.js:
//   node herramientas/flechas.js
const fs = require('fs'), path = require('path'), vm = require('vm'), d = path.join(__dirname, '..')
const lee = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync(path.join(d, f), 'utf8').replace(/^\.(pragma|import).*$/gm, ''), c); return c }
const E = lee('esqueleto.js'), M = lee('movimientos.js')
if (fs.existsSync(path.join(__dirname, '..', 'ajustes.js'))) M.ajustes = lee('ajustes.js').A
const texto = '.pragma library\n// Hecho con herramientas/flechas.js: por técnica y fase, los 14 puntos y la punta de cada recorrido (x, y, z)\nvar F = {\n' +
    Object.keys(M.M).map(id => id + ': ' + JSON.stringify(M.fases3D(id).map(K => K.fl.map(n => { const r = E.recorrido(K.c, n); return r && r.flat().map(x => Math.round(x)) })))).join(',\n') + '\n}\n'
if (process.argv[2] === 'comparar') process.exit(fs.readFileSync(path.join(d, 'flechas.js'), 'utf8') === texto ? 0 : 1)
fs.writeFileSync(path.join(d, 'flechas.js'), texto); console.log(texto.length >> 10, 'KB')

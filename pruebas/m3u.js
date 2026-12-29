// node pruebas/m3u.js [archivos .m3u]: prueba la lectura de las listas
const fs = require("fs"), path = require("path"), assert = require("assert")
const cargar = (f, x) => new Function(fs.readFileSync(path.join(__dirname, "..", f), "utf8").replace(/^\.pragma.*$/m, "") + "\nreturn { " + x + " }")()
const M = cargar("m3u.js", "leer, filtrar, TEMAS"), E = cargar("listas.js", "BASE, PAISES, IDIOMAS, TEMAS")
E.TEMAS.forEach(t => M.TEMAS[t[0]] = t[1])
for (const L of [E.PAISES, E.IDIOMAS, E.TEMAS]) {
    assert(L.length > 20)
    assert.equal(new Set(L.map(x => x[0])).size, L.length)
    L.forEach(x => assert(/^[a-z]+$/.test(x[0]) && x[1]))
}
const t = '#EXTM3U x-tvg-url="x"\r\n'
    + '#EXTINF:-1 tvg-id="A.ar@SD" tvg-logo="https://l/a.png" http-referrer="https://r/" http-user-agent="Moz (KHTML, like Gecko)" group-title="News;Business",Señal, la 24 (720p) [Not 24/7]\r\n'
    + '#EXTVLCOPT:http-referrer=https://r/\r\n#EXTVLCOPT:http-user-agent=Moz (KHTML, like Gecko)\r\nhttps://x/a.m3u8?b=1#c\r\n'
    + '#EXTINF:-1 tvg-id="" tvg-logo="" group-title="Undefined",Canal B [Geo-blocked]\r\nhttp://x/b.ts\r\n'
    + '#EXTINF:-1,Repetido\nhttp://x/b.ts\n#EXTINF:-1,Raro\njavascript:x\n'
const L = M.leer(t)
assert.equal(L.length, 2)
const b = L[0], a = L[1]
assert.deepEqual([a.n, a.c, a.i, a.b, a.g, a.l, a.ref, a.ua, a.u],
    ["Señal, la 24", "720p", true, false, "Noticias, Economía y negocios", "https://l/a.png", "https://r/", "Moz (KHTML, like Gecko)", "https://x/a.m3u8?b=1#c"])
assert.deepEqual([b.n, b.b, b.i, b.g], ["Canal B", true, false, ""])
assert.deepEqual(M.filtrar(L, "senal NOTI"), [a])
assert.equal(M.filtrar(L, "  ").length, 2)
assert.equal(M.leer("<html>no</html>").length, 0)
let n = 0
for (const f of process.argv.slice(2)) {
    const s = fs.readFileSync(f, "utf8"), r = M.leer(s)
    r.forEach(c => assert(c.n && c.u && !/\[(Geo|Not)/.test(c.n), f + ": " + JSON.stringify(c)))
    n += r.length
}
console.log("Bien." + (n ? " Canales leídos: " + n : ""))

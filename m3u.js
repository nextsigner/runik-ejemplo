.pragma library
// Lee las listas M3U de iptv-org. Un canal: {n: nombre, u: dirección, l: logo, g: tema, c: calidad,
// b: puede estar bloqueado en otros países, i: no emite todo el día, ua y ref: lo que pide el servidor}

var TEMAS = {}       // "news" -> "Noticias". Lo llena Iptv.qml
function tema(g) {
    return String(g || "").split(";").map(function (x) { return TEMAS[x.trim().toLowerCase()] || "" })
        .filter(function (x) { return x !== "" }).join(", ")
}
function sinAcentos(t) { return String(t).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }

function leer(texto) {
    var L = [], c = null, vistos = {}
    var renglones = String(texto).split(/\r?\n/)
    for (var k = 0; k < renglones.length; k++) {
        var r = renglones[k].trim()
        if (r === "") continue
        if (r.indexOf("#EXTINF:") === 0) {
            var m = /^#EXTINF:\s*-?[\d.]+((?:\s+[\w-]+="[^"]*")*)\s*,(.*)$/.exec(r)
            var datos = m ? m[1] : "", n = m ? m[2] : r.slice(r.lastIndexOf(",") + 1), a = {}
            var re = /([\w-]+)="([^"]*)"/g, x
            while ((x = re.exec(datos)) !== null) a[x[1]] = x[2]
            c = { n: n.trim(), u: "", l: a["tvg-logo"] || "", g: tema(a["group-title"]), c: "", b: false, i: false,
                  ua: a["http-user-agent"] || "", ref: a["http-referrer"] || "" }
            // La etiqueta suele ir al final, pero no siempre
            c.n = c.n.replace(/ ?\[((?:Geo-blocked|Not 24\/7|;)+)\]/g, function (todo, e) {
                if (e.indexOf("Geo") >= 0) c.b = true
                if (e.indexOf("Not") >= 0) c.i = true
                return ""
            }).trim()
            var q = / \((\d+[pi])\)$/.exec(c.n)
            if (q) { c.c = q[1]; c.n = c.n.slice(0, q.index) }
        } else if (r.indexOf("#EXTVLCOPT:") === 0) {
            var o = /^#EXTVLCOPT:http-(user-agent|referrer)=(.*)$/.exec(r)
            if (c && o) c[o[1] === "referrer" ? "ref" : "ua"] = o[2]
        } else if (r.charAt(0) !== "#") {
            if (c && c.n !== "" && /^(https?|rtmps?|rtsp|srt|udp|rtp|mmsh?):\/\//i.test(r) && !vistos[r]) {
                c.u = r
                vistos[r] = true
                L.push(c)
            }
            c = null
        }
    }
    L.forEach(function (x) { x.s = sinAcentos(x.n) })
    L.sort(function (x, y) { return x.s < y.s ? -1 : x.s > y.s ? 1 : 0 })
    return L
}

// Todas las palabras tienen que estar en el nombre o en el tema
function filtrar(L, texto) {
    var P = sinAcentos(texto).split(/\s+/).filter(function (p) { return p !== "" })
    if (!P.length) return L
    return L.filter(function (c) {
        var t = (c.s || sinAcentos(c.n)) + " " + sinAcentos(c.g)
        return P.every(function (p) { return t.indexOf(p) >= 0 })
    })
}

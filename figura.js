.pragma library
// Dibuja a tori (azul) y a uke (blanco) en un Canvas, a partir de las posiciones de poses.js.
// Medidas en centímetros aproximados: x crece a la derecha, y hacia arriba, el tatami está en y = 0.
//
// Una figura es [cx, cy, nx, ny, mano1, mano2, pie1, pie2, opciones]
//   cx, cy: cadera. nx, ny: base del cuello. El 1 es el brazo o la pierna de atrás; el 2, el de adelante.
//   mano: [x, y] o un agarre del otro: "sol" solapa, "man1"/"man2" manga, "nuca", "cin" espalda del cinturón,
//         "axi" axila, "rod1"/"rod2" rodilla, "pie1"/"pie2" tobillo, "mun1"/"mun2" muñeca, "propia" su otra mano.
//         Con un tercer valor 1 el codo o la rodilla dobla para el otro lado: [x, y, 1]
//   opciones: f hacia dónde mira (1 derecha, -1 izquierda), w ancho de hombros (3 de costado, 14 de frente),
//             v "l" de costado, "f" de frente, "e" de espaldas; c [x, y] cabeza
// Una escena es {t: tori, u: uke, a: flechas, pt: contactos, z: orden de las capas, arriba: vista desde arriba}

// ---------- Profundidad ----------
// Cada orden va de lo más lejano a lo más cercano. La primera letra es de quién es la parte (t tori, u uke) y el resto, cuál:
// b1 b2 brazos, p1 p2 piernas, t torso, c cabeza, m1 m2 solo la mano (para que se vea el agarre encima de la manga).
// Qué orden lleva cada dibujo está en CAPAS, al final de poses.js.
var ORDEN = {
    // De frente a uke, o con la pierna por afuera: tori adelante
    tori: "tb1 tp1 ub1 up1 ut up2 uc ub2 tt tp2 tc tb2",
    // La pierna de tori entra entre las de uke: queda detrás de la pierna cercana de uke
    adentro: "tb1 tp1 ub1 up1 tp2 ut up2 uc ub2 tt tc tb2",
    // La pierna de tori queda debajo o detrás de uke, que cae encima
    debajo: "tb1 tp1 tp2 ub1 up1 ut up2 uc ub2 tt tc tb2",
    // Tori de espaldas a uke, que lo tapa: se ve la mano de tori sobre la manga
    espaldas: "ub1 up1 tb1 tp1 tt tp2 tc tb2 ut up2 uc ub2 tm2",
    // Igual, con la pierna de tori cruzada por delante o por afuera de las de uke
    pierna: "ub1 up1 tb1 tp1 tt tc tb2 ut up2 uc ub2 tp2 tm2",
    // Igual, con la pierna de tori entre las de uke
    entre: "ub1 up1 tb1 tp1 tt tc tb2 tp2 ut up2 uc ub2 tm2",
    // Uke pasa por delante de tori, que lo sujeta con el brazo cercano
    uke: "tb1 tp1 tt tp2 tc ub1 up1 ut up2 uc ub2 tb2",
    // Igual, y la pierna de tori traba por afuera
    traba: "tb1 tp1 tt tc ub1 up1 ut up2 uc ub2 tp2 tb2",
    // Uke cae por delante, por encima de la pierna que le frena los pies
    frena: "tb1 tp1 tt tc ub1 up1 up2 tp2 ut uc ub2 tb2",
    // Uke pasa por encima de tori y la pierna de tori lo levanta por adentro
    levanta: "tb1 tp1 tt tc ub1 up1 tp2 ut up2 uc ub2 tb2",
    // Uke atravesado sobre los hombros: la cabeza de tori adelante del cuerpo, el brazo y la pierna de uke colgando adelante
    hombros: "tb1 tp1 ub1 up1 ut tt tp2 tc uc up2 ub2 tb2",
    // Tori detrás de uke, con los brazos alrededor del cuello
    cuello: "tp1 tt tc ub1 up1 ut up2 uc ub2 tp2 tb1 tb2",
    // ---- Vistas desde arriba: primero lo que está contra el tatami ----
    encima: "ub1 up1 ut up2 uc ub2 tb1 tp1 tt tp2 tc tb2",
    // El brazo 1 pasa por debajo del cuello o del hombro de uke
    brazoDebajo: "tb1 ub1 up1 ut up2 uc ub2 tp1 tt tp2 tc tb2",
    brazosDebajo: "tb1 tb2 ub1 up1 ut up2 uc ub2 tp1 tt tp2 tc tm1 tm2",
    // El brazo 2 pasa por debajo del brazo de uke, que queda trabado
    llave: "ub1 up1 ut up2 uc tp1 tt tp2 tc tb2 ub2 tb1 tm2",
    // El brazo de uke queda sobre el cuerpo o el muslo de tori
    brazoEntre: "up1 ut up2 uc ub2 tt tc ub1 tp1 tp2 tb1 tb2",
    brazoSobre: "up1 ut up2 uc ub2 tb1 tp1 tt tp2 tc tb2 ub1 tm2"
}

var MUSLO = 41, PANTORRILLA = 42, BRAZO = 27, ANTEBRAZO = 29

function suma(a, b, k) { return [a[0] + b[0] * k, a[1] + b[1] * k] }
function mezcla(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] }
function unidad(a, b) { var x = b[0] - a[0], y = b[1] - a[1], d = Math.sqrt(x * x + y * y) || 1; return [x / d, y / d] }

// Dos huesos de a hasta b: devuelve [articulación, punta]. La articulación queda del lado de "hacia".
function dosHuesos(a, b, l1, l2, hacia, alReves) {
    var u = unidad(a, b), d = Math.sqrt(Math.pow(b[0] - a[0], 2) + Math.pow(b[1] - a[1], 2))
    var largo = Math.min(d, (l1 + l2) * 1.08)          // la ropa disimula un estirón chico
    var k = Math.max(1, largo / (l1 + l2 - 0.5)); l1 *= k; l2 *= k
    d = Math.max(largo, 8)
    var x = (d * d + l1 * l1 - l2 * l2) / (2 * d), h = Math.sqrt(Math.max(0, l1 * l1 - x * x))
    var p = [-u[1], u[0]], s = p[0] * hacia[0] + p[1] * hacia[1] >= 0 ? 1 : -1
    if (alReves) s = -s
    return [suma(suma(a, u, x), p, h * s), suma(a, u, largo)]
}

function base(q) {
    var o = q[8] || {}, f = o.f || 1, c = [q[0], q[1]], n = [q[2], q[3]], w = o.w === undefined ? 3 : o.w
    var up = unidad(c, n), ad = [up[1] * f, -up[0] * f]
    var lado = [-up[1], up[0]]
    return { q: q, f: f, v: o.v || "l", w: w, c: c, n: n, up: up, ad: ad,
        h1: suma(suma(n, up, -6), lado, w), h2: suma(suma(n, up, -6), lado, -w),
        k1: suma(c, lado, w * 0.55), k2: suma(c, lado, -w * 0.55),
        cab: o.c || suma(suma(n, up, 17), ad, (o.v || "l") === "l" ? 3 : 0) }
}

function agarre(m, otro, yo) {
    if (typeof m !== "string") return m
    if (m === "propia") return yo.m1 || yo.c
    var de = otro.v === "l" ? otro.ad : [0, 0]
    if (m === "sol") return suma(mezcla(otro.n, otro.c, 0.3), de, 9)
    if (m === "nuca") return suma(suma(otro.n, otro.up, 3), de, -7)
    if (m === "cin") return suma(mezcla(otro.n, otro.c, 0.82), de, -9)
    if (m === "axi") return mezcla(otro.n, otro.c, 0.28)
    var i = m.charAt(m.length - 1), que = m.slice(0, -1)
    if (que === "man") return otro["co" + i] ? mezcla(otro["co" + i], otro["m" + i], 0.25) : mezcla(otro.n, otro.c, 0.35)
    if (que === "mun") return otro["m" + i] || otro.n
    if (que === "rod") return otro["r" + i]
    return mezcla(otro["r" + i], otro["p" + i], 0.85)
}

function piernas(b) {
    var hacia = [b.ad[0] + b.f * 0.7, b.ad[1]]
    for (var i = 1; i <= 2; i++) {
        var p = b.q[5 + i], r = dosHuesos(b["k" + i], p, MUSLO, PANTORRILLA, hacia, p[2])
        b["r" + i] = r[0]; b["p" + i] = r[1]
    }
}
function brazo(b, otro, i) {
    var m = agarre(b.q[3 + i], otro, b)
    var r = dosHuesos(b["h" + i], m, BRAZO, ANTEBRAZO, b.v !== "l" && b.up[1] > 0.7 ? [b["h" + i][0] > b.n[0] ? 1 : -1, -0.3] : [-b.ad[0] * 0.3, -1], typeof m !== "string" && b.q[3 + i][2] === 1)
    b["co" + i] = r[0]; b["m" + i] = r[1]
}
// Coordenadas de todas las articulaciones de la escena
function resolver(e) {
    var t = base(e.t), u = e.u ? base(e.u) : null
    piernas(t); if (u) piernas(u)
    var L = [[t, u], [u, t]], segunda = []
    for (var j = 0; j < 2; j++) {
        if (!L[j][0]) continue
        for (var i = 1; i <= 2; i++) {
            var m = L[j][0].q[3 + i]
            if (typeof m === "string" && (m.indexOf("man") === 0 || m.indexOf("mun") === 0 || m === "propia")) segunda.push([L[j][0], L[j][1], i])
            else brazo(L[j][0], L[j][1], i)
        }
    }
    segunda.forEach(function (s) { brazo(s[0], s[1], s[2]) })
    return { t: t, u: u, a: e.a || [], pt: e.pt || [], z: e.z || (e.arriba ? "encima" : "tori"), arriba: !!e.arriba }
}
// Entre una escena y la siguiente, para que se vea el movimiento
var PUNTOS = ["c", "n", "h1", "h2", "k1", "k2", "cab", "r1", "r2", "p1", "p2", "co1", "co2", "m1", "m2"]
function entre(A, B, t) {
    if (t <= 0) return A
    if (t >= 1 || !A.u !== !B.u || A.arriba !== B.arriba) return B
    var r = { a: [], pt: [], z: t < 0.5 ? A.z : B.z, arriba: A.arriba }
    ;["t", "u"].forEach(function (x) {
        if (!A[x]) { r[x] = null; return }
        var a = A[x], b = B[x], n = { f: t < 0.5 ? a.f : b.f, v: t < 0.5 ? a.v : b.v }
        PUNTOS.forEach(function (p) { n[p] = mezcla(a[p], b[p], t) })
        n.up = unidad(n.c, n.n); n.ad = [n.up[1] * n.f, -n.up[0] * n.f]
        n.w = a.w + (b.w - a.w) * t
        r[x] = n
    })
    return r
}

// ---------- Dibujo ----------
var PIEL = "#f0b98d", PELO = "#4a2f1d", BORDE = "#0a0a0a"
var ROPA = { t: { luz: "#4d8dff", sombra: "#2f68d6", linea: "#12357e" }, u: { luz: "#ffffff", sombra: "#cfd3da", linea: "#7d8590" } }

function linea(x, P, ancho, color) {
    x.lineWidth = ancho; x.strokeStyle = color
    x.beginPath(); x.moveTo(P[0][0], P[0][1])
    for (var i = 1; i < P.length; i++) x.lineTo(P[i][0], P[i][1])
    x.stroke()
}
function circulo(x, c, r, color) { x.fillStyle = color; x.beginPath(); x.arc(c[0], c[1], r, 0, Math.PI * 2, false); x.fill() }
function miembro(x, a, m, b, ancho, color) { linea(x, [a, m, b], ancho + 4, BORDE); linea(x, [a, m, b], ancho, color) }

function dibPierna(x, b, i, ropa, arriba) {
    var r = b["r" + i], p = b["p" + i], sh = unidad(r, p), dir
    // El pie: apoyado si está cerca del tatami; en el aire, a escuadra de la pantorrilla
    if (arriba) dir = [sh[0], sh[1]]
    else if (b.v !== "l" && p[1] < 9) dir = [(b.k1[0] < b.k2[0]) === (i === 1) ? -0.75 : 0.75, -0.45]
    else if (p[1] < 9 && sh[1] < -0.35) dir = [b.f * 0.98, b.v === "l" ? -0.12 : -0.4]
    else { dir = [-sh[1], sh[0]]; if (dir[0] * b.ad[0] + dir[1] * b.ad[1] < 0) dir = [-dir[0], -dir[1]]; dir = unidad([0, 0], [dir[0] + sh[0] * 0.7, dir[1] + sh[1] * 0.7]) }
    var punta = suma(p, dir, 13)
    linea(x, [p, punta], 12, BORDE); linea(x, [p, punta], 8, PIEL)
    var fin = suma(p, sh, -6)
    miembro(x, b["k" + i], r, fin, 17, i === 1 ? ropa.sombra : ropa.luz)
}
function dibBrazo(x, b, i, ropa) {
    var c = b["co" + i], m = b["m" + i], fin = suma(m, unidad(c, m), -7)
    linea(x, [fin, m], 11, BORDE); linea(x, [fin, m], 7, PIEL)
    miembro(x, b["h" + i], c, fin, 13, i === 1 ? ropa.sombra : ropa.luz)
    dibMano(x, b, i)
}
function dibMano(x, b, i) { circulo(x, b["m" + i], 6.5, BORDE); circulo(x, b["m" + i], 4.8, PIEL) }
function dibTorso(x, b, ropa, cinturon) {
    var falda1 = suma(b.k1, b.up, -7), falda2 = suma(b.k2, b.up, -7), P = [b.h1, b.h2, falda2, falda1, b.h1]
    linea(x, P, 24, BORDE); linea(x, P, 20, ropa.luz)
    x.fillStyle = ropa.luz; x.beginPath(); x.moveTo(b.h1[0], b.h1[1])
    P.forEach(function (p) { x.lineTo(p[0], p[1]) }); x.fill()
    var lado = [-b.up[1], b.up[0]], cin = mezcla(b.n, b.c, 0.84), W = b.w + 10.5
    // Solapa
    if (b.v === "l") linea(x, [suma(b.n, b.ad, 3), suma(mezcla(b.n, b.c, 0.35), b.ad, 8), suma(cin, b.ad, 6)], 2.4, ropa.linea)
    else if (b.v === "f") {
        linea(x, [suma(b.n, lado, 6), suma(cin, lado, -5)], 2.4, ropa.linea); linea(x, [suma(b.n, lado, -6), suma(cin, lado, 2)], 2.4, ropa.linea)
    }
    linea(x, [suma(cin, lado, W), suma(cin, lado, -W)], 9, BORDE); linea(x, [suma(cin, lado, W - 0.5), suma(cin, lado, -W + 0.5)], 6, cinturon)
    if (b.v !== "e") {
        var nudo = b.v === "l" ? suma(cin, b.ad, 11) : cin
        linea(x, [nudo, suma(suma(nudo, b.up, -14), b.ad, b.v === "l" ? 3 : 0)], 6, BORDE)
        linea(x, [nudo, suma(suma(nudo, b.up, -14), b.ad, b.v === "l" ? 3 : 0)], 3.6, cinturon)
    }
}
function dibCabeza(x, b) {
    linea(x, [suma(b.n, b.up, -2), b.cab], 11, BORDE); linea(x, [suma(b.n, b.up, -2), b.cab], 8, PIEL)
    circulo(x, b.cab, 14, BORDE)
    var up = unidad(b.n, b.cab), ad = [up[1] * b.f, -up[0] * b.f]
    if (b.v === "e") { circulo(x, b.cab, 12, PELO); return }
    circulo(x, b.cab, 12, PIEL)
    // Pelo: media cabeza de arriba y de atrás
    var a = b.v === "l" ? Math.atan2(up[1] * 0.75 - ad[1] * 0.65, up[0] * 0.75 - ad[0] * 0.65) : Math.atan2(up[1], up[0])
    x.fillStyle = PELO; x.beginPath(); x.arc(b.cab[0], b.cab[1], 12.2, a - 1.45, a + 1.45, false); x.closePath(); x.fill()
    var lado = [-up[1], up[0]]
    if (b.v === "l") circulo(x, suma(suma(b.cab, ad, 7), up, 0.5), 1.7, BORDE)
    else { circulo(x, suma(suma(b.cab, lado, 4), up, -1), 1.6, BORDE); circulo(x, suma(suma(b.cab, lado, -4), up, -1), 1.6, BORDE) }
}
function flecha(x, a) {
    // [x1, y1, x2, y2, curva, color]: "r" roja, la pierna o la caída; si no, amarilla, la fuerza de las manos
    var A = [a[0], a[1]], B = [a[2], a[3]], u = unidad(A, B), k = a[4] || 0, col = a[5] === "r" ? "#ff4b3e" : "#ffd400"
    var C = [(A[0] + B[0]) / 2 - u[1] * k, (A[1] + B[1]) / 2 + u[0] * k], d = unidad(C, B), l = [-d[1], d[0]]
    var fin = suma(B, d, -9)
    ;[[9.5, BORDE], [5.5, col]].forEach(function (z) {
        x.lineWidth = z[0]; x.strokeStyle = z[1]; x.beginPath(); x.moveTo(A[0], A[1]); x.quadraticCurveTo(C[0], C[1], fin[0], fin[1]); x.stroke()
    })
    ;[[suma(B, d, 3), 11, -13, BORDE], [B, 8.5, -12, col]].forEach(function (z) {
        var q = suma(B, d, z[2]); x.fillStyle = z[3]
        x.beginPath(); x.moveTo(z[0][0], z[0][1]); x.lineTo(q[0] + l[0] * z[1], q[1] + l[1] * z[1]); x.lineTo(q[0] - l[0] * z[1], q[1] - l[1] * z[1]); x.closePath(); x.fill()
    })
}

var ANCHO = 300, ALTO = 208
// x: contexto 2D; e: escena resuelta; w, h: tamaño en píxeles; cinturon: color del cinturón de tori
function dibujar(x, e, w, h, cinturon) {
    var k = Math.min(w / ANCHO, h / ALTO)
    x.save()
    x.lineCap = "round"; x.lineJoin = "round"
    x.translate(w / 2, h / 2 + 91 * k); x.scale(k, -k)
    var i, X = w / k / 2
    if (e.arriba) {      // el tatami visto desde arriba
        x.fillStyle = "#0f3d2a"; x.fillRect(-X, -30, X * 2, 250)
        for (i = -1; i <= 1; i++) linea(x, [[i * 95, -20], [i * 95, 210]], 1.5, "#2a7a56")
        linea(x, [[-X, 90], [X, 90]], 1.5, "#2a7a56")
    } else {
        x.fillStyle = "#0f3d2a"; x.fillRect(-X, -20, X * 2, 18)
        linea(x, [[-X, -2], [X, -2]], 2.5, "#37a273")
    }
    var col = { t: cinturon, u: "#b3261e" }
    ORDEN[e.z].split(" ").forEach(function (parte) {
        var q = parte.charAt(0), que = parte.charAt(1), n = Number(parte.charAt(2)), b = e[q]
        if (!b) return
        if (que === "b") dibBrazo(x, b, n, ROPA[q])
        else if (que === "m") dibMano(x, b, n)
        else if (que === "p") dibPierna(x, b, n, ROPA[q], e.arriba)
        else if (que === "t") dibTorso(x, b, ROPA[q], col[q])
        else dibCabeza(x, b)
    })
    e.pt.forEach(function (p) { x.lineWidth = 6.5; x.strokeStyle = BORDE; x.beginPath(); x.arc(p[0], p[1], 9, 0, 6.3, false); x.stroke(); x.lineWidth = 3.5; x.strokeStyle = "#ff4b3e"; x.beginPath(); x.arc(p[0], p[1], 9, 0, 6.3, false); x.stroke() })
    e.a.forEach(function (a) { flecha(x, a) })
    x.restore()
}

.pragma library
// El esqueleto de los judocas en 3D: de una pose escrita en movimientos.js a la posición y el giro de cada hueso.
// Rodillas y codos son bisagras: doblan para un solo lado y hasta un tope, así que nunca pueden quedar en una postura imposible.
//
// Medidas en centímetros: x a la derecha, y hacia arriba (tatami en 0), z hacia quien mira.
// Rumbo g, en grados: 0 mira a la derecha, 90 a quien mira, 180 a la izquierda, -90 al fondo. Bajar g es girar a la izquierda.
//
// Pose de un cuerpo:
//   p [x, y, z] cadera; g rumbo; i inclinado hacia adelante; r volcado a la derecha (grados, pueden pasar de 180 para dar la vuelta)
//   e [adelante, derecha, giro a la izquierda] espalda; c [adelante, derecha, giro a la izquierda] cabeza
//   pd pi pie derecho e izquierdo; md mi mano derecha e izquierda. Dónde va cada uno, uno de estos:
//     {s: [x, z], g: rumbo, t: talón levantado en grados, h: altura}   pie apoyado (sin g, el de la cadera)
//     {m: [x, y, z]}           un punto del lugar (el tobillo o la palma)
//     {l: [x, y, z]}           desde la propia cadera (pies) o el propio pecho (manos): izquierda, arriba, adelante
//     {o: hueso, d: [x, y, z]} pegado a un hueso del otro. {y: hueso, d: []} pegado a un hueso propio
//   y además: ro rodilla o co codo hacia afuera en grados; pf punta del pie estirada; a 1 mano abierta; w giro de la palma

var MUSLO = 43, PIERNA = 42, BRAZO = 29, ANTEBRAZO = 26, PALMA = 6, TOBILLO = 8
var CADERA = [9.5, -4, 0], VIENTRE = [0, 9, 0], PECHO = [0, 13, 0], CUELLO = [0, 26, -1], CABEZA = [0, 5.5, 1.2], HOMBRO = [18, 20.5, -0.5]
var RODILLA_MAX = 158, CODO_MAX = 146

// ---------- Vectores y giros (un giro son sus tres ejes: [X, Y, Z]) ----------
function mas(a, b) { return [a[0] + b[0], a[1] + b[1], a[2] + b[2]] }
function menos(a, b) { return [a[0] - b[0], a[1] - b[1], a[2] - b[2]] }
function por(a, k) { return [a[0] * k, a[1] * k, a[2] * k] }
function esc(a, b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2] }
function cruz(a, b) { return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]] }
function largo(a) { return Math.sqrt(esc(a, a)) }
function uni(a) { var d = largo(a) || 1; return [a[0] / d, a[1] / d, a[2] / d] }
function entre(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t] }
function lleva(R, v) { return [R[0][0] * v[0] + R[1][0] * v[1] + R[2][0] * v[2], R[0][1] * v[0] + R[1][1] * v[1] + R[2][1] * v[2], R[0][2] * v[0] + R[1][2] * v[1] + R[2][2] * v[2]] }
function prod(A, B) { return [lleva(A, B[0]), lleva(A, B[1]), lleva(A, B[2])] }
var RAD = Math.PI / 180
function giraX(g) { var c = Math.cos(g * RAD), s = Math.sin(g * RAD); return [[1, 0, 0], [0, c, s], [0, -s, c]] }
function giraY(g) { var c = Math.cos(g * RAD), s = Math.sin(g * RAD); return [[c, 0, -s], [0, 1, 0], [s, 0, c]] }
function giraZ(g) { var c = Math.cos(g * RAD), s = Math.sin(g * RAD); return [[c, s, 0], [-s, c, 0], [0, 0, 1]] }
function alrededor(v, u, g) {
    var c = Math.cos(g * RAD), s = Math.sin(g * RAD)
    return mas(mas(por(v, c), por(cruz(u, v), s)), por(u, esc(u, v) * (1 - c)))
}
// El giro más corto que lleva a en b, aplicado a v
function arco(a, b, v) {
    var w = cruz(a, b), c = esc(a, b)
    if (c < -0.9999) return por(v, -1)
    return mas(mas(v, cruz(w, v)), por(cruz(w, cruz(w, v)), 1 / (1 + c)))
}
function cuaternion(R) {
    var a = R[0], b = R[1], c = R[2], t = a[0] + b[1] + c[2], s
    if (t > 0) { s = Math.sqrt(t + 1) * 2; return [s / 4, (b[2] - c[1]) / s, (c[0] - a[2]) / s, (a[1] - b[0]) / s] }
    if (a[0] > b[1] && a[0] > c[2]) { s = Math.sqrt(1 + a[0] - b[1] - c[2]) * 2; return [(b[2] - c[1]) / s, s / 4, (b[0] + a[1]) / s, (c[0] + a[2]) / s] }
    if (b[1] > c[2]) { s = Math.sqrt(1 + b[1] - a[0] - c[2]) * 2; return [(c[0] - a[2]) / s, (b[0] + a[1]) / s, s / 4, (c[1] + b[2]) / s] }
    s = Math.sqrt(1 + c[2] - a[0] - b[1]) * 2; return [(a[1] - b[0]) / s, (c[0] + a[2]) / s, (c[1] + b[2]) / s, s / 4]
}

// ---------- Agarres del judogi: hueso y lugar ----------
var AGARRES = {
    solI: ["pecho", [8, 13, 14]], solD: ["pecho", [-8, 13, 14]],         // solapas, a la altura de la clavícula
    altI: ["pecho", [6, 23, 10]], altD: ["pecho", [-6, 23, 10]],         // solapas bien arriba, contra el cuello
    bajI: ["pecho", [6, 2, 14]], bajD: ["pecho", [-6, 2, 14]],
    nuca: ["cuello", [0, 3, -8.5]], cuelI: ["cuello", [7, 3, 0]], cuelD: ["cuello", [-7, 3, 0]],
    espI: ["pecho", [9, 14, -13]], espD: ["pecho", [-9, 14, -13]], esp: ["pecho", [0, 14, -13.5]],
    cin: ["pelvis", [0, 9, -14.5]], cinI: ["pelvis", [15, 8, -6]], cinD: ["pelvis", [-15, 8, -6]], cinF: ["pelvis", [0, 8, 15]],
    axiI: ["pecho", [17, 10, -2]], axiD: ["pecho", [-17, 10, -2]],
    manD: ["antebrazoD", [-3, -3, -7]], manI: ["antebrazoI", [3, -3, -7]],     // mangas, al lado del codo
    munD: ["antebrazoD", [0, -20, -4.5]], munI: ["antebrazoI", [0, -20, -4.5]],
    braD: ["brazoD", [-2, -20, -7.5]], braI: ["brazoI", [2, -20, -7.5]],
    musD: ["musloD", [0, -22, -10.5]], musI: ["musloI", [0, -22, -10.5]], abd: ["pelvis", [0, 6, 14]]
}
var DE_BRAZO = /razo|mano|puno/, DE_PIERNA = /muslo|pierna|pie/

function tronco(q) {
    var B = {}, i
    B.R = prod(prod(giraY(90 - (q.g || 0)), giraX(q.i || 0)), giraZ(q.r || 0))
    var e = q.e || [0, 0, 0], c = q.c || [0, 0, 0]
    var medio = prod(prod(giraX(e[0] / 2), giraZ(e[1] / 2)), giraY(e[2] / 2)), cu = prod(prod(giraX(c[0] / 2), giraZ(c[1] / 2)), giraY(c[2] / 2))
    var h = { pelvis: { p: q.p, R: B.R } }
    h.vientre = { p: mas(q.p, lleva(B.R, VIENTRE)), R: prod(B.R, medio) }
    h.pecho = { p: mas(h.vientre.p, lleva(h.vientre.R, PECHO)), R: prod(h.vientre.R, medio) }
    h.cuello = { p: mas(h.pecho.p, lleva(h.pecho.R, CUELLO)), R: prod(h.pecho.R, cu) }
    h.cabeza = { p: mas(h.cuello.p, lleva(h.cuello.R, CABEZA)), R: prod(h.cuello.R, cu) }
    return h
}
function lugar(h, p) { return mas(h.p, lleva(h.R, p)) }

// De "cómo se escribió" a {p: punto, ...}. h: huesos propios; o: huesos del otro
function destino(d, q, h, o, pie) {
    if (typeof d === "string") d = { o: d }
    if (d.s) {
        var g = d.g === undefined ? (q.g || 0) + pie * 12 : d.g, R = giraY(90 - g), t = d.t || 0, F = prod(R, giraX(t))
        var bola = mas([d.s[0], d.h || 0, d.s[1]], lleva(R, [0, 0, 11]))
        return { p: menos(bola, lleva(F, [0, -TOBILLO, 11])), F: F, k: 1 }
    }
    if (d.m) return { p: d.m, k: 0 }
    if (d.l) return { p: lugar(pie ? h.pelvis : h.pecho, d.l), k: 0 }
    var n = d.o || d.y, a = AGARRES[n] || [n, [0, 0, 0]], en = d.y ? h : o
    return { p: lugar(en[a[0]] || h.pelvis, d.d || a[1]), k: 0 }
}
// En movimiento, mem recuerda el cuadro anterior: el codo, la rodilla y la mano no pueden cambiar de lugar de golpe.
var PASO_PUNTA = 9, PASO_POLO = 11
// Un hueso doble con bisagra. polo: hacia dónde apunta la articulación. Devuelve la articulación, la punta y los giros.
function bisagra(a, b, l1, l2, polo, tope, piso, mem) {
    if (mem && mem.b) {
        var ya = mas(mem.b, menos(a, mem.a)), va = menos(b, ya), lejos = largo(va)
        if (lejos > PASO_PUNTA) b = mas(ya, por(va, PASO_PUNTA / lejos))
    }
    var v = menos(b, a), d = largo(v), u = d > 0.01 ? por(v, 1 / d) : [0, -1, 0], falta = Math.max(0, d - (l1 + l2 - 0.4))
    var min = Math.sqrt(l1 * l1 + l2 * l2 + 2 * l1 * l2 * Math.cos(tope * RAD)), corto = Math.max(0, min - d)
    d = Math.min(Math.max(d, min), l1 + l2 - 0.4)
    var x = (d * d + l1 * l1 - l2 * l2) / (2 * d), alto = Math.sqrt(Math.max(0, l1 * l1 - x * x))
    var n = uni(menos(polo, por(u, esc(polo, u))))
    // si la rodilla o el codo quedan bajo el tatami, se abren hacia el costado lo justo
    var base = a[1] + u[1] * x
    if (alto > 1 && base + n[1] * alto < piso) {
        var mejor = n, k, w
        for (k = 3; k <= 90 && base + mejor[1] * alto < piso; k += 3)
            for (w = -1; w < 2; w += 2) { var c = alrededor(n, u, k * w); if (c[1] > mejor[1]) mejor = c }
        n = mejor
    }
    if (mem) {
        if (mem.n) {
            var m0 = uni(menos(mem.n, por(u, esc(mem.n, u)))), g = Math.atan2(esc(cruz(m0, n), u), esc(m0, n)) / RAD
            if (Math.abs(g) > PASO_POLO) n = alrededor(m0, u, g > 0 ? PASO_POLO : -PASO_POLO)
        }
        mem.n = n; mem.a = a; mem.b = mas(a, por(u, d))
    }
    return { m: mas(a, mas(por(u, x), por(n, alto))), b: mas(a, por(u, d)), u: u, n: n, falta: falta, corto: corto, doblez: 180 - Math.acos(Math.max(-1, Math.min(1, (l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2)))) / RAD }
}
function ejes(desde, hasta, X) { var Y = uni(menos(desde, hasta)); return [X, Y, cruz(X, Y)] }

function pierna(q, h, o, lado, D, mem) {          // lado: -1 derecha, 1 izquierda
    var L = lado < 0 ? "D" : "I", P = h.pelvis, a = lugar(P, [CADERA[0] * lado, CADERA[1], CADERA[2]]), d = D.p
    var u = uni(menos(d, a)), polo = arco(por(P.R[1], -1), u, P.R[2])
    polo = alrededor(polo, u, -lado * (D.ro === undefined ? 8 : D.ro))
    if (D.F && D.k) polo = mas(polo, por(uni([D.F[2][0], 0, D.F[2][2]]), 0.7 * D.k * (D.ro === undefined ? 1 : 0.2)))
    var r = bisagra(a, d, MUSLO, PIERNA, polo, RODILLA_MAX, 7, mem), X = uni(cruz(r.n, r.u))
    h["muslo" + L] = { p: a, R: ejes(a, r.m, X) }
    h["pierna" + L] = { p: r.m, R: ejes(r.m, r.b, X) }
    var F = prod(h["pierna" + L].R, giraX(D.pf === undefined ? 28 : D.pf))
    if (D.k) { var z = uni(entre(F[2], D.F[2], D.k)), x = uni(cruz(entre(F[1], D.F[1], D.k), z)); F = [x, cruz(z, x), z] }
    h["pie" + L] = { p: r.b, R: F }
    return r
}
function brazo(q, h, o, lado, D, mem) {
    var L = lado < 0 ? "D" : "I", P = h.pecho, H = [HOMBRO[0] * lado, HOMBRO[1], HOMBRO[2]], a = lugar(P, H), d = D.p
    // la mano abierta que llega al tatami se apoya plana: la muñeca se dobla
    var k = (D.a || 0) * Math.max(0, Math.min(1, (15 - d[1]) / 7))
    if (k) d = [d[0], mezclar(d[1], 4.5, k), d[2]]
    var u = uni(menos(d, a)), l2 = ANTEBRAZO + PALMA * (1 - k)
    a = mas(a, por(u, Math.min(6, Math.max(0, largo(menos(d, a)) - (BRAZO + l2 - 6)))))       // el hombro acompaña al brazo estirado
    u = uni(menos(d, a))
    var polo = alrededor(arco(por(P.R[1], -1), u, por(P.R[2], -1)), u, lado * (D.co === undefined ? 32 : D.co))
    var r = bisagra(a, d, BRAZO, l2, polo, CODO_MAX, 6, mem), X = uni(cruz(por(r.n, -1), r.u))
    h["brazo" + L] = { p: a, R: ejes(a, r.m, X) }
    h["antebrazo" + L] = { p: r.m, R: ejes(r.m, r.b, X) }
    var A = h["antebrazo" + L]
    var M = prod(A.R, giraY((D.w || 0) * -lado))
    if (k) {
        var dedos = uni([-A.R[1][0] + P.R[1][0] * 0.4, 0, -A.R[1][2] + P.R[1][2] * 0.4])
        var Y = uni(entre(M[1], por(dedos, -1), k)), Z = uni(cruz(entre(M[0], [0, lado, 0], k), Y)); M = [cruz(Y, Z), Y, Z]
    }
    h["mano" + L] = { p: lugar(A, [0, -ANTEBRAZO, 0]), R: M, a: D.a || 0 }
    return r
}

var LADOS = [["pd", -1, pierna], ["pi", 1, pierna], ["md", -1, brazo], ["mi", 1, brazo]]
function deQuien(d) { if (typeof d === "string") d = { o: d }; var n = d.o || d.y; return n ? { otro: !!d.o, h: (AGARRES[n] || [n])[0] } : null }
var CERO = { md: { l: [-20, -26, 12] }, mi: { l: [20, -26, 12] } }
function mezclar(a, b, t) { return a + (b - a) * t }
function terna(a, b, t) { a = a || [0, 0, 0]; b = b || [0, 0, 0]; return entre(a, b, t) }

// Las dos figuras a mitad de camino (t, de 0 a 1) entre las poses A y B: {t: tori, u: uke}
function resolver(A, B, t, mem) {
    var sale = {}, Q = {}, fallas = [], yo
    for (yo in { t: 1, u: 1 }) {
        if (!A[yo] || !B[yo]) continue
        var a = A[yo], b = B[yo], q = Q[yo] = { p: entre(a.p, b.p, t), g: mezclar(a.g || 0, b.g || 0, t), i: mezclar(a.i || 0, b.i || 0, t), r: mezclar(a.r || 0, b.r || 0, t), e: terna(a.e, b.e, t), c: terna(a.c, b.c, t) }
        q.p[1] += Math.sin(Math.PI * t) * (B.salto && B.salto[yo] || 0)
        sale[yo] = tronco(q)
        // nada del tronco atraviesa el tatami
        var abajo = Math.min(sale[yo].pelvis.p[1] - 11.5, sale[yo].pecho.p[1] - 11, lugar(sale[yo].pecho, [0, 20, 0])[1] - 10, lugar(sale[yo].cabeza, [0, 10, 1])[1] - 9)
        if (abajo < 0) { q.p[1] -= abajo; sale[yo] = tronco(q); if (abajo < -4) fallas.push([yo, "tronco bajo el tatami", -abajo]) }
    }
    var faltan = []
    for (yo in Q) LADOS.forEach(function (l) { faltan.push([yo, l]) })
    // primero lo que no depende de otro brazo o pierna; después, lo que agarra una manga o un tobillo
    for (var vuelta = 0; faltan.length && vuelta < 8; vuelta++) {
        faltan = faltan.filter(function (f) {
            var yo = f[0], l = f[1], otro = yo === "t" ? "u" : "t", a = A[yo][l[0]] || CERO[l[0]], b = B[yo][l[0]] || CERO[l[0]]
            var listo = [a, b].every(function (d) { var x = deQuien(d); return !x || (x.otro ? !sale[otro] || sale[otro][x.h] : sale[yo][x.h]) })
            if (!listo && vuelta < 7) return true
            var pie = l[0].charAt(0) === "p" ? -l[1] : 0
            var da = destino(a, A[yo], sale[yo], sale[otro] || {}, pie), db = a === b ? da : destino(b, B[yo], sale[yo], sale[otro] || {}, pie)
            var D = { p: entre(da.p, db.p, t), k: mezclar(da.k, db.k, t) }
            if (D.k) D.F = !da.F ? db.F : !db.F || a === b ? da.F : [entre(da.F[0], db.F[0], t), entre(da.F[1], db.F[1], t), entre(da.F[2], db.F[2], t)]
            // el pie que va de un apoyo a otro da un paso: se levanta en el camino
            if (da.F && db.F) D.p[1] += Math.sin(Math.PI * t) * Math.min(9, largo(menos(da.p, db.p)) * 0.22)
            ;["ro", "co", "pf", "w", "a"].forEach(function (k) {
                var x = a[k], y = b[k], n = { ro: 8, co: 32, pf: 28, w: 0, a: 0 }[k]
                if (x === undefined && y === undefined) return
                D[k] = mezclar(x === undefined ? n : x, y === undefined ? n : y, t)
            })
            var r = l[2](Q[yo], sale[yo], sale[otro], l[1], D, mem && (mem[yo + l[0]] = mem[yo + l[0]] || {}))
            if (r.falta > 3) fallas.push([yo, l[0] + " no llega", r.falta]); if (r.corto > 6) fallas.push([yo, l[0] + " muy doblado", r.corto])
            return false
        })
    }
    sale.fallas = fallas
    return sale
}

// ---------- La película de una fase ----------
// F: lista de cuadros {d: segundos, h: pausa al llegar, t, u}; el primero es de dónde sale.
function dura(F) { var s = 0; for (var i = 1; i < F.length; i++) s += F[i].d + (F[i].h || 0); return s }
function suavizar(x, v) { return v === 1 ? x * x : v === 2 ? 1 - (1 - x) * (1 - x) : v === 3 ? x : x * x * (3 - 2 * x) }
function cuadro(F, s, mem) {
    for (var i = 1; i < F.length; i++) {
        if (s < F[i].d) return resolver(F[i - 1], F[i], suavizar(Math.max(0, s) / F[i].d, F[i].v), mem)
        s -= F[i].d
        if (s < (F[i].h || 0)) break
        s -= F[i].h || 0
    }
    var u = F[Math.min(i, F.length - 1)]
    return resolver(u, u, 0, mem)
}
// Dónde está una parte: "t.manoI", con el centro de la mano, el pie o la cabeza
function punto(esc3, n) {
    var p = n.split("."), h = esc3[p[0]] && esc3[p[0]][p[1]]
    if (!h) return null
    var c = p[1].indexOf("mano") === 0 ? [0, -7, 0] : p[1].indexOf("pie") === 0 && p[1].length === 4 ? [0, -2, 5] : p[1] === "cabeza" ? [0, 10, 0] : p[1] === "pecho" ? [0, 12, 0] : p[1].length > 5 && DE_PIERNA.test(p[1]) ? [0, -20, 0] : [0, 0, 0]
    return lugar(h, c)
}
// El recorrido de una parte durante la fase, para la flecha
function recorrido(F, n, m) {
    var r = [], T = dura(F)
    for (var i = 0; i <= m; i++) { var p = punto(cuadro(F, T * i / m), n); if (p) r.push(p) }
    return r
}

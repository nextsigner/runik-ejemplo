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
//   y además: ro rodilla o co codo hacia afuera en grados; cp [x, y, z] hacia dónde apunta el codo, desde el propio pecho, o la rodilla, desde la propia cadera; pf punta del pie estirada; a 1 mano abierta; w giro de la palma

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

function deCuaternion(q) {
    var w = q[0], x = q[1], y = q[2], z = q[3]
    return [[1 - 2 * (y * y + z * z), 2 * (x * y + w * z), 2 * (x * z - w * y)], [2 * (x * y - w * z), 1 - 2 * (x * x + z * z), 2 * (y * z + w * x)], [2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y)]]
}
// El pie y la mano, en movimiento, no giran más de tope grados por cuadro respecto de la pierna o del antebrazo
function frena(mem, padre, R, tope) {
    if (!mem) return R
    var T = [[padre[0][0], padre[1][0], padre[2][0]], [padre[0][1], padre[1][1], padre[2][1]], [padre[0][2], padre[1][2], padre[2][2]]], q = cuaternion(prod(T, R)), v = mem.q
    if (v) {
        var c = v[0] * q[0] + v[1] * q[1] + v[2] * q[2] + v[3] * q[3], s = c < 0 ? -1 : 1, g = 2 * Math.acos(Math.min(1, Math.abs(c))) / RAD, t = tope * mem.de.k / Math.max(g, 0.001)
        if (t < 1) {
            var a = Math.acos(Math.min(1, Math.abs(c))), A = Math.sin((1 - t) * a) / Math.sin(a), B = s * Math.sin(t * a) / Math.sin(a)
            q = [0, 1, 2, 3].map(function (i) { return v[i] * A + q[i] * B })
        }
    }
    mem.q = q
    return prod(padre, deCuaternion(q))
}

// ---------- Agarres del judogi: hueso y lugar ----------
var AGARRES = {
    solI: ["pecho", [4.3, 14, 14.5]], solD: ["pecho", [-4.3, 14, 13.8]], // el eri, a la altura de la clavícula
    altI: ["pecho", [6.4, 22, 12]], altD: ["pecho", [-6.4, 22, 11.2]],   // el eri bien arriba, contra el cuello
    bajI: ["pecho", [1.4, 3, 15]], bajD: ["pecho", [-1.4, 3, 14.4]],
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
        var tope1 = PASO_PUNTA * mem.de.k
        if (lejos > tope1) b = mas(ya, por(va, tope1 / lejos))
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
            var tope2 = PASO_POLO * mem.de.k
            if (Math.abs(g) > tope2) n = alrededor(m0, u, g > 0 ? tope2 : -tope2)
        }
        mem.n = n; mem.a = a; mem.b = mas(a, por(u, d))
    }
    return { m: mas(a, mas(por(u, x), por(n, alto))), b: mas(a, por(u, d)), u: u, n: n, falta: falta, corto: corto, doblez: 180 - Math.acos(Math.max(-1, Math.min(1, (l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2)))) / RAD }
}
function ejes(desde, hasta, X) { var Y = uni(menos(desde, hasta)); return [X, Y, cruz(X, Y)] }

function hacia(P, v, u) { var w = lleva(P.R, v); return uni(menos(w, por(u, esc(w, u)))) }
function pierna(q, h, o, lado, D, mem) {          // lado: -1 derecha, 1 izquierda
    var L = lado < 0 ? "D" : "I", P = h.pelvis, a = lugar(P, [CADERA[0] * lado, CADERA[1], CADERA[2]]), d = D.p
    var u = uni(menos(d, a)), polo = arco(por(P.R[1], -1), u, P.R[2])
    polo = alrededor(polo, u, -lado * (D.ro === undefined ? 8 : D.ro))
    if (D.F && D.k) polo = mas(polo, por(uni([D.F[2][0], 0, D.F[2][2]]), 0.7 * D.k * (D.ro === undefined ? 1 : 0.2)))
    if (D.cp) polo = entre(uni(menos(polo, por(u, esc(polo, u)))), hacia(P, D.cp, u), D.ck)
    if (D.gira) polo = alrededor(polo, u, D.gira)
    var r = bisagra(a, d, MUSLO, PIERNA, polo, RODILLA_MAX, 7, mem), X = uni(cruz(r.n, r.u))
    h["muslo" + L] = { p: a, R: ejes(a, r.m, X) }
    h["pierna" + L] = { p: r.m, R: ejes(r.m, r.b, X) }
    var F = prod(h["pierna" + L].R, giraX(D.pf === undefined ? 28 : D.pf))
    if (D.k) { var z = uni(entre(F[2], D.F[2], D.k)), x = uni(cruz(entre(F[1], D.F[1], D.k), z)); F = [x, cruz(z, x), z] }
    h["pie" + L] = { p: r.b, R: frena(mem, h["pierna" + L].R, F, 14) }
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
    if (D.cp) polo = entre(uni(menos(polo, por(u, esc(polo, u)))), hacia(P, D.cp, u), D.ck)
    if (D.gira) polo = alrededor(polo, u, lado * D.gira)
    var r = bisagra(a, d, BRAZO, l2, polo, CODO_MAX, 6, mem), X = uni(cruz(por(r.n, -1), r.u))
    h["brazo" + L] = { p: a, R: ejes(a, r.m, X) }
    h["antebrazo" + L] = { p: r.m, R: ejes(r.m, r.b, X) }
    var A = h["antebrazo" + L]
    var M = prod(A.R, giraY((D.w || 0) * -lado))
    if (k) {
        var dedos = uni([-A.R[1][0] + P.R[1][0] * 0.4, 0, -A.R[1][2] + P.R[1][2] * 0.4])
        var Y = uni(entre(M[1], por(dedos, -1), k)), Z = uni(cruz(entre(M[0], [0, lado, 0], k), Y)); M = [cruz(Y, Z), Y, Z]
    }
    h["mano" + L] = { p: lugar(A, [0, -ANTEBRAZO, 0]), R: frena(mem, A.R, M, 14), a: D.a || 0 }
    return r
}

var LADOS = [["pd", -1, pierna], ["pi", 1, pierna], ["md", -1, brazo], ["mi", 1, brazo]]
function deQuien(d) { if (typeof d === "string") d = { o: d }; var n = d.o || d.y; return n ? { otro: !!d.o, h: (AGARRES[n] || [n])[0] } : null }
var CERO = { md: { l: [-20, -26, 12] }, mi: { l: [20, -26, 12] } }
function mezclar(a, b, t) { return a + (b - a) * t }
function terna(a, b, t) { a = a || [0, 0, 0]; b = b || [0, 0, 0]; return entre(a, b, t) }

// Resuelve los dos cuerpos. K[yo] = {q: tronco ya mezclado, A, B: poses de donde salen y a donde van los brazos y las piernas,
//   l: {pd: [avance, paso], ...}}: cuánto avanzó cada uno, de 0 a 1, y cuánto se aparta en el camino. pasos: cuadros de 1/60 que pasaron
function resolver(K, mem, pasos) {
    var sale = {}, fallas = [], yo
    if (mem) mem.k = pasos || 1
    for (yo in K) {
        var q = K[yo].q
        sale[yo] = tronco(q)
        // nada del tronco atraviesa el tatami
        var abajo = Math.min(sale[yo].pelvis.p[1] - 11.5, sale[yo].pecho.p[1] - 11, lugar(sale[yo].pecho, [0, 20, 0])[1] - 10, lugar(sale[yo].cabeza, [0, 10, 1])[1] - 9)
        if (abajo < 0) { q.p[1] -= abajo; sale[yo] = tronco(q); if (abajo < -4) fallas.push([yo, "tronco bajo el tatami", -abajo]) }
    }
    var faltan = []
    for (yo in K) LADOS.forEach(function (l) { faltan.push([yo, l]) })
    // primero lo que no depende de otro brazo o pierna; después, lo que agarra una manga o un tobillo
    for (var vuelta = 0; faltan.length && vuelta < 8; vuelta++) {
        faltan = faltan.filter(function (f) {
            var yo = f[0], l = f[1], otro = yo === "t" ? "u" : "t", A = K[yo].A, B = K[yo].B, a = A[l[0]] || CERO[l[0]], b = B[l[0]] || CERO[l[0]]
            var listo = [a, b].every(function (d) { var x = deQuien(d); return !x || (x.otro ? !sale[otro] || sale[otro][x.h] : sale[yo][x.h]) })
            if (!listo && vuelta < 7) return true
            var t = K[yo].l[l[0]], pie = l[0].charAt(0) === "p" ? -l[1] : 0, vuelo = Math.sin(Math.PI * t)
            var da = destino(a, A, sale[yo], sale[otro] || {}, pie), db = a === b && A === B ? da : destino(b, B, sale[yo], sale[otro] || {}, pie)
            var D = { p: entre(da.p, db.p, t), k: mezclar(da.k, db.k, t) }, lejos = largo(menos(da.p, db.p))
            if (D.k) D.F = !da.F ? db.F : !db.F || da === db ? da.F : [entre(da.F[0], db.F[0], t), entre(da.F[1], db.F[1], t), entre(da.F[2], db.F[2], t)]
            if (da.F && db.F && vuelo > 0.001 && lejos > 2) {
                // un paso: despega el talón, el pie viaja bajo y apoya primero la punta
                D.p[1] += vuelo * Math.min(7, lejos * 0.17)
                D.F = prod(D.F, giraX(Math.min(26, lejos * 0.9) * Math.sin(Math.PI * Math.min(1, t * 1.25))))
            } else if (!pie && a !== b && vuelo > 0.001 && lejos > 12) {
                // la mano que cambia de agarre no va derecho: se abre un poco hacia adelante
                D.p = mas(D.p, por(sale[yo].pecho.R[2], vuelo * Math.min(7, lejos * 0.15)))
            }
            ;["ro", "co", "pf", "w", "a"].forEach(function (k) {
                var x = a[k], y = b[k], n = { ro: 8, co: 32, pf: 28, w: 0, a: 0 }[k]
                if (x === undefined && y === undefined) return
                D[k] = mezclar(x === undefined ? n : x, y === undefined ? n : y, t)
            })
            if (a.cp || b.cp) { D.cp = !a.cp ? b.cp : !b.cp ? a.cp : entre(a.cp, b.cp, t); D.ck = !a.cp ? t : !b.cp ? 1 - t : 1 }
            var aj = K[yo].aj
            if (aj) { var n = AJ_LADO[l[0]]; D.gira = aj[n] * 3; D.p = [D.p[0] + aj[n + 1] / 4, D.p[1] + aj[n + 2] / 4, D.p[2] + aj[n + 3] / 4] }
            var r = l[2](K[yo].q, sale[yo], sale[otro], l[1], D, mem && (mem[yo + l[0]] = mem[yo + l[0]] || { de: mem }))
            if (r.falta > 3) fallas.push([yo, l[0] + " no llega", r.falta]); if (r.corto > 6) fallas.push([yo, l[0] + " muy doblado", r.corto])
            return false
        })
    }
    sale.fallas = fallas
    return sale
}
// Una pose quieta
function quieta(P) {
    var K = {}
    for (var yo in { t: 1, u: 1 }) if (P[yo]) { var a = P[yo]; K[yo] = { q: { p: a.p.slice(), g: a.g || 0, i: a.i || 0, r: a.r || 0, e: a.e, c: a.c }, A: a, B: a, l: { pd: 0, pi: 0, md: 0, mi: 0 } } }
    return resolver(K)
}

// ---------- Ajustes para que los cuerpos no se atraviesen ----------
// Los calcula herramientas/ajustar.js y están en ajustes.js, por tramo. Por cuerpo son 22 números: cadera x y z (cuartos de cm),
// espalda adelante, costado y giro (medios grados), y por cada pie y mano: giro de la rodilla o el codo (de a 3 grados) y corrimiento x y z
var AJ = 22, AJ_LADO = { pd: 6, pi: 10, md: 14, mi: 18 }
function ajuste(F, s) {
    var z = tramo(F, s), k = F[z[0]].aj, A = null, B, t, i
    for (i = z[0] - 1; i >= 0 && !A; i--) if (F[i].aj) A = F[i].aj[F[i].aj.length - 1]
    if (!k) return A
    var x = z[1] * k.length, n = Math.min(k.length - 1, Math.floor(x)); t = x - n
    if (n > 0) A = k[n - 1]
    B = k[n]
    if (!A) A = B
    t = t * t * (3 - 2 * t) * 0.5 + t * 0.5
    var r = new Array(B.length)
    for (i = 0; i < B.length; i++) r[i] = A[i] + (B[i] - A[i]) * t
    return r
}

// ---------- El movimiento ----------
// Una película es una lista de poses clave {d: segundos, h: pausa al llegar, t, u}; la primera es de dónde sale.
// Entre una y otra nada se mueve en bloque. Cada parte sigue su propia curva, que pasa por las poses clave sin frenar en ellas
// (solo frena donde hay una pausa), y con su propio atraso: la cabeza de tori mira primero, la cadera manda, la espalda y las manos siguen.
var COLA = 0.2
var ATRASO = { t: { p: 0, g: 0, i: 0.02, r: 0.02, e: 0.06, c: -0.07, pie: -0.03, mano: 0.03 }, u: { p: 0.03, g: 0.03, i: 0.03, r: 0.04, e: 0.02, c: 0.1, pie: 0.06, mano: 0.04 } }
function dura(F) { var s = COLA; for (var i = 1; i < F.length; i++) s += F[i].d + (F[i].h || 0); return s }

function tiempos(F) {
    if (F[0].en !== undefined && F.listo) return
    var s = 0
    F.forEach(function (k, i) { s += i ? k.d : 0; k.en = s; s += i ? k.h || 0 : 0; k.va = s })
    F.listo = true
}
// Curva por los valores v (uno por pose), sin pasarse de largo. golpe: poses en las que llega con toda la velocidad
function curva(F, v, i, x, golpe) {
    var D = F[i].en - F[i - 1].va
    function pend(k) { return (v(k) - v(k - 1)) / (F[k].en - F[k - 1].va) }
    function tang(k, llega) {
        if (llega && golpe && golpe(k)) return pend(k) * 1.6
        if (k <= 0 || k >= F.length - 1 || F[k].h > 0.04 || golpe && golpe(k)) return 0
        var a = pend(k), b = pend(k + 1)
        return a * b <= 0 ? 0 : 3 * a * b / (a + b + Math.max(Math.abs(a), Math.abs(b)) * (a > 0 ? 1 : -1))
    }
    var A = v(i - 1), B = v(i)
    if (A === B) return A
    var m = tang(i - 1, false) * D, n = tang(i, true) * D, x2 = x * x, x3 = x2 * x
    return (2 * x3 - 3 * x2 + 1) * A + (x3 - 2 * x2 + x) * m + (3 * x2 - 2 * x3) * B + (x3 - x2) * n
}
// En qué tramo cae el momento s: [i, avance], entre la pose i - 1 y la i
function tramo(F, s) {
    var n = F.length - 1
    for (var i = 1; i <= n; i++) if (s < F[i].en) return [i, Math.max(0, s - F[i - 1].va) / (F[i].en - F[i - 1].va)]
    return [n, 1]
}
function viaja(P, Q, l) { var a = P[l], b = Q[l]; return a !== b && a && b && a.s && b.s && Math.abs(a.s[0] - b.s[0]) + Math.abs(a.s[1] - b.s[1]) > 7 }
// Todo el cuerpo en el momento s
function cuadro(F, s, mem, pasos) {
    tiempos(F)
    if (F.length < 2) return quieta(F[0])
    var K = {}, aj = ajuste(F, s)
    for (var yo in ATRASO) {
        if (!F[0][yo]) continue
        var L = ATRASO[yo], cae = function (k) { return k > 0 && F[k][yo].cae && !F[k - 1][yo].cae }
        var num = function (atraso, f) { var z = tramo(F, s - atraso); return curva(F, f, z[0], z[1], cae) }
        var tres = function (n, atraso) { var z = tramo(F, s - atraso); return [0, 1, 2].map(function (j) { return curva(F, function (k) { return (F[k][yo][n] || [0, 0, 0])[j] }, z[0], z[1], cae) }) }
        var uno = function (n) { return num(L[n], function (k) { return F[k][yo][n] || 0 }) }
        var q = { p: tres("p", L.p), g: uno("g"), i: uno("i"), r: uno("r"), e: tres("e", L.e), c: tres("c", L.c) }
        // respira, y al caer rebota apenas
        var aire = Math.sin(s * 2.1 + (yo === "u" ? 0.6 : 0)) - (yo === "u" ? 0.565 : 0)
        q.e = [q.e[0] - aire * 0.9, q.e[1], q.e[2]]; q.p = [q.p[0], q.p[1] + aire * 0.25, q.p[2]]
        for (var k = 1; k < F.length; k++) if (cae(k) && s > F[k].en + L.p) { var x = s - F[k].en - L.p; q.p[1] += 3.4 * Math.exp(-7 * x) * Math.abs(Math.sin(12 * x)) }
        var za = tramo(F, s - L.pie), zm = tramo(F, s - L.mano), l = {}
        // con dos pasos en el mismo tramo, primero va un pie y después el otro
        var A = F[za[0] - 1][yo], B = F[za[0]][yo], dos = viaja(A, B, "pd") && viaja(A, B, "pi"), primero = B.primero || "pd"
        ;["pd", "pi", "md", "mi"].forEach(function (m) {
            var pie = m.charAt(0) === "p", z = pie ? za : zm, x = z[1], i = z[0]
            if (pie && dos) { x = Math.max(0, Math.min(1, (x - (m === primero ? 0 : 0.36)) / 0.64)); l[m] = x * x * (3 - 2 * x); return }
            // sigue de largo si la pose siguiente también lo mueve
            var entra = i > 1 && !(F[i - 1].h > 0.04) && F[i - 2][yo][m] !== F[i - 1][yo][m] ? 0.8 : 0
            var sigue = cae(i) ? 1.6 : i < F.length - 1 && !(F[i].h > 0.04) && F[i + 1][yo][m] !== F[i][yo][m] ? 0.8 : 0
            var x2 = x * x, x3 = x2 * x
            l[m] = Math.max(0, Math.min(1, (x3 - 2 * x2 + x) * entra + 3 * x2 - 2 * x3 + (x3 - x2) * sigue))
        })
        var mio = null
        if (aj) {
            mio = yo === "t" ? aj : aj.slice(AJ)
            q.p = [q.p[0] + mio[0] / 4, q.p[1] + mio[1] / 4, q.p[2] + mio[2] / 4]
            q.e = [q.e[0] + mio[3] / 2, q.e[1] + mio[4] / 2, q.e[2] + mio[5] / 2]
        }
        K[yo] = { q: q, A: A, B: B, l: l, aj: mio, Am: F[zm[0] - 1][yo], Bm: F[zm[0]][yo] }
        if (za[0] !== zm[0]) {      // manos y pies pueden ir por tramos distintos
            K[yo].A = junto(A, K[yo].Am); K[yo].B = junto(B, K[yo].Bm)
        }
    }
    return resolver(K, mem, pasos)
}
function junto(pies, manos) { return { g: pies.g, pd: pies.pd, pi: pies.pi, md: manos.md, mi: manos.mi } }

// ---------- Rodaje: 60 posturas por segundo de movimiento, que se calculan una vez y quedan guardadas ----------
// En cámara lenta se pasa de una a otra de a poco, así que se ve igual de fluida.
var HUESOS = ["pelvis", "vientre", "pecho", "cuello", "cabeza", "brazoD", "antebrazoD", "manoD", "brazoI", "antebrazoI", "manoI", "musloD", "piernaD", "pieD", "musloI", "piernaI", "pieI"]
var POR_SEGUNDO = 60
function rodar(F) { tiempos(F); return { F: F, dura: dura(F), n: Math.ceil(dura(F) * POR_SEGUNDO), listos: [], mem: {} } }
function guardar(S) {
    var r = {}
    for (var yo in ATRASO) {
        if (!S[yo]) continue
        var L = []
        HUESOS.forEach(function (h) { var x = S[yo][h], q = cuaternion(x.R); L.push(x.p[0], x.p[1], x.p[2], q[0], q[1], q[2], q[3], x.a || 0) })
        r[yo] = L
    }
    return r
}
function postura(P, k) {
    k = Math.max(0, Math.min(P.n, k))
    while (P.listos.length <= k) P.listos.push(guardar(cuadro(P.F, P.listos.length / POR_SEGUNDO, P.mem)))
    return P.listos[k]
}
// Las posturas a los s segundos: para cada cuerpo, 8 números por hueso (posición, giro y mano abierta)
function ver(P, s) {
    var x = Math.max(0, Math.min(P.n, s * POR_SEGUNDO)), k = Math.floor(x), t = x - k, A = postura(P, k)
    if (t < 0.02 || k >= P.n) return A
    var B = postura(P, k + 1), r = {}
    for (var yo in A) {
        var a = A[yo], b = B[yo], L = new Array(a.length)
        for (var i = 0; i < a.length; i += 8) {
            L[i] = a[i] + (b[i] - a[i]) * t; L[i + 1] = a[i + 1] + (b[i + 1] - a[i + 1]) * t; L[i + 2] = a[i + 2] + (b[i + 2] - a[i + 2]) * t
            var g = a[i + 3] * b[i + 3] + a[i + 4] * b[i + 4] + a[i + 5] * b[i + 5] + a[i + 6] * b[i + 6] < 0 ? -t : t, m = 0, j
            for (j = 3; j < 7; j++) { L[i + j] = a[i + j] * (1 - t) + b[i + j] * g; m += L[i + j] * L[i + j] }
            m = Math.sqrt(m); for (j = 3; j < 7; j++) L[i + j] /= m
            L[i + 7] = a[i + 7]
        }
        r[yo] = L
    }
    return r
}
// La técnica entera, de corrido: las tres fases en una sola película, sin las pausas del medio. cortes: cuándo empieza cada fase
function unir(fases) {
    var F = [fases[0].c[0]], s = 0, cortes = [0]
    fases.forEach(function (f, n) {
        if (n) cortes.push(s)
        f.c.slice(1).forEach(function (k) {
            var r = {}; for (var x in k) r[x] = k[x]
            r.h = Math.min(0.12, k.h || 0) * (n === 2 ? 1 : 0); s += r.d + r.h; F.push(r)
        })
    })
    F.forEach(function (k) { delete k.en })
    F[0] = { d: 0, t: F[0].t, u: F[0].u }
    return { F: F, cortes: cortes }
}
// El centro de una parte: "t.manoI", "u.pecho"
function centro(h) { return h.indexOf("mano") === 0 ? [0, -7, 0] : h === "pieD" || h === "pieI" ? [0, -2, 5] : h === "cabeza" ? [0, 10, 0] : h === "pecho" ? [0, 12, 0] : DE_PIERNA.test(h) ? [0, -20, 0] : [0, 0, 0] }
function punto(S, n) { var p = n.split("."), h = S[p[0]] && S[p[0]][p[1]]; return h ? lugar(h, centro(p[1])) : null }
// Lo mismo, en las posturas que devuelve ver()
function puntoDe(V, n) {
    var p = n.split("."), L = V[p[0]], i = HUESOS.indexOf(p[1]) * 8
    if (!L || i < 0) return null
    var c = centro(p[1]), w = L[i + 3], q = [L[i + 4], L[i + 5], L[i + 6]], t = por(cruz(q, c), 2)
    return mas([L[i], L[i + 1], L[i + 2]], mas(c, mas(por(t, w), cruz(q, t))))
}
// El recorrido de una parte durante la fase, para la flecha: 14 puntos parejos y la punta. null si casi no se mueve
function recorrido(F, n) {
    var P = rodar(F), L = [], ac = [0], i, r = []
    for (i = 0; i <= P.n; i++) L.push(puntoDe(postura(P, i), n))
    for (i = 1; i < L.length; i++) ac.push(ac[i - 1] + largo(menos(L[i], L[i - 1])))
    var T = ac[ac.length - 1]
    if (T < 18) return null
    for (i = 0; i <= 14; i++) {
        var d = T * i / 14, k = 1
        while (k < ac.length - 1 && ac[k] < d) k++
        r.push(entre(L[k - 1], L[k], Math.min(1, (d - ac[k - 1]) / Math.max(0.001, ac[k] - ac[k - 1]))))
    }
    return r
}

// ---------- Contactos ----------
// Dónde se tocan dos partes, para las esferas rojas. Se escriben así (ver contactos.js):
//   "t.manoD:2"                         esa parte, con fuerza 1, 2 o 3. Si es una mano, solo mientras toca al otro o al tatami
//   "t.pelvis~u.pelvis,u.musloD:3"      el punto entre la primera y lo más cercano de las otras. Se apaga cuando se separan
// Cada parte es una cápsula: hueso, desde, hasta y radio
var PARTES = { pelvis: ["pelvis", [-5.5, -3, 0], [5.5, -3, 0], 11.5], vientre: ["vientre", [-4.5, 8, 0], [4.5, 8, 0], 11], pecho: ["pecho", [-7, 10, 0], [7, 10, 0], 11.5], hombros: ["pecho", [-9, 19, 0], [9, 19, 0], 9.5],
    cuello: ["cuello", [0, 0, 0], [0, 7, 1], 6], cabeza: ["cabeza", [0, 8, 1], [0, 12, 1], 9] }
;["D", "I"].forEach(function (l) {
    PARTES["brazo" + l] = ["brazo" + l, [0, -4, 0], [0, -29, 0], 6.5]; PARTES["antebrazo" + l] = ["antebrazo" + l, [0, 0, 0], [0, -24, 0], 5]; PARTES["codo" + l] = ["antebrazo" + l, [0, 0, 0], [0, -1, 0], 6]
    PARTES["mano" + l] = ["mano" + l, [0, -5, 0], [0, -8, 0], 3.5]; PARTES["muslo" + l] = ["muslo" + l, [0, -10, 0], [0, -43, 0], 8.5]
    PARTES["pierna" + l] = ["pierna" + l, [0, -4, 0], [0, -36, 0], 7]; PARTES["pie" + l] = ["pie" + l, [0, -3, -3], [0, -5, 13], 4]
})
function capsula(V, n) {
    var p = n.split("."), L = V[p[0]], c = PARTES[p[1]]
    if (!L || !c) return null
    var i = HUESOS.indexOf(c[0]) * 8, w = L[i + 3], q = [L[i + 4], L[i + 5], L[i + 6]]
    function en(v) { var t = por(cruz(q, v), 2); return mas([L[i], L[i + 1], L[i + 2]], mas(v, mas(por(t, w), cruz(q, t)))) }
    return [en(c[1]), en(c[2]), c[3]]
}
// Los puntos más cercanos de dos segmentos
function cercanos(a, b) {
    var u = menos(a[1], a[0]), v = menos(b[1], b[0]), r = menos(a[0], b[0]), A = esc(u, u), B = esc(u, v), C = esc(v, v), D = esc(u, r), F = esc(v, r), den = A * C - B * B
    function lim(x) { return x < 0 ? 0 : x > 1 ? 1 : x }
    var s = den > 0.02 * A * C ? lim((B * F - C * D) / den) : 0.5, t = lim((B * s + F) / C); s = lim((B * t - D) / A)
    return [mas(a[0], por(u, s)), mas(b[0], por(v, t))]
}
// {p: punto, f: fuerza de 0 a 1, tipo: 1 a 3} o null
var leidos = {}
var CUERPO = Object.keys(PARTES)
function tocando(V, n, A, medio) {
    var otro = n.charAt(0) === "t" ? "u" : "t", menor = medio[1] - 5
    if (V[otro]) for (var i = 0; i < CUERPO.length; i++) { var B = capsula(V, otro + "." + CUERPO[i]), k = cercanos(A, B); menor = Math.min(menor, largo(menos(k[0], k[1])) - A[2] - B[2]) }
    return Math.max(0, Math.min(1, 1 - (menor - 4) / 6))
}
function contacto(V, texto) {
    var c = leidos[texto]
    if (!c) { var x = texto.split(":"), y = x[0].split("~"); c = leidos[texto] = { a: y[0].split(","), b: y[1] ? y[1].split(",") : null, f: Number(x[1] || 2) } }
    var P = [0, 0, 0], suma = 0, cerca = 1e9, i, j
    for (i = 0; i < c.a.length; i++) {
        var A = capsula(V, c.a[i])
        if (!A) return null
        if (!c.b) { var medio = entre(A[0], A[1], 0.5); return { p: medio, f: c.a[0].indexOf("mano") < 0 ? 1 : tocando(V, c.a[0], A, medio), tipo: c.f } }
        for (j = 0; j < c.b.length; j++) {
            var B = capsula(V, c.b[j])
            if (!B) return null
            var k = cercanos(A, B), d = largo(menos(k[0], k[1])), hueco = d - A[2] - B[2]
            // el punto queda entre las dos superficies; si hay varias partes cerca, manda la que más toca
            var w = Math.exp(-Math.max(-8, hueco) / 2.5), m = entre(k[0], k[1], d > 0.1 ? Math.max(0, Math.min(1, (A[2] + hueco / 2) / d)) : 0.5)
            P = mas(P, por(m, w)); suma += w; cerca = Math.min(cerca, hueco)
        }
    }
    return { p: por(P, 1 / suma), f: Math.max(0, Math.min(1, 1 - (cerca - 3) / 11)), tipo: c.f }
}

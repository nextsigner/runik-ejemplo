.pragma library
// Los movimientos de las 91 técnicas en 3D. Cómo se escribe una pose está explicado en esqueleto.js.
// Tori, de azul, empieza a la derecha y uke, de blanco, a la izquierda: así el lado derecho de uke, donde pasa casi todo, queda a la vista.
//
// M[id] = {k: [kuzushi, tsukuri, kake], cam, pt, fl, ini}
//   cada fase es una lista de poses clave {d: segundos, h: pausa, t: {...}, u: {...}}. Cada una dice solo lo que cambia de la anterior.
//   Lo que pasa entre una pose y otra lo hace cuadro(), en esqueleto.js, a 60 posturas por segundo.
//   cam: [giro, altura, distancia, a qué altura mira]; de costado sigue a los dos. pt: contactos marcados en cada fase. fl: partes con flecha de recorrido ("t.pieD")
//   ini: la pose de la que se sale (si no está, los dos de pie, con el agarre básico)
// Para mirarlos en la PC: pruebas/ver.js

// Qué malla va en cada hueso y con qué material. Las manos tienen dos: cerrada (0) y abierta (1)
var PIEZAS = [["pelvis","pelvis_gi","gi"],["pelvis","pelvis_cinto","cinto"],["pelvis","pelvis_solapa","solapa"],["vientre","vientre_gi","gi"],["vientre","vientre_solapa","solapa"],
    ["pecho","pecho_gi","gi"],["pecho","pecho_solapa","solapa"],["pecho","pecho_piel","piel"],["cuello","cuello_piel","piel"],["cabeza","cabeza_piel","piel"],["cabeza","cabeza_pelo","pelo"],["cabeza","cabeza_cara","cara"],["cabeza","cabeza_ojo","ojo"]]
;["D","I"].forEach(function (l) { PIEZAS.push(["brazo"+l,"brazo_gi","gi"],["antebrazo"+l,"antebrazo_gi","gi"],["antebrazo"+l,"antebrazo_piel","piel"],["mano"+l,"puno"+l+"_piel","piel",0],["mano"+l,"mano"+l+"_piel","piel",1],
    ["muslo"+l,"muslo_gi","gi"],["pierna"+l,"pierna_gi","gi"],["pierna"+l,"pierna_piel","piel"],["pie"+l,"pie"+l+"_piel","piel"]) })

function s(x, z, g, t, h) { var r = { s: [x, z] }; if (g !== undefined && g !== null) r.g = g; if (t) r.t = t; if (h) r.h = h; return r }
function m(x, y, z, e) { return con({ m: [x, y, z] }, e) }
function l(x, y, z, e) { return con({ l: [x, y, z] }, e) }
function o(h, x, y, z, e) { return con({ o: h, d: [x, y, z] }, e) }
function yo(h, x, y, z, e) { return con({ y: h, d: [x, y, z] }, e) }
function ag(n, e) { return con({ o: n }, e) }
function con(a, b) { var r = {}, k; for (k in a) r[k] = a[k]; for (k in b || {}) r[k] = b[k]; return r }
var AB = { a: 1 }

// ---------- De dónde se sale ----------
var PIE = {
    t: { p: [31, 94, 0], g: 180, i: 2, r: 0, e: [3, 0, 0], c: [4, 0, 0], pd: s(26, -11), pi: s(36, 11), md: "solI", mi: "manD" },
    u: { p: [-31, 94, 0], g: 0, i: 2, r: 0, e: [3, 0, 0], c: [4, 0, 0], pd: s(-26, 11), pi: s(-36, -11), md: "solI", mi: "manD" } }
var SOLO = { t: { p: [0, 95, 0], g: 90, i: 0, r: 0, e: [0, 0, 0], c: [0, 0, 0], pd: s(-10, 0, 102), pi: s(10, 0, 78), md: l(-24, -36, 6, { a: 1, co: 12 }), mi: l(24, -36, 6, { a: 1, co: 12 }) } }

// ---------- Desequilibrios (kuzushi) ----------
// Hacia adelante, en puntas de pie
function adelante() { return [{ d: 1, t: { p: [36, 91, 0], i: -4, pd: s(34, -12), pi: s(46, 12), md: ag("solI", { co: 60 }), mi: ag("manD", { co: 60 }) },
    u: { p: [-22, 99, 0], i: 14, e: [-6, 0, 0], c: [-10, 0, 0], pd: s(-28, 11, 0, 38), pi: s(-34, -11, 0, 38) } }] }
// Hacia su esquina delantera derecha: el peso, en el pie derecho
function esquina() { return [{ d: 1, t: { p: [38, 91, 6], g: 176, i: -4, pd: s(38, -12), pi: s(44, 16), md: ag("solI", { co: 60 }), mi: ag("manD", { co: 65 }) },
    u: { p: [-20, 97, 7], i: 13, r: 6, e: [-4, 4, 0], c: [-8, 0, 0], pd: s(-24, 12, 0, 34), pi: s(-40, -11, 0, 52) } }] }
// Hacia atrás, sobre los talones
function atras() { return [{ d: 1, t: { p: [14, 91, 0], i: 7, pd: s(4, -12), pi: s(28, 12) }, u: { p: [-38, 92, 0], i: -11, e: [-5, 0, 0], c: [10, 0, 0], pd: s(-28, 11, 0, -14), pi: s(-32, -11, 0, -14) } }] }
// Hacia el talón derecho
function atrasDerecha() { return [{ d: 1, t: { p: [13, 91, 10], g: 184, i: 7, pd: s(16, 0), pi: s(4, 30) }, u: { p: [-37, 91, 5], i: -10, r: 7, e: [-4, 4, 0], c: [8, 0, 0], pd: s(-27, 12, 0, -14), pi: s(-32, -11, 0, 14) } }] }
function atrasIzquierda() { return [{ d: 1, t: { p: [14, 91, -4], g: 178, i: 7, pd: s(8, -14), pi: s(30, 10) }, u: { p: [-38, 91, -5], i: -10, r: -7, e: [-4, -4, 0], c: [8, 0, 0], pd: s(-28, 12, 0, 14), pi: s(-28, -13, 0, -14) } }] }

// ---------- Uke en el aire ----------
var ESTIRADO = { pd: l(-10, -84, -8), pi: l(11, -82, -16) }
// Uke tendido de espaldas: la cadera en (x, z), con los pies hacia el rumbo g. Si cayó hacia adelante dio la vuelta (270); si cayó hacia atrás, -90
function tendido(x, z, g, i, q) {
    var c = Math.cos(g * Math.PI / 180), n = Math.sin(g * Math.PI / 180)
    function w(a, b) { return [x + c * a - n * b, z + n * a + c * b] }           // a: hacia los pies; b: hacia su derecha
    var A = w(47, 16), B = w(60, -14), C = w(-22, -56), D = w(-22, 54)
    return con({ cae: 1, p: [x, 12, z], g: g, i: i, r: 0, e: [8, 0, 0], c: [26, 0, 0], pd: s(A[0], A[1], g), pi: s(B[0], B[1], g), md: m(D[0], 5, D[1], AB), mi: m(C[0], 5, C[1], AB) }, q)
}

// ---------- Kake hacia adelante, con tori de espaldas ----------
// Uke sube a la cadera, pasa por encima y cae delante. q: cambios de cada cuadro para tori (t1, t2, t3) y uke (u1, u2, u3)
function porArriba(q) {
    q = q || {}
    return [
        { d: 0.55, t: con({ p: [0, 84, 0], g: 4, i: 40, e: [18, 0, 14], c: [6, 0, 25], pd: s(-2, 16, 8), pi: s(-2, -14, -8), mi: "munD" }, q.t1),
          u: con(con({ p: [-12, 119, 2], g: 0, i: 72, r: 0, e: [16, 0, 0], c: [8, 0, 0], md: m(44, 100, -2) }, ESTIRADO), q.u1) },
        { d: 0.4, t: con({ p: [-4, 86, 0], g: 0, i: 52, e: [28, 0, 22], c: [6, 0, 20] }, q.t2),
          u: con({ p: [34, 108, 4], i: 180, e: [26, 0, 0], c: [24, 0, 0], md: m(50, 74, -8), mi: l(24, 8, 26, AB), pd: l(-10, -68, 34), pi: l(12, -58, 42) }, q.u2) },
        { d: 0.42, h: 0.8, t: con({ p: [-8, 86, 0], g: 0, i: 32, e: [30, 0, 6], c: [10, 0, 0], pd: s(-4, 16, 8), pi: s(-10, -14, -8), mi: "munD", md: l(-12, -12, 22) }, q.t3),
          u: con(tendido(88, 6, 4, 270, { md: m(42, 60, 4) }), q.u3) }]
}
// Uke cae de espaldas, hacia la izquierda de la pantalla
function haciaAtras(q) {
    q = q || {}
    return [
        { d: 0.5, t: con({ i: 28, e: [12, 0, 0] }, q.t1), u: con({ p: [-50, 74, 4], i: -48, e: [4, 0, 0], c: [24, 0, 0], mi: l(34, 10, 14, AB) }, q.u1) },
        { d: 0.42, h: 0.8, t: con({ i: 34, e: [26, 0, 0], c: [8, 0, 0], md: l(-10, -14, 24), mi: "munD" }, q.t2), u: con(tendido(-78, 4, 0, -90, { md: m(-62, 54, 16) }), q.u2) }]
}

var M = {}
// ================= Lanzamientos de cadera y de mano, girando de espaldas =================
// Entrada de espaldas en cuatro claves, para que se vea por dónde va cada brazo:
//   1 el pie derecho entra delante del derecho de uke, y las manos lo levantan;  2 medio giro, con el brazo derecho entrando;
//   3 el pie izquierdo va atrás y el brazo llega a su lugar;  4 la cadera baja y toma contacto
// t, u: la posición final. ent: cambios del medio giro, sobre todo por dónde entra la mano derecha
var DESPEGA = { pd: s(-31, 11, 0, 40), pi: s(-31, -11, 0, 40) }
function giro(t, u, ent) {
    var fin = con({ p: [-27, 98, 0], g: 0, i: 15, r: 0, e: [4, 0, 0], c: [4, 0, 0], pd: DESPEGA.pd, pi: DESPEGA.pi, md: m(36, Math.max(108, t.p[1] + 40), 15), mi: o("pecho", -6, 15, -13) }, u)
    var e = t.e || [0, 0, 0], pd = t.pd.s ? t.pd : s(-3, 14, 40, 10)
    return [
        { d: 0.5, t: { p: [25, 89, 3], g: 155, i: 2, r: 0, e: [2, 0, 6], c: [-4, 0, 10], pd: s(-1, 13, 110, 12), pi: s(38, 12), mi: ag("manD", { co: 55 }) }, u: { p: [-23, 98, 0], i: 13, md: m(14, 134, 19), mi: ag("manD") } },
        { d: 0.45, t: con({ p: [15, 88, -1], g: 104, i: 3, e: [3, 0, e[2] * 0.4], c: [0, 0, 28], pd: s(-2, 14, 62, 18), pi: s(28, 8, 128, 26), mi: ag("manD", { co: 60 }) }, ent), u: { p: [-25, 98, 0], i: 14, md: m(20, 134, 19), mi: con(fin.mi) } },
        { d: 0.45, t: { p: [(t.p[0] + 10) / 2, (t.p[1] + 88) / 2, (t.p[2] - 2) / 2], g: t.g + 38, i: t.i * 0.6, r: t.r * 0.5, e: [e[0] * 0.6, e[1] * 0.5, e[2]], c: [0, 0, 36], pd: pd, pi: s((t.pi.s || [6])[0] + 5, (t.pi.s || [0, -12])[1] + 4, (t.pi.g || 0) + 34, 24), md: t.md, mi: t.mi }, u: con(fin, { i: fin.i - 2, md: m(30, (fin.md.m[1] + 134) / 2, 18) }) },
        { d: 0.45, h: 0.8, t: t, u: fin }]
}
// Media espalda: la cadera cruza y el pecho queda abierto, con el costado derecho pegado al pecho de uke
var DE_CADERA = { p: [1, 77, -5], g: 28, i: 12, r: -6, e: [8, -4, -36], c: [0, 0, 40], pd: s(-7, 15, 18), pi: s(-3, -17, 8), mi: ag("manD", { co: 50 }) }
// Dónde va la mano derecha. Rodeando la cintura por debajo de la axila izquierda de uke; en su solapa izquierda, con el codo contra
// esa misma axila; alrededor del cuello, por encima del hombro izquierdo
var CINTURA = o("pelvis", -1, 15, -14, { co: 60 }), SOLAPA = o("pecho", 6, 20, 13, { cp: [-0.6, -1, -0.5] }), CUELLO = o("cuello", -5, 3, -9, { co: 70 })
var ENTRA_CINTURA = { md: o("pecho", 25, 0, 4, { co: 30 }) }, ENTRA_CUELLO = { md: o("cuello", 20, 6, 4, { co: 70 }) }, ENTRA_SOLAPA = { md: SOLAPA }
M.ogoshi = { cam: [40, 13, 380, 82], k: [adelante(), giro(con(DE_CADERA, { md: CINTURA }), null, ENTRA_CINTURA),
    porArriba({ t1: { md: CINTURA, e: [16, 0, -24] }, t2: { md: CINTURA, e: [26, 0, 0] } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.ukigoshi = { cam: [40, 13, 380, 82], k: [esquina(), giro(con(DE_CADERA, { p: [2, 87, 0], g: 42, i: 3, r: 0, e: [5, 0, -36], pd: s(-4, 18, 30), pi: s(12, -10, 40), md: CINTURA }), { p: [-26, 97, 2], i: 10 }, ENTRA_CINTURA),
    porArriba({ t1: { p: [0, 89, 0], g: 8, i: 24, r: 0, md: CINTURA, e: [14, 0, -16], pd: s(-4, 18, 10), pi: s(6, -12, -10) }, u1: { p: [-10, 113, 6], i: 62, r: 20 },
        t2: { p: [-2, 89, 0], g: -16, i: 36, md: CINTURA, e: [22, 0, 10] }, u2: { p: [36, 108, 4], r: 10 }, t3: { g: -14 } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.koshiguruma = { cam: [40, 13, 380, 86], k: [adelante(), giro(con(DE_CADERA, { p: [0, 81, 3], g: 14, e: [8, 0, -30], md: CUELLO, pd: s(-6, 21, 10), pi: s(-4, -10, 0) }), null, ENTRA_CUELLO),
    porArriba({ t1: { md: CUELLO, e: [16, 0, -16] }, t2: { md: CUELLO } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.tsurigoshi = { cam: [40, 13, 380, 82], k: [adelante(), giro(con(DE_CADERA, { md: o("pelvis", 1, 9, -15, { co: 60 }) }), null, ENTRA_CINTURA),
    porArriba({ t1: { md: o("pelvis", 1, 9, -15, { co: 60 }), e: [16, 0, -24] }, t2: { md: o("pelvis", 1, 9, -15, { co: 60 }), e: [26, 0, 0] } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.tsurikomigoshi = { cam: [46, 12, 360, 84], k: [adelante(), giro(con(DE_CADERA, { p: [2, 63, -5], g: 24, i: 3, r: -5, e: [2, -4, -38], c: [-6, 0, 30], pd: s(-4, 15, 18), pi: s(1, -17, 6), md: SOLAPA }), { p: [-26, 99, 0], i: 9 }, ENTRA_SOLAPA),
    porArriba({ t1: { md: SOLAPA, e: [14, 0, -24] }, t2: { md: SOLAPA } })], pt: [[], ["t.brazoD"], []], fl: [["t.manoD"], ["t.manoD", "t.pelvis"], ["u.cabeza"]] }
// Seoi: espalda entera contra el pecho de uke, y el codo derecho en la axila DERECHA de uke
var SEOI = { p: [0, 70, 0], g: 0, i: 14, r: 0, e: [14, 0, 0], c: [6, 0, 18], pd: s(-6, 15, 6), pi: s(-4, -14, -6), mi: ag("munD") }
var CODO_AXILA = o("pecho", -8, 20, 14, { cp: [-1, -0.5, -0.3] }), ABRAZA = o("brazoD", -9, -9, 1, { cp: [-1, -0.1, -0.2] })
M.moroteseoi = { cam: [30, 13, 380, 82], k: [adelante(), giro(con(SEOI, { p: [3, 64, 0], md: CODO_AXILA }), { i: 20, md: m(38, 112, 6) }, { md: o("pecho", -4, 14, 16, { cp: [-1, -0.6, 0.1] }) }),
    porArriba({ t1: { md: CODO_AXILA }, u1: { md: m(48, 98, 0) }, t2: { md: CODO_AXILA } })], pt: [[], ["t.brazoD"], []], fl: [["t.manoI"], ["t.pelvis"], ["u.cabeza"]] }
M.ipponseoi = { cam: [30, 13, 380, 82], k: [[con(adelante()[0], { t: con(adelante()[0].t, { md: m(-4, 122, -4) }) })], giro(con(SEOI, { md: ABRAZA }), { md: m(38, 112, 8) }, { md: m(-8, 118, 36, { cp: [-1, -0.4, 0] }) }),
    porArriba({ t1: { md: ABRAZA }, u1: { md: m(48, 98, 0) }, t2: { md: ABRAZA } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.sodetsurikomi = { cam: [42, 12, 370, 90], ini: { t: con(PIE.t, { md: "munI" }), u: con(PIE.u, { md: "solI", mi: l(16, 2, 38) }) }, k: [[con(adelante()[0], { t: con(adelante()[0].t, { md: "munI" }) })],
    giro(con(DE_CADERA, { p: [2, 66, -4], g: 20, i: 4, e: [4, 0, -30], md: ag("munI", { co: 30 }) }), { mi: m(-2, 170, -16) }, { md: "munI" }),
    porArriba({ t1: { md: "munI" }, u1: { mi: m(22, 146, -16) }, t2: { md: "munI" }, u2: { mi: m(44, 84, -14) } })], pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.taiotoshi = { k: [esquina(), giro({ p: [32, 79, -5], g: -4, i: 0, r: 0, e: [4, 0, -40], c: [0, 0, 40], pd: s(-16, 27, 10, 30), pi: s(44, -27, -16), md: SOLAPA, mi: ag("munD", { co: 60 }) }, { p: [-28, 97, 3], i: 14, r: 5, pi: s(-42, -11, 0, 50), md: m(36, 130, -2) }, { p: [22, 88, 0], md: SOLAPA }),
    porArriba({ t1: { p: [28, 74, -5], g: -8, i: 14, e: [14, 0, 6], pd: s(-16, 27, 10, 40), pi: s(44, -27, -16), md: SOLAPA }, u1: { p: [-10, 98, 10], i: 62, pd: l(-10, -84, -6), md: m(48, 90, -10) },
        t2: { p: [28, 76, -6], g: -14, i: 20, e: [22, 0, 14], md: SOLAPA }, u2: { p: [36, 92, 10], md: m(58, 60, -12) }, t3: { p: [24, 76, -6], g: -6, i: 34, pd: s(-14, 27, 10, 40), pi: s(38, -27, -12) }, u3: tendido(106, 16, 8, 270, { md: m(62, 54, 8) }) })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["t.manoI", "u.cabeza"]] }
M.seoiotoshi = { k: [adelante(), giro({ p: [8, 50, -2], g: 0, i: 16, r: 0, e: [14, 0, 6], c: [4, 0, 14], pd: s(-14, 27, 14, 34), pi: m(-22, 9, -16, { pf: 10, ro: 0 }), md: CODO_AXILA, mi: "munD" }, { p: [-26, 92, 0], i: 28, e: [14, 0, 0], md: m(42, 100, 2) }, { md: o("pecho", -4, 14, 16, { cp: [-1, -0.6, 0.1] }) }),
    porArriba({ t1: { p: [10, 50, -2], i: 40, pd: s(-14, 27, 14, 34), pi: m(-22, 9, -16, { pf: 10, ro: 0 }), md: CODO_AXILA }, u1: { p: [-8, 98, 4], i: 84, md: m(56, 66, 0) }, t2: { p: [10, 50, -2], i: 50, md: CODO_AXILA }, u2: { p: [34, 92, 6], md: m(60, 44, -4) },
        t3: { p: [8, 50, -2], i: 30, e: [26, 0, 4], pd: s(-14, 27, 14, 34), pi: m(-22, 9, -16, { pf: 10, ro: 0 }) }, u3: tendido(96, 8, 4, 270, { md: m(48, 46, 2) }) })], pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["u.cabeza"]] }
// ---------- Con una pierna: tori se para sobre la izquierda ----------
var UNA = { p: [3, 87, -3], g: 24, i: 8, r: -4, e: [8, -3, -38], c: [0, 0, 45], pi: s(1, -8, 4), mi: ag("manD", { co: 50 }), md: SOLAPA }
function barrida(t1, t2, u1, u2, t3, u3) {
    return porArriba({ t1: con({ p: [4, 88, 0], g: 0, i: 38, e: [16, 0, -10], c: [0, 0, 45], pi: s(4, -7, -12), md: SOLAPA }, t1), u1: con({ p: [-10, 116, 6], i: 66, r: 8 }, u1),
        t2: con({ p: [4, 88, -2], g: -12, i: 58, e: [24, 0, 10], c: [0, 0, 30], md: SOLAPA }, t2), u2: con({ p: [34, 114, 10], md: m(56, 68, -14) }, u2),
        t3: con({ p: [0, 87, -2], g: -8, pd: s(-6, 20, 0), pi: s(4, -8, -12) }, t3), u3: u3 })
}
M.haraigoshi = { cam: [40, 13, 390, 82], k: [esquina(), giro(con(UNA, { pd: m(-10, 34, 26, { pf: 45 }) }), { p: [-25, 97, 3], i: 13 }, ENTRA_SOLAPA), barrida({ pd: m(-72, 54, 22, { pf: 50 }) }, { pd: m(-74, 106, 20, { pf: 50 }) })],
    pt: [[], ["t.musloD"], []], fl: [["t.manoI"], ["t.pieI"], ["t.pieD"]] }
M.uchimata = { cam: [40, 13, 390, 82], k: [adelante(), giro(con(UNA, { p: [3, 86, -4], pi: s(4, -8, 0), pd: m(-18, 40, 0, { pf: 45 }) }), { p: [-27, 97, 0], i: 15, pd: s(-34, 17, 0, 40), pi: s(-34, -17, 0, 40) }, ENTRA_SOLAPA),
    barrida({ pd: m(-68, 70, -4, { pf: 50 }) }, { p: [4, 88, -4], pd: m(-54, 148, -2, { pf: 50 }), i: 74 }, { pi: l(26, -76, -30), pd: l(-14, -84, -4) }, { pi: l(26, -70, 6) })],
    pt: [[], ["t.musloD"], []], fl: [["t.manoI"], ["t.pieI"], ["t.pieD"]] }
M.hanegoshi = { cam: [40, 13, 390, 82], k: [adelante(), giro(con(UNA, { p: [1, 80, 0], pd: m(-22, 34, 12, { ro: 60, pf: 40 }) }), { p: [-27, 98, 0], i: 14 }, ENTRA_SOLAPA), barrida({ pd: m(-32, 66, 8, { ro: 60, pf: 40 }) }, { pd: m(-46, 100, 10, { ro: 50, pf: 40 }) }, { p: [-10, 121, 4] }, { p: [34, 120, 8] })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieI"], ["t.pieD"]] }
M.ashiguruma = { cam: [48, 13, 400, 80], k: [esquina(), giro(con(UNA, { p: [4, 88, -20], g: 4, i: 4, r: -10, pi: s(8, -26, -4), pd: m(-10, 50, 60, { pf: 45, ro: 0 }), md: SOLAPA }), { p: [-27, 97, 3], i: 14, md: m(36, 128, 2) }, con(ENTRA_SOLAPA, { p: [18, 90, -6] })),
    barrida({ p: [6, 89, -20], g: -8, i: 22, r: -8, pd: m(-14, 50, 60, { pf: 45, ro: 0 }), pi: s(10, -26, -16), md: SOLAPA }, { p: [6, 89, -20], g: -20, i: 36, r: -8, pd: m(-22, 52, 58, { pf: 45, ro: 0 }), md: SOLAPA }, { p: [-14, 100, 12], i: 62, md: m(50, 92, -10) }, { p: [30, 98, 4], md: m(44, 76, -20) }, { p: [8, 87, -14], pi: s(12, -26, -16), pd: s(4, 12, 0), r: 0 }, tendido(88, -8, 0, 270, { md: m(42, 58, -10) }))],
    pt: [[], ["u.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["t.manoI", "u.cabeza"]] }
M.oguruma = { cam: [48, 13, 400, 80], k: [adelante(), giro(con(UNA, { p: [4, 89, -20], g: 4, i: 6, r: -14, pi: s(8, -26, -4), pd: m(-12, 68, 66, { pf: 45, ro: 0 }), md: SOLAPA }), { p: [-27, 98, 0], i: 14, md: m(36, 128, 2) }, con(ENTRA_SOLAPA, { p: [18, 90, -6] })),
    barrida({ p: [6, 90, -20], g: -6, i: 26, r: -14, pd: m(-16, 74, 66, { pf: 45, ro: 0 }), pi: s(10, -26, -16), md: SOLAPA }, { p: [6, 90, -20], g: -18, i: 42, r: -10, pd: m(-26, 78, 60, { pf: 45, ro: 0 }), md: SOLAPA }, { p: [-14, 112, 6], i: 68, md: m(50, 92, -10) }, { p: [30, 110, 2], md: m(44, 78, -20) }, { p: [8, 87, -14], pi: s(12, -26, -16), pd: s(4, 12, 0), r: 0 }, tendido(88, -8, 0, 270, { md: m(42, 58, -10) }))],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["t.manoI", "u.cabeza"]] }
M.yamaarashi = { ini: { t: con(PIE.t, { md: "solD" }), u: PIE.u }, k: [[con(esquina()[0], { t: con(esquina()[0].t, { md: ag("solD", { co: 60 }) }) })], giro(con(UNA, { p: [3, 84, 0], g: 6, e: [10, 0, -14], md: o("pecho", -8, 19, 14, { cp: [-0.8, -1, 0] }), pd: m(-14, 18, 28, { pf: 40 }) }), { p: [-26, 97, 3], i: 14 }, { md: "solD" }),
    barrida({ pd: m(-60, 50, 26, { pf: 50 }), md: o("pecho", -8, 19, 14, { cp: [-0.8, -1, 0] }) }, { pd: m(-76, 94, 22, { pf: 50 }), md: o("pecho", -8, 19, 14, { cp: [-0.8, -1, 0] }) })], pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["t.pieD"]] }
// ---------- Envolviendo ----------
var ENVUELVE = { md: m(36, 128, -8, { co: 40 }) }
function rueda(t1, u1, pierna) {
    return [{ d: 0.55, t: con({ p: [8, 76, -2], g: -14, i: 56, r: 0, e: [18, 0, 20], c: [10, 0, 20], md: m(66, 62, -20), mi: "munD" }, t1), u: con(con({ p: [-4, 108, 8], i: 84, r: 6, e: [12, 0, 0], md: m(52, 84, -10), mi: l(20, 0, 30, AB) }, ESTIRADO), u1) },
        { d: 0.45, h: 0.8, t: con({ p: [34, 24, -14], g: -40, i: 66, r: -50, e: [20, 0, 20], c: [20, 0, 0], pd: m(-14, 20, 20), pi: m(-10, 9, -22), md: m(92, 14, -30), mi: m(74, 22, -34) }, pierna), u: con({ p: [54, 78, 12], i: 190, e: [24, 0, 0], c: [26, 0, 0], md: m(78, 40, -16), pd: l(-10, -62, 40), pi: l(12, -52, 48) }, null) },
        { d: 0.35, h: 0.8, t: { p: [46, 24, -20], g: -30, i: 64, r: -60, pd: m(-20, 12, 12), pi: m(-14, 9, -24), mi: m(82, 20, -28), md: m(84, 26, 0) }, u: tendido(98, 14, 6, 270, { md: m(68, 38, -8) }) }]
}
M.sotomakikomi = { k: [adelante(), giro(con(SEOI, { p: [2, 80, 4], g: -4, i: 14, e: [10, 0, 10], pd: s(0, 24, 0), md: m(28, 128, -2, { co: 50 }), mi: ag("munD") }), { md: m(30, 116, -4) }, { md: m(2, 164, 26, AB) }), rueda({ pd: s(0, 24, 0), pi: s(2, -10, -10) })],
    pt: [[], ["t.brazoD"], []], fl: [["t.manoI"], ["t.manoD"], ["u.cabeza"]] }
M.hanemakikomi = { k: [adelante(), giro(con(UNA, { p: [2, 82, 0], g: 0, e: [10, 0, 8], pd: m(-22, 34, 12, { ro: 60, pf: 40 }), md: m(28, 128, -2, { co: 50 }) }), { p: [-27, 98, 0], i: 14, md: m(30, 116, -4) }, { md: m(2, 164, 26, AB) }), rueda({ p: [6, 84, -2], pd: m(-40, 88, 8, { ro: 50, pf: 40 }), pi: s(4, -6, -10) }, { p: [-8, 118, 6] })],
    pt: [[], ["t.brazoD"], []], fl: [["t.manoI"], ["t.manoD"], ["t.pieD"]] }
// ================= Hacia atrás =================
var PEGADO = { p: [-16, 90, 36], g: 178, i: 8, r: 0, e: [8, 0, 10], c: [4, 0, -10] }
M.osotogari = { k: [atrasDerecha(), [{ d: 0.55, t: { p: [-6, 89, 35], pi: s(-26, 47), pd: m(4, 24, 34, { pf: 40 }) }, u: { p: [-40, 90, 4] } },
    { d: 0.45, h: 0.7, t: con(PEGADO, { i: 12, pi: s(-26, 47), pd: m(-76, 48, 31, { pf: 40, ro: 0 }) }), u: { p: [-42, 88, 15], i: -16, r: 9 } }],
    haciaAtras({ t1: { p: [-22, 90, 35], i: 46, e: [10, 0, 10], pd: m(2, 38, 24, { pf: 55 }) }, t2: { p: [-24, 91, 33], i: 66, e: [16, 0, 6], pd: m(56, 92, 16, { pf: 60 }) },
        u1: { pd: m(14, 46, 14, { pf: 10 }), pi: s(-32, -11, 0, -20) }, u2: tendido(-80, 4, 0, -90, { md: m(-76, 54, 26), pd: l(-10, -52, 56) }) })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoD"], ["t.pieD"], ["t.pieD"]] }
M.osotoguruma = { k: [atras(), [{ d: 0.55, t: { p: [-6, 89, 35], pi: s(-24, 45), pd: m(4, 24, 34, { pf: 40 }) } }, { d: 0.45, h: 0.7, t: con(PEGADO, { p: [-22, 89, 33], i: 14, pi: s(-24, 45), pd: m(-80, 52, 24, { pf: 40, ro: 0 }) }), u: { p: [-42, 88, 0], i: -17 } }],
    haciaAtras({ t1: { p: [-24, 90, 33], i: 46, e: [10, 0, 10], pd: m(-2, 44, 14, { pf: 55 }) }, t2: { p: [-24, 91, 33], i: 66, e: [16, 0, 6], pd: m(54, 92, 6, { pf: 60 }) },
        u1: { p: [-52, 84, 0], i: -52, pd: m(18, 62, 12), pi: m(18, 58, -12) }, u2: tendido(-80, 2, 0, -90, { md: m(-76, 54, 26), pd: l(-10, -52, 56), pi: l(12, -58, 50) }) })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoD"], ["t.pieD"], ["t.pieD"]] }
M.osotootoshi = { k: [atrasDerecha(), [{ d: 0.55, t: { p: [-4, 89, 35], pi: s(-14, 47), pd: m(4, 24, 34, { pf: 40 }) } }, { d: 0.45, h: 0.7, t: con(PEGADO, { p: [-18, 84, 35], pi: s(-6, 49), pd: s(-54, 20, 200, 20) }), u: { p: [-42, 88, 4], i: -15, r: 8 } }],
    haciaAtras({ t1: { p: [-24, 80, 33], i: 28, e: [14, 0, 14] }, t2: { p: [-26, 74, 33], i: 40, e: [28, 0, 12] }, u1: { p: [-54, 66, 2], pd: s(-24, 11, 0, -30), pi: s(-26, -11, 0, -30) }, u2: tendido(-84, 0, 0, -90, { md: m(-70, 48, 24) }) })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoD"], ["t.pieD"], ["t.manoD", "u.cabeza"]] }
M.ouchigari = { k: [atrasIzquierda(), [{ d: 0.5, t: { p: [4, 89, 0], g: 164, pd: s(-14, 2, 150), pi: s(24, 14) } }, { d: 0.5, h: 0.7, t: { p: [-8, 86, 2], g: 158, i: 10, e: [8, 0, -10], pi: s(10, 12, 160), pd: m(-48, 24, -4, { pf: 35, ro: 10 }) }, u: { p: [-42, 88, -4], i: -14, r: -7, pi: s(-30, -15, 0, -14) } }],
    haciaAtras({ t1: { p: [-14, 84, 2], g: 172, i: 26, e: [12, 0, -4], pd: m(-6, 14, -24, { pf: 40 }) }, t2: { p: [-34, 70, 2], g: 178, i: 42, e: [20, 0, 0], pi: s(-4, 14, 176, 40), pd: s(10, -18, 190, 45) },
        u1: { p: [-54, 72, -4], i: -46, r: -8, pi: m(6, 26, -30), pd: s(-28, 12, 0, -20) }, u2: tendido(-86, -2, 0, -90, { md: m(-84, 48, 22), pi: l(20, -66, 36) }) })],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoD"], ["t.pieD"], ["t.pieD", "u.cabeza"]] }
M.kouchigari = { k: [atrasDerecha(), [{ d: 0.5, t: { p: [8, 89, 4], g: 172, pd: s(-8, 0, 160), pi: s(30, 14) } }, { d: 0.5, h: 0.7, t: { p: [-2, 87, 2], g: 170, i: 10, e: [8, 0, -6], pi: s(18, 8, 170), pd: m(-30, 9, 4, { pf: 5, ro: 35 }) }, u: { p: [-40, 89, 4], i: -13, r: 6 } }],
    haciaAtras({ t1: { p: [-8, 86, 4], i: 24, pd: m(2, 10, 14, { pf: 5, ro: 35 }) }, t2: { p: [-26, 72, 4], i: 40, e: [22, 0, 0], pd: s(-26, -10, 180), pi: s(8, 18, 176, 40) },
        u1: { pd: m(4, 14, 20), pi: s(-32, -11, 0, -20) }, u2: tendido(-84, 2, 0, -90, { md: m(-76, 50, 20) }) })],
    pt: [[], ["t.pieD"], []], fl: [["t.manoI"], ["t.pieD"], ["t.pieD", "u.cabeza"]] }
M.kosotogari = { k: [atrasDerecha(), [{ d: 0.5, t: { p: [6, 90, 22], g: 194, pd: s(2, 12, 190), pi: s(10, 38) } }, { d: 0.5, h: 0.7, t: { p: [-2, 89, 20], g: 200, i: 8, e: [6, 0, 0], pi: m(-38, 9, 26, { pf: 5, ro: 30 }) }, u: { p: [-40, 89, 4], i: -13, r: 8 } }],
    haciaAtras({ t1: { p: [-4, 88, 20], g: 200, i: 24, pi: m(6, 14, 26, { pf: 5, ro: 30 }) }, t2: { p: [-20, 76, 18], g: 190, i: 40, e: [22, 0, 0], pi: s(-24, 34, 190), pd: s(2, 8, 190, 20) },
        u1: { pd: m(10, 20, 14), pi: s(-32, -11, 0, -20) }, u2: tendido(-82, 0, 0, -90, { md: m(-74, 50, 22), pd: l(-12, -62, 44) }) })],
    pt: [[], ["t.pieI"], []], fl: [["t.manoI"], ["t.pieI"], ["t.pieI", "u.cabeza"]] }
M.kosotogake = { k: [atrasDerecha(), [{ d: 0.5, t: { p: [2, 90, 20], g: 192, pd: s(2, 6, 190), pi: s(8, 36) } }, { d: 0.5, h: 0.7, t: { p: [-12, 88, 18], g: 194, i: 8, e: [6, 0, 0], md: ag("cuelI"), pi: m(-46, 18, 14, { pf: 10, ro: 0 }) }, u: { p: [-40, 89, 4], i: -13, r: 8 } }],
    haciaAtras({ t1: { p: [-24, 80, 14], g: 188, i: 32, md: "cuelI", pi: m(-22, 28, 14, { pf: 10 }), pd: s(4, 6, 190, 25) }, t2: { p: [-46, 50, 12], g: 182, i: 56, e: [16, 0, 0], md: ag("cuelI"), pi: m(-4, 12, 24), pd: s(16, 4, 184, 60) },
        u1: { p: [-54, 72, 2], pd: m(-14, 40, 12), pi: s(-32, -11, 0, -20) }, u2: tendido(-84, 0, 0, -90, { md: m(-94, 40, 34) }) })],
    pt: [[], ["t.pieI"], []], fl: [["t.manoI"], ["t.pieI"], ["u.cabeza"]] }
M.sumiotoshi = { k: [atrasDerecha(), [{ d: 0.7, h: 0.7, t: { p: [-6, 84, 22], g: 186, i: 12, e: [6, 0, 0], pi: s(-32, 34, 184), pd: s(10, 10, 180, 30), md: ag("solI", { co: 50 }), mi: ag("manD", { co: 50 }) }, u: { p: [-40, 86, 6], i: -16, r: 14, pi: s(-36, -14, 0, 20) } }],
    haciaAtras({ t1: { p: [-14, 76, 20], i: 28, md: "solI", mi: "manD" }, t2: { p: [-20, 72, 20], i: 40, e: [28, 0, 0] }, u1: { p: [-54, 76, 6], i: -58, r: 16, pd: m(8, 74, 14), pi: m(10, 60, -14) }, u2: tendido(-86, 4, 0, -90, { md: m(-68, 46, 28) }) })],
    pt: [[], ["u.pieD"], []], fl: [["t.manoI"], ["t.pieI"], ["t.manoI", "u.cabeza"]] }
M.kouchimakikomi = { k: [atrasDerecha(), [{ d: 0.5, t: { p: [2, 78, 6], g: 178, i: 22, md: o("musloD", -2, -16, -8, AB), pd: s(-10, 0, 170), pi: s(34, 14, 176, 30) } }, { d: 0.5, h: 0.7, t: { p: [-4, 54, 12], g: 176, i: 34, e: [10, 0, 0], c: [-14, 0, -20], md: o("musloD", 2, -20, -9, AB), pd: m(-40, 10, 2, { pf: 5, ro: 5 }), pi: s(30, 20, 176, 50) }, u: { p: [-40, 88, 4], i: -13, md: l(-34, 12, 18, AB), mi: ag("espD") } }],
    haciaAtras({ t1: { p: [-22, 48, 12], i: 44, md: o("musloD", 2, -20, -9, AB), pd: m(-8, 10, 6, { pf: 5 }), pi: s(20, 20, 176, 60) }, t2: { p: [-44, 34, 14], i: 66, e: [10, 0, 0], c: [-20, 0, -20], md: o("musloD", 2, -16, -9, AB), mi: "manD", pd: m(-8, 9, 0), pi: s(26, 22, 176, 70) },
        u1: { p: [-54, 70, 2], pd: m(-6, 24, 14), pi: s(-30, -12, 0, -20) }, u2: tendido(-86, 0, 0, -90, { md: m(-96, 40, 34), pd: m(-24, 16, 12) }) })],
    pt: [[], ["t.pieD"], []], fl: [["t.manoD"], ["t.pelvis"], ["u.cabeza"]] }
M.taniotoshi = { k: [atrasDerecha(), [{ d: 0.5, t: { p: [-4, 78, 26], g: 186, i: 10, md: "solI", pd: s(10, 24, 184), pi: s(-26, 40, 184) } }, { d: 0.55, h: 0.7, t: { p: [-14, 36, 34], g: 190, i: 4, r: 0, e: [6, 0, -14], md: ag("solI"), pd: s(6, 44, 160), pi: m(-86, 9, 2, { pf: 10, ro: 0 }) }, u: { p: [-42, 86, 4], i: -16, r: 8 } }],
    haciaAtras({ t1: { p: [-22, 20, 34], i: -4, md: "solI" }, t2: { p: [-28, 13, 38], g: 196, i: 10, r: 10, e: [10, 0, -10], mi: "munD" }, u1: { p: [-60, 56, 2], i: -46, pd: s(-22, 11, 0, -30), pi: s(-22, -11, 0, -30) }, u2: tendido(-92, -8, 0, -90, { md: m(-78, 40, 26) }) })],
    pt: [[], ["t.piernaI"], []], fl: [["t.manoI"], ["t.pieI"], ["u.cabeza"]], cam: [18, 16, 400, 70] }

// ================= Barridos y ruedas de frente a uke =================
// Uke da la vuelta por delante de tori, que gira a la izquierda, y cae a la derecha
function vueltaDeFrente(t1, t2, u1, u2) {
    return [{ d: 0.55, t: con({ p: [26, 90, -4], g: 150, i: -8, e: [0, 0, 26], c: [0, 0, 20] }, t1), u: con({ p: [-4, 92, 10], g: 6, i: 58, r: 26, e: [6, 0, 0], pd: l(-10, -84, -6), pi: l(12, -80, -20), mi: l(34, 6, 16, AB) }, u1) },
        { d: 0.4, t: con({ p: [28, 90, -10], g: 110, i: -4, e: [16, 0, 34], i: 10, md: l(-10, 0, 30), mi: "munD" }, t2), u: con({ md: l(-14, 6, 34), p: [32, 80, 22], g: 14, i: 170, r: 20, e: [22, 0, 0], c: [24, 0, 0], pd: l(-10, -66, 36), pi: l(12, -58, 42) }, u2) },
        { d: 0.38, h: 0.8, t: { p: [30, 88, -14], g: 72, i: 38, e: [26, 0, 10], c: [10, 0, 0], pd: s(18, -16, 90), pi: s(46, -18, 60), mi: "munD", md: l(-12, -10, 26) }, u: tendido(76, 30, 14, 270, { md: m(44, 56, 20) }) }]
}
M.hizaguruma = { k: [esquina(), [{ d: 0.5, t: { p: [40, 91, -4], g: 172, pd: s(38, -18, 150), pi: m(20, 24, 14) } }, { d: 0.5, h: 0.7, t: { p: [34, 91, -6], g: 166, i: -10, e: [0, 0, 14], pd: s(36, -18, 150), pi: m(-14, 47, 15, { pf: -5, ro: 0 }) }, u: { p: [-16, 96, 7], i: 17, r: 8 } }],
    vueltaDeFrente({ pi: m(-10, 48, 17, { pf: -5, ro: 0 }) }, { pi: m(2, 44, 24, { pf: -5, ro: 0 }) })], pt: [[], ["t.pieI"], []], fl: [["t.manoI"], ["t.pieI"], ["t.manoI", "u.cabeza"]] }
M.sasae = { k: [esquina(), [{ d: 0.5, t: { p: [42, 91, -4], g: 172, pd: s(42, -20, 150), pi: m(24, 14, 14) } }, { d: 0.5, h: 0.7, t: { p: [38, 90, -6], g: 166, i: -12, e: [0, 0, 14], pd: s(40, -20, 150), pi: m(-6, 13, 13, { pf: -5, ro: 0 }) }, u: { p: [-16, 96, 7], i: 17, r: 8 } }],
    vueltaDeFrente({ p: [32, 89, -6], pi: m(-4, 14, 14, { pf: -5, ro: 0 }) }, { pi: m(4, 16, 22, { pf: -5, ro: 0 }) }, { p: [-2, 82, 10], pd: m(-22, 10, 12), pi: l(12, -78, -20) })], pt: [[], ["t.pieI"], []], fl: [["t.manoI"], ["t.pieI"], ["t.manoI", "u.cabeza"]] }
M.haraitsurikomi = { k: [[{ d: 1, t: { p: [28, 92, 0], i: 0, pd: s(22, -14, 170), pi: s(38, 12), md: ag("solI", { co: 60 }), mi: ag("manD", { co: 65 }) }, u: { p: [-28, 98, 4], i: 6, e: [-6, 0, 0], c: [-8, 0, 0], pd: s(-30, 11, 0, 40), pi: s(-46, -11, 0, 36) } }],
    [{ d: 0.6, h: 0.7, t: { p: [26, 91, -4], g: 170, i: -6, e: [0, 0, 10], pd: s(28, -18, 150), pi: m(-12, 14, 14, { pf: -5, ro: 0 }) }, u: { p: [-22, 98, 6], i: 12, r: 6 } }],
    vueltaDeFrente({ p: [24, 90, -4], pi: m(-34, 24, 14, { pf: 5, ro: 0 }) }, { p: [28, 90, -10], pi: m(-26, 40, 20, { pf: 5 }) }, { pd: m(-60, 34, 14), pi: l(12, -78, -24) })], pt: [[], ["t.pieI"], []], fl: [["t.manoD"], ["t.pieI"], ["t.pieI", "t.manoI"]] }
// Uke cae de costado y de espaldas, acá nomás
function alPiso(t1, t2, u1, u2) { return [{ d: 0.5, t: t1, u: u1 }, { d: 0.4, h: 0.8, t: con({ i: 38, e: [32, 0, 0], c: [8, 0, 0], md: l(-10, -14, 24), mi: "munD" }, t2), u: u2 }] }
M.deashibarai = { k: [[{ d: 1, t: { p: [46, 92, 2], g: 178, i: -2, pd: s(56, -8, 180, 16), pi: s(38, 12) }, u: { p: [-14, 91, 4], g: 4, i: 6, pd: m(2, 11, 12, { pf: 5 }), pi: s(-32, -11, 0, 34) } }],
    [{ d: 0.6, h: 0.6, t: { p: [32, 90, -4], g: 186, i: -2, pd: s(36, -16, 184), pi: m(-10, 9, 18, { pf: 0, ro: 40 }) }, u: { p: [-12, 91, 5], i: 5, pd: m(4, 10, 11, { pf: 5 }) } }],
    alPiso({ p: [34, 91, -6], g: 190, i: -2, e: [6, 6, 10], pi: m(26, 20, 22, { pf: 0, ro: 30 }) }, { p: [32, 86, -2], g: 184, pd: s(38, -14, 184), pi: s(24, 20, 184) },
        { p: [-16, 74, 2], i: -26, r: 30, e: [4, 8, 0], c: [20, -10, 0], pd: m(38, 42, 14), pi: s(-26, -12, 0, 20), mi: l(36, 8, 10, AB) }, tendido(-22, 14, 4, -90, { md: m(-14, 54, 22), pd: l(-10, -56, 52) }))],
    pt: [["u.pieD"], ["t.pieI"], []], fl: [["u.pieD"], ["t.pieI"], ["t.pieI"]] }
M.okuriashi = { ini: { t: con(PIE.t, { p: [31, 94, -30], pd: s(26, -41), pi: s(36, -19) }), u: con(PIE.u, { p: [-31, 94, -30], pd: s(-26, -19), pi: s(-36, -41) }) },
    k: [[{ d: 0.5, t: { p: [31, 93, -14], pd: s(28, -34), pi: s(32, 6) }, u: { p: [-29, 94, -14], pd: s(-28, 4), pi: s(-32, -34) } }, { d: 0.5, t: { p: [32, 92, 0], md: ag("solI", { co: 60 }), pd: s(30, -10) }, u: { p: [-27, 97, 0], pd: s(-28, 8, 0, 20), pi: s(-30, -12, 0, 30) } }],
    [{ d: 0.5, h: 0.5, t: { p: [22, 91, -2], g: 176, i: -4, e: [0, -6, 0], pi: s(26, 8, 180), pd: m(-22, 10, -22, { pf: -5, ro: 40 }) }, u: { p: [-26, 99, 4], i: 4, r: -4, pi: m(-26, 14, -8), pd: s(-26, 10, 0, 40) } }],
    alPiso({ p: [22, 91, -4], g: 180, i: -2, e: [4, -10, 0], pd: m(-22, 34, 34, { pf: -5, ro: 30 }) }, { p: [24, 86, -8], g: 176, pd: s(16, -12, 184), pi: s(26, 12, 178) },
        { p: [-24, 86, -2], g: 10, i: 0, r: -62, e: [4, -8, 0], c: [10, 20, 0], pd: m(-24, 60, 82), pi: m(-20, 48, 76), mi: l(34, 0, 14, AB) }, con(tendido(-22, 6, 60, -90, { md: m(-2, 52, 4) }), {}))],
    pt: [[], ["t.pieD"], []], fl: [["u.pelvis"], ["t.pieD"], ["t.pieD", "u.pieI"]], cam: [40, 13, 400, 78] }
M.tsubamegaeshi = { k: [[{ d: 1, h: 0.4, t: { p: [28, 92, 0], pd: s(4, -12, 180), pi: s(38, 11) }, u: { p: [-24, 92, 0], i: 0, pi: m(4, 9, -27, { pf: 0, ro: 40 }), pd: s(-28, 10, 6) } }],
    [{ d: 0.5, h: 0.5, t: { p: [30, 92, 0], pd: m(8, 36, -13, { pf: 10 }) }, u: { pi: m(4, 9, 2, { pf: 0, ro: 20 }) } }],
    [{ d: 0.35, t: { pd: m(6, 10, -14, { pf: 0, ro: 40 }) }, u: { p: [-24, 91, 0], pi: m(-4, 9, -2, { pf: 0 }) } }].concat(alPiso({ p: [28, 91, 2], g: 172, i: 2, e: [6, -6, -10], pd: m(0, 18, 22, { pf: 0, ro: 20 }) }, { p: [22, 86, 2], g: 176, pd: s(16, -14, 180), pi: s(34, 12, 178) },
        { p: [-26, 76, -2], i: -28, r: -16, c: [20, 10, 0], pi: m(4, 34, 24), pd: s(-26, 10, 0, 20), mi: l(36, 8, 10, AB) }, tendido(-28, 0, 4, -90, { md: m(-14, 56, 18), pi: l(6, -60, 50) })))],
    pt: [["u.pieI"], ["t.pieD"], ["t.pieD"]], fl: [["u.pieI"], ["t.pieD"], ["t.pieD"]], cam: [158, 13, 400, 80] }
M.ukiotoshi = { k: [esquina(), [{ d: 0.7, h: 0.6, t: { p: [44, 50, 2], g: 172, i: 0, r: 0, e: [0, 0, 16], c: [0, 0, 10], pd: s(14, -20, 178), pi: m(80, 9, 18, { pf: 10, ro: 0 }), md: ag("solI", { co: 40 }), mi: ag("manD", { co: 40 }) }, u: { p: [-14, 94, 8], i: 24, r: 8, pd: s(-16, 12, 0, 34), pi: s(-44, -11, 0, 56) } }],
    [{ d: 0.5, t: { p: [46, 50, 0], g: 160, e: [6, 0, 34] }, u: { p: [4, 82, 22], g: 6, i: 80, r: 10, e: [10, 0, 0], pd: l(-10, -84, -8), pi: l(11, -82, -16), mi: l(34, 6, 16, AB) } }, { d: 0.35, t: { p: [46, 50, -2], g: 144, e: [10, 0, 40] }, u: { p: [50, 72, 44], i: 178, e: [24, 0, 0], c: [24, 0, 0], pd: l(-10, -66, 36), pi: l(12, -58, 42) } },
     { d: 0.38, h: 0.8, t: { p: [46, 50, -4], g: 130, i: 6, e: [18, 0, 36], md: l(-10, -8, 26), mi: "munD" }, u: tendido(94, 50, 8, 270, { md: m(52, 44, 44) }) }]], pt: [[], ["t.piernaI"], []], fl: [["t.manoI"], ["t.piernaI"], ["t.manoI", "u.cabeza"]] }

// ================= Sacrificios =================
// Uke vuela por encima de tori, que está de espaldas en el tatami con la cabeza hacia la izquierda
function sobreLaCabeza(t1, t2, u1, u2) {
    return [{ d: 0.6, t: con({ p: [-2, 14, 0], g: 180, i: -78, e: [16, 0, 0], c: [20, 0, 0] }, t1), u: con({ p: [4, 96, 0], g: 0, i: 98, e: [14, 0, 0], c: [10, 0, 0], pd: l(-14, -72, 26), pi: l(14, -72, 26) }, u1) },
        { d: 0.5, t: con({ p: [2, 14, 0], i: -92, e: [22, 0, 0] }, t2), u: con({ p: [66, 78, 0], i: 190, e: [26, 0, 0], c: [28, 0, 0], md: l(-28, 12, 26, AB), mi: l(28, 12, 26, AB), pd: l(-12, -62, 36), pi: l(12, -58, 40) }, u2) },
        { d: 0.42, h: 0.8, t: { p: [0, 12, 0], i: -86, e: [10, 0, 0], md: l(-16, 4, 30, AB), mi: l(16, 4, 30, AB), pd: m(-46, 26, -12), pi: s(-42, 14, 180) }, u: tendido(134, 0, 0, 270) }]
}
var SIENTA = { p: [-4, 24, 0], g: 180, i: -24, r: 0, e: [18, 0, 0], c: [14, 0, 0], md: "solI", mi: "manD" }
M.tomoenage = { k: [adelante(), [{ d: 0.5, t: { p: [8, 70, 0], i: -8, e: [10, 0, 0], pi: s(0, 8, 180), pd: m(-6, 60, -4, { pf: -10 }) }, u: { p: [-28, 94, 0], i: 22, md: "solI", mi: "manD" } },
    { d: 0.45, h: 0.6, t: con(SIENTA, { pi: s(-26, 14, 176), pd: o("pelvis", 0, -1, 21, { pf: -12, ro: 4 }) }), u: { p: [-32, 88, 0], i: 44, e: [10, 0, 0], pd: s(-44, 15, 0, 40), pi: s(-44, -15, 0, 40) } }],
    sobreLaCabeza({ p: [-6, 14, 0], pd: o("pelvis", 0, -1, 22, { pf: -12, ro: 4 }), pi: s(-40, 14, 176) }, { pd: m(26, 96, -2, { pf: 0, ro: 4 }), md: l(-10, 20, 34), mi: l(10, 20, 34) }, { p: [-8, 90, 0], i: 92 })],
    pt: [[], ["t.pieD"], ["t.pieD"]], fl: [["t.manoI"], ["t.pieD"], ["u.pelvis"]], cam: [16, 12, 450, 66] }
var AGACHADO = { t: con(PIE.t, { p: [40, 78, 0], i: 30, e: [16, 0, 0], c: [-26, 0, 0], pd: s(28, -16), pi: s(46, 18), md: "espI", mi: "manD" }), u: con(PIE.u, { p: [-40, 78, 0], i: 38, e: [18, 0, 0], c: [-26, 0, 0], pd: s(-34, 18), pi: s(-46, -18), md: "manI", mi: "manD" }) }
function gancho(mano, ini) {
    return { ini: ini, k: [[{ d: 1, t: { p: [30, 74, 0], i: 28, md: mano, pd: s(10, -8), pi: s(40, 18) }, u: { p: [-32, 82, 0], i: 52, md: ag("cinI", { co: 50 }), pd: s(-34, 20, 0, 36), pi: s(-40, -20, 0, 36) } }],
        [{ d: 0.5, t: { p: [8, 46, 0], i: -4, pi: s(-14, 14, 178), pd: m(-22, 26, -12, { pf: 0 }) } }, { d: 0.45, h: 0.6, t: con(SIENTA, { p: [-8, 20, 0], i: -30, md: mano, pi: s(-36, 14, 176), pd: o("musloI", 6, -26, 6, { pf: -20, ro: 12 }) }), u: { p: [-38, 80, 0], i: 62, pd: s(-50, 20, 0, 40), pi: s(-50, -20, 0, 40) } }],
        sobreLaCabeza({ md: mano, mi: "manD", pi: s(-38, 14, 176), pd: o("musloI", 6, -26, 6, { pf: -20, ro: 12 }) }, { pd: m(34, 88, -10, { pf: -10, ro: 10 }), md: l(-10, 26, 30), mi: l(10, 20, 34) }, { p: [-6, 80, 0], i: 104, pi: l(26, -56, 40) })],
        pt: [["t.manoD"], ["t.pieD"], ["t.pieD"]], fl: [["t.manoD"], ["t.pelvis"], ["u.pelvis"]], cam: [16, 12, 450, 62] }
}
M.sumigaeshi = gancho(ag("espI"), AGACHADO)
M.obitorigaeshi = gancho(ag("cin", { co: 60 }), { t: con(AGACHADO.t, { md: "espD" }), u: con(AGACHADO.u, { i: 46 }) })
// De costado: tori cae delante de uke, hacia el fondo o hacia adelante, y uke rueda por encima
function deCostado(t1, t2, t3, u1, u2, u3) {
    return [{ d: 0.55, t: t1, u: con({ p: [-4, 84, 6], g: 8, i: 74, r: 14, e: [10, 0, 0], c: [12, 0, 0], pd: l(-10, -84, -6), pi: l(12, -80, -16), mi: l(34, 8, 18, AB) }, u1) },
        { d: 0.42, t: t2, u: con({ p: [50, 72, 18], g: 14, i: 182, r: 8, e: [24, 0, 0], c: [26, 0, 0], pd: l(-10, -64, 38), pi: l(12, -56, 44) }, u2) },
        { d: 0.4, h: 0.8, t: t3, u: u3 || tendido(112, 28, 12, 270) }]
}
M.yokootoshi = { k: [esquina(), [{ d: 0.5, t: { p: [30, 74, 2], g: 170, i: -4, pd: s(34, -14, 164), pi: m(6, 10, 30, { pf: 20 }) } }, { d: 0.45, h: 0.6, t: { p: [22, 26, -2], g: 160, i: -16, r: -22, e: [6, 0, 14], c: [10, 0, 0], pd: s(-4, -28, 170), pi: m(-34, 9, 34, { pf: 30, ro: 6 }), md: ag("solI", { co: 40 }) }, u: { p: [-18, 93, 9], i: 26, r: 14 } }],
    deCostado({ p: [22, 14, -2], i: -46, r: -26, e: [6, 0, 24], md: l(-8, 10, 36) }, { p: [22, 13, -4], i: -66, r: -30, e: [4, 0, 34], md: l(-6, 8, 34) }, { p: [22, 13, -4], i: -70, r: -30, e: [10, 0, 34], md: l(-8, 0, 32), mi: "munD", pi: m(-46, 9, 30, { ro: 6 }) }, null, null, tendido(114, 36, 14, 270, { md: m(80, 34, 22) }))],
    pt: [[], ["t.piernaI"], []], fl: [["t.manoI"], ["t.pieI"], ["u.cabeza"]], cam: [22, 16, 440, 56] }
M.ukiwaza = { k: [esquina(), [{ d: 0.5, t: { p: [32, 72, 0], g: 172, i: 0, md: "axiI", pd: s(24, -16, 170), pi: m(10, 10, 34, { pf: 20 }) } }, { d: 0.45, h: 0.6, t: { p: [16, 24, -4], g: 166, i: -22, r: -18, e: [8, 0, 14], c: [10, 0, 0], md: "axiI", pd: s(-14, -28, 172), pi: m(-40, 9, 40, { pf: 30, ro: 6 }) }, u: { p: [-22, 90, 8], i: 36, r: 10, e: [10, 0, 0] } }],
    deCostado({ p: [16, 14, -4], i: -56, r: -22, e: [6, 0, 20], md: "axiI" }, { p: [18, 13, -4], i: -76, r: -26, e: [4, 0, 26], md: l(-14, 14, 32) }, { p: [18, 13, -4], i: -78, r: -24, e: [8, 0, 24], md: l(-12, 2, 32), mi: l(10, 24, 30), pi: m(-52, 9, 34, { ro: 6 }) })],
    pt: [[], ["t.piernaI"], []], fl: [["t.manoI"], ["t.pieI"], ["u.cabeza"]], cam: [22, 16, 440, 56] }
M.yokowakare = { k: [adelante(), [{ d: 0.5, t: { p: [16, 62, -14], g: 150, i: -6, md: "axiI", pd: m(4, 10, 14, { pf: 30 }), pi: s(18, -4, 140) } }, { d: 0.45, h: 0.6, t: { p: [0, 14, -14], g: 112, i: -42, r: -8, e: [4, 0, 14], c: [16, 0, 10], md: ag("solI"), mi: "manD", pd: m(-6, 12, 62, { pf: 45, ro: 0 }), pi: m(4, 20, 60, { pf: 45, ro: 0 }) }, u: { p: [-26, 86, 0], i: 52, e: [20, 0, 0], md: l(-14, -6, 34), mi: ag("manD") } }],
    deCostado({ p: [2, 13, -18], g: 100, i: -62, e: [10, 0, 6], md: l(-8, 14, 34), mi: l(12, 16, 34) }, { p: [6, 13, -26], g: 92, i: -80, md: l(-8, 14, 34) }, { p: [6, 13, -26], g: 92, i: -82, md: l(-14, 0, 30), mi: l(20, 14, 26) }, { p: [-6, 82, 0], g: 0, r: 0 }, { p: [48, 70, 2], g: 0, r: 0 }, tendido(112, 6, 0, 270))],
    pt: [[], ["t.piernaD"], []], fl: [["t.manoI"], ["t.pieD"], ["u.cabeza"]], cam: [22, 20, 440, 56] }
M.yokogake = { k: [esquina(), [{ d: 0.5, t: { p: [30, 84, 0], g: 172, i: -10, pd: s(26, -16, 168), pi: m(0, 12, 16, { pf: 0 }) }, u: { p: [-20, 95, 7], g: -10, i: 6, r: 12 } }, { d: 0.45, h: 0.6, t: { p: [30, 42, 0], g: 170, i: -30, r: -10, e: [6, 0, 6], c: [16, 0, 0], md: ag("solI", { co: 20 }), pd: s(-2, -20, 172), pi: o("piernaD", -2, -34, 8, { pf: -8, ro: 4 }) }, u: { p: [-18, 90, 8], g: -20, i: 8, r: 28, e: [4, 8, 0], pi: s(-38, -14, -10, 50) } }],
    [{ d: 0.5, t: { p: [28, 16, -4], i: -60, r: -20, md: ag("solI", { co: 20 }), pi: m(-46, 14, 14, { pf: -5 }) }, u: { p: [-18, 56, 6], g: -60, i: -20, r: 60, e: [4, 4, 0], c: [20, -16, 0], pd: m(-62, 34, 40), pi: m(-70, 40, 10), mi: l(36, 8, 10, AB) } },
     { d: 0.38, h: 0.8, t: { p: [28, 13, -14], i: -78, r: -14, c: [24, 0, 0], md: l(-12, 0, 30), mi: "munD", pd: s(-14, -26, 176), pi: m(-52, 10, -2) }, u: con(tendido(-6, 34, 180, -90, { md: m(44, 40, 12), mi: m(18, 5, 90, AB) }), { g: -180, pd: s(-52, 26, -180), pi: s(-64, 46, -180) }) }]],
    pt: [[], ["t.pieI"], []], fl: [["t.manoI"], ["t.pieI"], ["t.pieI", "u.cabeza"]], cam: [24, 20, 420, 56] }

// ================= Levantando a uke =================
// Contraataques: uke gira para lanzar y tori lo abraza desde atrás. Acá uke queda a la izquierda, mirando a la izquierda.
var CONTRA = [{ d: 0.5, t: { p: [30, 86, 0], pd: s(24, -14), pi: s(38, 14), md: "nuca", mi: ag("cinD", { co: 40 }) }, u: { p: [-12, 86, 0], g: 96, i: 4, c: [0, 0, 20], pd: s(-2, 10, 80, 20), pi: s(-22, -14, 110, 20), md: "axiI", mi: ag("munD") } },
    { d: 0.5, h: 0.7, t: { p: [24, 74, 0], g: 180, i: 8, e: [8, 0, 0], c: [-6, 0, 20], pd: s(24, -17, 172), pi: s(26, 17, 188), md: o("vientre", 6, 4, 14, AB), mi: o("vientre", -8, 0, 14, AB) }, u: { p: [-6, 82, 0], g: 182, i: 12, e: [8, 0, 0], c: [0, 0, 0], pd: s(-6, -12, 176), pi: s(-6, 12, 188), md: m(-44, 116, -8), mi: m(-38, 112, 10) } }]
var ARRIBA = { p: [-8, 118, 0], g: 182, i: -14, e: [10, 0, 0], c: [10, 0, 0], pd: l(-10, -70, 30), pi: l(10, -64, 38), md: l(-26, 0, 28, AB), mi: l(26, 0, 28, AB) }
M.ushirogoshi = { k: [CONTRA, [{ d: 0.7, h: 0.6, t: { p: [20, 90, 0], i: -12, e: [-8, 0, 0], c: [10, 0, 20], md: o("vientre", 6, 4, 14, AB), mi: o("vientre", -8, 0, 14, AB) }, u: ARRIBA }],
    [{ d: 0.5, t: { p: [34, 88, 0], i: 4, e: [6, 0, 0], pd: s(38, -14), pi: s(40, 14), md: ag("axiD", AB), mi: ag("axiI", AB) }, u: { p: [-26, 86, 0], i: -46, pd: l(-10, -62, 42), pi: l(10, -58, 46) } }, { d: 0.4, h: 0.8, t: { p: [40, 82, 0], i: 34, e: [28, 0, 0], md: l(-12, -10, 34, AB), mi: l(12, -10, 34, AB) }, u: tendido(-44, 0, 180, -90) }]],
    pt: [["t.manoI"], ["u.pelvis"], []], fl: [["u.pelvis"], ["u.pelvis"], ["u.pelvis"]] }
M.utsurigoshi = { k: [CONTRA, [{ d: 0.7, h: 0.6, t: { p: [20, 90, 0], i: -12, e: [-8, 0, 0], c: [10, 0, 20], md: o("vientre", 6, 4, 14, AB), mi: o("vientre", -8, 0, 14, AB) }, u: con(ARRIBA, { pd: l(-10, -78, 14), pi: l(10, -74, 22) }) }],
    [{ d: 0.5, h: 0.3, t: { p: [2, 82, -2], g: 236, i: 16, r: 0, e: [10, 0, 20], c: [0, 0, 0], pd: s(4, -22, 230), pi: s(-10, 8, 220), md: l(-8, 0, 26), mi: o("pelvis", 10, 11, -14, { co: 50 }) }, u: { p: [-16, 108, 22], g: 214, i: 24, e: [12, 0, 0], md: m(-30, 110, -30), mi: l(26, -4, 22) } },
     { d: 0.5, t: { g: 214, i: 48, e: [24, 0, 0], mi: o("pelvis", 0, 12, -14) }, u: { p: [-30, 108, 10], g: 200, i: 140, e: [24, 0, 0], c: [24, 0, 0], pd: l(-10, -72, 26), pi: l(12, -66, 34), md: m(-54, 70, -22) } },
     { d: 0.45, h: 0.8, t: { p: [4, 86, -4], g: 200, i: 36, e: [28, 0, 0], mi: l(12, -10, 26), md: "munD" }, u: tendido(-90, 0, 184, 270, { md: m(-46, 50, -14) }) }]],
    pt: [["t.manoI"], ["u.pelvis"], ["u.pelvis"]], fl: [["u.pelvis"], ["u.pelvis"], ["u.cabeza"]] }
M.uranage = { k: [CONTRA, [{ d: 0.7, h: 0.6, t: { p: [16, 88, 0], i: -16, e: [-10, 0, 0], c: [10, 0, 20], md: o("vientre", 6, 4, 14, AB), mi: o("vientre", -8, 0, 14, AB) }, u: con(ARRIBA, { p: [-12, 116, 0] }) }],
    [{ d: 0.5, t: { p: [10, 56, 0], i: -48, e: [-22, 0, 0], c: [0, 0, 30], md: o("vientre", 6, 4, 14, AB), mi: o("vientre", -8, 0, 14, AB), pd: s(8, -17, 176, 24), pi: s(10, 17, 184, 24) }, u: { p: [12, 100, 6], i: -88, e: [6, 0, 0], c: [20, 0, 0], pd: l(-10, -72, 34), pi: l(10, -68, 40) } },
     { d: 0.45, h: 0.8, t: { p: [16, 14, -6], i: -76, r: -20, e: [0, 0, 20], c: [14, 0, 20], md: l(-12, 14, 32, AB), mi: l(20, 24, 22, AB), pd: s(-26, -20, 178), pi: s(-22, 14, 182) }, u: tendido(74, 40, 180, -90) }]],
    pt: [["t.manoI"], ["u.pelvis"], []], fl: [["u.pelvis"], ["u.pelvis"], ["u.pelvis"]] }
M.yokoguruma = { k: [[{ d: 1, h: 0.5, t: { p: [14, 80, 20], g: 200, i: 8, md: o("vientre", 4, 4, 14, AB), mi: o("vientre", -6, 6, -14, AB), pd: s(12, 6, 200), pi: s(24, 36, 200) }, u: { p: [-16, 82, 0], i: 58, e: [22, 0, 0], c: [10, 0, 0], md: m(16, 80, -16), mi: m(12, 74, -22) } }],
    [{ d: 0.7, h: 0.5, t: { p: [10, 34, 10], g: 180, i: -20, r: -20, e: [10, 0, 0], c: [14, 0, 0], md: o("vientre", 4, 4, 14, AB), mi: o("vientre", -6, 6, -14, AB), pd: m(-50, 12, 2, { ro: 0 }), pi: s(-22, 38, 184) }, u: { p: [-18, 80, 0], i: 70, pd: s(-24, 17, 0, 30), pi: s(-24, -17, 0, 30) } }],
    deCostado({ p: [12, 14, 6], i: -58, r: -20, md: o("vientre", 4, 4, 14, AB), pd: m(-26, 46, 2, { ro: 0 }) }, { p: [14, 13, 2], i: -78, r: -20, md: l(-10, 16, 32, AB), mi: l(12, 18, 32, AB), pd: m(-14, 74, 0, { ro: 0 }) }, { p: [14, 13, 2], i: -80, r: -14, md: l(-14, 2, 30, AB), mi: l(14, 6, 30, AB), pd: m(-54, 14, -8), pi: s(-30, 26, 182) }, { p: [-2, 84, 4], i: 100, r: 0, g: 0 }, { p: [52, 76, 0], r: 0, g: 0 }, tendido(116, 4, 0, 270))],
    pt: [["t.manoD"], ["t.piernaD"], []], fl: [["t.pelvis"], ["t.pieD"], ["u.pelvis"]], cam: [18, 14, 440, 62] }
M.sukuinage = { k: [atras(), [{ d: 0.5, t: { p: [2, 78, 24], g: 176, i: 10, md: "solI", pd: s(2, 16, 170), pi: s(-30, 36, 170) } }, { d: 0.5, h: 0.7, t: { p: [-16, 62, 22], g: 150, i: 20, e: [10, 0, 0], c: [0, 0, 0], md: o("musloI", 4, -14, 11, AB), mi: o("musloD", -4, -16, 11, AB), pd: s(6, 30, 150), pi: s(-66, 14, 160) }, u: { p: [-40, 87, -4], i: -14, md: ag("cuelD", { co: 50 }), mi: l(30, 4, 20, AB) } }],
    [{ d: 0.6, h: 0.2, t: { p: [-14, 86, 22], g: 160, i: -4, e: [6, 0, 0], md: o("musloI", 2, -16, 11, AB), mi: o("musloD", -2, -18, 11, AB), pi: s(-60, 18, 160) }, u: { p: [-36, 112, -4], i: -58, e: [14, 0, 0], c: [26, 0, 0], md: l(-34, 6, 14, AB), pd: l(-12, -56, 50), pi: l(12, -52, 54) } },
     { d: 0.55, h: 0.8, t: { p: [-12, 82, 22], g: 172, i: 34, e: [22, 0, 0], md: l(-12, -10, 34, AB), mi: l(12, -10, 34, AB), pi: s(-44, 34, 170) }, u: tendido(-84, -14, 0, -90) }]],
    pt: [[], ["t.manoI"], []], fl: [["t.manoD"], ["t.pelvis"], ["u.pelvis"]] }
M.kataguruma = { k: [adelante(), [{ d: 0.5, t: { p: [16, 74, 4], g: 176, i: 24, md: o("musloD", 0, -16, 11, AB), mi: ag("munD"), pd: s(-2, -6, 170), pi: s(36, 16) }, u: { p: [-26, 97, 0], i: 16, md: m(26, 138, 22) } },
    { d: 0.55, h: 0.7, t: { p: [-2, 50, 4], g: 130, i: 22, e: [8, 0, 0], c: [-10, 0, -20], md: o("musloD", 0, -20, -12, AB), mi: ag("munD"), pd: s(-26, 6, 140), pi: s(26, 14, 110) }, u: { p: [-28, 94, 0], i: 44, e: [22, 0, 0], md: m(36, 104, 30), mi: ag("espD", AB) } }],
    [{ d: 0.9, h: 0.5, t: { p: [0, 88, 0], g: 90, i: 10, e: [10, 0, 0], c: [-6, 0, 0], pd: s(-16, 0, 100), pi: s(16, 0, 80), md: o("musloD", 0, -20, -10, AB), mi: "munD" }, u: { p: [-22, 148, -14], g: 0, i: 92, r: 0, e: [10, 0, 0], c: [4, 0, 0], pd: l(-14, -46, 58), pi: l(12, -66, 40), md: m(50, 116, 24), mi: l(26, -10, 26, AB) } },
     { d: 0.5, t: { p: [0, 88, 0], g: 80, i: 14, r: -26, e: [10, -14, 0], md: l(-20, 14, 24, AB) }, u: { p: [34, 116, -4], i: 176, e: [22, 0, 0], c: [22, 0, 0], pd: l(-12, -62, 40), pi: l(12, -60, 40), md: m(60, 84, 20) } },
     { d: 0.45, h: 0.8, t: { p: [2, 86, 0], g: 40, i: 34, r: 0, e: [24, 0, 0], md: l(-12, -10, 26, AB), mi: "munD", pd: s(-14, 6, 60), pi: s(16, -6, 40) }, u: tendido(96, 10, 0, 270, { md: m(52, 54, 16) }) }]],
    pt: [[], ["t.manoD"], []], fl: [["t.manoI"], ["t.pelvis"], ["u.pelvis"]], cam: [14, 10, 440, 90] }
M.uchimatasukashi = { k: [[{ d: 0.5, t: { p: [34, 92, 0], i: 0 }, u: { p: [-4, 88, -4], g: 96, i: 6, c: [0, 0, 20], pi: s(2, -10, 110, 20), pd: s(-14, 12, 90, 20) } }, { d: 0.5, h: 0.5, t: { p: [28, 95, 0], i: 14, e: [4, 0, 0], pd: s(28, -18, 180, 34), pi: s(28, 16, 180, 34), md: "solI", mi: "munD" }, u: { p: [4, 86, 0], g: 172, i: 12, e: [10, 0, -24], c: [0, 0, 30], pi: s(4, 2, 180), pd: m(16, 36, -2, { pf: 45 }), md: "altI", mi: ag("munD") } }],
    [{ d: 0.5, h: 0.5, t: { p: [30, 91, 24], g: 186, i: 0, e: [6, 0, 0], pd: s(28, 20, 184), pi: s(32, 38, 184), md: "espI", mi: "manD" }, u: { p: [2, 88, -2], i: 36, e: [14, 0, -10], pd: m(66, 74, -18, { pf: 50 }), md: m(-34, 110, 10) } }],
    [{ d: 0.5, t: { p: [24, 88, 24], g: 190, i: 16, e: [10, 0, 20], md: "espI", mi: "manD" }, u: { p: [-8, 84, -4], i: 84, e: [14, 0, 0], c: [20, 0, 0], pd: m(56, 118, -14, { pf: 50 }), pi: l(10, -80, -8), md: m(-40, 62, 14) } },
     { d: 0.4, t: { p: [16, 86, 24], i: 28, md: l(-6, 0, 34), mi: l(12, -2, 34), pd: s(4, 20, 184), pi: s(24, 38, 184) }, u: { p: [-42, 72, -4], g: 180, i: 184, e: [26, 0, 0], c: [28, 0, 0], pd: l(-10, -62, 40), pi: l(12, -56, 44), md: m(-46, 40, 16), mi: l(28, 8, 22, AB) } },
     { d: 0.4, h: 0.8, t: { p: [0, 82, 18], i: 44, e: [30, 0, 0], md: l(-10, -10, 26), mi: "munD", pd: s(-6, 8, 184), pi: s(8, 30, 184) }, u: tendido(-98, -4, 180, 270, { md: m(-56, 46, 6) }) }]],
    pt: [["u.pieD"], ["u.pieD"], []], fl: [["u.pieD"], ["t.pelvis"], ["u.pieD"]] }

// ================= Suelo: uke boca arriba, con la cabeza a la izquierda; su lado derecho, hacia quien mira =================
var BOCA = { p: [20, 12, 0], g: 0, i: -90, r: 0, e: [6, 0, 0], c: [14, 0, 0], pd: s(62, 16, 0), pi: s(68, -16, 0), md: m(-6, 7, 44, AB), mi: m(-6, 7, -48, AB) }
var DE_ARRIBA = [212, 30, 350, 24]
// Tori de rodillas, con la cadera en (x, z)
function rodillas(x, z, g, q) {
    var c = Math.cos(g * Math.PI / 180), n = Math.sin(g * Math.PI / 180), P = [x - c * 40, z - n * 40]
    return con({ p: [x, 48, z], g: g, i: 6, r: 0, e: [6, 0, 0], c: [14, 0, 0], pd: m(P[0] - n * 11, 9, P[1] + c * 11, { pf: 10 }), pi: m(P[0] + n * 11, 9, P[1] - c * 11, { pf: 10 }), md: l(-14, -20, 16, AB), mi: l(14, -20, 16, AB) }, q)
}
// entrada, posición y control. En el control, tori carga el peso y afloja, para que se vea hacia dónde va la fuerza
function suelo(ini, ent, pos, fuerza, pt, fl, cam, uIni) {
    function q(x) { return x && (x.t || x.u) ? x : { t: x } }
    var e = q(ent), p = q(pos), f = q(fuerza), T = junta(junta(ini, e.t), p.t), vuelve = { t: {}, u: {} }, k
    var U = junta(junta(junta(BOCA, uIni), e.u), p.u)
    for (k in f.t) vuelve.t[k] = T[k]
    for (k in f.u || {}) vuelve.u[k] = U[k]
    return { ini: { t: ini, u: junta(BOCA, uIni) }, cam: cam || DE_ARRIBA, pt: pt, fl: fl || [["t.pelvis"], [], []],
        k: [[{ d: 1.1, t: e.t, u: e.u }], [{ d: 1.1, h: 0.8, t: p.t, u: p.u }], [{ d: 0.7, h: 0.6, t: f.t, u: f.u }, con({ d: 0.6 }, vuelve), { d: 0.7, h: 0.8, t: f.t, u: f.u }]] }
}
var AL_LADO = rodillas(-6, 64, -90)
var KESA = { p: [-2, 14, 37], g: 206, i: 0, r: 36, e: [8, 12, 0], c: [10, 10, 0], pd: m(-58, 9, 24, { ro: 20, pf: 20 }), pi: m(40, 9, 54, { ro: 10, pf: 40 }), mi: "manD" }
var BAJO_AXILA = { md: o("pecho", 15, 2, -13, AB) }
M.kesagatame = suelo(AL_LADO, { t: { p: [-2, 34, 48], g: 230, i: 14, mi: "manD", md: m(-42, 24, 18, AB) }, u: { md: m(-2, 46, 34) } }, { t: con(KESA, { md: o("cuello", 5, 4, -7) }), u: BAJO_AXILA }, { r: 44, c: [26, 14, 0] }, [["t.manoI"], ["t.manoD", "t.manoI"], ["u.pecho"]])
M.kuzurekesa = suelo(AL_LADO, { t: { p: [-2, 34, 48], g: 230, i: 14, mi: "manD", md: m(-20, 28, -10, AB) }, u: { md: m(-2, 46, 34) } }, { t: con(KESA, { md: o("pecho", 25, 14, -4, AB) }), u: con(BAJO_AXILA, { mi: m(-30, 8, -52, AB) }) }, { r: 44, c: [26, 14, 0] }, [["t.manoI"], ["t.manoD", "t.manoI"], ["u.pecho"]])
var CRUZADO = { p: [-6, 28, 54], g: -90, i: 72, e: [14, 0, 0], c: [-6, 0, 40], pd: m(8, 9, 82, { pf: 10 }), pi: m(-20, 9, 82, { pf: 10 }) }
M.yokoshiho = suelo(AL_LADO, { p: [-6, 40, 58], i: 44, md: m(16, 28, 24, AB), mi: m(-34, 26, 24, AB) }, con(CRUZADO, { mi: o("cuello", 7, 1, -5), md: o("pelvis", 6, -10, -12) }), { p: [-6, 24, 54], i: 78 }, [["t.pecho"], ["t.manoD", "t.manoI"], ["u.pecho"]])
M.kamishiho = suelo(rodillas(-96, 0, 0), { p: [-84, 38, 0], i: 44, md: m(-24, 14, 26, AB), mi: m(-24, 14, -26, AB) },
    { t: { p: [-78, 33, 0], i: 78, e: [12, 0, 0], c: [-4, 0, 50], pd: m(-106, 9, 24, { pf: 10, ro: 24 }), pi: m(-106, 9, -24, { pf: 10, ro: 24 }), md: "cinD", mi: "cinI" }, u: { md: m(-2, 7, 50, AB), mi: m(-2, 7, -50, AB) } }, { p: [-76, 29, 0], i: 82 }, [["t.pecho"], ["t.manoD", "t.manoI"], ["u.pecho"]], null, [24, 32, 370, 24])
M.kuzurekami = suelo(rodillas(-86, 40, -24), { p: [-78, 38, 32], i: 44, md: m(-20, 16, 40, AB), mi: m(-34, 24, 0, AB) },
    { t: { p: [-68, 32, 28], g: -26, i: 78, e: [12, 0, 0], c: [-4, 0, 40], pd: m(-90, 9, 62, { pf: 10, ro: 24 }), pi: m(-106, 9, 16, { pf: 10, ro: 24 }), md: o("pecho", -13, 14, -13), mi: "cinI" }, u: { md: m(-24, 8, 62, AB) } }, { p: [-66, 28, 27], i: 82 }, [["t.pecho"], ["t.manoD", "t.manoI"], ["u.pecho"]], null, [24, 32, 370, 24])
var MONTADO = { p: [20, 44, 0], g: 180, i: 24, r: 0, e: [10, 0, 0], c: [16, 0, 0], pd: m(46, 9, -27, { pf: 60, ro: 34 }), pi: m(46, 9, 27, { pf: 60, ro: 34 }), md: m(-18, 27, -6, AB), mi: m(-18, 27, 8, AB) }
var CAM_CABALLO = [30, 28, 350, 30], A_CABALLO = rodillas(34, 58, 200)
M.tateshiho = suelo(A_CABALLO, MONTADO, { t: { p: [16, 34, 0], i: 74, e: [16, 0, 0], c: [0, 0, 40], md: o("cuello", 5, 3, -8), mi: o("cuello", -5, 3, -8), pd: m(52, 9, -15, { pf: 60, ro: 30 }), pi: m(52, 9, 15, { pf: 60, ro: 30 }) }, u: { md: m(-60, 8, 34, AB) } }, { p: [16, 31, 0], i: 80 }, [["t.pelvis"], ["t.pieI", "t.manoI"], ["u.pecho"]], [["t.pieD"], [], []], CAM_CABALLO)
M.katagatame = suelo(AL_LADO, { t: { mi: "manD", p: [-2, 44, 54], i: 30, md: m(-30, 26, 14, AB) }, u: { md: m(-54, 34, -2) } },
    { t: { p: [2, 36, 44], g: 226, i: 58, e: [18, 0, 0], c: [10, 20, 0], md: o("cuello", 6, 3, -7), mi: o("cuello", 0, 5, -9), pd: m(22, 9, 66, { pf: 10 }), pi: m(66, 9, 84, { pf: 20, ro: 4 }) }, u: { md: m(-62, 24, -14, AB) } }, { p: [0, 34, 42], i: 66 }, [["u.manoD"], ["t.manoD"], ["t.cabeza"]])
M.ushirokesa = suelo(rodillas(-62, 56, -40), { t: { p: [-50, 34, 48], g: -30, i: 12, md: "manD", mi: m(-4, 28, 4, AB) }, u: { md: m(-26, 46, 42) } },
    { t: { p: [-46, 14, 38], g: -26, i: 6, r: -36, e: [10, -10, 0], c: [10, -10, 0], pi: m(12, 9, 34, { ro: 20, pf: 20 }), pd: m(-84, 9, 58, { ro: 10, pf: 40 }), md: "manD", mi: o("pelvis", 10, 9, 12) }, u: { md: o("pecho", -16, 0, -12, AB) } }, { r: -44, c: [26, -14, 0] }, [["t.manoD"], ["t.manoI", "t.manoD"], ["u.pecho"]])
M.ukigatame = suelo(AL_LADO, { t: { mi: "munD", md: "solI", p: [-8, 48, 50], i: 36 }, u: { md: m(-14, 52, 36) } },
    { p: [6, 54, 34], g: -112, i: 34, e: [10, 0, 0], c: [0, 0, 0], pd: m(22, 26, 34, { pf: 40, ro: 6 }), pi: s(-44, 46, -120), md: "solI", mi: "munD" }, { p: [2, 51, 28], i: 44 }, [["t.manoI"], ["t.piernaD"], ["u.pecho"]])
M.uragatame = suelo(rodillas(10, 62, 90), { p: [6, 34, 46], i: -30, e: [0, 0, 0], md: m(-34, 34, 24, AB), mi: m(30, 34, 30, AB), pd: s(-10, 88, 96), pi: s(26, 88, 84) },
    { p: [0, 24, 42], i: -74, e: [-14, 0, 0], c: [24, 0, 0], md: o("cuello", 6, 4, 6), mi: o("musloD", 2, -20, 11, AB), pd: s(-24, 92, 104), pi: s(32, 92, 76) }, { i: -80, e: [-24, 0, 0], p: [0, 28, 42] }, [["t.pecho"], ["t.manoD", "t.manoI"], ["u.pecho"]])

// ---------- Estrangulaciones ----------
var ALTI = ag("altI", { co: 60 }), ALTD = ag("altD", { co: 60 })
M.namijuji = suelo(A_CABALLO, con(MONTADO, { i: 34, md: ALTD }), { md: ALTD, mi: ALTI, i: 42 }, { p: [18, 38, 0], i: 58, e: [18, 0, 0], md: ag("altD", { co: 85 }), mi: ag("altI", { co: 85 }) }, [["t.manoD"], ["t.manoD", "t.manoI"], ["u.cuello"]], [["t.manoD"], ["t.manoI"], []], CAM_CABALLO)
M.katajuji = suelo(AL_LADO, { p: [-14, 44, 52], g: -98, i: 40, mi: ALTI }, { p: [-16, 42, 46], i: 50, e: [16, 0, 0], mi: ALTI, md: ALTD }, { p: [-18, 38, 44], i: 62, md: ag("altD", { co: 85 }), mi: ag("altI", { co: 85 }) }, [["t.manoI"], ["t.manoD", "t.manoI"], ["u.cuello"]], [["t.manoI"], ["t.manoD"], []])
M.katatejime = suelo(AL_LADO, { p: [-10, 46, 54], i: 40, md: ag("altI", { co: 50 }), mi: m(-20, 16, 40) }, { p: [-12, 42, 46], i: 50, e: [16, 0, 0], md: o("cuello", 7, 0, 5, { co: 60 }), mi: o("brazoD", -2, -16, 7) }, { p: [-16, 36, 42], i: 64 }, [["t.manoD"], ["t.antebrazoD", "t.manoI"], ["u.cuello"]], [["t.manoD"], [], []])
// Desde la guardia: tori de espaldas y uke arrodillado entre sus piernas
var DE_ESPALDAS = { p: [-8, 13, 0], g: 0, i: -72, r: 0, e: [22, 0, 0], c: [26, 0, 0], pd: s(26, 34, 0), pi: s(26, -34, 0), md: "manI", mi: "manD" }
var EN_GUARDIA = { p: [36, 46, 0], g: 180, i: 30, r: 0, e: [12, 0, 0], c: [-14, 0, 0], pd: m(76, 9, -13, { pf: 60 }), pi: m(76, 9, 13, { pf: 60 }), md: ag("bajI"), mi: ag("bajD") }
var RODEA = { pd: m(60, 62, 4, { ro: 34 }), pi: m(62, 56, -8, { ro: 34 }) }, CAM_GUARDIA = [24, 18, 320, 34]
function guardia(ent, pos, fuerza, pt, fl, cam) { return suelo(DE_ESPALDAS, ent, pos, fuerza, pt, fl, cam || CAM_GUARDIA, EN_GUARDIA) }
var TIRA = { t: { e: [34, 0, 0], c: [34, 0, 0] }, u: { p: [34, 44, 0], i: 52, e: [24, 0, 0], c: [6, 0, 0], md: m(-16, 6, -36, AB), mi: m(-16, 6, 36, AB) } }
function tira(q) { return { t: con(TIRA.t, q), u: TIRA.u } }
var APOYA = { i: 50, e: [20, 0, 0], md: m(12, 6, -28, AB), mi: m(12, 6, 28, AB) }
M.gyakujuji = guardia({ t: con(RODEA, { md: ALTD }), u: APOYA }, { md: ALTD, mi: ALTI }, tira({ md: ag("altD", { co: 80 }), mi: ag("altI", { co: 80 }) }), [["t.manoD"], ["t.manoD", "t.manoI"], ["u.cuello"]], [["t.manoD"], ["t.manoI"], []])
M.sodeguruma = guardia({ t: con(RODEA, { mi: o("cuello", 2, 5, -9) }), u: APOYA }, { mi: o("cuello", 4, 4, -9), md: o("cuello", 0, 0, 9, { co: 60 }) }, tira({ md: o("cuello", 2, 0, 8, { co: 80 }) }), [["t.manoI"], ["t.manoD"], ["u.cuello"]], [["t.manoI"], ["t.manoD"], []])
M.tsukkomijime = guardia({ t: con(RODEA, { md: ALTI, mi: "solD" }), u: APOYA }, { md: ALTI, mi: o("pecho", -6, 2, 14) }, { t: { md: o("cuello", -4, 0, 8, { co: 50 }), mi: o("pecho", -7, -4, 14) } }, [["t.manoD", "t.manoI"], ["t.manoI"], ["u.cuello"]], [["t.manoD"], ["t.manoI"], ["t.manoD"]])
var TRIANGULO = { p: [2, 26, 0], i: -66, e: [26, 0, 0], c: [26, 0, 0], pd: o("cuello", -24, 1, -13, { cp: [-1, 0.2, 0.5], pf: 0 }), pi: o("pecho", -4, -4, -21, { cp: [1, 0.2, 0.5], pf: 10 }) }
var METIDO = { p: [46, 40, 0], i: 46, e: [18, 0, 0], c: [10, 0, 0], md: m(-22, 34, 6), mi: m(6, 6, 42, AB) }
M.sankakujime = guardia({ t: { p: [0, 18, 0], md: "munI", mi: "munD", pd: m(44, 74, 26, { ro: 30 }), pi: s(26, -36, 0) }, u: con(METIDO, { mi: m(0, 14, 44) }) }, { t: con(TRIANGULO, { md: o("cabeza", 3, 17, -6, AB), mi: "munD" }), u: METIDO },
    { t: { md: o("cabeza", 4, 18, -4, AB), mi: o("cabeza", -4, 18, -4, AB), e: [32, 0, 0] }, u: { i: 54, e: [24, 0, 0], c: [20, 0, 0] } }, [["t.manoI"], ["t.piernaD"], ["u.cuello"]], [["t.pieD"], ["t.pieD"], []], [-52, 28, 310, 38])
M.sankakugatame = guardia({ t: { p: [0, 18, 0], md: "munI", mi: "munD", pd: m(44, 74, 26, { ro: 30 }), pi: s(26, -36, 0) }, u: con(METIDO, { mi: m(0, 14, 44) }) }, { t: con(TRIANGULO, { md: "munD", mi: "munD" }), u: con(METIDO, { md: m(-26, 46, 2) }) },
    { t: { p: [2, 31, 0] }, u: { md: m(-34, 34, 2) } }, [["t.manoI"], ["t.piernaD", "t.manoD"], ["u.antebrazoD"]], [["t.pieD"], ["t.pieD"], []], [-52, 28, 310, 38])
// Desde atrás: uke sentado
var SENTADO = { p: [14, 13, 0], g: 0, i: -4, r: 0, e: [10, 0, 0], c: [4, 0, 0], pd: s(64, 16, 0), pi: s(68, -14, 0), md: l(-14, -18, 26), mi: l(14, -18, 26) }
var ATRAS = rodillas(-26, 0, 0), CAM_ATRAS = [32, 14, 300, 44]
function deAtras(ent, pos, fuerza, pt, fl) { return suelo(ATRAS, ent, pos, fuerza, pt, fl, CAM_ATRAS, SENTADO) }
var SUJETA = { md: o("antebrazoD", -3, -12, 4), mi: o("antebrazoD", 3, -16, 4) }
function echaAtras(q, u) { return { t: con({ p: [-36, 42, 0], i: 0, e: [10, 0, 0] }, q), u: con({ p: [8, 13, 0], i: -22 }, u) } }
M.hadakajime = deAtras({ t: { p: [-16, 42, 2], i: 12, md: o("cuello", 9, 0, 7, { cp: [-0.6, -0.1, 1] }), mi: l(16, -4, 24) }, u: SUJETA }, { p: [-12, 40, 2], i: 14, e: [10, 0, 0], c: [14, 0, -16], md: o("cuello", 10, -1, 7, { cp: [-0.6, -0.1, 1] }), mi: o("cuello", 13, -4, 2, { co: 60 }) }, echaAtras(), [["t.antebrazoD"], ["t.manoD"], ["u.cuello"]], [["t.manoD"], ["t.manoI"], []])
M.okurieri = deAtras({ t: { p: [-16, 42, 2], i: 14, mi: o("pecho", 6, 6, 14) }, u: { mi: l(26, -6, 20) } }, { t: { p: [-12, 40, 2], i: 16, e: [12, 0, 0], md: o("cuello", 9, -1, 8, { cp: [-0.6, 0.2, 1] }), mi: o("pecho", -5, 6, 14) }, u: { md: o("antebrazoD", -3, -12, 4) } }, echaAtras({ md: o("cuello", 9, 0, 6, { cp: [-0.6, 0, 1] }), mi: o("pecho", -6, -2, 14) }), [["t.manoI"], ["t.manoD", "t.manoI"], ["u.cuello"]], [["t.manoI"], ["t.manoD"], []])
M.katahajime = deAtras({ t: { p: [-16, 42, 2], i: 14, md: o("cuello", 9, -1, 8, { cp: [-0.6, 0.2, 1] }) }, u: { md: o("antebrazoD", -3, -12, 4) } }, { t: { p: [-12, 40, 2], i: 14, e: [12, 0, 0], mi: l(30, 12, 26, AB) }, u: { mi: l(38, 34, 6, AB) } },
    { t: { p: [-30, 42, 4], i: 4, e: [12, 0, -14], md: o("cuello", 9, 0, 6, { cp: [-0.6, 0, 1] }), mi: o("cuello", 0, 6, -8, AB) }, u: { p: [10, 13, 0], i: -16, mi: l(30, 46, 2, AB), c: [18, 0, 0] } }, [["t.manoD"], ["t.manoI"], ["u.cuello"]], [["t.manoD"], ["t.manoI"], ["t.manoI"]])
M.ryotejime = suelo(rodillas(44, 0, 180), { p: [38, 48, 0], md: "solI", mi: "solD" }, { p: [34, 47, 0], i: 14, md: ag("altI", { co: 50, w: 60 }), mi: ag("altD", { co: 50, w: 60 }) }, { p: [32, 46, 0], i: 20, md: o("cuello", 6, 0, 6, { co: 14, w: 90 }), mi: o("cuello", -6, 0, 6, { co: 14, w: 90 }) },
    [["t.manoI"], ["t.manoD", "t.manoI"], ["u.cuello"]], [["t.manoI"], [], []], [34, 12, 290, 52], { p: [-28, 30, 0], i: 4, e: [4, 0, 0], c: [-4, 0, 0], pd: m(-32, 8, 9, { pf: 70 }), pi: m(-32, 8, -9, { pf: 70 }), md: ag("munI"), mi: ag("munD") })

// ---------- Palancas ----------
M.udegarami = suelo(AL_LADO, { t: { p: [-12, 36, 50], i: 60, mi: ag("munI"), md: m(4, 28, 0, AB) }, u: { mi: m(-50, 7, -38) } }, { t: con(CRUZADO, { p: [-10, 30, 48], i: 72, mi: "munI", md: { y: "antebrazoI", d: [0, -17, 4], co: 0 } }), u: { mi: m(-50, 7, -40) } },
    { u: { mi: m(-42, 7, -46) }, t: { p: [-10, 29, 48] } }, [["t.manoI"], ["t.manoD"], ["u.antebrazoI"]], [["t.manoI"], ["t.manoD"], []], [205, 36, 340, 20])
var CRUZ = { p: [-24, 14, 38], g: -90, i: -34, e: [16, 0, 0], c: [20, 0, 0], pd: m(8, 27, -30, { pf: 30, ro: 0 }), pi: m(-48, 25, -30, { pf: 30, ro: 0 }), md: "munD", mi: ag("munD", { co: 50 }) }
M.jujigatame = suelo(rodillas(-24, 60, -90), { t: { p: [-24, 24, 44], i: -6, e: [16, 0, 0], md: "munD", mi: ag("munD", { co: 50 }), pd: m(4, 28, -20, { ro: 0 }), pi: s(-52, 30, -90) }, u: { md: m(-22, 54, 36) } }, { t: CRUZ, u: { md: m(-23, 48, 52, { co: 0 }) } },
    { t: { p: [-24, 21, 40], i: -78, e: [0, 0, 0], c: [24, 0, 0], pd: m(8, 26, -34, { pf: 30, ro: 0 }), pi: m(-48, 24, -34, { pf: 30, ro: 0 }) }, u: { md: m(-23, 30, 76, { co: 0 }) } }, [["t.manoD"], ["t.manoD"], ["u.antebrazoD"]], [["t.pieD"], ["t.pieI"], []], [-58, 30, 360, 24])
M.udegatame = guardia({ t: { mi: ag("munD"), md: "manD", pd: s(30, 30, 0) }, u: { i: 40, e: [14, 0, 0], md: o("pecho", 14, 20, 12), mi: "bajD" } }, { t: { mi: o("antebrazoD", 3, 2, -8, { a: 1, co: 50 }), md: o("antebrazoD", -4, -2, -9, { a: 1, co: 50 }), pd: m(62, 50, 8, { ro: 34 }), c: [26, -20, 0] }, u: { p: [40, 46, 0], md: o("pecho", 13, 27, 2) } },
    { t: { e: [28, 0, -16] }, u: { p: [42, 44, 0], i: 46 } }, [["t.manoI"], ["t.manoD"], ["u.antebrazoD"]], [["u.manoD"], ["t.manoD"], []])
M.hizagatame = guardia({ t: { mi: o("antebrazoD", 3, -8, -6), md: "solI" }, u: { p: [42, 46, 0], i: 38, md: o("pecho", 21, 8, 0), mi: "bajD" } }, { t: { pd: o("pelvis", 9, 2, 12, { pf: -10 }), pi: m(40, 66, -34, { ro: 20 }), p: [-14, 13, 0] }, u: { p: [54, 42, 0], i: 58, e: [10, 0, 0], md: o("pecho", 22, 10, -2) } },
    { t: { pi: m(28, 52, -12, { ro: 26 }), r: 10 }, u: { p: [56, 38, 0], i: 68 } }, [["t.manoI"], ["t.pieD"], ["u.antebrazoD"]], [["t.manoI"], ["t.pieI"], ["t.pieI"]])
M.wakigatame = { cam: [30, 12, 400, 76], pt: [["t.manoI"], ["u.antebrazoD"], ["u.antebrazoD"]], fl: [["t.manoI"], ["t.pelvis"], []],
    k: [[{ d: 1, t: { p: [34, 90, 6], g: 176, i: 8, md: ag("munD"), mi: ag("munD", { co: 50 }), pd: s(28, -8), pi: s(40, 16) }, u: { p: [-28, 93, 0], i: 8, md: m(4, 118, 18), mi: l(20, -20, 20, AB) } }],
        [{ d: 0.5, t: { p: [30, 84, 34], g: 90, i: 10, pd: s(14, 38, 90), pi: s(42, 36, 80) }, u: { i: 24, e: [10, 0, 0], md: m(26, 106, 26) } }, { d: 0.6, h: 0.7, t: { p: [8, 78, 40], g: 6, i: 26, e: [12, 0, 0], c: [0, 0, 20], md: ag("munD"), mi: ag("munD", { co: 20 }), pd: s(18, 50, 10), pi: s(-10, 34, 0) }, u: { p: [-32, 88, -2], i: 58, e: [14, 0, 0], c: [-20, 0, 0], md: m(42, 100, 30, { co: -40 }), mi: l(20, -10, 26, AB) } }],
        [{ d: 0.8, h: 0.6, t: { p: [8, 72, 38], i: 36, r: -10 }, u: { p: [-32, 82, -2], i: 74, md: m(40, 98, 28, { co: -40 }) } }, { d: 0.6, t: { p: [8, 78, 40], i: 26, r: 0 }, u: { p: [-32, 88, -2], i: 58, md: m(42, 100, 30, { co: -40 }) } }, { d: 0.8, h: 0.8, t: { p: [8, 72, 38], i: 36, r: -10 }, u: { p: [-32, 82, -2], i: 74, md: m(40, 98, 28, { co: -40 }) } }]] }
var EN_CUATRO = { p: [26, 42, 0], g: 180, i: 82, r: 0, e: [16, 0, 0], c: [6, 0, 0], pd: m(62, 9, -13, { pf: 60 }), pi: m(62, 9, 13, { pf: 60 }), md: m(-34, 6, -20, AB), mi: m(-30, 6, 22, AB) }
M.haragatame = suelo(rodillas(-10, 66, -90), { t: { mi: ag("munI"), md: o("pecho", 8, 16, -13, AB), i: 22 }, u: { mi: m(-46, 30, 34) } }, { t: { p: [-16, 47, 46], g: -84, i: 14, mi: "munI" }, u: { mi: m(-58, 54, 42, { co: -50 }), e: [20, 0, 10] } },
    { t: { p: [-14, 44, 38], i: 10, e: [-6, 0, 0] }, u: { p: [26, 38, 0], i: 88, mi: m(-52, 62, 44, { co: -50 }) } }, [["t.manoI"], ["u.antebrazoI"], ["u.antebrazoI"]], [["t.manoI"], ["t.manoI"], []], [205, 24, 360, 36], EN_CUATRO)
var SACA = { t: con(KESA, { md: o("cuello", 5, 4, -7), mi: ag("munD", { co: 50 }), r: 26 }), u: { md: m(-34, 54, 44) } }
function palancaKesa(pos, fuerza, pt, fl) { var q = suelo(con(junta(AL_LADO, KESA), { md: o("cuello", 5, 4, -7) }), SACA, pos, fuerza, pt, fl); q.ini.u = junta(BOCA, BAJO_AXILA); return q }
M.ashigatame = palancaKesa({ t: { r: 22, pd: m(-52, 9, 36, { ro: 6, pf: 20 }) }, u: { md: m(-40, 32, 72, { co: -30 }) } }, { t: { pi: m(-46, 30, 86, { ro: 50, pf: 40 }) }, u: { md: m(-40, 20, 72, { co: -30 }) } }, [["t.manoI"], ["u.antebrazoD"], ["t.piernaI"]], [["u.manoD"], ["u.manoD"], ["t.pieI"]])
M.tegatame = palancaKesa({ t: { r: 22, pd: m(-52, 9, 36, { ro: 6, pf: 20 }) }, u: { md: m(-40, 32, 72, { co: -30 }) } }, { t: { e: [14, 0, 0] }, u: { md: m(-40, 18, 72, { co: -30 }) } }, [["t.manoI"], ["u.antebrazoD"], ["t.manoI"]], [["u.manoD"], ["u.manoD"], ["t.manoI"]])

// ================= Saludos, posturas y caídas =================
var MUSLOS = { md: l(-15, -30, 12, AB), mi: l(15, -30, 12, AB) }, COSTADOS = { md: l(-23, -36, 6, { a: 1, co: 12 }), mi: l(23, -36, 6, { a: 1, co: 12 }) }
function dosLejos(x, q) { return { t: con(con(con(PIE.t, { p: [x, 95, 0], i: 0, e: [0, 0, 0], c: [0, 0, 0], pd: s(x, -9, 170), pi: s(x, 9, 190) }), COSTADOS), q), u: con(con(con(PIE.u, { p: [-x, 95, 0], i: 0, e: [0, 0, 0], c: [0, 0, 0], pd: s(-x, 9, 10), pi: s(-x, -9, -10) }), COSTADOS), q) } }
function ambos(q) { return { t: q, u: q } }
var REV = { i: 18, e: [18, 0, 0], c: [6, 0, 0], md: l(-13, -33, 18, AB), mi: l(13, -33, 18, AB) }, DERECHO = con({ i: 0, e: [0, 0, 0], c: [0, 0, 0] }, COSTADOS)
M.ritsurei = { ini: dosLejos(62), cam: [18, 10, 440, 86], k: [[con({ d: 1.2 }, ambos({ c: [2, 0, 0] }))], [con({ d: 1.4, h: 0.8 }, ambos(REV))], [con({ d: 1.4, h: 0.8 }, ambos(DERECHO))]], fl: [[], ["t.cabeza", "u.cabeza"], ["t.cabeza", "u.cabeza"]] }
function enSeiza(x, g, q) { var d = g === 0 ? 1 : -1; return con({ p: [x, 30, 0], g: g, i: 2, r: 0, e: [0, 0, 0], c: [0, 0, 0], pd: m(x - d * 4, 8, d * 9, { pf: 72, ro: 10 }), pi: m(x - d * 4, 8, -d * 9, { pf: 72, ro: 10 }), md: l(-13, -20, 26, AB), mi: l(13, -20, 26, AB) }, q) }
M.zarei = { ini: { t: enSeiza(70, 180), u: enSeiza(-70, 0) }, cam: [18, 14, 420, 40], k: [[con({ d: 1.2 }, ambos({ c: [2, 0, 0] }))],
    [{ d: 1.2, h: 0.6, t: { i: 26, e: [24, 0, 0], md: m(28, 3, -10, AB), mi: m(28, 3, 10, AB) }, u: { i: 26, e: [24, 0, 0], md: m(-28, 3, 10, AB), mi: m(-28, 3, -10, AB) } }],
    [{ d: 1.1, h: 0.9, t: { i: 56, e: [36, 0, 0], c: [10, 0, 0] }, u: { i: 56, e: [36, 0, 0], c: [10, 0, 0] } }, { d: 1.2, h: 0.6, t: enSeiza(70, 180), u: enSeiza(-70, 0) }]], fl: [[], ["t.manoI"], ["t.cabeza"]] }
function solo(q) { return { t: junta(SOLO.t, q) } }
var DE_LADO = { g: 0, pd: s(0, 9, 10), pi: s(0, -9, -10) }
M.seiza = { ini: solo(DE_LADO), cam: [38, 14, 400, 72], k: [[{ d: 1, t: con({ c: [2, 0, 0] }, COSTADOS) }],
    [{ d: 0.9, t: { p: [-14, 62, 0], i: 4, pi: m(-52, 9, -9, { pf: 0 }), pd: s(6, 10, 4), md: l(-14, -18, 24, AB), mi: l(20, -26, 10, AB) } }, { d: 0.9, h: 0.5, t: { p: [-12, 49, 0], pd: m(-52, 9, 9, { pf: 0 }), mi: l(14, -18, 24, AB) } }],
    [{ d: 0.5, t: { p: [-12, 49, 0], pd: m(-50, 8, 9, { pf: 72 }), pi: m(-50, 8, -9, { pf: 72 }) } }, { d: 1, h: 0.8, t: con(enSeiza(-46, 0), { pd: m(-50, 8, 9, { pf: 72, ro: 10 }), pi: m(-50, 8, -9, { pf: 72, ro: 10 }) }) }]], fl: [[], ["t.pieI", "t.pieD"], ["t.pelvis"]] }
M.shizentai = { ini: solo({ pd: s(-9, 0, 108), pi: s(9, 0, 72) }), cam: [24, 12, 380, 86], k: [[{ d: 1, h: 0.4, t: { p: [0, 93, 0], pd: s(-15, 0, 104), pi: s(15, 0, 76) } }], [{ d: 0.8, h: 0.8, t: { p: [-3, 93, 6], g: 76, pd: s(-15, 22, 92), pi: s(14, 0, 60) } }],
    [{ d: 0.7, t: { p: [0, 93, 3], g: 90, pd: s(-15, 0, 104), pi: s(15, 0, 76) } }, { d: 0.8, h: 0.8, t: { p: [3, 93, 6], g: 104, pi: s(15, 22, 88), pd: s(-14, 0, 120) } }]], fl: [[], ["t.pieD"], ["t.pieI"]] }
M.jigotai = { ini: solo({ pd: s(-9, 0, 108), pi: s(9, 0, 72) }), cam: [24, 12, 370, 78], k: [[{ d: 1, h: 0.4, t: { p: [0, 93, 0], pd: s(-15, 0, 104), pi: s(15, 0, 76) } }], [{ d: 0.6, t: { p: [8, 88, 0], pd: s(-36, 0, 128) } }, { d: 0.6, h: 0.5, t: { p: [0, 80, 0], pi: s(36, 0, 52) } }],
    [{ d: 1, h: 0.8, t: { p: [0, 64, -4], i: 4, pd: con(s(-36, 0, 128), { ro: 44 }), pi: con(s(36, 0, 52), { ro: 44 }), md: l(-18, -20, 26, AB), mi: l(18, -20, 26, AB) } }]], fl: [[], ["t.pieD", "t.pieI"], ["t.pelvis"]] }
M.kumikata = { ini: { t: con(con(PIE.t, { p: [52, 94, 0], pd: s(50, -11), pi: s(54, 11) }), COSTADOS), u: con(con(PIE.u, { p: [-34, 94, 0] }), COSTADOS) }, cam: [10, 10, 340, 100],
    k: [[{ d: 1.1, h: 0.3, t: { p: [36, 94, 0], pd: s(28, -11), pi: s(42, 11), md: l(-10, 8, 34, AB), mi: l(14, -2, 34, AB) } }], [{ d: 0.9, h: 0.8, t: { p: [32, 94, 0], md: "solI" } }], [{ d: 0.9, h: 0.8, t: { mi: "manD" }, u: { md: "solI", mi: "manD" } }]],
    pt: [[], ["t.manoD"], ["t.manoI"]], fl: [["t.manoD"], ["t.manoD"], ["t.manoI"]] }
var CAMINA = { g: 0, pd: s(-60, 11, 6), pi: s(-60, -11, -6), p: [-60, 94, 0], md: l(-18, -22, 18), mi: l(18, -22, 18) }
function pasoA(x, cual, y) { var q = { p: [x, 93, 0], c: [2, 0, 0] }; q[cual] = cual === "pd" ? s(y, 11, 6) : s(y, -11, -6); return { d: 0.6, t: q } }
M.shintai = { ini: solo(CAMINA), cam: [24, 12, 400, 80], k: [[{ d: 1, h: 0.4, t: { p: [-58, 93, 0], i: 2 } }],
    [pasoA(-44, "pd", -34), pasoA(-20, "pi", -6), pasoA(6, "pd", 20), con(pasoA(20, "pi", 18), { h: 0.5 }), pasoA(32, "pd", 44), pasoA(38, "pi", 30), pasoA(56, "pd", 70), con(pasoA(62, "pi", 54), { h: 0.4 })], [{ d: 0.9, h: 0.8, t: { p: [62, 92, 0], pd: s(66, 13, 6), pi: s(58, -13, -6) } }]], fl: [[], ["t.pieD", "t.pieI"], []] }
var CUERPO_SOLO = { md: l(-12, 4, 32), mi: l(14, -4, 30) }
M.taisabaki = { ini: { t: con(PIE.t, CUERPO_SOLO), u: con(PIE.u, COSTADOS) }, cam: [24, 20, 400, 76], k: [[{ d: 1, h: 0.4, t: { p: [36, 92, 0], pd: s(30, -11), pi: s(42, 11) } }], [{ d: 0.8, h: 0.6, t: { p: [16, 86, 8], g: 110, pd: s(0, 15, 70, 24), pi: s(36, 14, 130) } }],
    [{ d: 0.8, h: 0.8, t: { p: [2, 78, 2], g: 0, i: 10, e: [6, 0, 0], pd: s(0, 15, 4), pi: s(2, -13, -4), md: l(-10, 10, 28), mi: l(8, 6, 32) } }]], fl: [[], ["t.pieD"], ["t.pieI"]] }
var CAIDA = [30, 16, 420, 54]
M.ushiroukemi = { ini: solo(DE_LADO), cam: CAIDA, k: [[{ d: 1, h: 0.5, t: { p: [-10, 32, 0], i: 22, e: [24, 0, 0], c: [34, 0, 0], pd: s(0, 9, 10, 20), pi: s(0, -9, -10, 20), md: l(8, 14, 30, AB), mi: l(-8, 10, 32, AB) } }], [{ d: 0.6, t: { p: [-24, 13, 0], i: -24, e: [40, 0, 0], c: [50, 0, 0], pd: m(24, 34, 9), pi: m(24, 34, -9) } }, { d: 0.5, h: 0.3, t: { p: [-34, 14, 0], i: -78, e: [30, 0, 0], pd: m(8, 78, 10), pi: m(8, 78, -10) } }],
    [{ d: 0.25, h: 1, t: { p: [-34, 13, 0], i: -88, e: [16, 0, 0], c: [44, 0, 0], md: m(-32, 4, 44, AB), mi: m(-32, 4, -44, AB), pd: m(14, 74, 11), pi: m(14, 74, -11) } }]], pt: [[], [], ["t.manoD", "t.manoI"]], fl: [["t.pelvis"], ["t.pecho"], ["t.manoD"]] }
M.yokoukemi = { ini: solo(con(DE_LADO, { p: [0, 94, 0] })), cam: CAIDA, k: [[{ d: 1, h: 0.5, t: { p: [-4, 78, -2], i: 8, e: [10, 0, 0], c: [20, 0, 0], pd: m(26, 16, -10, { pf: 10 }), pi: s(-2, -9, -10), md: l(-14, 34, 28, AB), mi: l(12, -14, 14) } }], [{ d: 0.6, t: { p: [-14, 26, 8], i: -20, r: 20, e: [30, 0, 0], c: [44, 0, 0], pd: m(48, 24, -12) } }, { d: 0.4, h: 0.3, t: { p: [-20, 16, 14], i: -66, r: 34, e: [24, 0, 0], c: [44, 0, 0], pd: m(52, 40, 4), pi: m(24, 30, -8) } }],
    [{ d: 0.25, h: 1, t: { p: [-20, 17, 14], i: -84, r: 46, e: [12, 0, 0], c: [40, 0, 0], md: m(-22, 4, 62, AB), pd: m(56, 16, 24), pi: m(38, 28, -12) } }]], pt: [[], [], ["t.manoD"]], fl: [["t.pieD"], ["t.pelvis"], ["t.manoD"]] }
M.maeukemi = { ini: solo(rodillas(-30, 0, 0)), cam: CAIDA, k: [[{ d: 1, h: 0.4, t: { i: 0, e: [0, 0, 0], c: [0, 0, 0], md: l(-12, 16, 24, AB), mi: l(12, 16, 24, AB) } }], [{ d: 0.6, h: 0.2, t: { p: [-18, 44, 0], i: 38, md: l(-12, 20, 26, AB), mi: l(12, 20, 26, AB) } }],
    [{ d: 0.35, h: 1, t: { p: [-12, 26, 0], i: 80, c: [-16, 0, 50], md: m(54, 3, 8, { a: 1, co: 60 }), mi: m(54, 3, -8, { a: 1, co: 60 }), pd: m(-86, 14, 11, { pf: -30 }), pi: m(-86, 14, -11, { pf: -30 }) } }]], pt: [[], [], ["t.manoD", "t.manoI"]], fl: [[], ["t.cabeza"], ["t.manoD"]] }
M.zempokaiten = { ini: solo(con(DE_LADO, { p: [-70, 94, 0], pd: s(-70, 9, 10), pi: s(-70, -9, -10) })), cam: [30, 16, 460, 54], k: [[{ d: 1.1, h: 0.5, t: { p: [-44, 64, 0], i: 82, e: [20, 0, 10], c: [30, 0, 20], pd: s(-34, 12, 4), pi: s(-74, -10, -8, 40), md: m(4, 6, 14, { a: 1, co: 70 }), mi: m(2, 5, -12, AB) } }],
    [{ d: 0.5, t: { p: [-16, 66, 0], i: 128, r: 14, e: [36, 0, 10], c: [54, 0, 30], pd: m(-52, 70, 10), pi: m(-70, 92, -10), md: m(14, 10, 10, { a: 1, co: 70 }) } }, { d: 0.45, h: 0.15, t: { p: [22, 40, 0], i: 206, r: 10, e: [40, 0, 0], c: [54, 0, 20], pd: l(-10, -56, 44), pi: l(10, -66, 34), md: l(-12, 4, 28, AB), mi: l(28, 10, 24, AB) } }],
    [{ d: 0.45, h: 1, t: { p: [52, 17, -4], i: 274, r: -40, e: [14, 0, 0], c: [40, 0, 0], md: l(-8, -14, 26), mi: m(44, 4, -56, AB), pd: s(100, 18, 4), pi: m(122, 12, -22) } }]], pt: [["t.manoD"], ["t.brazoD"], ["t.manoI"]], fl: [["t.manoD"], ["t.pelvis"], ["t.pelvis"]] }

// ---------- Lectura ----------
function junta(a, b) {
    var r = {}; for (var k in a) r[k] = a[k]
    for (k in b || {}) r[k] = b[k]
    return r
}
var hechas = {}, ajustes = null           // las correcciones de ajustes.js
function ponerAjustes(A) { ajustes = A; hechas = {} }
function corre(P, dx, dy, di, de, dc) {        // la misma pose, con el tronco un poco corrido
    var r = junta(P), n = Math.cos((P.g || 0) * Math.PI / 180)
    r.p = [P.p[0] + dx, P.p[1] + dy, P.p[2]]; r.i = (P.i || 0) + di
    r.e = [(P.e || [0, 0, 0])[0] + de, (P.e || [0, 0, 0])[1], (P.e || [0, 0, 0])[2]]; r.c = [(P.c || [0, 0, 0])[0] + (dc || 0), (P.c || [0, 0, 0])[1], (P.c || [0, 0, 0])[2]]
    return r
}
// Las tres fases de una técnica, con todas las poses completas: [{c: poses clave, pt: contactos, fl: flechas}]
// A las poses escritas les suma lo que hay en todo lanzamiento: el acomodo de los pies, la reacción de uke, el impulso antes del kake,
// y la caída en dos tiempos, primero el cuerpo con el golpe del brazo y después las piernas.
function fases3D(id) {
    if (hechas[id]) return hechas[id]
    var q = M[id], v = q.ini || PIE, F = [], actual = { d: 0, t: v.t, u: v.u || null }
    var parados = !!(v.u && v.u.p[1] > 60 && v.t.p[1] > 60 && v.t.mi !== undefined && (v === PIE || typeof v.t.mi === "string"))
    for (var f = 0; f < 3; f++) {
        var L = [actual]
        q.k[f].forEach(function (x, j) {
            var sig = { d: x.d || 0.6, h: x.h || 0, t: junta(actual.t, x.t), u: actual.u ? junta(actual.u, x.u) : null }
            if (parados && !f && !j) {
                // tori tantea al revés, uke se resiste, y recién ahí sale el desequilibrio
                var va = (sig.u.i || 0) >= (actual.u.i || 0) ? 1 : -1
                L.push({ d: 0.42, h: 0, t: corre(actual.t, -6 * va, -2.5, 6 * va, 3), u: corre(actual.u, -5 * va, -1, -6 * va, -3 * va, -4 * va) })
                L.push({ d: 0.3, h: 0, t: corre(actual.t, -1 * va, -5, 2, 2), u: corre(actual.u, 1 * va, -3, 3 * va, 4, 7) })
            }
            if (parados && f === 2 && !j && sig.t.p[1] > 40 && sig.d < 0.75) {
                // el impulso: tori junta fuerza con las rodillas antes de lanzar
                L.push({ d: 0.26, h: 0, t: corre(actual.t, 0, -5, 3, 4), u: corre(actual.u, 1.5, -2.5, 2, 2, 6) })
            }
            if (sig.u && sig.u.cae && !actual.u.cae) {
                var c = Math.cos(sig.u.g * Math.PI / 180), n = Math.sin(sig.u.g * Math.PI / 180), alto = function (a, b, y, k) { return m(sig.u.p[0] + c * a - n * b, y, sig.u.p[2] + n * a + c * b, k) }
                var golpe = junta(sig.u, {})
                if (sig.u.pd.s) golpe.pd = alto(46, 12, 52, { ro: 4 })
                if (sig.u.pi.s) golpe.pi = alto(54, -14, 40, { ro: 4 })
                L.push({ d: sig.d, h: 0, t: sig.t, u: golpe }, { d: 0.3, h: 0, t: corre(sig.t, 0, -2.5, 3, 2), u: junta(sig.u, { c: [sig.u.c[0] - 6, 0, 0] }) })
                sig = { d: 0.45, h: Math.max(0, sig.h - 0.2), t: sig.t, u: sig.u }
            }
            actual = sig
            L.push(sig)
        })
        F.push({ c: L, pt: (q.pt || [])[f] || [], fl: (q.fl || [])[f] || [] })
        actual = junta(actual)            // cada película anota sus propios tiempos
    }
    // las correcciones de ajustes.js, si están
    var A = ajustes && ajustes[id], n = F[0].c[0].u ? 44 : 22
    if (A) F.forEach(function (K, f) {
        if (A[f].length === K.c.length) K.c.forEach(function (k, i) {
            var x = A[f][i], L = []
            for (var j = 0; j < x.length; j += n) { var v = []; for (var z = 0; z < n; z++) v.push(x.charCodeAt(j + z) - 300); L.push(v) }
            if (L.length) k.aj = L
        })
    })
    return hechas[id] = F
}
var CAMARA = [18, 13, 400, 80]
function camara(id) { return M[id].cam || CAMARA }

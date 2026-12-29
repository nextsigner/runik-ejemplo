// Cuánto se meten los cuerpos uno dentro de otro (y los brazos en el propio cuerpo), en centímetros.
// Cada parte es una cápsula: [hueso, punto a, punto b, radio]
const T = [['pelvis', [-5.5, -3, 0], [5.5, -3, 0], 11], ['vientre', [-4.5, 8, 0], [4.5, 8, 0], 10.3], ['pecho', [-6, 5, 0], [6, 5, 0], 11], ['pecho', [-9, 18, -.5], [9, 18, -.5], 9.3], ['cuello', [0, 0, 0], [0, 7, 1], 5.5], ['cabeza', [0, 8, 1], [0, 12, 1], 8.8]]
const B = L => [['brazo' + L, [0, -2, 0], [0, -29, 0], 6], ['antebrazo' + L, [0, 0, 0], [0, -24, 0], 5.2], ['mano' + L, [0, -2, 0], [0, -8, 0], 3]]
const P = L => [['muslo' + L, [0, -6, 0], [0, -43, 0], 8.3], ['pierna' + L, [0, 0, 0], [0, -36, 0], 6.8], ['pie' + L, [0, -4, -4], [0, -5, 14], 3.6]]
const CAPS = [...T, ...B('D'), ...B('I'), ...P('D'), ...P('I')]
const NOM = CAPS.map((c, i) => c[0] + (c[0] === 'pecho' ? (i === 2 ? 'Bajo' : 'Alto') : ''))
const TIPO = CAPS.map(c => /pel|vie|pec|cue|cab/.test(c[0]) ? 't' : /razo|mano/.test(c[0]) ? 'b' : 'p')
// distancia al cuadrado entre dos segmentos, y los puntos más cercanos
function segs(p1, q1, p2, q2, out) {
    const d1x = q1[0] - p1[0], d1y = q1[1] - p1[1], d1z = q1[2] - p1[2], d2x = q2[0] - p2[0], d2y = q2[1] - p2[1], d2z = q2[2] - p2[2], rx = p1[0] - p2[0], ry = p1[1] - p2[1], rz = p1[2] - p2[2]
    const a = d1x * d1x + d1y * d1y + d1z * d1z, e = d2x * d2x + d2y * d2y + d2z * d2z, f = d2x * rx + d2y * ry + d2z * rz, c = d1x * rx + d1y * ry + d1z * rz, b = d1x * d2x + d1y * d2y + d1z * d2z, den = a * e - b * b
    const cl = v => v < 0 ? 0 : v > 1 ? 1 : v
    let s = den > 1e-6 ? cl((b * f - c * e) / den) : 0.5, t = (b * s + f) / e
    if (t < 0) { t = 0; s = cl(-c / a) } else if (t > 1) { t = 1; s = cl((b - c) / a) }
    const x = rx + d1x * s - d2x * t, y = ry + d1y * s - d2y * t, z = rz + d1z * s - d2z * t
    out[0] = x; out[1] = y; out[2] = z; return x * x + y * y + z * z
}
const HUECO = { tt: 2.5, tb: 2, bt: 2, bb: 2.5, tp: 2.5, pt: 2.5, pp: 2, pb: 2.5, bp: 2.5 }
// agarra: {t: {D: true}, ...} manos prendidas del otro: ahí la mano y la punta del antebrazo pueden tocar
function choques(E, S, cada) {
    const C = {}, d = [0, 0, 0]
    for (const yo of ['t', 'u']) if (S[yo]) C[yo] = CAPS.map(c => { const h = S[yo][c[0]]; return [E.lugar(h, c[1]), E.lugar(h, c[2])] })
    const mira = (y1, i, y2, j, hueco) => {
        const A = C[y1][i], D = C[y2][j], r = CAPS[i][3] + CAPS[j][3] - hueco, q = segs(A[0], A[1], D[0], D[1], d)
        if (q < r * r) { const m = Math.sqrt(q); cada(y1, i, y2, j, r - m, d, m) }
    }
    if (C.t && C.u) for (let i = 0; i < CAPS.length; i++) for (let j = 0; j < CAPS.length; j++) {
        const mano = /mano/.test(CAPS[i][0]) || /mano/.test(CAPS[j][0]); mira('t', i, 'u', j, mano ? 4 : HUECO[TIPO[i] + TIPO[j]])
    }
    for (const yo of ['t', 'u']) if (C[yo]) {
        for (let i = 6; i < 12; i++) for (let j = 0; j < 6; j++) { const arriba = /^brazo/.test(CAPS[i][0]); if (arriba && j < 5) continue; mira(yo, i, yo, j, 2) }
        for (let i = 6; i < 9; i++) for (let j = 9; j < 12; j++) mira(yo, i, yo, j, /mano/.test(CAPS[i][0] + CAPS[j][0]) ? 4 : 2)
        for (let i = 12; i < 15; i++) for (let j = 15; j < 18; j++) if (i > 12 || j > 15) mira(yo, i, yo, j, 3)
        for (let i = 7; i < 12; i++) if (i !== 9) for (let j = 12; j < 18; j++) mira(yo, i, yo, j, 3)
    }
}
module.exports = { CAPS, NOM, TIPO, choques }

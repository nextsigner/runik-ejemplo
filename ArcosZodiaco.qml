import QtQuick
import QtQuick3D
import QtQuick3D.Helpers

// Banda zodiacal: 12 sólidos curvos (uno por signo, 30° de arco cada uno)
// y las marcas de los 360 grados en una sola malla.
// Coordenadas: el ángulo 0° es la longitud eclíptica 0° (Aries) sobre +X, sentido antihorario.
// Quien lo usa lo rota para que el Ascendente quede a la izquierda.

Node {
    id: r
    property real rIn: 950
    property real rOut: 1050
    property real prof: 40
    property var colores: ['red', '#FBE103', '#09F4E2', '#1976D2']
    property color colorMarcas: "#1a1a1a"

    property var arcos: []
    property var marcas: ({ p: [], n: [], i: [] })

    function v(x, y, z) { return Qt.vector3d(x, y, z) }

    // Prisma de corona circular entre a0 y a1 (grados)
    function arco(a0, a1) {
        const h = prof / 2, pasos = 30, R = Math.PI / 180
        let P = [], N = [], I = []
        function quad(p0, p1, p2, p3, n) {
            let b = P.length
            P.push(p0, p1, p2, p3); N.push(n, n, n, n)
            I.push(b, b + 1, b + 2, b, b + 2, b + 3)
        }
        for (let k = 0; k < pasos; k++) {
            let t0 = (a0 + (a1 - a0) * k / pasos) * R
            let t1 = (a0 + (a1 - a0) * (k + 1) / pasos) * R
            let c0 = Math.cos(t0), s0 = Math.sin(t0), c1 = Math.cos(t1), s1 = Math.sin(t1)
            // frente (+Z) y dorso (−Z)
            quad(v(rIn * c0, rIn * s0, h), v(rOut * c0, rOut * s0, h), v(rOut * c1, rOut * s1, h), v(rIn * c1, rIn * s1, h), v(0, 0, 1))
            quad(v(rIn * c1, rIn * s1, -h), v(rOut * c1, rOut * s1, -h), v(rOut * c0, rOut * s0, -h), v(rIn * c0, rIn * s0, -h), v(0, 0, -1))
            // pared exterior e interior
            let nm = v(Math.cos((t0 + t1) / 2), Math.sin((t0 + t1) / 2), 0)
            quad(v(rOut * c0, rOut * s0, -h), v(rOut * c1, rOut * s1, -h), v(rOut * c1, rOut * s1, h), v(rOut * c0, rOut * s0, h), nm)
            quad(v(rIn * c1, rIn * s1, -h), v(rIn * c0, rIn * s0, -h), v(rIn * c0, rIn * s0, h), v(rIn * c1, rIn * s1, h), nm.times(-1))
        }
        // tapas de los extremos
        let ta = a0 * R, tb = a1 * R
        quad(v(rOut * Math.cos(ta), rOut * Math.sin(ta), -h), v(rIn * Math.cos(ta), rIn * Math.sin(ta), -h),
             v(rIn * Math.cos(ta), rIn * Math.sin(ta), h), v(rOut * Math.cos(ta), rOut * Math.sin(ta), h), v(Math.sin(ta), -Math.cos(ta), 0))
        quad(v(rIn * Math.cos(tb), rIn * Math.sin(tb), -h), v(rOut * Math.cos(tb), rOut * Math.sin(tb), -h),
             v(rOut * Math.cos(tb), rOut * Math.sin(tb), h), v(rIn * Math.cos(tb), rIn * Math.sin(tb), h), v(-Math.sin(tb), Math.cos(tb), 0))
        return { p: P, n: N, i: I }
    }

    // Marcas de grados sobre el frente y el dorso: cortas cada 1°, medianas cada 5°, largas cada 10°
    function armarMarcas() {
        const R = Math.PI / 180, ancho = 0.35   // medio ancho angular de la marca, en grados
        let P = [], N = [], I = []
        for (let g = 0; g < 360; g++) {
            let largo = g % 10 === 0 ? 40 : (g % 5 === 0 ? 24 : 12)
            let r0 = rOut - largo, r1 = rOut - 2
            let ta = (g - ancho) * R, tb = (g + ancho) * R
            for (let lado of [1, -1]) {
                let z = lado * (prof / 2 + 0.6), b = P.length
                let p0 = v(r0 * Math.cos(ta), r0 * Math.sin(ta), z), p1 = v(r1 * Math.cos(ta), r1 * Math.sin(ta), z)
                let p2 = v(r1 * Math.cos(tb), r1 * Math.sin(tb), z), p3 = v(r0 * Math.cos(tb), r0 * Math.sin(tb), z)
                if (lado > 0) P.push(p0, p1, p2, p3); else P.push(p3, p2, p1, p0)
                let n = v(0, 0, lado); N.push(n, n, n, n)
                I.push(b, b + 1, b + 2, b, b + 2, b + 3)
            }
        }
        return { p: P, n: N, i: I }
    }

    Component.onCompleted: {
        let a = []
        for (let s = 0; s < 12; s++) a.push(arco(s * 30, s * 30 + 30))
        arcos = a
        marcas = armarMarcas()
    }

    Repeater3D {
        model: r.arcos.length
        delegate: Model {
            geometry: ProceduralMesh {
                positions: r.arcos[index].p
                normals: r.arcos[index].n
                indexes: r.arcos[index].i
            }
            materials: PrincipledMaterial {
                baseColor: r.colores[index % 4]
                roughness: 0.45
                metalness: 0.1
                cullMode: Material.NoCulling
            }
        }
    }

    Model {
        visible: r.marcas.p.length > 0
        geometry: ProceduralMesh {
            positions: r.marcas.p
            normals: r.marcas.n
            indexes: r.marcas.i
        }
        materials: PrincipledMaterial {
            baseColor: r.colorMarcas
            lighting: PrincipledMaterial.NoLighting
            cullMode: Material.NoCulling
        }
    }
}

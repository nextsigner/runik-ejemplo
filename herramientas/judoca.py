# Modela al judoca por piezas, una por hueso y material, en cuerpo/*.mesh (formato nativo de Qt Quick 3D).
# Uso, desde la raíz del repositorio: python3 herramientas/judoca.py
# Medidas en centímetros. En cada hueso: origen en la articulación de arriba, el hueso baja por -Y, el frente es +Z
# y la izquierda del judoca es +X. Las medidas de los huesos tienen que coincidir con las de esqueleto.js.
import numpy as np, os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from malla import guardar, normales
N = 28

def unir(*partes):
    P, F, k = [], [], 0
    for p, f in partes: P.append(p); F.append(f + k); k += len(p)
    return np.vstack(P), np.vstack(F)

def tubo(anillos, cerrar=(True, True)):
    """anillos: lista de (n,3). Cose uno con el siguiente, y tapa las puntas."""
    n = len(anillos[0]); P = np.vstack(anillos); F = []
    i = np.arange(n); j = (i + 1) % n
    for a in range(len(anillos) - 1):
        A, B = a * n, (a + 1) * n
        F += [np.stack([A + i, A + j, B + i], 1), np.stack([A + j, B + j, B + i], 1)]
    for lado, q in ((0, cerrar[0]), (len(anillos) - 1, cerrar[1])):
        if not q: continue
        c = len(P); P = np.vstack([P, anillos[lado].mean(0)]); b = lado * n
        F.append(np.stack([np.full(n, c), b + j, b + i] if lado == 0 else [np.full(n, c), b + i, b + j], 1))
    F = np.vstack(F)
    # hacia afuera: si el volumen da negativo, se dan vuelta los triángulos
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    if np.einsum('ij,ij->i', a - P.mean(0), np.cross(b, c) - np.cross(a, c) + np.cross(a, b)).sum() < 0: F = F[:, ::-1]
    return P, F

def anillo(y, rx, rz, cz=0, cx=0, p=2.0, n=N):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False); c, s = np.cos(t), np.sin(t)
    f = lambda v: np.sign(v) * np.abs(v) ** (2 / p)
    return np.stack([cx + rx * f(c), np.full(n, y, float), cz + rz * f(s)], 1)

def suave(secs, paso=1.5):
    """interpola las secciones (y, rx, rz, cz) con una curva"""
    S = np.array(secs, float); d = np.r_[0, np.cumsum(np.abs(np.diff(S[:, 0])))]
    m = max(2, int(d[-1] / paso)); u = np.linspace(0, d[-1], m); out = []
    T = np.gradient(S, d, axis=0)
    for x in u:
        k = min(np.searchsorted(d, x, 'right') - 1, len(d) - 2); h = d[k + 1] - d[k]; t = (x - d[k]) / h
        out.append((2*t**3-3*t*t+1)*S[k] + (t**3-2*t*t+t)*h*T[k] + (-2*t**3+3*t*t)*S[k+1] + (t**3-t*t)*h*T[k+1])
    return np.array(out)

def miembro(secs, tapa=(1, 1), p=2.0, paso=1.5):
    """secciones de arriba (y mayor) hacia abajo; las puntas tapadas son redondas, para que la articulación no se abra"""
    S = suave(secs, paso); A = []
    if tapa[0]:
        y, rx, rz, cz = S[0]; A += [anillo(y + (rx + rz) / 2 * np.sin(a), max(rx * np.cos(a), .02), max(rz * np.cos(a), .02), cz, p=p) for a in np.linspace(np.pi / 2, 0, 8)[:-1]]
    A += [anillo(y, rx, rz, cz, p=p) for y, rx, rz, cz in S]
    if tapa[1]:
        y, rx, rz, cz = S[-1]; A += [anillo(y - (rx + rz) / 2 * np.sin(a), max(rx * np.cos(a), .02), max(rz * np.cos(a), .02), cz, p=p) for a in np.linspace(0, np.pi / 2, 8)[1:]]
    return tubo(A)

def capsula(a, b, ra, rb, n=12):
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); e = (b - a) / L
    s = np.cross(e, [0, 0, 1] if abs(e[2]) < .9 else [1, 0, 0]); s /= np.linalg.norm(s); t = np.cross(e, s)
    w = np.linspace(0, 2 * np.pi, n, endpoint=False); C = np.outer(np.cos(w), s) + np.outer(np.sin(w), t)
    R = [a - e * ra * np.sin(q) + C * max(ra * np.cos(q), .01) for q in np.linspace(np.pi / 2, 0, 5)]
    R += [b + e * rb * np.sin(q) + C * max(rb * np.cos(q), .01) for q in np.linspace(0, np.pi / 2, 5)]
    return tubo(R)

def cadena(pts, r, n=12): return unir(*[capsula(pts[i], pts[i + 1], r[i], r[i + 1], n) for i in range(len(pts) - 1)])

def esfera(c, r, n=20, m=14):
    r = np.broadcast_to(np.array(r, float), 3)
    A = []
    for a in np.linspace(np.pi / 2, -np.pi / 2, m):
        q = anillo(np.sin(a), max(np.cos(a), .003), max(np.cos(a), .003), n=n); A.append(q * r + np.array(c, float))
    return tubo(A)

def cinta(centro, ancho, grueso):
    """tira plana: centro[i], vector de ancho y vector hacia afuera por punto"""
    A = []
    for (c, w, o) in centro:
        c, w, o = map(lambda v: np.array(v, float), (c, w, o)); w = w / np.linalg.norm(w) * ancho / 2; o = o / np.linalg.norm(o) * grueso / 2
        A.append(np.array([c + w * a + o * b for a, b in ((1, -1), (1, .4), (.85, 1), (-.85, 1), (-1, .4), (-1, -1))]))
    return tubo(A)

espejo = lambda m: (m[0] * [-1, 1, 1], m[1][:, ::-1])
piezas = {}

# ---------- Tronco ----------
PELVIS = [(12, 14.6, 10.8, 0), (7, 15.0, 11.0, 0), (2, 16.2, 11.6, -.3), (-4, 17.0, 12.2, -.6), (-10, 17.6, 12.6, -.6), (-16, 18.2, 12.8, -.4)]
VIENTRE = [(17, 15.6, 11.2, 0), (9, 14.9, 10.9, 0), (1, 14.7, 10.8, 0)]
PECHO = [(27.5, 7.5, 7.0, -1), (24.5, 12.5, 8.6, -.8), (20, 17.0, 10.4, -.5), (13, 17.6, 11.8, 0), (5, 16.4, 11.6, 0), (-2, 15.4, 11.1, 0)]
P_T = 2.35
def frente(secs, x, y, lado=1):
    S = suave(secs, .5); k = np.argmin(np.abs(S[:, 0] - y)); _, rx, rz, cz = S[k]
    q = max(0, 1 - (abs(x) / rx) ** P_T) ** (1 / P_T); return cz + lado * rz * q
# El eri: una tira gruesa y acolchada, despegada del cuerpo, para que se vea qué se agarra
ERI_ANCHO, ERI_GRUESO = 5.4, 3.0
def eri(pts, ancho=ERI_ANCHO, grueso=ERI_GRUESO):
    """pts: (centro, dirección del ancho, hacia afuera). Bordes redondeados"""
    A = []; t = np.linspace(0, 2 * np.pi, 16, endpoint=False); f = lambda v: np.sign(v) * np.abs(v) ** .6
    for c, w, o in pts:
        c, w, o = (np.array(v, float) for v in (c, w, o)); o /= np.linalg.norm(o); w = w - o * w.dot(o); w /= np.linalg.norm(w)
        A.append(np.array([c + w * f(np.cos(x)) * ancho / 2 + o * f(np.sin(x)) * grueso / 2 for x in t]))
    return tubo(A)
def solapa(secs, A, B, extra, m=14):
    pts = []
    for t in np.linspace(0, 1, m):
        x, y = A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t
        z = frente(secs, x, y); e = .6; nx = (frente(secs, x - e, y) - frente(secs, x + e, y)) / (2 * e)
        o = np.array([nx * .6, 0, 1.0]); o /= np.linalg.norm(o); d = np.array([B[0] - A[0], B[1] - A[1], 0.0])
        pts.append((np.array([x, y, z]) + o * extra, np.cross(o, d), o))
    return eri(pts)

piezas['pelvis_gi'] = unir(miembro(PELVIS, (1, 0), P_T), miembro([(0, 15, 11, -.5), (-6, 14.5, 11, -.8)], (1, 1)))
R = []
for y, k in ((4.6, 0), (4.8, 1.1), (7, 1.5), (9.2, 1.1), (9.4, 0)): R.append(anillo(y, 15.1 + k, 11.2 + k, 0, p=P_T, n=40))
nudo = unir(esfera((0, 7, 13.2), (2.7, 2.3, 1.9)), cinta([((1.2, 6.5, 13.6), (1, 0, 0), (0, 0, 1)), ((3.4, 1, 14.4), (1, .3, 0), (0, .1, 1)), ((5.2, -7, 14.6), (1, .25, 0), (0, 0, 1)), ((6.3, -14, 14.4), (1, .2, 0), (0, 0, 1))], 3.6, 1.0),
             cinta([((-1.2, 6.5, 13.6), (1, 0, 0), (0, 0, 1)), ((-3.2, 1, 14.4), (1, -.3, 0), (0, .1, 1)), ((-4.6, -6, 14.6), (1, -.25, 0), (0, 0, 1)), ((-5.6, -12, 14.4), (1, -.2, 0), (0, 0, 1))], 3.6, 1.0))
piezas['pelvis_cinto'] = unir(tubo(R, (False, False)), nudo)
# por debajo del cinturón asoman las dos puntas: la izquierda, que va por encima, y la derecha
piezas['pelvis_solapa'] = unir(solapa(PELVIS, (-2.6, 6), (-6.4, -16.5), 1.6), solapa(PELVIS, (2.6, 6), (6.2, -16.0), 1.0))
piezas['vientre_gi'] = miembro(VIENTRE, (1, 1), P_T)
piezas['vientre_solapa'] = unir(solapa(VIENTRE, (-.2, 16.5), (-2.6, -1), 1.7), solapa(VIENTRE, (.2, 16.5), (2.6, -1), .7))
piezas['pecho_gi'] = miembro(PECHO, (0, 1), P_T)
# cuello del judogi: rodea la nuca y baja cruzado, el lado izquierdo por encima del derecho
def vuelta(s, extra):
    # del frente del cuello a la nuca, en una sola curva
    x0, y0 = 6.6 * s, 22.5; z0 = frente(PECHO, x0, y0) + extra; pts = []
    for a in np.linspace(0, 1, 16):
        w = np.pi * .5 * a; c = np.array([s * (6.6 + 2.6 * np.sin(np.pi * a) ** .8) * (1 - a ** 3), y0 + 7.2 * np.sin(w) ** .8, z0 * (1 - a) ** 1.2 + (-9.4) * (1 - (1 - a) ** 1.2)])
        o = np.array([s * (.35 + 1.1 * np.sin(np.pi * a)) * (1 - a ** 4), .5 * (1 - a) , np.cos(np.pi * a)]); pts.append((c, (-s * .8 * (1 - a), 1 * a + .15, .2), o))
    return eri(pts)
piezas['pecho_solapa'] = unir(solapa(PECHO, (6.6, 22.5), (-.4, -2), 1.9, 20), solapa(PECHO, (-6.6, 22.5), (.4, -2), .8, 18), vuelta(1, 1.9), vuelta(-1, .8))
A = []
for y in np.linspace(25.8, 12, 10):
    w = 5.2 * (y - 11) / 14.8; A.append([[x, y, frente(PECHO, x, y) + .22] for x in np.linspace(-w, w, 9)])
A = np.array(A); P = A.reshape(-1, 3); F = np.array([[a * 9 + b, a * 9 + b + 9, a * 9 + b + 1] for a in range(9) for b in range(8)] + [[a * 9 + b + 1, a * 9 + b + 9, a * 9 + b + 10] for a in range(9) for b in range(8)])
piezas['pecho_piel'] = (P, F)
piezas['cuello_piel'] = miembro([(8, 5.6, 6.0, .8), (3, 5.9, 6.3, 0), (-3, 7.0, 7.0, -.6)], (1, 1))

# ---------- Cabeza (origen: donde empieza el cráneo) ----------
def craneo(P):
    x, y, z = P.T.copy(); 
    k = np.clip((3 - y) / 10, 0, 1); x = x * (1 - .30 * k ** 1.3); z = np.where(z > 0, z * (1 - .06 * k), z * (1 - .34 * k))        # mandíbula y nuca
    ojo = np.exp(-(((np.abs(x) - 3.1) / 1.9) ** 2 + ((y - .6) / 1.5) ** 2)) * (z > 0); z = z - ojo * .9
    ceja = np.exp(-((y - 2.9) / 1.2) ** 2 - (x / 5.5) ** 4) * (z > 0); z = z + ceja * .45
    pom = np.exp(-(((np.abs(x) - 4.3) / 1.8) ** 2 + ((y + 2.2) / 1.8) ** 2)) * (z > 0); z = z + pom * .4
    men = np.exp(-((x / 2.6) ** 2 + ((y + 9.6) / 1.8) ** 2)) * (z > 0); z = z + men * 1.0
    return np.stack([x, y, z], 1)
P, F = esfera((0, 0, 0), (7.9, 11.6, 9.6), 64, 56); C0 = np.array([0, 9.6, 1.6])
cab = craneo(P) + C0
nariz = unir(cadena([(0, 11.2, 10.6), (0, 7.6, 12.6)], [.75, 1.25]), esfera((.95, 7.3, 11.6), .85, 10, 8), esfera((-.95, 7.3, 11.6), .85, 10, 8))
def oreja(s): return unir(esfera((s * 7.9, 9.0, .6), (1.0, 3.0, 1.9), 14, 10), esfera((s * 8.4, 9.6, .3), (.8, 2.3, 1.6), 12, 8))
piezas['cabeza_piel'] = unir((cab, F), nariz, oreja(1), oreja(-1))
# pelo: la misma forma del cráneo, apenas más grande, cortada por la línea del pelo
q = P / [7.9, 11.6, 9.6]; H = craneo(P); rad = H / np.linalg.norm(H, axis=1)[:, None]
linea = np.where(H[:, 2] > 3, 5.6 - .02 * H[:, 0] ** 2, np.where(H[:, 2] > -1.5, 5.6 - (3 - H[:, 2]) * 1.0, 1.1 - (-1.5 - H[:, 2]) * 1.05))
sobre = np.clip((H[:, 1] - linea) / 1.6, -1, 1); pelo = H + rad * (sobre[:, None] * 1.25) + C0
sel = (sobre[F] > -.9).any(1); piezas['cabeza_pelo'] = (pelo, F[sel])
ojos = []
for s in (1, -1):
    ojos.append(esfera((s * 3.0, 10.35, 9.25), (.75, .85, .75), 12, 8)); ojos.append(cadena([(s * 1.7, 12.6, 10.35), (s * 3.2, 13.0, 9.9), (s * 4.6, 12.4, 8.8)], [.42, .45, .3], 8))
ojos.append(cadena([(-1.8, 4.7, 10.2), (0, 4.5, 10.65), (1.8, 4.7, 10.2)], [.28, .36, .28], 8))
piezas['cabeza_cara'] = unir(*ojos)
piezas['cabeza_ojo'] = unir(*[esfera((s * 3.05, 10.3, 8.65), (1.5, 1.0, 1.05), 14, 10) for s in (1, -1)])

# ---------- Brazos (la palma mira hacia adentro; se modela el derecho y el izquierdo es el espejo) ----------
piezas['brazo_gi'] = miembro([(0, 7.4, 7.6, 0), (-9, 7.2, 7.4, 0), (-20, 6.5, 6.7, 0), (-29, 6.0, 6.1, 0)])
def abierto(secs, grueso, p=2.0):      # manga o pantalón: por fuera, el borde y un poco hacia adentro
    S = suave(secs); y, rx, rz, cz = S[0]; A = [anillo(y + (rx + rz) / 2 * np.sin(a), max(rx * np.cos(a), .02), max(rz * np.cos(a), .02), cz) for a in np.linspace(np.pi / 2, 0, 8)[:-1]]
    A += [anillo(*s) for s in S]; y, rx, rz, cz = S[-1]
    A += [anillo(y - .5, rx - .15, rz - .15, cz), anillo(y - .5, rx - grueso, rz - grueso, cz), anillo(y + 5, rx - grueso - .4, rz - grueso - .4, cz)]
    return tubo(A)
piezas['antebrazo_gi'] = abierto([(0, 6.0, 6.1, 0), (-7, 6.1, 6.2, 0), (-13.5, 6.4, 6.6, 0)], .9)      # la manga deja ver la muñeca
piezas['antebrazo_piel'] = unir(miembro([(-8, 4.5, 4.6, 0), (-15, 4.0, 4.3, 0), (-21, 3.0, 3.6, 0), (-26, 2.6, 3.3, 0)]), esfera((-2.2, -24.6, -1.6), (.9, 1.2, .9), 10, 8), esfera((2.2, -24.6, -1.6), (.9, 1.2, .9), 10, 8))
palma = miembro([(0, 2.2, 3.1, 0), (-3, 1.9, 3.8, .2), (-7.6, 1.6, 4.2, .2)], (1, 1), 2.5, .8)
def puno():
    d = [palma]
    for k, z in enumerate((3.3, 1.2, -.9, -2.9)):
        l = (1, 1.08, 1, .84)[k]; r = (1.05, 1.08, 1.02, .9)[k]
        d.append(cadena([(-.1, -7.6, z), (1.0, -7.6 - 3.1 * l, z), (3.5, -8.0 - 1.9 * l, z), (3.4, -5.9, z)], [r, r, r * .95, r * .85], 10))
    d.append(cadena([(.6, -2.4, 3.2), (2.4, -5.2, 5.0), (4.3, -7.7, 3.4)], [1.35, 1.2, 1.0], 10)); return unir(*d)
def abierta():
    d = [palma]
    for k, z in enumerate((3.3, 1.2, -.9, -2.9)):
        l = (1, 1.1, 1.02, .8)[k]; r = (1.0, 1.02, .98, .85)[k]; zz = z * 1.18
        d.append(cadena([(0, -7.6, z), (.2, -7.6 - 3.6 * l, (z + zz) / 2), (.7, -7.6 - 7.6 * l, zz)], [r, r * .95, r * .75], 10))
    d.append(cadena([(.6, -2.2, 3.2), (1.4, -5.0, 5.6), (1.8, -8.0, 6.4)], [1.35, 1.15, .95], 10)); return unir(*d)
piezas['punoD_piel'] = puno(); piezas['punoI_piel'] = espejo(puno()); piezas['manoD_piel'] = abierta(); piezas['manoI_piel'] = espejo(abierta())

# ---------- Piernas ----------
piezas['muslo_gi'] = miembro([(0, 9.6, 10.6, 0), (-10, 9.6, 10.6, .3), (-24, 8.6, 9.4, .3), (-43, 7.3, 7.7, .2)])
piezas['pierna_gi'] = abierto([(0, 7.3, 7.7, .2), (-10, 7.4, 7.9, -.6), (-19, 7.3, 7.7, -.8), (-28.5, 7.4, 7.7, -.6)], 1.0)          # el pantalón deja ver el tobillo
piezas['pierna_piel'] = unir(miembro([(-18, 5.4, 5.9, -1.3), (-26, 4.7, 5.2, -1.1), (-34, 3.6, 4.1, -.5), (-42, 3.5, 4.2, -.4)]), esfera((3.3, -41, -.2), (1.2, 1.5, 1.4), 12, 8), esfera((-3.3, -42, -.8), (1.2, 1.5, 1.4), 12, 8), cadena([(0, -30, -4.4), (0, -41, -4.3)], [1.0, 1.25], 10))
def pie():                              # pie derecho: el dedo gordo hacia adentro, +X
    A = []
    for z, w, alto, cx in ((-7.2, 1.2, -5.2, 0), (-6.6, 2.6, -3.2, 0), (-4, 3.3, -.5, 0), (0, 3.5, 1.4, 0), (4, 3.6, -.6, .1), (8, 4.2, -2.9, .2), (12, 4.7, -4.4, .1), (15, 4.5, -5.4, 0), (17, 3.6, -6.2, .1)):
        t = np.linspace(0, 2 * np.pi, 20, endpoint=False); y0 = -8.0; h = alto - y0
        y = np.where(np.sin(t) > 0, y0 + 1.5 + (h - 1.5) * np.sin(t), y0 + 1.5 + 1.5 * np.sin(t)); f = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .85
        A.append(np.stack([cx + w * f, y, np.full(20, float(z))], 1))
    d = [tubo(A)]
    for x, z, r in ((3.0, 19.6, 1.45), (.9, 19.8, 1.1), (-.9, 19.2, 1.0), (-2.5, 18.2, .95), (-3.8, 16.9, .9)): d.append(capsula((x * .95, -8 + r * 1.1, 14.5), (x, -8 + r, z - r), r, r * .95, 10))
    return unir(*d)
piezas['pieD_piel'] = pie(); piezas['pieI_piel'] = espejo(pie())

# ---------- Tatami: 9 x 9 placas de medio metro, con la junta marcada ----------
P, F = [], []
for i in range(-4, 5):
    for j in range(-4, 5):
        k = len(P); x, z, a = i * 50, j * 50, 24.3; P += [[x - a, 0, z - a], [x + a, 0, z - a], [x + a, 0, z + a], [x - a, 0, z + a]]; F += [[k, k + 2, k + 1], [k, k + 3, k + 2]]
piezas['tatami'] = (np.array(P, float), np.array(F))

if __name__ == '__main__':
    js, total = {}, 0
    for n, (P, F) in piezas.items():
        nor = normales(P, F); total += guardar(f'cuerpo/{n}.mesh', P, nor, np.zeros((len(P), 2)), F)
        js[n] = {'p': np.round(P, 2).ravel().tolist(), 'n': np.round(nor, 3).ravel().tolist(), 'f': F.ravel().tolist()}
    print(len(piezas), 'piezas,', sum(len(F) for _, F in piezas.values()), 'triángulos,', total // 1024, 'KB')
    if len(sys.argv) > 1: json.dump(js, open(sys.argv[1], 'w'))      # para mirarlas en la PC: pruebas/ver.js

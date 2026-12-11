"""Sculpteur de statues pour Roma 1626.

Chaque statue est décrite par un champ de distance signé (SDF) : volumes simples (ellipsoïdes, capsules, boîtes, tores)
fondus par union douce, drapé à plis, visage, barbe et cheveux bouclés par bruit. Le champ est échantillonné sur une
grille fine, transformé en maillage (marching cubes), lissé (Taubin), simplifié (quadriques) en deux niveaux de détail,
puis exporté en OBJ (normales lissées) dans res://assets/statues/.

Repère : y vers le haut, la figure regarde +z, pieds à y = 0, sommet de la tête vers y = 1,95.
"""
import sys
import time
import numpy as np
from skimage import measure
import pyfqmr
import scipy.sparse as sp

VOX = 0.0045
RNG = np.random.default_rng(1626)
_LATTICE = RNG.random((64, 64, 64)).astype(np.float32)


# ------------------------------------------------------------------ primitives (numpy, vectorisées)

def v3(*a):
    return np.array(a, dtype=np.float32)


def length(x, y, z):
    return np.sqrt(x * x + y * y + z * z)


def ellipsoid(P, c, r, R=None):
    x, y, z = P[0] - c[0], P[1] - c[1], P[2] - c[2]
    if R is not None:
        x, y, z = (R[0, 0] * x + R[1, 0] * y + R[2, 0] * z, R[0, 1] * x + R[1, 1] * y + R[2, 1] * z,
                   R[0, 2] * x + R[1, 2] * y + R[2, 2] * z)
    k0 = length(x / r[0], y / r[1], z / r[2])
    k1 = length(x / (r[0] * r[0]), y / (r[1] * r[1]), z / (r[2] * r[2]))
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


def sphere(P, c, r):
    return length(P[0] - c[0], P[1] - c[1], P[2] - c[2]) - r


def capsule(P, a, b, ra, rb=None):
    rb = ra if rb is None else rb
    ba = b - a
    px, py, pz = P[0] - a[0], P[1] - a[1], P[2] - a[2]
    h = np.clip((px * ba[0] + py * ba[1] + pz * ba[2]) / float(ba @ ba), 0.0, 1.0)
    return length(px - ba[0] * h, py - ba[1] * h, pz - ba[2] * h) - (ra + (rb - ra) * h)


def chain(P, pts, r0, r1=None, k=0.02):
    r1 = r0 if r1 is None else r1
    d = None
    n = len(pts) - 1
    for i in range(n):
        ra = r0 + (r1 - r0) * i / n
        rb = r0 + (r1 - r0) * (i + 1) / n
        di = capsule(P, v3(*pts[i]), v3(*pts[i + 1]), ra, rb)
        d = di if d is None else smin(d, di, k)
    return d


def rot(ax, ay, az):
    cx, sx, cy, sy, cz, sz = np.cos(ax), np.sin(ax), np.cos(ay), np.sin(ay), np.cos(az), np.sin(az)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Rz @ Ry @ Rx).astype(np.float32)


def box(P, c, h, R=None, rr=0.0):
    x, y, z = P[0] - c[0], P[1] - c[1], P[2] - c[2]
    if R is not None:
        x, y, z = (R[0, 0] * x + R[1, 0] * y + R[2, 0] * z, R[0, 1] * x + R[1, 1] * y + R[2, 1] * z,
                   R[0, 2] * x + R[1, 2] * y + R[2, 2] * z)
    qx, qy, qz = np.abs(x) - h[0] + rr, np.abs(y) - h[1] + rr, np.abs(z) - h[2] + rr
    out = length(np.maximum(qx, 0), np.maximum(qy, 0), np.maximum(qz, 0))
    inside = np.minimum(np.maximum(qx, np.maximum(qy, qz)), 0)
    return out + inside - rr


def torus(P, c, R_major, r_minor, Rm=None):
    x, y, z = P[0] - c[0], P[1] - c[1], P[2] - c[2]
    if Rm is not None:
        x, y, z = (Rm[0, 0] * x + Rm[1, 0] * y + Rm[2, 0] * z, Rm[0, 1] * x + Rm[1, 1] * y + Rm[2, 1] * z,
                   Rm[0, 2] * x + Rm[1, 2] * y + Rm[2, 2] * z)
    q = np.sqrt(x * x + y * y) - R_major       # anneau dans le plan xy
    return np.sqrt(q * q + z * z) - r_minor


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def noise(P, f, seed=0.0):
    """Bruit de valeur 3D (interpolation trilinéaire lissée sur une grille aléatoire périodique)."""
    x, y, z = P[0] * f + seed * 17.0, P[1] * f + seed * 31.0, P[2] * f + seed * 7.0
    xi, yi, zi = np.floor(x), np.floor(y), np.floor(z)
    xf, yf, zf = x - xi, y - yi, z - zi
    xf, yf, zf = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf), zf * zf * (3 - 2 * zf)
    xi, yi, zi = xi.astype(np.int64) & 63, yi.astype(np.int64) & 63, zi.astype(np.int64) & 63
    L = _LATTICE
    def g(dx, dy, dz):
        return L[(xi + dx) & 63, (yi + dy) & 63, (zi + dz) & 63]
    a = g(0, 0, 0) + (g(1, 0, 0) - g(0, 0, 0)) * xf
    b = g(0, 1, 0) + (g(1, 1, 0) - g(0, 1, 0)) * xf
    c = g(0, 0, 1) + (g(1, 0, 1) - g(0, 0, 1)) * xf
    d = g(0, 1, 1) + (g(1, 1, 1) - g(0, 1, 1)) * xf
    e = a + (b - a) * yf
    h = c + (d - c) * yf
    return (e + (h - e) * zf) * 2.0 - 1.0


# ------------------------------------------------------------------ éléments de la figure

def robe(P, sway=0.035, flare=1.0, top=1.6, fold_amp=0.075, seed=0.0, belt=None):
    X, Y, Z = P
    yc = np.clip(Y, 0.0, top)
    ys = [0.0, 0.25, 0.55, 0.95, 1.2, 1.45, 1.65]
    rx = np.interp(yc, ys, [0.29 * flare, 0.265 * flare, 0.235, 0.215, 0.185, 0.2, 0.2]).astype(np.float32)
    rz = np.interp(yc, ys, [0.24 * flare, 0.2 * flare, 0.17, 0.15, 0.13, 0.135, 0.13]).astype(np.float32)
    cx = np.interp(yc, [0.0, 0.5, 1.0, 1.35, 1.65], [-0.02, 0.0, sway, 0.01, 0.0]).astype(np.float32)
    cz = np.interp(yc, [0.0, 0.6, 1.2, 1.65], [0.01, 0.015, 0.0, -0.005]).astype(np.float32)
    dx, dz = X - cx, Z - cz
    ang = np.arctan2(dz, dx)
    rn = np.sqrt((dx / rx) ** 2 + (dz / rz) ** 2)
    A = np.interp(yc, [0.0, 0.5, 1.0, 1.25, 1.6], [fold_amp, fold_amp * 0.8, fold_amp * 0.45, fold_amp * 0.15, 0.06 * fold_amp]).astype(np.float32)
    wob = noise(P, 3.0, seed) * 1.2
    s1 = np.sin(9.0 * ang + wob + 1.5 * Y)
    s2 = np.sin(5.0 * ang + 1.7 + 2.4 * Y + wob * 0.5)
    fold = A * (0.75 * s1 * np.abs(s1) + 0.45 * s2)
    d = (rn - (1.0 + fold)) * np.minimum(rx, rz) * 0.85
    hem = 0.035 + 0.018 * np.sin(4.0 * ang + seed) + 0.01 * s1
    d = smax(d, hem - Y, 0.01)
    d = smax(d, Y - top, 0.04)
    if belt is not None:
        d = smin(d, torus(P, v3(sway * 0.6, belt, 0.0), 0.2, 0.018, rot(np.pi * 0.5, 0, 0) @ np.diag(v3(1.0, 0.72, 1.0)).astype(np.float32)), 0.01)
    return d


def upper_body(P, sh_tilt=0.03):
    d = ellipsoid(P, v3(0.0, 1.34, -0.005), v3(0.175, 0.24, 0.12))                       # thorax
    d = smin(d, ellipsoid(P, v3(0.0, 1.12, 0.015), v3(0.17, 0.16, 0.125)), 0.06)        # ventre
    for sx, dy in ((-1.0, 0.0), (1.0, -sh_tilt)):
        d = smin(d, capsule(P, v3(0.05 * sx, 1.62 + dy * 0.3, -0.01), v3(0.17 * sx, 1.53 + dy, -0.01), 0.055, 0.06), 0.06)   # trapèze
        d = smin(d, sphere(P, v3(0.195 * sx, 1.49 + dy, -0.005), 0.07), 0.06)                                            # deltoïde
    d = smin(d, capsule(P, v3(0.0, 1.57, -0.005), v3(0.006, 1.73, 0.012), 0.048, 0.043), 0.035)                            # cou
    return d


def head(P, hc, beard="short", hair="curly", seed=0.0):
    hc = v3(*hc)
    d = ellipsoid(P, hc + v3(0, 0.012, -0.012), v3(0.083, 0.102, 0.097))
    d = smin(d, ellipsoid(P, hc + v3(0, -0.045, 0.022), v3(0.064, 0.058, 0.068)), 0.03)       # mâchoire
    for sx in (-1, 1):
        d = smin(d, sphere(P, hc + v3(0.043 * sx, -0.004, 0.058), 0.028), 0.02)            # pommettes
        d = smin(d, ellipsoid(P, hc + v3(0.084 * sx, -0.002, -0.004), v3(0.013, 0.03, 0.02)), 0.012)   # oreilles
    d = smin(d, capsule(P, hc + v3(-0.048, 0.027, 0.077), hc + v3(0.048, 0.027, 0.077), 0.021), 0.014)  # arcades
    d = smin(d, capsule(P, hc + v3(0, 0.024, 0.093), hc + v3(0, -0.03, 0.124), 0.013, 0.02), 0.01)    # nez
    for sx in (-1, 1):
        d = smin(d, sphere(P, hc + v3(0.012 * sx, -0.028, 0.101), 0.011), 0.008)          # narines
        d = smax(d, -sphere(P, hc + v3(0.033 * sx, 0.006, 0.101), 0.027), 0.005)            # orbites
        d = smin(d, sphere(P, hc + v3(0.033 * sx, 0.004, 0.072), 0.0125), 0.002)           # yeux
        d = smin(d, capsule(P, hc + v3(0.019 * sx, 0.016, 0.088), hc + v3(0.045 * sx, 0.014, 0.08), 0.005), 0.004)  # paupières
    d = smin(d, capsule(P, hc + v3(-0.017, -0.052, 0.094), hc + v3(0.017, -0.052, 0.094), 0.008), 0.006)      # lèvres
    # barbe et moustache, ondulées
    if beard == "short":
        bd = ellipsoid(P, hc + v3(0, -0.098, 0.046), v3(0.074, 0.062, 0.058))
        bd = bd - 0.014 * (1.0 - np.abs(noise(P, 34.0, seed + 1.0))) + 0.007
        d = smin(d, bd, 0.012)
    elif beard == "long":
        bd = capsule(P, hc + v3(0, -0.085, 0.045), hc + v3(0.004, -0.25, 0.07), 0.058, 0.018)
        bd = bd - 0.006 * np.sin(P[0] * 230.0 + 6.0 * noise(P, 25.0, seed)) - 0.004 * noise(P, 60.0, seed + 2.0)
        d = smin(d, bd, 0.012)
    if beard != "none":
        for sx in (-1, 1):
            d = smin(d, capsule(P, hc + v3(0.004 * sx, -0.036, 0.104), hc + v3(0.038 * sx, -0.056, 0.086), 0.009, 0.006), 0.006)
    # cheveux
    hd = ellipsoid(P, hc + v3(0, 0.03, -0.014), v3(0.092, 0.092, 0.104))
    if hair == "curly":
        hd = np.maximum(ellipsoid(P, hc + v3(0, 0.03, -0.014), v3(0.093, 0.093, 0.105)), np.minimum(hc[1] + 0.045 - P[1], P[2] - hc[2] - 0.04))
        curls = np.abs(noise(P, 42.0, seed + 3.0))
        hd = hd - 0.02 * (1.0 - curls) + 0.008
        d = smin(d, hd, 0.01)
    elif hair == "bald":
        hd = np.maximum(ellipsoid(P, hc + v3(0, 0.0, -0.02), v3(0.092, 0.085, 0.1)),
                        np.minimum(P[2] - (hc[2] - 0.01), np.maximum(P[1] - (hc[1] + 0.03), 0.065 - np.abs(P[0] - hc[0]))))
        hd = hd - 0.01 * np.abs(noise(P, 50.0, seed + 4.0))
        d = smin(d, hd, 0.01)
    elif hair == "long":
        hd = np.maximum(ellipsoid(P, hc + v3(0, 0.02, -0.02), v3(0.098, 0.1, 0.108)), np.minimum(hc[1] + 0.06 - P[1], P[2] - hc[2] - 0.03))
        locks = chain(P, [hc + v3(0.07, 0.0, -0.03), hc + v3(0.085, -0.1, -0.02), hc + v3(0.08, -0.2, -0.04)], 0.035, 0.025)
        locks = smin(locks, chain(P, [hc + v3(-0.07, 0.0, -0.03), hc + v3(-0.085, -0.1, -0.02), hc + v3(-0.08, -0.2, -0.04)], 0.035, 0.025), 0.02)
        hd = smin(hd, locks, 0.03)
        hd = hd - 0.005 * np.sin(P[0] * 260 + 4.0 * noise(P, 20.0, seed))
        d = smin(d, hd, 0.012)
    return d


def arm(P, sh, el, wr, sleeve=0.07, seed=0.0):
    sh, el, wr = v3(*sh), v3(*el), v3(*wr)
    d = capsule(P, sh, el, sleeve, sleeve * 0.85)
    d = smin(d, capsule(P, el, wr, sleeve * 0.82, sleeve * 0.66), 0.03)
    d = d - 0.006 * np.sin(6.0 * noise(P, 5.0, seed) + P[1] * 45.0)           # plis de manche
    return d


def hand(P, wr, grip, closed=True, raised=False):
    """Main : paume vers `grip`, doigts repliés autour du point (closed) ou deux doigts levés (raised)."""
    wr, grip = v3(*wr), v3(*grip)
    dirv = grip - wr
    n = np.linalg.norm(dirv)
    dirv = dirv / n
    palm_c = wr + dirv * 0.045
    d = capsule(P, wr, palm_c + dirv * 0.02, 0.03, 0.034)
    side = np.cross(dirv, v3(0, 1, 0))
    if np.linalg.norm(side) < 0.1:
        side = v3(1, 0, 0)
    side = side / np.linalg.norm(side)
    up = np.cross(side, dirv)
    if raised:
        for i, (s, ln) in enumerate([(-0.012, 0.075), (0.012, 0.08)]):
            base = palm_c + dirv * 0.03 + side * s
            d = smin(d, capsule(P, base, base + up * ln + dirv * 0.01, 0.01, 0.008), 0.006)
        for s in (0.03, -0.035):
            base = palm_c + dirv * 0.03 + side * s
            d = smin(d, capsule(P, base, base + dirv * 0.03 - up * 0.02, 0.01), 0.006)
    elif closed:
        for i in range(4):
            s = (i - 1.5) * 0.019
            base = palm_c + dirv * 0.035 + side * s
            tip = grip + side * s - up * 0.012
            d = smin(d, capsule(P, base, tip, 0.0105, 0.009), 0.005)
    d = smin(d, capsule(P, wr + side * 0.03 + dirv * 0.02, grip + side * 0.035 + up * 0.018, 0.011, 0.009), 0.006)   # pouce
    return d


def feet(P):
    d = None
    for sx, zf in ((0.09, 0.27), (-0.1, 0.24)):
        di = ellipsoid(P, v3(sx, 0.035, zf), v3(0.045, 0.03, 0.06))
        for t in range(4):
            di = smin(di, sphere(P, v3(sx - 0.03 + t * 0.018, 0.025, zf + 0.058 - t * 0.004), 0.012 - t * 0.0015), 0.006)
        d = di if d is None else np.minimum(d, di)
    return d


def mantle(P, seed=0.0, left_cascade=True):
    # rouleau diagonal de l'épaule gauche à la hanche droite, puis dans le dos
    d = chain(P, [(-0.18, 1.57, 0.04), (-0.08, 1.41, 0.15), (0.06, 1.21, 0.18), (0.2, 1.03, 0.12), (0.25, 0.98, -0.05), (0.12, 1.0, -0.16)], 0.078, 0.09, 0.035)
    d = d - 0.012 * np.sin(P[1] * 70.0 + P[0] * 40.0)                                   # torsion du rouleau
    # pan dans le dos, plissé
    back = box(P, v3(0.0, 0.85, -0.135), v3(0.23, 0.72, 0.035), rr=0.03)
    back = back - 0.018 * np.sin(P[0] * 34.0 + 1.5 * noise(P, 3.0, seed))
    d = smin(d, back, 0.04)
    if left_cascade:
        cas = box(P, v3(-0.29, 0.86, 0.08), v3(0.06, 0.3, 0.07), R=rot(0, 0, 0.08), rr=0.02)
        cas = cas - 0.022 * np.abs(np.sin(P[1] * 26.0 + P[2] * 20.0 + 3.0 * noise(P, 6.0, seed)))
        d = smin(d, cas, 0.03)
        d = smin(d, chain(P, [(-0.3, 1.18, 0.12), (-0.33, 1.0, 0.1), (-0.31, 0.6, 0.06)], 0.05, 0.03), 0.03)
    return d


def book(P, c, R):
    c = v3(*c)
    d = box(P, c, v3(0.1, 0.13, 0.03), R=R, rr=0.014)                                   # reliure
    d = smin(d, capsule(P, c - R[:, 0] * 0.1 - R[:, 1] * 0.12, c - R[:, 0] * 0.1 + R[:, 1] * 0.12, 0.033), 0.01)  # dos arrondi
    for k in (-0.06, 0.06):
        d = smin(d, box(P, c + R[:, 1] * k + R[:, 2] * 0.031, v3(0.09, 0.012, 0.004), R=R, rr=0.003), 0.003)    # nerfs de la couverture
    d = smin(d, box(P, c + R[:, 0] * 0.1, v3(0.012, 0.028, 0.012), R=R, rr=0.004), 0.004)                        # fermoir
    return d


def key(P, top, length_k=0.34, flip=1.0):
    top = v3(*top)
    d = torus(P, top + v3(0, 0.045, 0), 0.04, 0.011)
    d = smin(d, capsule(P, top, top - v3(0, length_k, 0), 0.012), 0.008)
    bit = top - v3(0, length_k - 0.03, 0)
    d = smin(d, box(P, bit + v3(0.03 * flip, 0, 0), v3(0.03, 0.028, 0.007)), 0.004)
    d = np.minimum(d, box(P, bit + v3(0.03 * flip, 0.0, 0), v3(0.008, 0.008, 0.012)) + 0.004)
    return d


def sword(P, x, z, y_hand):
    d = sphere(P, v3(x, y_hand + 0.06, z), 0.03)                                        # pommeau
    d = smin(d, capsule(P, v3(x, y_hand + 0.04, z), v3(x, y_hand - 0.08, z), 0.018), 0.008)
    d = smin(d, box(P, v3(x, y_hand - 0.1, z), v3(0.11, 0.014, 0.022), rr=0.006), 0.006)  # garde
    blade = box(P, v3(x, (y_hand - 0.11 + 0.05) * 0.5, z), v3(0.034, (y_hand - 0.11 - 0.05) * 0.5, 0.008), rr=0.002)
    blade = np.maximum(blade, np.abs(P[0] - x) - np.maximum(P[1] - 0.04, 0) * 0.35 - 0.002)
    d = np.minimum(d, blade)
    return d


def wing(P, root, side, seed=0.0):
    """Aile : bras osseux et rangs de plumes (fines lames) disposées en éventail."""
    root = v3(*root)
    d = chain(P, [root, root + v3(0.25 * side, 0.32, -0.12), root + v3(0.55 * side, 0.55, -0.2), root + v3(0.8 * side, 0.6, -0.22)], 0.07, 0.03, 0.04)
    for i in range(11):
        t = i / 10.0
        base = root + v3((0.1 + 0.65 * t) * side, 0.15 + 0.45 * t - 0.1 * t * t, -0.12 - 0.1 * t)
        ang = (-1.25 + 0.55 * t) * side
        ln = 0.75 - 0.35 * t
        R = rot(0.18, 0.0, ang)
        c = base + v3(np.sin(-ang) * ln * 0.5 * -1.0, -np.cos(ang) * ln * 0.5, -0.01 * i)
        f = ellipsoid(P, c, v3(0.05, ln * 0.5, 0.012), R=R)
        d = smin(d, f, 0.015)
    for i in range(8):
        t = i / 7.0
        base = root + v3((0.12 + 0.6 * t) * side, 0.3 + 0.32 * t, -0.1 - 0.1 * t)
        f = ellipsoid(P, base + v3(0, -0.12, 0.01), v3(0.06, 0.15, 0.014), R=rot(0.25, 0.0, (-0.6 + 0.3 * t) * side))
        d = smin(d, f, 0.012)
    d = d - 0.003 * np.sin((P[0] * side) * 120.0 + P[1] * 40.0)
    return d


def plinth(P):
    return box(P, v3(0.0, 0.0, 0.03), v3(0.32, 0.035, 0.3), rr=0.02)


# ------------------------------------------------------------------ statues

def clothing_top(P, seed):
    """Étoffe ample qui couvre les épaules et le buste : encolure roulée, plis profonds rayonnant depuis l'encolure
    et retombant en V sur la poitrine."""
    d = capsule(P, v3(-0.225, 1.495, -0.01), v3(0.225, 1.475, -0.01), 0.095)
    d = smin(d, ellipsoid(P, v3(0.0, 1.37, 0.008), v3(0.212, 0.215, 0.152)), 0.08)
    ang = np.arctan2(P[0], P[2] + 0.02)
    depth = np.clip((1.64 - P[1]) * 4.0, 0.0, 1.0)
    s1 = np.sin(ang * 9.0 + 1.6 * noise(P, 3.0, seed))
    d = d - 0.02 * s1 * np.abs(s1) * depth
    vfold = np.abs(P[0] - 0.004) - (1.6 - P[1]) * 0.35                                  # plis en V sous l'encolure
    d = d + 0.012 * np.exp(-(vfold * 40.0) ** 2) * (P[2] > 0.05)
    d = smax(d, P[1] - 1.63, 0.03)
    d = smin(d, torus(P, v3(0.004, 1.62, 0.012), 0.06, 0.024, rot(np.pi * 0.5, 0, 0)), 0.015)   # encolure
    return d


def common(P, seed, beard, hair, robe_kw=None):
    d = robe(P, seed=seed, **(robe_kw or {}))
    d = smin(d, upper_body(P), 0.06)
    d = smin(d, clothing_top(P, seed), 0.04)
    d = smin(d, ellipsoid(P, v3(-0.1, 0.56, 0.11), v3(0.085, 0.12, 0.075)), 0.07)       # genou de la jambe libre sous le drapé
    d = smin(d, head(P, (0.012, 1.845, 0.018), beard, hair, seed), 0.025)
    d = smin(d, feet(P), 0.015)
    d = np.minimum(d, plinth(P))
    return d


def st_peter(P):
    d = common(P, 1.0, "short", "curly")
    d = smin(d, mantle(P, 1.0), 0.03)
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.29, 1.22, 0.04), (0.2, 1.24, 0.2), seed=1.0), 0.04)
    d = smin(d, hand(P, (0.2, 1.24, 0.2), (0.19, 1.27, 0.25)), 0.012)
    d = np.minimum(d, smin(key(P, (0.19, 1.28, 0.255), 0.36, 1.0), key(P, (0.155, 1.27, 0.24), 0.33, -1.0), 0.004))
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.27, 1.2, 0.02), (-0.23, 1.06, 0.18), seed=2.0), 0.04)
    d = smin(d, hand(P, (-0.23, 1.06, 0.18), (-0.2, 1.08, 0.24)), 0.012)
    d = smin(d, book(P, (-0.2, 1.12, 0.24), rot(-0.35, 0.25, 0.1)), 0.01)
    return d


def st_paul(P):
    d = common(P, 2.0, "long", "bald")
    d = smin(d, mantle(P, 2.0), 0.03)
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.31, 1.24, 0.0), (0.28, 1.04, 0.14), seed=3.0), 0.04)
    d = smin(d, hand(P, (0.28, 1.04, 0.14), (0.28, 1.08, 0.18)), 0.012)
    d = np.minimum(d, sword(P, 0.285, 0.175, 1.03))
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.24, 1.25, 0.08), (-0.1, 1.33, 0.2), seed=4.0), 0.04)
    d = smin(d, hand(P, (-0.1, 1.33, 0.2), (-0.06, 1.34, 0.25)), 0.012)
    d = smin(d, book(P, (-0.05, 1.33, 0.25), rot(-0.15, -0.3, 1.3)), 0.01)
    return d


def christ(P):
    d = common(P, 3.0, "short", "long", {"fold_amp": 0.065})
    d = smin(d, mantle(P, 3.0), 0.03)
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.33, 1.4, 0.05), (0.3, 1.62, 0.12), seed=5.0), 0.04)
    d = smin(d, hand(P, (0.3, 1.62, 0.12), (0.3, 1.66, 0.17), closed=False, raised=True), 0.01)
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.28, 1.25, 0.05), (-0.29, 1.12, 0.17), seed=6.0), 0.04)
    d = smin(d, hand(P, (-0.29, 1.12, 0.17), (-0.32, 1.13, 0.2)), 0.012)
    d = np.minimum(d, capsule(P, v3(-0.33, 0.06, 0.2), v3(-0.33, 2.3, 0.2), 0.022))       # hampe de la croix
    d = np.minimum(d, box(P, v3(-0.33, 2.02, 0.2), v3(0.22, 0.022, 0.022), rr=0.006))
    return d


def apostle_book(P):
    d = common(P, 4.0, "long", "curly")
    d = smin(d, mantle(P, 4.0), 0.03)
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.27, 1.25, 0.08), (0.08, 1.38, 0.17), seed=7.0), 0.04)
    d = smin(d, hand(P, (0.08, 1.38, 0.17), (0.04, 1.4, 0.18), closed=False), 0.012)
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.26, 1.22, 0.04), (-0.18, 1.12, 0.2), seed=8.0), 0.04)
    d = smin(d, hand(P, (-0.18, 1.12, 0.2), (-0.14, 1.12, 0.25)), 0.012)
    d = smin(d, book(P, (-0.12, 1.16, 0.26), rot(-0.6, 0.2, 0.0)), 0.01)
    return d


def apostle_staff(P):
    d = common(P, 5.0, "short", "bald", {"sway": -0.03})
    d = smin(d, mantle(P, 5.0, left_cascade=True), 0.03)
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.32, 1.3, 0.03), (0.3, 1.38, 0.17), seed=9.0), 0.04)
    d = smin(d, hand(P, (0.3, 1.38, 0.17), (0.31, 1.4, 0.22)), 0.012)
    d = np.minimum(d, capsule(P, v3(0.32, 0.06, 0.22), v3(0.32, 2.05, 0.22), 0.02))       # bâton de pèlerin
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.27, 1.2, 0.0), (-0.26, 1.0, 0.12), seed=10.0), 0.04)
    d = smin(d, hand(P, (-0.26, 1.0, 0.12), (-0.25, 0.98, 0.17)), 0.012)
    return d


def angel(P):
    d = robe(P, seed=6.0, fold_amp=0.08, belt=1.17)
    d = smin(d, upper_body(P, -0.02), 0.06)
    d = smin(d, clothing_top(P, 6.0), 0.04)
    d = smin(d, ellipsoid(P, v3(0.1, 0.58, 0.12), v3(0.085, 0.12, 0.075)), 0.07)
    d = smin(d, head(P, (0.0, 1.845, 0.02), "none", "long", 6.0), 0.025)
    d = smin(d, feet(P), 0.015)
    d = np.minimum(d, plinth(P))
    # rengaine l'épée : main droite sur la poignée, main gauche tient le fourreau
    d = smin(d, arm(P, (0.2, 1.52, -0.01), (0.3, 1.32, 0.12), (0.12, 1.42, 0.26), 0.065, 11.0), 0.04)
    d = smin(d, hand(P, (0.12, 1.42, 0.26), (0.1, 1.45, 0.3)), 0.012)
    d = smin(d, arm(P, (-0.2, 1.55, -0.01), (-0.26, 1.25, 0.07), (-0.12, 1.18, 0.22), 0.065, 12.0), 0.04)
    d = smin(d, hand(P, (-0.12, 1.18, 0.22), (-0.08, 1.2, 0.26)), 0.012)
    d = np.minimum(d, capsule(P, v3(0.1, 1.46, 0.3), v3(-0.14, 0.95, 0.24), 0.02, 0.016))     # épée au fourreau
    d = np.minimum(d, box(P, v3(0.1, 1.42, 0.29), v3(0.1, 0.014, 0.02), R=rot(0, 0, -1.1), rr=0.005))
    for side in (1.0, -1.0):
        d = smin(d, wing(P, (0.12 * side, 1.5, -0.12), side, 6.0 + side), 0.05)
    return d


STATUES = {
    "peter": (st_peter, (-0.5, 0.55, -0.07, 2.0, -0.42, 0.45)),
    "paul": (st_paul, (-0.5, 0.55, -0.07, 2.0, -0.42, 0.45)),
    "christ": (christ, (-0.6, 0.55, -0.07, 2.36, -0.42, 0.45)),
    "apostle_book": (apostle_book, (-0.5, 0.55, -0.07, 2.0, -0.42, 0.45)),
    "apostle_staff": (apostle_staff, (-0.5, 0.55, -0.07, 2.1, -0.42, 0.45)),
    "angel": (angel, (-1.0, 1.0, -0.07, 2.25, -0.5, 0.45)),
}


# ------------------------------------------------------------------ maillage

def sample(fn, bounds, vox):
    x0, x1, y0, y1, z0, z1 = bounds
    xs = np.arange(x0, x1, vox, dtype=np.float32)
    ys = np.arange(y0, y1, vox, dtype=np.float32)
    zs = np.arange(z0, z1, vox, dtype=np.float32)
    field = np.empty((len(xs), len(ys), len(zs)), dtype=np.float32)
    step = 24
    for j in range(0, len(ys), step):
        yy = ys[j:j + step]
        X, Y, Z = np.meshgrid(xs, yy, zs, indexing="ij")
        field[:, j:j + step, :] = fn((X, Y, Z))
    return field, (x0, y0, z0)


def taubin(V, F, iters=6, lam=0.5, mu=-0.53):
    n = len(V)
    I = np.concatenate([F[:, 0], F[:, 1], F[:, 2], F[:, 1], F[:, 2], F[:, 0]])
    J = np.concatenate([F[:, 1], F[:, 2], F[:, 0], F[:, 0], F[:, 1], F[:, 2]])
    A = sp.coo_matrix((np.ones(len(I), dtype=np.float32), (I, J)), shape=(n, n)).tocsr()
    A.data[:] = 1.0
    deg = np.asarray(A.sum(axis=1)).ravel()
    deg[deg == 0] = 1
    for _ in range(iters):
        for f in (lam, mu):
            avg = (A @ V) / deg[:, None]
            V = V + f * (avg - V)
    return V


def signed_volume(V, F):
    return float(np.einsum("ij,ij->i", V[F[:, 0]], np.cross(V[F[:, 1]], V[F[:, 2]])).sum() / 6.0)


def orient(V, F):
    """Oriente les faces vers l'extérieur : le volume signé (sens trigonométrique) doit être positif."""
    F = np.asarray(F, dtype=np.int64)
    if signed_volume(np.asarray(V, dtype=np.float64), F) < 0.0:
        F = F[:, ::-1].copy()
    return F


def normals(V, F):
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    N = np.zeros_like(V)
    for k in range(3):
        np.add.at(N, F[:, k], fn)
    ln = np.linalg.norm(N, axis=1)
    ln[ln == 0] = 1
    return N / ln[:, None]


def write_obj(path, V, F):
    N = normals(V, F)
    with open(path, "w") as f:
        f.write("# Roma 1626 - statue sculptée par champ de distance\n")
        f.write("".join("v %.4f %.4f %.4f\n" % tuple(v) for v in V))
        f.write("".join("vn %.3f %.3f %.3f\n" % tuple(n) for n in N))
        f.write("".join("f %d//%d %d//%d %d//%d\n" % (a + 1, a + 1, b + 1, b + 1, c + 1, c + 1) for a, b, c in F))


def build(name, out_dir, hd=120000, ld=9000):
    fn, bounds = STATUES[name]
    t0 = time.time()
    field, org = sample(fn, bounds, VOX)
    V, F, _, _ = measure.marching_cubes(field, 0.0, spacing=(VOX, VOX, VOX))
    V = V + np.array(org, dtype=np.float32)
    F = orient(V, F)                          # faces tournées vers l'extérieur (volume signé positif)
    V = taubin(V.astype(np.float64), F, 3).astype(np.float32)
    raw = len(F)
    for tag, target in (("hd", hd), ("ld", ld)):
        s = pyfqmr.Simplify()
        s.setMesh(V, F)
        s.simplify_mesh(target_count=target, aggressiveness=7, preserve_border=True, verbose=False)
        v2, f2, _ = s.getMesh()
        f2 = orient(v2.astype(np.float64), f2.astype(np.int64))
        write_obj("%s/%s_%s.obj" % (out_dir, name, tag), v2.astype(np.float32), f2.astype(np.int64))
    print("%-14s grille %s  brut %d triangles -> %d / %d  (%.1f s)" % (name, field.shape, raw, hd, ld, time.time() - t0))


if __name__ == "__main__":
    out = sys.argv[1]
    names = sys.argv[2:] or list(STATUES.keys())
    for n in names:
        build(n, out)

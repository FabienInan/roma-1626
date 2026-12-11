"""Statues de l'intérieur de Saint-Pierre (1626), même méthode que sculpt.py (champ de distance → maillage).

  peter_bronze  : saint Pierre assis (bronze attribué à Arnolfo di Cambio), bénissant, les clés contre la poitrine
  pope_paul3    : Paul III assis en chape, tête nue, longue barbe, bénissant (tombeau de Guglielmo della Porta)
  pope_innocent : Innocent VIII assis en chape, tiare, bénissant, la pointe de la Sainte Lance dans la main gauche
  pope_gisant   : pape couché sur le dos (registre supérieur du tombeau d'Innocent VIII), tiare, mains croisées
  virtue        : allégorie féminine drapée, à demi couchée, accoudée (vertus du tombeau de Paul III) ; tête vers +x
  pieta         : la Vierge assise tenant le Christ mort en travers de ses genoux (Michel-Ange)

Toutes les figures regardent vers +z. Ce sont des figures stylisées, sculptées d'après la composition des œuvres
(pose, attributs, drapés), pas des copies.
Les figures assises : pieds à y = 0, siège à y ≈ 0,5, sommet de la tête vers y = 1,55 (taille réelle).
Usage : python3 sculpt_interior.py <dossier de sortie> [noms...]
"""
import sys
import numpy as np
import sculpt as S
from sculpt import v3, ellipsoid, sphere, capsule, chain, box, torus, smin, smax, noise

DROP = 0.4          # le buste d'une figure assise est 0,4 m plus bas que celui d'une figure debout
HEAD_SEATED = (0.012, 1.845 - DROP, 0.018)


def shift(P, dy):
    return (P[0], P[1] + dy, P[2])


def frame(fwd, up):
    """Repère orthonormé (ex, ey, ez) : ez = fwd, ey ≈ up."""
    ez = np.asarray(fwd, dtype=np.float64)
    ez = ez / np.linalg.norm(ez)
    ey = np.asarray(up, dtype=np.float64)
    ey = ey - ez * ey.dot(ez)
    ey = ey / np.linalg.norm(ey)
    ex = np.cross(ey, ez)
    return ex.astype(np.float32), ey.astype(np.float32), ez.astype(np.float32)


def local(P, c, fr):
    ex, ey, ez = fr
    x, y, z = P[0] - c[0], P[1] - c[1], P[2] - c[2]
    return (x * ex[0] + y * ex[1] + z * ex[2], x * ey[0] + y * ey[1] + z * ey[2], x * ez[0] + y * ez[1] + z * ez[2])


def head_at(P, c, fwd, up, beard, hair, seed):
    """Tête de sculpt.head, centrée en c, le visage tourné vers fwd et le sommet vers up."""
    return S.head(local(P, c, frame(fwd, up)), (0.0, 0.0, 0.0), beard, hair, seed)


def slab(P, x_half, y0, y1, z_front, z_back):
    """Pan d'étoffe vertical : demi-largeur et face avant variables avec la hauteur (fonctions de Y)."""
    X, Y, Z = P
    return np.maximum.reduce([np.abs(X) - x_half, Z - z_front, z_back - Z, y0 - Y, Y - y1])


# ------------------------------------------------------------------ figure assise

def seated_base(P, seed, wide=1.0, seat=True):
    """Siège, bassin, cuisses et jambes ; robe posée sur les genoux et tombant en plis jusqu'au sol, pieds dégagés."""
    X, Y, Z = P
    d = ellipsoid(P, v3(0.0, 0.6, -0.06), v3(0.2 * wide, 0.14, 0.18))
    for sx in (-1.0, 1.0):
        d = smin(d, capsule(P, v3(0.11 * sx, 0.58, -0.02), v3(0.15 * sx * wide, 0.6, 0.42), 0.105, 0.088), 0.06)
        d = smin(d, capsule(P, v3(0.15 * sx * wide, 0.58, 0.43), v3(0.16 * sx * wide, 0.1, 0.47), 0.068, 0.052), 0.05)
    # étoffe posée sur les genoux : légère dépression entre eux
    lap = box(P, v3(0.0, 0.62, 0.2), v3(0.25 * wide, 0.07, 0.25), rr=0.06)
    lap = lap + 0.03 * np.clip(1.0 - (X / (0.2 * wide)) ** 2, 0.0, 1.0) * np.clip((Y - 0.6) * 10.0, 0.0, 1.0)
    d = smin(d, lap, 0.05)
    # chute devant les jambes, qui s'évase vers le sol, plis verticaux profonds
    h = np.clip(0.64 - Y, 0.0, 0.64)
    wob = 2.0 * noise(P, 4.0, seed)
    fold = 0.022 * np.sin(X * 30.0 / wide + wob) * np.clip(h * 4.0, 0.0, 1.0)
    fall = slab(P, (0.25 + h * 0.12) * wide, 0.07 + 0.02 * np.sin(X * 11.0 + seed), 0.64,
                0.52 + h * 0.1 + fold, 0.33)
    d = smin(d, fall - 0.01, 0.05)
    # chutes latérales jusqu'au siège
    for sx in (-1.0, 1.0):
        side = box(P, v3(0.26 * sx * wide, 0.34, 0.14), v3(0.04, 0.3, 0.3), rr=0.03)
        side = side - 0.014 * np.sin(Z * 32.0 + wob)
        d = smin(d, side, 0.05)
    d = smax(d, -Y + 0.005, 0.005)
    # pieds dégagés sous l'ourlet
    for sx in (-1.0, 1.0):
        f = ellipsoid(P, v3(0.16 * sx * wide, 0.035, 0.6), v3(0.048, 0.034, 0.085))
        d = np.minimum(d, f)
    if seat:
        d = np.minimum(d, box(P, v3(0.0, 0.24, -0.1), v3(0.3 * wide, 0.24, 0.26), rr=0.02))
    return d


def seated_torso(P, seed, beard, hair, head_fwd=(0.0, -0.08, 1.0), head_up=(0.0, 1.0, 0.0)):
    Q = shift(P, DROP)
    d = S.upper_body(Q)
    d = smin(d, S.clothing_top(Q, seed), 0.04)
    d = smin(d, ellipsoid(P, v3(0.0, 0.76, -0.01), v3(0.21, 0.2, 0.16)), 0.07)        # taille sous la robe
    d = smin(d, head_at(P, v3(*HEAD_SEATED), head_fwd, head_up, beard, hair, seed), 0.025)
    return d


def cope(P, seed):
    """Chape : demi-cercle d'étoffe qui épouse les épaules, s'évase sur les coudes et tombe jusqu'au siège,
    ouverte devant (orfrois sur les bords), fermée sur la poitrine par un fermail."""
    X, Y, Z = P
    zc = -0.03
    Zs = (Z - zc) / 0.78
    r = np.sqrt(X * X + Zs * Zs)
    ys = [0.42, 0.62, 0.85, 1.0, 1.1, 1.2, 1.3]
    R = np.interp(Y, ys, [0.37, 0.36, 0.34, 0.3, 0.26, 0.17, 0.08]).astype(np.float32)
    ang = np.arctan2(X, Zs)
    depth = np.clip((1.12 - Y) * 3.0, 0.0, 1.0)
    R = R + 0.016 * np.sin(ang * 11.0 + 1.5 * noise(P, 3.0, seed)) * depth
    d = (r - R) * 0.78
    d = np.maximum(d, -(d + 0.035))                                          # coque de 3,5 cm
    opening = np.interp(Y, [0.4, 0.62, 0.85, 1.0, 1.08, 1.32], [0.3, 0.27, 0.17, 0.085, 0.07, 0.05]).astype(np.float32)
    front = np.maximum(-(Z - 0.0), np.abs(X) - opening)
    d = np.maximum(d, -front)
    orphrey = np.maximum(np.abs(np.abs(X) - opening) - 0.035, -(Z - 0.0))
    orphrey = np.maximum(orphrey, np.abs(r - R) * 0.78 - 0.03)
    d = smin(d, orphrey - 0.006, 0.01)
    d = smax(d, Y - 1.32, 0.02)
    d = smax(d, 0.42 - Y, 0.02)
    d = smin(d, ellipsoid(P, v3(0.0, 1.02, 0.155), v3(0.075, 0.075, 0.03)), 0.01)     # fermail
    return d


def tiara(P, hc, axis=(0.0, 1.0, 0.0), fwd=(0.0, 0.0, 1.0)):
    """Tiare à trois couronnes, posée sur la tête de centre hc, d'axe `axis`."""
    Q = local(P, hc, frame(fwd, axis))
    d = ellipsoid(Q, v3(0.0, 0.16, -0.01), v3(0.09, 0.17, 0.095))
    d = smax(d, 0.03 - Q[1], 0.01)
    for k, y in enumerate((0.07, 0.15, 0.23)):
        d = smin(d, torus(Q, v3(0.0, y, -0.01), 0.092 - 0.012 * k, 0.014, S.rot(np.pi * 0.5, 0, 0)), 0.006)
    d = smin(d, sphere(Q, v3(0.0, 0.34, -0.01), 0.025), 0.01)
    return d


def bless(P, seed, side=1.0):
    sh = (0.2 * side, 1.1, -0.01)
    el = (0.31 * side, 0.82, 0.08)
    wr = (0.26 * side, 1.02, 0.24)
    d = S.arm(P, sh, el, wr, seed=seed)
    return smin(d, S.hand(P, wr, (wr[0], wr[1] + 0.04, wr[2] + 0.04), closed=False, raised=True), 0.01)


# ------------------------------------------------------------------ statues

def peter_bronze(P):
    d = seated_base(P, 11.0, 0.95)
    d = smin(d, seated_torso(P, 11.0, "short", "curly"), 0.05)
    # pallium : rouleau de l'épaule gauche à la hanche droite, pan sur les genoux
    roll = chain(P, [(-0.2, 1.17, 0.03), (-0.08, 1.0, 0.15), (0.08, 0.82, 0.17), (0.22, 0.66, 0.14), (0.26, 0.6, -0.04)], 0.075, 0.085, 0.035)
    roll = roll - 0.012 * np.sin(P[1] * 70.0 + P[0] * 40.0)
    d = smin(d, roll, 0.03)
    d = smin(d, box(P, v3(0.0, 0.84, -0.15), v3(0.22, 0.34, 0.035), rr=0.03) - 0.015 * np.sin(P[0] * 34.0), 0.04)
    d = smin(d, bless(P, 12.0), 0.04)
    # main gauche contre la poitrine, tenant les clés
    d = smin(d, S.arm(P, (-0.2, 1.12, -0.01), (-0.28, 0.84, 0.06), (-0.11, 0.93, 0.21), seed=13.0), 0.04)
    d = smin(d, S.hand(P, (-0.11, 0.93, 0.21), (-0.07, 0.95, 0.25)), 0.012)
    d = np.minimum(d, smin(S.key(P, (-0.07, 1.12, 0.25), 0.32, 1.0), S.key(P, (-0.11, 1.1, 0.24), 0.3, -1.0), 0.004))
    return d


def _pope(P, seed, beard, hair, crowned, left):
    d = seated_base(P, seed, 1.08)
    d = smin(d, seated_torso(P, seed, beard, hair), 0.05)
    d = smin(d, cope(P, seed), 0.015)
    d = smin(d, bless(P, seed + 1.0), 0.035)
    if left == "lance":
        d = smin(d, S.arm(P, (-0.2, 1.12, -0.01), (-0.32, 0.84, 0.07), (-0.25, 0.73, 0.27), seed=seed + 2.0), 0.035)
        d = smin(d, S.hand(P, (-0.25, 0.73, 0.27), (-0.23, 0.76, 0.31)), 0.012)
        d = np.minimum(d, ellipsoid(P, v3(-0.23, 0.88, 0.31), v3(0.028, 0.13, 0.009)))
    else:
        d = smin(d, S.arm(P, (-0.2, 1.12, -0.01), (-0.33, 0.84, 0.07), (-0.28, 0.68, 0.3), seed=seed + 2.0), 0.035)
        d = smin(d, S.hand(P, (-0.28, 0.68, 0.3), (-0.27, 0.66, 0.35), closed=False), 0.012)
    if crowned:
        d = smin(d, tiara(P, v3(*HEAD_SEATED)), 0.01)
    return d


def pope_paul3(P):
    return _pope(P, 21.0, "long", "bald", False, "rest")


def pope_innocent(P):
    return _pope(P, 31.0, "none", "curly", True, "lance")


def pope_gisant(P):
    """Couché sur le dos sur un lit d'apparat, tête vers +x sur un coussin, visage vers le haut, mains croisées."""
    X, Y, Z = P
    d = None
    # jambes sous l'aube, pieds dressés
    for sz in (-1.0, 1.0):
        leg = capsule(P, v3(0.98, 0.15, 0.1 * sz), v3(0.14, 0.1, 0.085 * sz), 0.095, 0.058)
        d = leg if d is None else smin(d, leg, 0.06)
        d = smin(d, ellipsoid(P, v3(0.065, 0.16, 0.09 * sz), v3(0.045, 0.085, 0.048)), 0.03)
    # drapé du vêtement entre et sur les jambes, plis en long qui tombent sur les côtés
    gown = box(P, v3(0.6, 0.12, 0.0), v3(0.52, 0.07, 0.19), rr=0.07)
    gown = gown - 0.012 * np.sin(Z * 36.0 + noise(P, 3.0, 41.0) * 2.0)
    d = smin(d, gown, 0.05)
    # buste et bras
    d = smin(d, ellipsoid(P, v3(1.0, 0.14, 0.0), v3(0.22, 0.12, 0.2)), 0.06)
    d = smin(d, ellipsoid(P, v3(1.3, 0.15, 0.0), v3(0.24, 0.13, 0.22)), 0.06)
    for sz in (-1.0, 1.0):
        d = smin(d, sphere(P, v3(1.48, 0.15, 0.2 * sz), 0.075), 0.05)
        d = smin(d, S.arm(P, (1.46, 0.17, 0.21 * sz), (1.18, 0.21, 0.22 * sz), (1.0, 0.27, -0.05 * sz), seed=42.0 + sz), 0.03)
        d = smin(d, sphere(P, v3(0.96, 0.28, -0.07 * sz), 0.04), 0.02)
    d = smin(d, capsule(P, v3(1.5, 0.15, 0.0), v3(1.6, 0.16, 0.0), 0.05), 0.03)          # cou
    # chape étalée sous le corps, qui retombe sur les bords du lit
    mantle = box(P, v3(0.9, 0.05, 0.0), v3(0.86, 0.04, 0.3), rr=0.03) - 0.01 * np.sin(X * 22.0)
    d = smin(d, mantle, 0.03)
    hc = v3(1.7, 0.2, 0.0)
    d = smin(d, head_at(P, hc, (0.0, 1.0, 0.0), (1.0, 0.0, 0.0), "none", "curly", 43.0), 0.02)
    d = smin(d, tiara(P, hc, axis=(1.0, 0.0, 0.0), fwd=(0.0, 1.0, 0.0)), 0.01)
    d = np.minimum(d, box(P, v3(1.75, 0.06, 0.0), v3(0.2, 0.06, 0.24), rr=0.05))          # coussin
    d = smax(d, -Y, 0.005)
    return d


def virtue(P):
    """Femme drapée à demi couchée : accoudée sur le bras gauche (côté +x, vers la tête), une jambe repliée."""
    X, Y, Z = P
    d = ellipsoid(P, v3(-0.08, 0.2, -0.02), v3(0.22, 0.17, 0.19))                       # bassin
    d = smin(d, capsule(P, v3(-0.02, 0.26, -0.02), v3(0.3, 0.55, -0.02), 0.16, 0.15), 0.08)   # torse incliné
    d = smin(d, ellipsoid(P, v3(0.26, 0.55, 0.04), v3(0.16, 0.11, 0.13)), 0.05)          # poitrine
    for sz in (-1.0, 1.0):
        d = smin(d, sphere(P, v3(0.34, 0.62, 0.16 * sz), 0.07), 0.05)                  # épaules
    d = smin(d, capsule(P, v3(0.36, 0.64, 0.0), v3(0.43, 0.75, 0.02), 0.046), 0.03)     # cou
    # jambe posée (derrière) et jambe repliée (devant)
    d = smin(d, chain(P, [(-0.12, 0.18, -0.08), (-0.56, 0.13, -0.06), (-0.98, 0.08, -0.03)], 0.1, 0.055), 0.05)
    d = smin(d, chain(P, [(-0.12, 0.22, 0.08), (-0.46, 0.44, 0.14), (-0.78, 0.1, 0.16)], 0.1, 0.055), 0.05)
    # robe : étoffe qui enveloppe les jambes, plis en long, chute devant
    gown = smin(chain(P, [(-0.1, 0.22, 0.0), (-0.55, 0.22, 0.05), (-0.95, 0.12, 0.05)], 0.2, 0.1), d + 0.035, 0.08)
    gown = gown - 0.016 * np.sin(Z * 30.0 + Y * 14.0 + 2.0 * noise(P, 4.0, 51.0))
    d = smin(d, gown, 0.04)
    d = smin(d, box(P, v3(-0.4, 0.05, 0.1), v3(0.55, 0.05, 0.28), rr=0.04) - 0.012 * np.sin(X * 26.0), 0.04)
    # bras gauche accoudé (coude sur la plinthe), bras droit posé sur la jambe repliée
    d = smin(d, S.arm(P, (0.35, 0.6, -0.15), (0.52, 0.14, -0.1), (0.66, 0.13, 0.16), 0.062, 52.0), 0.04)
    d = smin(d, S.hand(P, (0.66, 0.13, 0.16), (0.7, 0.12, 0.21), closed=False), 0.012)
    d = smin(d, S.arm(P, (0.33, 0.6, 0.17), (0.12, 0.44, 0.27), (-0.18, 0.44, 0.24), 0.062, 53.0), 0.04)
    d = smin(d, S.hand(P, (-0.18, 0.44, 0.24), (-0.23, 0.46, 0.26), closed=False), 0.012)
    d = smin(d, head_at(P, v3(0.47, 0.84, 0.03), (0.12, -0.12, 1.0), (-0.3, 1.0, 0.0), "none", "long", 54.0), 0.025)
    for sz in (-1.0, 1.0):
        d = np.minimum(d, ellipsoid(P, v3(-1.02, 0.07, -0.03 + 0.19 * (sz > 0)), v3(0.08, 0.04, 0.045)))
    d = smax(d, -Y, 0.005)
    return d


def pieta(P):
    X, Y, Z = P
    # la Vierge : buste droit, tête inclinée vers le Christ, voile ; grand manteau en pyramide sur les genoux
    HF, HU = (-0.25, -0.35, 0.9), (-0.2, 0.92, 0.33)
    d = seated_torso(P, 61.0, "none", "long", head_fwd=HF, head_up=HU)
    # manteau : cône de plis rayonnants, poussé vers l'avant, qui s'étale au sol
    h = np.clip(0.72 - Y, 0.0, 0.72)
    cx = 0.0
    cz = 0.04 + h * 0.12
    rx = 0.34 + h * 0.62
    rz = 0.3 + h * 0.32
    dx, dz = X - cx, Z - cz
    ang = np.arctan2(dz, dx)
    rn = np.sqrt((dx / rx) ** 2 + (dz / rz) ** 2)
    wob = 1.6 * noise(P, 3.0, 61.0)
    s1 = np.sin(7.0 * ang + wob + 3.0 * Y)
    fold = (0.05 + 0.08 * h) * s1 * np.abs(s1) + 0.03 * np.sin(13.0 * ang + 1.3 + wob)
    skirt = (rn - (1.0 + fold)) * np.minimum(rx, rz) * 0.8
    skirt = smax(skirt, Y - 0.72, 0.06)
    skirt = smax(skirt, 0.03 + 0.02 * np.sin(5.0 * ang) - Y, 0.01)
    d = smin(d, skirt, 0.08)
    d = smin(d, box(P, v3(0.0, 0.66, 0.14), v3(0.36, 0.08, 0.3), rr=0.08), 0.06)      # genoux sous le manteau
    hm = v3(*HEAD_SEATED)
    fr = frame(HF, HU)
    Q = local(P, hm, fr)
    veil = ellipsoid(Q, v3(0.0, 0.02, -0.02), v3(0.12, 0.135, 0.13))
    veil = np.maximum(veil, -(veil + 0.018))
    veil = np.maximum(veil, -np.maximum(0.03 - Q[2], Q[1] - 0.06))            # ouverture du visage
    d = smin(d, veil, 0.01)
    for sx in (-1.0, 1.0):
        d = smin(d, chain(P, [(0.17 * sx, 1.12, -0.07), (0.25 * sx, 0.95, -0.06), (0.3 * sx, 0.78, -0.04)], 0.05, 0.06), 0.03)
    # bras droit sous l'aisselle du Christ, main gauche ouverte
    d = smin(d, S.arm(P, (-0.2, 1.12, -0.01), (-0.33, 0.9, 0.05), (-0.33, 0.83, 0.2), seed=63.0), 0.04)
    d = smin(d, S.arm(P, (0.2, 1.12, -0.01), (0.34, 0.88, 0.1), (0.42, 0.8, 0.3), seed=62.0), 0.04)
    d = smin(d, S.hand(P, (0.42, 0.8, 0.3), (0.46, 0.84, 0.35), closed=False), 0.01)
    # le Christ en travers des genoux : tête renversée à gauche, jambes pendantes à droite
    c = capsule(P, v3(-0.3, 0.86, 0.22), v3(0.1, 0.77, 0.3), 0.115, 0.1)               # buste
    c = smin(c, ellipsoid(P, v3(-0.12, 0.85, 0.27), v3(0.16, 0.09, 0.1)), 0.04)          # poitrine
    c = smin(c, capsule(P, v3(-0.34, 0.86, 0.22), v3(-0.42, 0.85, 0.22), 0.045), 0.03)  # cou
    c = smin(c, head_at(P, v3(-0.5, 0.86, 0.22), (-0.15, 0.7, 0.7), (-1.0, -0.2, 0.0), "short", "curly", 64.0), 0.02)
    c = smin(c, capsule(P, v3(0.08, 0.76, 0.26), v3(0.36, 0.72, 0.42), 0.085, 0.068), 0.03)   # cuisses
    c = smin(c, capsule(P, v3(0.06, 0.76, 0.34), v3(0.34, 0.7, 0.5), 0.08, 0.065), 0.03)
    c = smin(c, capsule(P, v3(0.36, 0.7, 0.42), v3(0.46, 0.22, 0.47), 0.058, 0.042), 0.03)    # jambes
    c = smin(c, capsule(P, v3(0.34, 0.68, 0.5), v3(0.42, 0.24, 0.6), 0.055, 0.042), 0.03)
    for zf in (0.47, 0.6):
        c = smin(c, ellipsoid(P, v3(0.48, 0.17, zf + 0.04), v3(0.04, 0.07, 0.05)), 0.02)
    c = smin(c, capsule(P, v3(-0.22, 0.86, 0.33), v3(-0.18, 0.62, 0.42), 0.05, 0.04), 0.03)   # bras droit pendant
    c = smin(c, capsule(P, v3(-0.18, 0.62, 0.42), v3(-0.14, 0.4, 0.46), 0.04, 0.032), 0.02)
    c = smin(c, capsule(P, v3(-0.18, 0.84, 0.13), v3(0.08, 0.8, 0.12), 0.045, 0.035), 0.03)  # bras gauche sur le ventre
    c = smin(c, ellipsoid(P, v3(0.06, 0.77, 0.3), v3(0.12, 0.07, 0.13)), 0.03)          # périzonium
    d = smin(d, c, 0.02)
    for sx in (-0.18, 0.08):
        d = np.minimum(d, ellipsoid(P, v3(sx, 0.04, 0.72), v3(0.05, 0.035, 0.08)))
    d = smax(d, -Y, 0.005)
    return d


STATUES = {
    "peter_bronze": (peter_bronze, (-0.55, 0.55, -0.05, 1.62, -0.42, 0.75)),
    "pope_paul3": (pope_paul3, (-0.6, 0.6, -0.05, 1.68, -0.45, 0.75)),
    "pope_innocent": (pope_innocent, (-0.6, 0.6, -0.05, 1.85, -0.45, 0.75)),
    "pope_gisant": (pope_gisant, (-0.05, 2.0, -0.02, 0.62, -0.38, 0.38)),
    "virtue": (virtue, (-1.15, 0.82, -0.02, 1.0, -0.35, 0.5)),
    "pieta": (pieta, (-0.85, 0.85, -0.02, 1.62, -0.48, 0.8)),
}

if __name__ == "__main__":
    import os
    if os.environ.get("PREVIEW"):
        S.VOX = 0.009
    S.STATUES.update(STATUES)
    out = sys.argv[1]
    for n in (sys.argv[2:] or list(STATUES.keys())):
        S.build(n, out, hd=100000, ld=8000)

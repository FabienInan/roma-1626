"""Prépare les textures ambientCG (CC0, https://ambientcg.com) pour le jeu.

Pour chaque matériau, deux fichiers dans res://textures/ :
  <nom>_c.webp : RGB = couleur × occlusion ambiante (mélangée à 70 %), A = hauteur (déplacement), sans perte pour l'alpha ;
  <nom>_n.jpg  : R,G = normale OpenGL (x, y), B = rugosité  (z de la normale se reconstruit dans le shader).
Deux lectures de texture par matériau au lieu de cinq, et un fichier léger.

Usage : python3 prep.py <dossier des archives extraites> <dossier de sortie>
"""
import os, sys
import numpy as np
from PIL import Image

# nom : (taille max du grand côté, mélange de l'occlusion)
SETS = {
    "PavingStones153": (2048, 0.7), "PavingStones151": (2048, 0.7), "Ground103": (2048, 0.5), "Ground108": (1024, 0.6),
    "Bricks094": (1024, 0.7), "Bricks076A": (1024, 0.7), "Rocks025": (1024, 0.7), "Plaster001": (1024, 0.0),
    "PaintedPlaster007": (1024, 0.5), "PaintedPlaster008": (1024, 0.5), "RoofingTiles014B": (1024, 0.7),
    "RoofingTiles011C": (1024, 0.7), "Travertine009": (1024, 0.3), "Tiles143": (1024, 0.0),
    "Planks023A": (1024, 0.6), "WoodSiding011": (1024, 0.0),
}


def load(src, name, kind, size, mode):
    p = os.path.join(src, name, f"{name}_2K-JPG_{kind}.jpg")
    if not os.path.exists(p):
        return None
    im = Image.open(p).convert(mode)
    w, h = im.size
    k = size / max(w, h)
    if k < 1.0:
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    return im


def main(src, out):
    os.makedirs(out, exist_ok=True)
    for name, (size, ao_mix) in SETS.items():
        col = load(src, name, "Color", size, "RGB")
        nrm = load(src, name, "NormalGL", size, "RGB")
        rough = load(src, name, "Roughness", size, "L")
        disp = load(src, name, "Displacement", size, "L")
        ao = load(src, name, "AmbientOcclusion", size, "L")
        c = np.asarray(col, dtype=np.float32) / 255.0
        if ao is not None and ao_mix > 0.0:
            a = np.asarray(ao.resize(col.size, Image.LANCZOS), dtype=np.float32)[..., None] / 255.0
            c = c * (1.0 - ao_mix + ao_mix * a)
        h = np.asarray(disp.resize(col.size, Image.LANCZOS), dtype=np.float32) / 255.0 if disp is not None else np.full(c.shape[:2], 0.5, np.float32)
        rgba = np.dstack([np.clip(c, 0, 1), h]) * 255.0
        Image.fromarray(rgba.astype(np.uint8), "RGBA").save(os.path.join(out, f"{name}_c.webp"), "WEBP", quality=88, alpha_quality=100, method=4)
        n = np.asarray(nrm.resize(col.size, Image.LANCZOS), dtype=np.float32)
        r = np.asarray(rough.resize(col.size, Image.LANCZOS), dtype=np.float32) if rough is not None else np.full(c.shape[:2], 200, np.float32)
        packed = np.dstack([n[..., 0], n[..., 1], r])
        Image.fromarray(np.clip(packed, 0, 255).astype(np.uint8), "RGB").save(os.path.join(out, f"{name}_n.jpg"), quality=90, subsampling=0)
        print("%-18s %dx%d" % (name, col.size[0], col.size[1]))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

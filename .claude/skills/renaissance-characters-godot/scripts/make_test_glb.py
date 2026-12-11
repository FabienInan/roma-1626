#!/usr/bin/env python3
"""Écrit un petit GLB skinné et animé (2 os) pour tester la chaîne Godot sans AssetFurnace.

Exemples : make_test_glb.py a.glb --clips=Mixamo_Idle | make_test_glb.py b.glb --static
"""
import json
import struct
import sys
from pathlib import Path


def build_glb(static=False, clips=("Armature|idle|baselayer", "Armature|walking_man|baselayer"), spine_rot=0.0):
    pos = [(-.5, 0, 0), (.5, 0, 0), (-.5, 1, 0), (.5, 1, 0), (-.5, 2, 0), (.5, 2, 0)]
    joints = [(0, 0, 0, 0), (0, 0, 0, 0), (0, 1, 0, 0), (0, 1, 0, 0), (1, 0, 0, 0), (1, 0, 0, 0)]
    weights = [(1, 0, 0, 0), (1, 0, 0, 0), (.5, .5, 0, 0), (.5, .5, 0, 0), (1, 0, 0, 0), (1, 0, 0, 0)]
    idx = [0, 1, 3, 0, 3, 2, 2, 3, 5, 2, 5, 4]
    ibm = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1,
           1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, -1, 0, 1]
    times = [0.0, 1.0, 2.0]
    rots = [(0, 0, 0, 1), (0, 0, .2588, .9659), (0, 0, 0, 1)]

    b = bytearray()
    views = []

    def add(data, target=None):
        while len(b) % 4:
            b.append(0)
        views.append({"buffer": 0, "byteOffset": len(b), "byteLength": len(data),
                      **({"target": target} if target else {})})
        b.extend(data)
        return len(views) - 1

    v_pos = add(b"".join(struct.pack("<3f", *p) for p in pos), 34962)
    v_jnt = add(b"".join(struct.pack("<4B", *j) for j in joints), 34962)
    v_wgt = add(b"".join(struct.pack("<4f", *w) for w in weights), 34962)
    v_idx = add(b"".join(struct.pack("<H", i) for i in idx), 34963)
    v_ibm = add(struct.pack("<32f", *ibm))
    v_tim = add(struct.pack("<3f", *times))
    v_rot = add(b"".join(struct.pack("<4f", *r) for r in rots))

    acc = [
        {"bufferView": v_pos, "componentType": 5126, "count": 6, "type": "VEC3",
         "min": [-.5, 0, 0], "max": [.5, 2, 0]},
        {"bufferView": v_jnt, "componentType": 5121, "count": 6, "type": "VEC4"},
        {"bufferView": v_wgt, "componentType": 5126, "count": 6, "type": "VEC4"},
        {"bufferView": v_idx, "componentType": 5123, "count": 12, "type": "SCALAR"},
        {"bufferView": v_ibm, "componentType": 5126, "count": 2, "type": "MAT4"},
        {"bufferView": v_tim, "componentType": 5126, "count": 3, "type": "SCALAR", "min": [0], "max": [2]},
        {"bufferView": v_rot, "componentType": 5126, "count": 3, "type": "VEC4"},
    ]

    def clip(name):
        return {"name": name,
                "samplers": [{"input": 5, "output": 6, "interpolation": "LINEAR"}],
                "channels": [{"sampler": 0, "target": {"node": 2, "path": "rotation"}}]}

    gltf = {
        "asset": {"version": "2.0", "generator": "make_test_glb"},
        "scene": 0, "scenes": [{"nodes": [0, 1]}],
        "nodes": [
            {"name": "Body", "mesh": 0, "skin": 0},
            {"name": "Hips", "children": [2]},
            {"name": "Spine", "translation": [0, 1, 0]},
        ],
        "meshes": [{"name": "BodyMesh", "primitives": [{
            "attributes": {"POSITION": 0, "JOINTS_0": 1, "WEIGHTS_0": 2}, "indices": 3}]}],
        "skins": [{"joints": [1, 2], "inverseBindMatrices": 4, "skeleton": 1}],
        "animations": [clip(n) for n in clips],
        "accessors": acc, "bufferViews": views,
        "buffers": [{"byteLength": len(b)}],
    }
    if spine_rot:  # os « Spine » tourné au repos (simule un autre squelette)
        import math
        gltf["nodes"][2]["rotation"] = [0, 0, math.sin(spine_rot / 2), math.cos(spine_rot / 2)]
    if not clips:
        del gltf["animations"]
    if static:  # même maillage, sans squelette ni animation
        gltf["nodes"] = [{"name": "Body", "mesh": 0}]
        gltf["scenes"] = [{"nodes": [0]}]
        del gltf["skins"]
        gltf.pop("animations", None)
        gltf["meshes"][0]["primitives"][0]["attributes"] = {"POSITION": 0}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    b += b"\0" * (-len(b) % 4)
    total = 12 + 8 + len(js) + 8 + len(b)
    return (struct.pack("<4sII", b"glTF", 2, total)
            + struct.pack("<I4s", len(js), b"JSON") + js
            + struct.pack("<I4s", len(b), b"BIN\0") + bytes(b))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    out = Path(args[0] if args else "test_character.glb")
    names = next((a.split("=", 1)[1].split(",") for a in sys.argv if a.startswith("--clips=")), None)
    rot = next((float(a.split("=", 1)[1]) for a in sys.argv if a.startswith("--spine-rot=")), 0.0)
    kw = {"spine_rot": rot}
    if names is not None:
        kw["clips"] = tuple(n for n in names if n)
    out.write_bytes(build_glb(static="--static" in sys.argv, **kw))
    print(f"écrit : {out} ({out.stat().st_size} octets)")

#!/usr/bin/env python3
"""Suivi et assemblage des personnages Renaissance fabriqués avec AssetFurnace, pour Godot.

AssetFurnace (génération 3D, rigging, animation) est piloté par Claude via son serveur MCP : ce script
ne l'appelle pas. Il fait le travail déterministe autour :

  init     crée roster.yaml et config.yaml d'exemple
  doctor   vérifie le Mac, AssetFurnace, Godot, le projet
  plan     prompts d'image et réglages de chaque personnage (texte ou --json)
  status   avancement de chaque personnage et prochaine action
  record   note ce que Claude vient de produire (asset, mouvement, fichier)
  review   enregistre une revue : approuvée ou refusée (avec consigne pour le prompt)
  queue    personnages en attente de chaque étape (pour traiter par lots d'étapes)
  times    durées réelles par étape et estimation du lot restant
  ingest   copie les GLB dans le projet Godot, importe, assemble la scène avec tous les mouvements

L'état de chaque personnage est dans build/state/<id>.json : on peut s'arrêter et reprendre.
"""
import argparse
import copy
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

try:
    import yaml
except ImportError:
    raise SystemExit("PyYAML manquant. Le plus simple : uv run --with pyyaml python3 <ce script> ... "
                     "ou : python3 -m pip install --user pyyaml")

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from prompts import build_picture_prompt  # noqa: E402

STAGES = ["picture", "model", "rig", "moves", "ingest", "done"]
GATES = ["picture", "model", "rig", "moves"]  # étapes qui se terminent par une revue

NEXT_ACTION = {
    "picture": "créer l'image (prompt de `plan`, étape image seulement), puis revue 'picture'",
    "model": "passer l'image en 3D, puis revue 'model' sur les quatre vues",
    "rig": "rigger le modèle (humanoïde, pas en détail maximal), puis revue 'rig'",
    "moves": "animer : un mouvement à la fois, un fichier par mouvement, puis revue 'moves'",
    "ingest": "forge.py ingest <id> (copie, import et scène Godot)",
    "done": "terminé : ouvrir la scène dans Godot et regarder marche et course",
}

DEFAULT_CONFIG = {
    "output_dir": "build",
    "max_attempts": 3,  # refus de revue tolérés par étape avant d'appeler l'utilisateur
    "assetfurnace": {
        "dir": "~/image-to-3dlab",
        "pixel_match": True,
    },
    # Profil mémoire : auto = choisi d'après la mémoire de la machine (>= 32 Go standard, 16 à 31 Go
    # light, en dessous minimal). Les noms de moteurs sont des repères : Claude les fait correspondre
    # aux choix réellement proposés par l'outil `options`.
    "profile": "auto",
    "profiles": {
        "standard": {"engine": "pixal3d", "image_model": "flux2-klein", "finish_detail": "game",
                     "front_back": False},
        "light": {"engine": "pixal3d", "image_model": "flux2-klein-light", "finish_detail": "game",
                  "front_back": False},
        "minimal": {"engine": "sf3d", "image_model": "flux2-klein-light", "finish_detail": "light",
                    "front_back": False},
    },
    # moteurs de repli, du plus proche au plus léger, si le moteur du profil sature la mémoire
    "fallback_engines": ["sf3d"],
    # label = nom du clip dans Godot (doit contenir idle, walk, run… pour la boucle automatique)
    # search = mots à chercher parmi les 21 mouvements d'AssetFurnace (outil `options`)
    "moves": [
        {"label": "idle", "search": "idle"},
        {"label": "walk", "search": "walk"},
        {"label": "run", "search": "run"},
    ],
    # Réutiliser les mouvements d'un personnage de référence pour les autres (saute l'étape la plus
    # longue du lot). À réserver aux figurants : voir SKILL.md, « Aller plus vite ».
    "reuse_moves_from": None,
    "godot": {"project": None, "bin": "godot", "characters_dir": "characters"},
}


# --------------------------------------------------------------------------- utilitaires
def deep_merge(base, over):
    out = copy.deepcopy(base)
    for k, v in (over or {}).items():
        out[k] = deep_merge(out[k], v) if isinstance(v, dict) and isinstance(out.get(k), dict) else v
    return out


def load_config(path):
    user = {}
    if path and Path(path).exists():
        user = yaml.safe_load(Path(path).read_text(encoding="utf-8")) or {}
    cfg = deep_merge(DEFAULT_CONFIG, user)
    cfg["_resolved_profile"] = resolve_profile(cfg)
    # réglages effectifs : ceux du profil, que la section `assetfurnace` du fichier peut surcharger
    af = dict(cfg["profiles"][cfg["_resolved_profile"]])
    af.update(cfg["assetfurnace"])
    cfg["assetfurnace"] = af
    return cfg


def resolve_profile(cfg):
    name = cfg.get("profile", "auto")
    if name != "auto":
        if name not in cfg["profiles"]:
            raise SystemExit(f"profil inconnu : {name} (choix : {', '.join(cfg['profiles'])} ou auto)")
        return name
    ram = _ram_gb()
    if ram is None or ram >= 32:
        return "standard"
    return "light" if ram >= 16 else "minimal"


def load_roster(path):
    p = Path(path)
    if not p.exists():
        raise SystemExit(f"roster introuvable : {p} (lancez `forge.py init`)")
    data = yaml.safe_load(p.read_text(encoding="utf-8")) or {}
    chars = data.get("characters", data if isinstance(data, list) else [])
    seen = set()
    for c in chars:
        cid = c.get("id", "")
        if not re.fullmatch(r"[a-z0-9_]+", cid):
            raise SystemExit(f"id invalide '{cid}' : minuscules, chiffres et _ uniquement")
        if cid in seen:
            raise SystemExit(f"id en double : {cid}")
        seen.add(cid)
        if not (c.get("outfit_en") or c.get("outfit") or c.get("prompt_override")):
            raise SystemExit(f"{cid} : renseignez outfit_en (ou outfit / prompt_override)")
    return chars


def resolve_path(workdir, value):
    """Chemins relatifs de la config : relatifs au dossier de travail."""
    p = Path(value).expanduser()
    return p if p.is_absolute() else (Path(workdir) / p).resolve()


def atomic_write(path, text):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    tmp.replace(path)


class Ctx:
    def __init__(self, args):
        self.args = args
        self.workdir = Path(args.workdir)
        self.cfg = load_config(args.config)
        self.build = self.workdir / self.cfg["output_dir"]

    def state_path(self, cid):
        return self.build / "state" / f"{cid}.json"

    def load_state(self, entry):
        p = self.state_path(entry["id"])
        if p.exists():
            st = json.loads(p.read_text(encoding="utf-8"))
            st["entry"] = entry  # la fiche du roster fait foi : on peut la corriger entre deux étapes
            return st
        return {"id": entry["id"], "entry": entry, "stage": "picture", "status": "todo", "hints": [],
                "rejects": {}, "asset_id": None, "moves": {}, "reviews": {}, "files": {}, "notes": []}

    def save(self, st):
        atomic_write(self.state_path(st["id"]), json.dumps(st, indent=2, ensure_ascii=False))

    def roster(self):
        return load_roster(self.args.roster)

    def entry_for(self, cid):
        for e in self.roster():
            if e["id"] == cid:
                return e
        raise SystemExit(f"{cid} n'est pas dans {self.args.roster}")


def clock_start(st):
    """Lance le chrono de l'étape courante s'il ne tourne pas déjà."""
    st.setdefault("stage_started", {}).setdefault(st["stage"], time.time())


def clock_stop(st, stage):
    """Ajoute au total de l'étape le temps écoulé depuis son lancement."""
    started = st.setdefault("stage_started", {}).pop(stage, None)
    if started:
        secs = st.setdefault("stage_seconds", {})
        secs[stage] = secs.get(stage, 0) + (time.time() - started)


def fmt_dur(sec):
    if not sec:
        return "-"
    if sec < 90:
        return f"{sec:.0f} s"
    m = sec / 60
    return f"{m:.0f} min" if m < 90 else f"{m / 60:.1f} h"


def note(st, msg):
    st.setdefault("notes", []).append({"t": time.strftime("%Y-%m-%d %H:%M:%S"), "msg": msg})


def remaining_moves(ctx, st):
    return [m["label"] for m in ctx.cfg["moves"] if m["label"] not in st["moves"]]


# --------------------------------------------------------------------------- commandes
def cmd_init(args):
    dest = Path(args.dir)
    dest.mkdir(parents=True, exist_ok=True)
    src = HERE.parent / "assets"
    for name in ("roster.example.yaml", "config.example.yaml"):
        target = dest / name.replace(".example", "")
        if target.exists():
            print(f"existe déjà : {target}")
        else:
            shutil.copy(src / name, target)
            if name.startswith("config"):
                chosen = resolve_profile(DEFAULT_CONFIG)
                text = target.read_text(encoding="utf-8").replace("profile: auto", f"profile: {chosen}", 1)
                target.write_text(text, encoding="utf-8")
                print(f"profil mémoire adapté à cette machine : {chosen}")
            print(f"créé : {target}")


def cmd_doctor(args):
    ctx = Ctx(args)
    cfg = ctx.cfg
    ok = True

    def check(label, passed, detail=""):
        nonlocal ok
        ok = ok and passed
        print(f"  {'OK ' if passed else 'KO '} {label}{(' : ' + detail) if detail else ''}")

    def info(label, detail=""):
        print(f"  --  {label}{(' : ' + detail) if detail else ''}")

    print("Vérification de l'environnement")
    mac = platform.system() == "Darwin"
    arm = platform.machine() in ("arm64", "aarch64")
    if mac:
        check("Mac Apple Silicon", arm, platform.machine())
    else:
        info(f"système {platform.system()} {platform.machine()}",
             "ce skill est réglé pour un Mac Apple Silicon ; AssetFurnace tourne aussi sous Linux NVIDIA ou AMD")
    ram = _ram_gb()
    if ram:
        if ram >= 32:
            check("mémoire", True, f"{ram:.0f} Go")
        elif ram >= 16:
            check("mémoire", True, f"{ram:.0f} Go : suffisant mais juste (32 Go recommandés). Une seule étape lourde à la fois, "
                  "surveiller la pression mémoire, voir references/assetfurnace.md §5")
        else:
            check("mémoire", False, f"{ram:.0f} Go : trop juste ; moteur d'images allégé obligatoire, résultats non garantis")
    if mac:
        xc = subprocess.run(["xcode-select", "-p"], capture_output=True, text=True)
        path = xc.stdout.strip()
        check("Xcode complet (compile les noyaux Metal)", "Xcode" in path and "CommandLineTools" not in path,
              path or "non installé : App Store, puis `sudo xcode-select -s /Applications/Xcode.app`")
    if mac:
        try:
            m = subprocess.run(["xcrun", "metal", "--version"], capture_output=True, text=True, timeout=60)
            check("compilateur Metal", m.returncode == 0,
                  (m.stdout.splitlines() or [""])[0] if m.returncode == 0 else
                  "absent : `sudo xcodebuild -runFirstLaunch` puis `xcodebuild -downloadComponent MetalToolchain` "
                  "(voir references/depannage.md)")
        except Exception as e:
            check("compilateur Metal", False, str(e))
    af_cfg = cfg["assetfurnace"]
    info(f"profil mémoire retenu : {cfg['_resolved_profile']}",
         f"moteur 3D {af_cfg['engine']}, images {af_cfg['image_model']}, finition {af_cfg['finish_detail']}")
    check("uv", bool(shutil.which("uv")), "" if shutil.which("uv") else "brew install uv")
    blender = shutil.which("blender") or (
        "/Applications/Blender.app/Contents/MacOS/Blender"
        if Path("/Applications/Blender.app/Contents/MacOS/Blender").exists() else None)
    check("Blender 4.2 ou plus (finition et rigging)", bool(blender),
          blender or "à installer depuis blender.org")
    af = Path(os.path.expanduser(cfg["assetfurnace"]["dir"]))
    check("AssetFurnace installé", (af / "lab").exists(), str(af))
    if shutil.which("claude"):
        r = subprocess.run(["claude", "mcp", "list"], capture_output=True, text=True, timeout=60)
        check("serveur MCP assetfurnace connecté à Claude Code", "assetfurnace" in (r.stdout + r.stderr),
              "" if "assetfurnace" in (r.stdout + r.stderr)
              else f"claude mcp add assetfurnace -- {af}/lab mcp")
    else:
        info("commande `claude` introuvable", "vérifiez la connexion MCP depuis Claude Code")
    g = cfg["godot"]
    try:
        v = subprocess.run([g["bin"], "--version"], capture_output=True, text=True, timeout=30)
        check("Godot exécutable", v.returncode == 0, v.stdout.strip())
    except Exception as e:
        check("Godot exécutable", False, f"{g['bin']} : {e}")
    if g.get("project"):
        proj = resolve_path(args.workdir, g["project"])
        check("project.godot présent", (proj / "project.godot").exists(), str(proj))
    else:
        info("godot.project non configuré", "obligatoire pour `ingest`")
    check("roster.yaml présent", Path(args.roster).exists(), args.roster)
    print("\nPrêt." if ok else "\nCorrigez les points KO avant de lancer.")
    sys.exit(0 if ok else 1)


def _ram_gb():
    if os.environ.get("FORGE_RAM_GB"):  # surcharge, utile pour tester
        return float(os.environ["FORGE_RAM_GB"])
    try:
        if platform.system() == "Darwin":
            return int(subprocess.run(["sysctl", "-n", "hw.memsize"], capture_output=True, text=True).stdout) / 2**30
        for line in open("/proc/meminfo"):
            if line.startswith("MemTotal"):
                return int(line.split()[1]) / 2**20
    except Exception:
        return None
    return None


def cmd_plan(args):
    ctx = Ctx(args)
    out = []
    for e in ctx.roster():
        if args.only and e["id"] not in args.only:
            continue
        st = ctx.load_state(e)
        af = ctx.cfg["assetfurnace"]
        out.append({
            "id": e["id"], "stage": st["stage"], "status": st["status"],
            "picture_prompt": build_picture_prompt(e, st["hints"]),
            "profile": ctx.cfg["_resolved_profile"], "engine": af["engine"], "image_model": af["image_model"],
            "fallback_engines": ctx.cfg["fallback_engines"], "finish_detail": af["finish_detail"],
            "pixel_match": af["pixel_match"], "front_back": af["front_back"], "moves": ctx.cfg["moves"],
            "moves_done": sorted(st["moves"]), "hints": st["hints"],
        })
        ctx.save(st)
    if args.json:
        print(json.dumps(out, indent=2, ensure_ascii=False))
        return
    for o in out:
        print(f"=== {o['id']}  (étape : {o['stage']})")
        print(f"Prompt d'image :\n  {o['picture_prompt']}")
        print(f"Profil : {o['profile']}  | Images : {o['image_model']}  | Moteur 3D : {o['engine']} (repli : {', '.join(o['fallback_engines']) or 'aucun'})")
        print(f"Finition : {o['finish_detail']}, Pixel Match : {o['pixel_match']}, dos dessiné : {o['front_back']}")
        print("Mouvements : " + ", ".join(f"{m['label']} (cherche « {m['search']} »)" for m in o["moves"]))
        if o["hints"]:
            print("Consignes issues des revues : " + " | ".join(o["hints"]))
        print()


def cmd_status(args):
    ctx = Ctx(args)
    print(f"{'id':<22}{'étape':<9}{'statut':<17}{'asset':<14}{'mouvements':<22}prochaine action")
    for e in ctx.roster():
        st = ctx.load_state(e)
        rem = remaining_moves(ctx, st)
        if st["stage"] == "moves" and rem:
            action = f"animer encore : {', '.join(rem)}"
        else:
            action = NEXT_ACTION[st["stage"]].replace("<id>", st["id"])
        ref = ctx.cfg.get("reuse_moves_from")
        if st["stage"] == "ingest" and ref and st["id"] != ref:
            action = f"forge.py ingest {st['id']} --glb <modèle rigged> (mouvements repris de {ref})"
        if st["status"] == "needs_attention":
            action = "INTERVENTION : " + (st["notes"][-1]["msg"] if st["notes"] else "voir les notes")
        moves = ",".join(st["moves"]) or "-"
        print(f"{st['id']:<22}{st['stage']:<9}{st['status']:<17}{(st['asset_id'] or '-'):<14}{moves:<22}{action}")


def cmd_record(args):
    ctx = Ctx(args)
    st = ctx.load_state(ctx.entry_for(args.id))
    if args.asset_id:
        st["asset_id"] = args.asset_id
    for m in args.move or []:
        if "=" not in m:
            raise SystemExit("--move attend label=chemin")
        label, path = m.split("=", 1)
        p = Path(path).expanduser()
        if not p.exists():
            raise SystemExit(f"fichier introuvable : {p}")
        st["moves"][label] = str(p.resolve())
    if args.file:
        for f in args.file:
            k, _, v = f.partition("=")
            st["files"][k] = str(Path(v).expanduser().resolve())
    if args.stage and args.stage != st["stage"]:
        clock_stop(st, st["stage"])
        st["stage"] = args.stage
    if args.status:
        st["status"] = args.status
    elif st["status"] == "todo":
        st["status"] = "in_progress"
    if st["status"] == "in_progress":
        clock_start(st)
    if args.note:
        note(st, args.note)
    ctx.save(st)
    print(f"{st['id']} : étape {st['stage']}, statut {st['status']}, asset {st['asset_id']}, mouvements {sorted(st['moves'])}")


def cmd_review(args):
    ctx = Ctx(args)
    st = ctx.load_state(ctx.entry_for(args.id))
    gate = args.gate
    st["reviews"][gate] = {"verdict": args.verdict, "note": args.note or ""}
    clock_stop(st, gate)
    ref = ctx.cfg.get("reuse_moves_from")
    if args.verdict == "approve":
        st["stage"] = STAGES[STAGES.index(gate) + 1]
        st["status"] = "in_progress"
        note(st, f"revue '{gate}' validée" + (f" : {args.note}" if args.note else ""))
        if gate == "rig" and ref and st["id"] != ref:
            st["stage"] = "ingest"
            note(st, f"mouvements repris de '{ref}' : étape d'animation sautée")
        clock_start(st)
        print(f"{st['id']} : revue '{gate}' validée -> prochaine étape : {st['stage']}"
              + (f" (mouvements repris de {ref})" if st["stage"] == "ingest" and gate == "rig" else ""))
    else:
        n = st["rejects"].get(gate, 0) + 1
        st["rejects"][gate] = n
        origin = args.redo_from or gate
        if args.hint and origin == "picture":
            if args.hint not in st["hints"]:
                st["hints"].append(args.hint)
        if origin != gate:
            st.setdefault("stage_started", {}).pop(origin, None)
        st["stage"] = origin
        clock_start(st)
        note(st, f"revue '{gate}' refusée ({n}) : {args.note or ''}" + (f" | consigne : {args.hint}" if args.hint else ""))
        if n >= ctx.cfg["max_attempts"]:
            st["status"] = "needs_attention"
            note(st, f"{n} refus à l'étape '{gate}' : demander à l'utilisateur avant d'insister")
            print(f"{st['id']} : {n} refus à l'étape '{gate}' : à signaler à l'utilisateur")
        else:
            st["status"] = "in_progress"
            print(f"{st['id']} : revue '{gate}' refusée ({n}/{ctx.cfg['max_attempts']}) -> refaire l'étape '{origin}'")
            if origin == "picture":
                print("   relancez `plan --only " + st["id"] + "` : la consigne est ajoutée au prompt")
    ctx.save(st)


def cmd_queue(args):
    """Qui attend quelle étape. Traiter par lots d'étapes évite de recharger les modèles à chaque fois."""
    ctx = Ctx(args)
    groups = {stage: [] for stage in STAGES[:-1]}
    blocked = []
    for e in ctx.roster():
        st = ctx.load_state(e)
        if st["stage"] == "done":
            continue
        if st["status"] == "needs_attention":
            blocked.append(st["id"])
        else:
            groups[st["stage"]].append(st["id"])
    for stage in STAGES[:-1]:
        if args.stage and stage != args.stage:
            continue
        print(f"{stage:<8} ({len(groups[stage])}) : {', '.join(groups[stage]) or '-'}")
    if blocked and not args.stage:
        print(f"intervention ({len(blocked)}) : {', '.join(blocked)}")
    if not args.stage:
        biggest = max(groups, key=lambda k: len(groups[k]))
        if groups[biggest]:
            print(f"\nLot conseillé : l'étape '{biggest}' ({len(groups[biggest])} personnage(s)) : "
                  "la faire pour tous à la suite, sans passer à l'étape suivante entre-temps.")


def cmd_times(args):
    ctx = Ctx(args)
    cols = ["picture", "model", "rig", "moves", "ingest"]
    rows, done_totals, per_stage = [], [], {c: [] for c in cols}
    n_total = n_done = 0
    for e in ctx.roster():
        st = ctx.load_state(e)
        n_total += 1
        secs = dict(st.get("stage_seconds", {}))
        for c in cols:  # chrono encore en cours : on compte le temps écoulé jusqu'ici
            started = st.get("stage_started", {}).get(c)
            if started and st["status"] != "done":
                secs[c] = secs.get(c, 0) + (time.time() - started)
        total = sum(secs.values())
        rows.append((st["id"], st["stage"], secs, total))
        if st["stage"] == "done":
            n_done += 1
            done_totals.append(total)
            for c in cols:
                if c in secs:
                    per_stage[c].append(secs[c])
    print(f"{'id':<22}{'étape':<9}" + "".join(f"{c:<10}" for c in cols) + "total")
    for cid, stage, secs, total in rows:
        print(f"{cid:<22}{stage:<9}" + "".join(f"{fmt_dur(secs.get(c)):<10}" for c in cols) + fmt_dur(total))
    if done_totals:
        avg = sum(done_totals) / len(done_totals)
        print("\nMoyenne par étape sur les personnages terminés : " + ", ".join(
            f"{c} {fmt_dur(sum(v) / len(v))}" for c, v in per_stage.items() if v))
        remaining = n_total - n_done
        if remaining:
            print(f"Moyenne par personnage : {fmt_dur(avg)}. Reste {remaining} personnage(s) : "
                  f"environ {fmt_dur(avg * remaining)} au même rythme (revues et attentes comprises).")
        else:
            print(f"Moyenne par personnage : {fmt_dur(avg)}. Lot terminé.")
    else:
        print("\nAucun personnage terminé : pas encore d'estimation fiable.")


# --- Godot ---------------------------------------------------------------------------------
def godot_import(godot_base):
    imp = subprocess.run(godot_base + ["--import"], capture_output=True, text=True, timeout=900)
    if imp.returncode != 0:
        print(imp.stdout[-1500:], imp.stderr[-1500:])


def godot_build(godot_base, cdir, cid, base_name, base_label, extras, static, reuse=None):
    res = f"res://{cdir}/{cid}"
    cmd = godot_base + ["--script", str(HERE / "godot" / "build_character_scene.gd"), "--",
                        "--id", cid, "--base", f"{res}/{base_name}", "--out", f"{res}/{cid}.tscn",
                        "--base-script", f"res://{cdir}/character_base.gd",
                        "--moves-out", f"{res}/{cid}_moves.res"]
    if base_label:
        cmd += ["--base-label", base_label]
    for rel, label in extras:
        cmd += ["--clip", f"{res}/{rel}={label}"]
    if reuse:
        cmd += ["--moves-lib", reuse[0], "--moves-ref", reuse[1]]
    if static:
        cmd.append("--static")
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    report = None
    for line in r.stdout.splitlines():
        if line.startswith("REPORT_JSON:"):
            report = json.loads(line[len("REPORT_JSON:"):])
    return report, r.stdout + r.stderr


def cmd_ingest(args):
    ctx = Ctx(args)
    g = ctx.cfg["godot"]
    if not g.get("project"):
        raise SystemExit("renseignez godot.project dans config.yaml")
    proj = resolve_path(args.workdir, g["project"])
    if not (proj / "project.godot").exists():
        raise SystemExit(f"{proj} ne contient pas de project.godot")
    cid = args.id
    try:
        st = ctx.load_state(ctx.entry_for(cid))
    except SystemExit:
        st = ctx.load_state({"id": cid, "outfit": "(import libre)"})  # fichier venu d'ailleurs, hors roster
    if not re.fullmatch(r"[a-z0-9_]+", cid):
        raise SystemExit("id invalide : minuscules, chiffres et _ uniquement")

    # mouvements : ceux de la ligne de commande, sinon ceux enregistrés dans l'état
    moves = []
    for m in args.move or []:
        if "=" not in m:
            raise SystemExit("--move attend label=chemin")
        label, path = m.split("=", 1)
        moves.append((label, Path(path).expanduser()))
    if args.glb:
        moves.insert(0, (None, Path(args.glb).expanduser()))
    if not moves and not args.moves_from:
        moves = [(label, Path(p)) for label, p in st["moves"].items()]
    ref = args.moves_from or (ctx.cfg.get("reuse_moves_from") if cid != ctx.cfg.get("reuse_moves_from") else None)
    reuse_mode = bool(ref) and (bool(args.moves_from) or not moves or all(lbl is None for lbl, _ in moves))
    if reuse_mode:
        if not moves:  # modèle rigged enregistré dans l'état
            rigged = st["files"].get("rigged")
            if not rigged:
                raise SystemExit("modèle rigged introuvable : --glb <fichier> ou `record --file rigged=<fichier>`")
            moves = [(None, Path(rigged))]
        if len(moves) != 1 or moves[0][0] is not None:
            raise SystemExit("avec --moves-from, fournir seulement le modèle rigged (--glb), sans --move")
    if not moves:
        raise SystemExit("aucun fichier : utilisez --move label=chemin (ou --glb pour un modèle seul)")
    for _, p in moves:
        if not p.exists() or p.suffix.lower() not in (".glb", ".fbx"):
            raise SystemExit(f"fichier .glb ou .fbx introuvable : {p}")

    cdir = g["characters_dir"].strip("/")
    pdir = proj / cdir / cid
    pdir.mkdir(parents=True, exist_ok=True)
    shutil.copy(HERE / "godot" / "character_base.gd", proj / cdir / "character_base.gd")

    def put(src, dst):
        dst.parent.mkdir(parents=True, exist_ok=True)
        stale = dst.with_name(dst.name + ".import")
        if stale.exists():
            stale.unlink()  # force Godot à réimporter un fichier remplacé
        shutil.copy(src, dst)

    base_label, base_src = moves[0]
    base_name = f"{cid}{base_src.suffix.lower()}"
    put(base_src, pdir / base_name)
    extras = []
    for label, src in moves[1:]:
        rel = f"moves_src/{cid}_{label}{src.suffix.lower()}"
        put(src, pdir / rel)
        extras.append((rel, label))

    # traçabilité : les fichiers de provenance (licences) écrits par AssetFurnace suivent les GLB
    prov = pdir / "provenance"
    for _, src in moves:
        for cand in list(src.parent.glob(src.stem + "*.provenance.json")):
            prov.mkdir(exist_ok=True)
            shutil.copy(cand, prov / cand.name)

    godot = [g["bin"], "--headless", "--path", str(proj)]
    print("Godot : import des ressources…")
    godot_import(godot)
    reuse = None
    if reuse_mode:
        ref_dir = proj / cdir / ref
        ref_lib = ref_dir / f"{ref}_moves.res"
        ref_models = [p for p in (ref_dir / f"{ref}.glb", ref_dir / f"{ref}.fbx") if p.exists()]
        if not ref_lib.exists() or not ref_models:
            raise SystemExit(f"le personnage de référence '{ref}' n'est pas encore assemblé : faites `ingest {ref}` d'abord")
        reuse = (f"res://{cdir}/{ref}/{ref_lib.name}", f"res://{cdir}/{ref}/{ref_models[0].name}")
        print(f"Mouvements repris de '{ref}' (animation non refaite).")
    report, raw = godot_build(godot, cdir, cid, base_name, base_label, extras, args.allow_static, reuse)
    if report is None:
        raise SystemExit("Godot n'a pas produit de rapport :\n" + raw[-800:])

    print(f"\nPersonnage : {cid}")
    print(f"  os : {report['bones']}   maillages : {report['meshes']}   hauteur : {report.get('height_m')} m")
    print(f"  mouvements : {', '.join(report['animations']) or '(aucun)'}")
    for w in report["warnings"]:
        print(f"  attention : {w}")
    for e in report["errors"]:
        print(f"  ERREUR : {e}")
    st["report"] = report
    if report["errors"]:
        st["status"] = "needs_attention"
        note(st, "ingest : " + "; ".join(report["errors"]))
        ctx.save(st)
        print("\nSi le modèle est volontairement statique (pas encore riggé), ajoutez --allow-static.")
        sys.exit(1)
    clock_stop(st, "ingest")
    st["stage"], st["status"] = "done", "done"
    st["files"]["scene"] = str(pdir / f"{cid}.tscn")
    note(st, f"ingest réussi : res://{cdir}/{cid}/{cid}.tscn")
    ctx.save(st)
    atomic_write(ctx.build / cid / "ingest_report.json", json.dumps(report, indent=2, ensure_ascii=False))
    print(f"\nScène créée : res://{cdir}/{cid}/{cid}.tscn")
    if prov.exists():
        print(f"Provenance copiée dans : res://{cdir}/{cid}/provenance/ (à lire avant publication)")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--workdir", default=".", help="dossier de travail (roster.yaml, config.yaml, build/)")
    ap.add_argument("--roster")
    ap.add_argument("--config")
    sub = ap.add_subparsers(dest="cmd", required=True)

    sub.add_parser("init").add_argument("dir", nargs="?", default=".")
    sub.add_parser("doctor")
    p = sub.add_parser("plan")
    p.add_argument("--only", nargs="*")
    p.add_argument("--json", action="store_true")
    sub.add_parser("status")
    r = sub.add_parser("record")
    r.add_argument("id")
    r.add_argument("--asset-id")
    r.add_argument("--stage", choices=STAGES)
    r.add_argument("--status", choices=["todo", "in_progress", "needs_attention", "done"])
    r.add_argument("--move", action="append", help="label=chemin du GLB du mouvement (répétable)")
    r.add_argument("--file", action="append", help="nom=chemin (image, modèle brut…)")
    r.add_argument("--note")
    v = sub.add_parser("review")
    v.add_argument("id")
    v.add_argument("gate", choices=GATES)
    v.add_argument("verdict", choices=["approve", "reject"])
    v.add_argument("--note")
    v.add_argument("--hint", help="consigne en anglais ajoutée au prompt d'image au prochain essai")
    v.add_argument("--redo-from", choices=GATES)
    i = sub.add_parser("ingest")
    i.add_argument("id")
    i.add_argument("--move", action="append", help="label=chemin ; le premier fournit le modèle")
    i.add_argument("--glb", help="modèle seul (sans label), par exemple un fichier venu d'ailleurs")
    i.add_argument("--allow-static", action="store_true", help="accepter un modèle sans squelette ni animation")
    i.add_argument("--moves-from", metavar="ID", help="reprendre les mouvements d'un personnage déjà assemblé (avec --glb = modèle rigged)")
    q = sub.add_parser("queue")
    q.add_argument("--stage", choices=STAGES[:-1])
    sub.add_parser("times")

    args = ap.parse_args()
    wd = Path(args.workdir)
    args.roster = args.roster or str(wd / "roster.yaml")
    args.config = args.config or str(wd / "config.yaml")
    {"init": cmd_init, "doctor": cmd_doctor, "plan": cmd_plan, "status": cmd_status,
     "record": cmd_record, "review": cmd_review, "ingest": cmd_ingest, "queue": cmd_queue,
     "times": cmd_times}[args.cmd](args)


if __name__ == "__main__":
    main()

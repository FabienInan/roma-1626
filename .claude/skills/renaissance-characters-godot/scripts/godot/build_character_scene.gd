extends SceneTree
## Assemble un personnage AssetFurnace en scène Godot.
##
## AssetFurnace produit un GLB par mouvement (même squelette, un clip chacun). Ce script prend le
## premier GLB comme modèle de base (maillage + squelette) et en tire les clips de tous les autres,
## qu'il renomme (idle, walk, run…), puis range tout dans une AnimationLibrary sauvegardée à part.
##
## Usage (les fichiers doivent déjà être importés : `godot --headless --path <projet> --import`) :
##   godot --headless --path <projet> --script build_character_scene.gd -- \
##     --id marchand --base res://characters/marchand/marchand.glb --base-label idle \
##     --out res://characters/marchand/marchand.tscn --base-script res://characters/character_base.gd \
##     --moves-out res://characters/marchand/marchand_moves.res \
##     --clip res://characters/marchand/moves_src/marchand_walk.glb=walk \
##     [--moves-lib res://characters/ref/ref_moves.res --moves-ref res://characters/ref/ref.glb] \
##     [--static]
##
## `--moves-lib` reprend les mouvements d'un autre personnage (déjà assemblé) au lieu de refaire
## l'animation ; `--moves-ref` est le modèle de ce personnage, pour comparer les squelettes.
## `--static` accepte un modèle sans squelette ni animation (avertissements au lieu d'erreurs).
## Une ligne "REPORT_JSON:{...}" est imprimée pour le pipeline.

const LOOP_WORDS := ["idle", "walk", "run", "jog", "sneak", "loop"]


func _init() -> void:
	var o := _parse(OS.get_cmdline_user_args())
	var report := {"id": o.get("id", "?"), "errors": [], "warnings": [], "animations": [],
			"bones": 0, "meshes": 0}
	for key in ["id", "base", "out", "base-script"]:
		if not o.has(key):
			report["errors"].append("argument manquant : --" + key)
	if not report["errors"].is_empty():
		_finish(report, 2)
		return
	var soft: bool = o.has("static")

	# --- modèle de base -------------------------------------------------------------------
	var packed := load(o["base"]) as PackedScene
	if packed == null:
		report["errors"].append("modèle non importé ou illisible : " + o["base"])
		_finish(report, 1)
		return
	var base_script := load(o["base-script"])
	if base_script == null:
		report["errors"].append("script de base introuvable : " + o["base-script"])
		_finish(report, 1)
		return

	var holder := Node3D.new()
	holder.name = o["id"]
	holder.set_script(base_script)
	var model := packed.instantiate()
	model.name = "Model"
	# glTF regarde vers +Z ; en Godot l'« avant » est -Z (CharacterBody3D, look_at, caméra).
	model.rotation.y = PI
	holder.add_child(model)
	model.owner = holder
	root.add_child(holder)

	var skeletons: Array = []
	var meshes: Array = []
	var players: Array = []
	_collect(model, skeletons, meshes, players)
	for sk in skeletons:
		report["bones"] += (sk as Skeleton3D).get_bone_count()
	report["meshes"] = meshes.size()

	var aabb := AABB()
	var first := true
	for m in meshes:
		var mi := m as MeshInstance3D
		var box: AABB = _to_holder(mi, holder) * mi.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	report["height_m"] = snappedf(aabb.size.y, 0.01) if not first else 0.0
	if not first and (aabb.size.y < 0.8 or aabb.size.y > 2.6):
		report["warnings"].append("hauteur inattendue (%.2f m) : vérifier l'échelle" % aabb.size.y)

	# --- bibliothèque de mouvements ------------------------------------------------------
	var lib := AnimationLibrary.new()
	var base_root: Node = null
	if not players.is_empty():
		var p0 := players[0] as AnimationPlayer
		base_root = p0.get_node_or_null(p0.root_node)

	for p in players:
		var clips := _clips_of(p as AnimationPlayer)
		var label: String = o.get("base-label", "")
		var idx := 0
		for c in clips:
			var nm: String = label if (label != "" and idx == 0) else (
					(label + "_" if label != "" else "") + _clean(c["name"]))
			_store(lib, nm, c["anim"])
			idx += 1

	for spec in o.get("clip", []):
		var cut := String(spec).rfind("=")
		if cut < 0:
			report["errors"].append("--clip attend chemin=nom : " + String(spec))
			continue
		var path := String(spec).substr(0, cut)
		var label2 := String(spec).substr(cut + 1)
		var extra_packed := load(path) as PackedScene
		if extra_packed == null:
			report["errors"].append("mouvement non importé : " + path)
			continue
		var extra := extra_packed.instantiate()
		var e_sk: Array = []
		var e_me: Array = []
		var e_pl: Array = []
		_collect(extra, e_sk, e_me, e_pl)
		if e_pl.is_empty():
			report["errors"].append("aucune animation dans " + path)
		if not skeletons.is_empty() and not e_sk.is_empty() \
				and (e_sk[0] as Skeleton3D).get_bone_count() != (skeletons[0] as Skeleton3D).get_bone_count():
			report["warnings"].append("%s : squelette différent du modèle de base (%d os contre %d)" % [
					label2, (e_sk[0] as Skeleton3D).get_bone_count(), (skeletons[0] as Skeleton3D).get_bone_count()])
		for p in e_pl:
			var clips2 := _clips_of(p as AnimationPlayer)
			var idx2 := 0
			for c in clips2:
				var nm2: String = label2 if idx2 == 0 else label2 + "_" + _clean(c["name"])
				_store(lib, nm2, c["anim"])
				idx2 += 1
		extra.free()

	# mouvements repris d'un autre personnage : on vérifie que les squelettes sont compatibles
	if o.has("moves-lib"):
		var src_lib := load(o["moves-lib"]) as AnimationLibrary
		if src_lib == null:
			report["errors"].append("bibliothèque de mouvements introuvable : " + o["moves-lib"])
		else:
			for nm in src_lib.get_animation_list():
				_store(lib, String(nm), src_lib.get_animation(nm))
			if o.has("moves-ref"):
				var ref_packed := load(o["moves-ref"]) as PackedScene
				if ref_packed == null:
					report["warnings"].append("modèle de référence illisible, squelettes non comparés : " + o["moves-ref"])
				elif skeletons.is_empty():
					report["errors"].append("aucun squelette dans le nouveau modèle : impossible de reprendre des mouvements")
				else:
					var ref_inst := ref_packed.instantiate()
					var r_sk: Array = []
					var r_me: Array = []
					var r_pl: Array = []
					_collect(ref_inst, r_sk, r_me, r_pl)
					if not r_sk.is_empty():
						_compare_rests(skeletons[0] as Skeleton3D, r_sk[0] as Skeleton3D, report["warnings"])
					ref_inst.free()

	# les pistes de chaque clip doivent retrouver leurs os dans le modèle de base
	if base_root != null:
		for nm in lib.get_animation_list():
			var bad := _unresolved(lib.get_animation(nm), base_root)
			if bad > 0:
				report["warnings"].append("clip '%s' : %d piste(s) ne trouvent pas leur os (squelette incompatible ?)" % [nm, bad])

	for nm in lib.get_animation_list():
		report["animations"].append(String(nm))

	if meshes.is_empty():
		report["errors"].append("aucun MeshInstance3D dans le modèle")
	if skeletons.is_empty():
		report["warnings" if soft else "errors"].append("aucun Skeleton3D : le modèle n'est pas riggé")
	if report["animations"].is_empty():
		report["warnings" if soft else "errors"].append("aucune animation trouvée")

	# --- sauvegarde ---------------------------------------------------------------------
	if report["errors"].is_empty():
		if not lib.get_animation_list().is_empty():
			var mp: String = o.get("moves-out", String(o["out"]).get_basename() + "_moves.res")
			var serr := ResourceSaver.save(lib, mp, ResourceSaver.FLAG_CHANGE_PATH)
			if serr != OK:
				report["errors"].append("échec de sauvegarde des mouvements (code %d)" % serr)
			else:
				holder.set("moves_library", lib)
		if report["errors"].is_empty():
			root.remove_child(holder)
			var scene := PackedScene.new()
			var err := scene.pack(holder)
			if err == OK:
				err = ResourceSaver.save(scene, o["out"])
			if err != OK:
				report["errors"].append("échec de sauvegarde de la scène (code %d)" % err)
	_finish(report, 0 if report["errors"].is_empty() else 1)


# --- utilitaires ----------------------------------------------------------------------------
func _parse(args: PackedStringArray) -> Dictionary:
	var o := {}
	var i := 0
	while i < args.size():
		var a := args[i]
		if a.begins_with("--"):
			var key := a.substr(2)
			if key == "static":
				o["static"] = true
			elif i + 1 < args.size():
				i += 1
				if key == "clip":
					if not o.has("clip"):
						o["clip"] = []
					o["clip"].append(args[i])
				else:
					o[key] = args[i]
		i += 1
	return o


func _collect(node: Node, skeletons: Array, meshes: Array, players: Array) -> void:
	if node is Skeleton3D:
		skeletons.append(node)
	elif node is MeshInstance3D:
		meshes.append(node)
	elif node is AnimationPlayer:
		players.append(node)
	for c in node.get_children():
		_collect(c, skeletons, meshes, players)


## Clips d'un lecteur, hors "RESET" (pose de repos ajoutée par l'import).
func _clips_of(player: AnimationPlayer) -> Array:
	var out: Array = []
	for lib_name in player.get_animation_library_list():
		var l := player.get_animation_library(lib_name)
		for an in l.get_animation_list():
			if String(an) == "RESET":
				continue
			out.append({"name": String(an), "anim": l.get_animation(an)})
	return out


func _clean(n: String) -> String:
	for bad in ["/", ":", ",", "[", "]"]:
		n = n.replace(bad, "_")
	return n


func _store(lib: AnimationLibrary, nm: String, anim: Animation) -> void:
	var final_name := nm
	var k := 2
	while lib.has_animation(final_name):
		final_name = "%s_%d" % [nm, k]
		k += 1
	var copy := anim.duplicate() as Animation
	var low := final_name.to_lower()
	for w in LOOP_WORDS:
		if low.contains(w):
			copy.loop_mode = Animation.LOOP_LINEAR
			break
	lib.add_animation(final_name, copy)


func _unresolved(anim: Animation, base_root: Node) -> int:
	var bad := 0
	for i in anim.get_track_count():
		var p := anim.track_get_path(i)
		var node := base_root.get_node_or_null(NodePath(p.get_concatenated_names()))
		if node == null:
			bad += 1
			continue
		var sub := p.get_concatenated_subnames()
		if sub != "" and node is Skeleton3D and (node as Skeleton3D).find_bone(sub) < 0:
			bad += 1
	return bad


## Transformation d'un nœud jusqu'au personnage. On l'accumule à la main : pendant _init() le nœud
## n'est pas encore « dans l'arbre », et global_transform renverrait l'identité (échelle ignorée).
func _to_holder(node: Node3D, holder: Node3D) -> Transform3D:
	var t := Transform3D()
	var n: Node = node
	while n != null and n != holder:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Compare deux squelettes : os manquants et poses de repos différentes (plus de 0,2 rad, soit environ 11°).
## Des mouvements pensés pour un squelette se déforment sur un autre dont le repos est tourné.
func _compare_rests(sk_new: Skeleton3D, sk_ref: Skeleton3D, warns: Array) -> void:
	var missing: Array = []
	var twisted: Array = []
	for i in sk_ref.get_bone_count():
		var bn := sk_ref.get_bone_name(i)
		var j := sk_new.find_bone(bn)
		if j < 0:
			missing.append(bn)
			continue
		var qa := sk_ref.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
		var qb := sk_new.get_bone_rest(j).basis.orthonormalized().get_rotation_quaternion()
		var ang := qa.angle_to(qb)
		if ang > 0.2:
			twisted.append("%s (%d°)" % [bn, int(rad_to_deg(ang))])
	if not missing.is_empty():
		warns.append("os du personnage de référence absents ici : " + ", ".join(missing.slice(0, 6)))
	if not twisted.is_empty():
		warns.append("poses de repos différentes, mouvements probablement déformés : " + ", ".join(twisted.slice(0, 6)))


func _finish(report: Dictionary, code: int) -> void:
	print("REPORT_JSON:" + JSON.stringify(report))
	quit(code)

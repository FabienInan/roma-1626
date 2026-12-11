class_name CiCommon
extends RefCounted
## Outils communs aux scènes de vérification (tools/ci) : origine d'un repère, lecture des fichiers JSON.


## Origine d'un repère : "" = origine du monde ; sinon le nom d'un constructeur de monument du paquet de ville
## (ex. "st_peters_1626"), dont on prend le point `point` (par défaut "altar_ll"). Les hauteurs restent absolues.
static func origin(world, repere: String, point: String = "altar_ll") -> Vector3:
	if repere == "":
		return Vector3.ZERO
	for m in world.pack.list("monuments"):
		if m.get("builder", "") == repere:
			var p: Vector2 = world.pack.pos_of(m, point)
			return Vector3(p.x, 0.0, p.y)
	push_error("[CI] repère inconnu : " + repere)
	return Vector3.ZERO


static func v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[CI] fichier introuvable : " + path)
		return null
	return JSON.parse_string(f.get_as_text())


## Retire du jeu les corps qui bougent (PNJ, figurants en marche) : la marche simulée doit tester les obstacles
## fixes (architecture, mobilier, figurants immobiles), pas tomber au hasard sur un passant.
static func freeze_movers(n: Node) -> void:
	for c in n.get_children():
		if c is CharacterBody3D or (c is AnimatableBody3D and c.get("route") != null and (c.get("route") as PackedVector3Array).size() >= 2):
			(c as CollisionObject3D).collision_layer = 0
			(c as CollisionObject3D).collision_mask = 0
		freeze_movers(c)

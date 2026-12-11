extends Node
## Marche simulée (tools/ci/marches.json) : une capsule de la taille de la religieuse avance tout droit depuis
## `depart` à la `vitesse` donnée pendant `images` images de physique ; elle doit dépasser le seuil `but`
## ({"axe": "x" ou "z", "min" ou "max"}). Les PNJ et figurants qui marchent sont retirés : on teste les obstacles fixes.
## Les portes s'ouvrent comme pour le joueur : le joueur suit la capsule.

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	var world = main.world
	CiCommon.freeze_movers(main)
	var data = CiCommon.read_json("res://tools/ci/marches.json")
	var cb := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	cb.add_child(cs)
	cb.collision_layer = 0
	cb.collision_mask = 1
	add_child(cb)
	var player: Node3D = main.player
	if player is CollisionObject3D:
		(player as CollisionObject3D).collision_layer = 0
		(player as CollisionObject3D).collision_mask = 0
	var failures := 0
	for w in data:
		var o := CiCommon.origin(world, w.get("repere", ""), w.get("point", "altar_ll"))
		cb.global_position = o + CiCommon.v3(w["depart"])
		cb.velocity = Vector3.ZERO
		var vel := CiCommon.v3(w["vitesse"])
		for f in range(int(w.get("images", 1200))):
			player.global_position = cb.global_position + Vector3(0, 0.1, 0)
			cb.velocity = Vector3(vel.x, cb.velocity.y - 9.8 / 60.0 if not cb.is_on_floor() else -1.0, vel.z)
			cb.move_and_slide()
			await get_tree().physics_frame
		var rel := cb.global_position - o
		var but: Dictionary = w["but"]
		var val: float = rel.x if but.get("axe", "x") == "x" else rel.z
		var ok := true
		if but.has("max") and val > float(but["max"]):
			ok = false
		if but.has("min") and val < float(but["min"]):
			ok = false
		if not ok:
			failures += 1
		print("[MARCHE] %s : %s (arrivée x=%.1f y=%.2f z=%.1f, but %s)" % [w["nom"], "OK" if ok else "ÉCHEC", rel.x, cb.global_position.y, rel.z, JSON.stringify(but)])
	print("[MARCHE] %d échec(s)" % failures)
	get_tree().quit()

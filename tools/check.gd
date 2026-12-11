extends Node
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	var world = main.world
	var city = world.city
	var first: int = city.ground_ids[0]
	var seen := {first: true}
	var queue := [first]
	while not queue.is_empty():
		var cur: int = queue.pop_back()
		for n in city.neighbors(cur):
			if not seen.has(n):
				seen[n] = true
				queue.append(n)
	print("[CHECK] noeuds sol %d, joignables %d (avec les noeuds surélevés)" % [city.ground_ids.size(), seen.size()])
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	# 1) bâtiments flottants : toute boîte de collision dont le dessous est en l'air sans rien en dessous
	var floating := 0
	for body in _bodies(world):
		for cs in body.get_children():
			if not (cs is CollisionShape3D) or not ((cs as CollisionShape3D).shape is BoxShape3D):
				continue
			var bs: BoxShape3D = (cs as CollisionShape3D).shape
			var xf: Transform3D = (cs as CollisionShape3D).global_transform
			if absf(xf.basis.y.normalized().y) < 0.95:
				continue
			var bottom := xf.origin - xf.basis.y.normalized() * bs.size.y * 0.5
			if bottom.y < 0.6:
				continue
			if bottom.x > -2.0 and bottom.x < 27.0 and bottom.z > 70.0 and bottom.z < 220.0:
				continue      # tablier du pont : en l'air au-dessus des arches, normal
			var q := PhysicsRayQueryParameters3D.create(bottom - Vector3(0, 0.05, 0), bottom - Vector3(0, 0.9, 0))
			q.hit_from_inside = true

			if space.intersect_ray(q).is_empty():
				floating += 1
				if floating <= 25:
					print("[FLOTTE] ", body.get_parent().name, " bas à ", bottom, " taille ", bs.size)
	print("[CHECK] boîtes de collision qui flottent : %d" % floating)
	# 2) noeuds au sol obstrués
	var blocked := 0
	for id in city.ground_ids:
		var p: Vector3 = city.position_of(id)
		var q2 := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, 1.8, 0))
		if not space.intersect_ray(q2).is_empty():
			blocked += 1
			if blocked <= 6:
				print("[OBSTRUE] ", p)
	print("[CHECK] noeuds sol obstrués : %d" % blocked)
	# 3) profil du pont : on doit pouvoir marcher dessus
	for s in [0.0, 15.0, 31.0, 67.0, 104.0, 120.0, 135.0]:
		var z: float = 77.0 + float(s)
		var q3 := PhysicsRayQueryParameters3D.create(Vector3(12.4, 20.0, z), Vector3(12.4, -10.0, z))
		var hit := space.intersect_ray(q3)
		print("[PONT] s=%.0f sol à %.2f" % [s, hit["position"].y if not hit.is_empty() else -99.0])
	for k in ["spawn", "contact", "stable", "passetto_ramp", "bridge_mid", "east_bank"]:
		var p3: Vector3 = world.point(k)
		var q4 := PhysicsRayQueryParameters3D.create(p3 + Vector3(0, 0.6, 0), p3 + Vector3(0, 1.8, 0))
		print("[CHECK] ", k, " ", p3, " obstrué: ", not space.intersect_ray(q4).is_empty())
	get_tree().quit()
func _bodies(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is StaticBody3D:
			out.append(c)
	return out

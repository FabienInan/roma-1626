class_name Minimap
extends Control
## Minimap circulaire simplifiée : bâtiments, Tibre, gardes (si soupçon), objectifs.

const VIEW_RADIUS := 75.0

var world: WorldBuilder


func _init() -> void:
	custom_minimum_size = Vector2(200, 200)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _w2m(p: Vector2, pp: Vector2, sc: float) -> Vector2:
	return size * 0.5 + (p - pp) * sc


func _rect(r: Rect2, color: Color, pp: Vector2, sc: float) -> void:
	draw_rect(Rect2(_w2m(r.position, pp, sc), r.size * sc), color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.09, 0.07, 0.78))
	if world == null or Game.player == null:
		return
	var pl: Node3D = Game.player
	var sc := minf(size.x, size.y) * 0.5 / VIEW_RADIUS
	var pp := Vector2(pl.global_position.x, pl.global_position.z)

	var rv := PackedVector2Array()
	for q in world.river_pts:
		rv.append(_w2m(q, pp, sc))
	if rv.size() > 1:
		draw_polyline(rv, Color(0.2, 0.4, 0.5), maxf(2.0, world.river_half_width * 2.0 * sc))
	for lm in world.landmark_rects:
		_rect(lm["rect"], lm["color"], pp, sc)
	for r in world.building_rects:
		_rect(r, Color(0.52, 0.42, 0.3), pp, sc)
	for poly in world.gen.building_polys:
		if poly[0].distance_to(pp) > VIEW_RADIUS + 30.0:
			continue
		var tp := PackedVector2Array()
		for q in poly:
			tp.append(_w2m(q, pp, sc))
		draw_colored_polygon(tp, Color(0.52, 0.42, 0.3))

	if Game.heat > 0.0:
		for g in get_tree().get_nodes_in_group("guard"):
			draw_circle(_w2m(Vector2(g.global_position.x, g.global_position.z), pp, sc), 3.0, Color("e03030"))

	var edge := minf(size.x, size.y) * 0.5 - 8.0
	if Game.missions != null:
		for p in Game.missions.objective_positions():
			var v := (Vector2(p.x, p.z) - pp) * sc
			if v.length() > edge:
				v = v.normalized() * edge
			var c := size * 0.5 + v
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(5, 0), c + Vector2(0, 6), c + Vector2(-5, 0)]),
				Color("f2d04b"))

	# Joueur (flèche orientée)
	var yaw: float = pl.model.rotation.y
	var f := Vector2(-sin(yaw), -cos(yaw))
	var r2 := Vector2(-f.y, f.x)
	var c0 := size * 0.5
	draw_colored_polygon(PackedVector2Array([c0 + f * 8.0, c0 - f * 5.0 + r2 * 5.0, c0 - f * 2.0, c0 - f * 5.0 - r2 * 5.0]),
		Color("ffffff"))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.72, 0.4), false, 2.0)

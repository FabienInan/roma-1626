class_name CityGraph
extends RefCounted
## Graphe de waypoints des rues (AStar3D) utilisé par les PNJ et les gardes.

var astar := AStar3D.new()
var ground_ids: Array[int] = []
var elevated_ids: Array[int] = []
var _keys: Dictionary = {}
var _next_id: int = 0


func get_or_add(pos: Vector3) -> int:
	var key := Vector3i(roundi(pos.x), roundi(pos.y * 2.0), roundi(pos.z))
	if _keys.has(key):
		return _keys[key]
	var id := _next_id
	_next_id += 1
	astar.add_point(id, pos)
	_keys[key] = id
	if pos.y > 0.5:
		elevated_ids.append(id)
	else:
		ground_ids.append(id)
	return id


## Relie une suite de points en subdivisant les segments trop longs.
func polyline(pts: Array, spacing: float = 14.0) -> void:
	var prev := -1
	for i in range(pts.size()):
		var p: Vector3 = pts[i]
		if i == 0:
			prev = get_or_add(p)
			continue
		var a: Vector3 = pts[i - 1]
		var n := maxi(1, ceili(a.distance_to(p) / spacing))
		for k in range(1, n + 1):
			var q := a.lerp(p, float(k) / float(n))
			var id := get_or_add(q)
			if id != prev:
				astar.connect_points(prev, id, true)
			prev = id


func nearest(pos: Vector3) -> int:
	return astar.get_closest_point(pos)


func position_of(id: int) -> Vector3:
	return astar.get_point_position(id)


func neighbors(id: int) -> PackedInt64Array:
	return astar.get_point_connections(id)


func is_elevated(id: int) -> bool:
	return astar.get_point_position(id).y > 0.5


func random_ground_id() -> int:
	return ground_ids[randi() % ground_ids.size()]


func random_elevated_id() -> int:
	if elevated_ids.is_empty():
		return random_ground_id()
	return elevated_ids[randi() % elevated_ids.size()]


func find_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	var a := astar.get_closest_point(from_pos)
	var b := astar.get_closest_point(to_pos)
	return astar.get_point_path(a, b)

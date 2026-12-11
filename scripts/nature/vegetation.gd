class_name Vegetation
extends RefCounted
## Plantation : arbres, arbustes, roseaux et herbe, instanciés par zones avec deux niveaux de détail.
## On ne plante qu'en terrain libre (grille de la ville) : jamais sur les rues, places, monuments ni dans l'eau.
## Milieux :
##  - colline et jardins du Vatican (ouest) : bois de pins parasols, chênes verts, cyprès, arbustes ;
##  - berges du Tibre : roseaux au bord de l'eau, peupliers, arbustes ;
##  - campagne (Prati, rive est hors les murs) : bosquets d'oliviers et de pins, chênes, cyprès isolés ;
##  - cœur du Borgo : quelques arbres dans les cours et les jardins ;
##  - jardins clos : oliviers, figuiers, cyprès (positions données par le générateur de ville).

const DENSITY := 0.5            # part de la végétation conservée (réglable)
const CELL := 90.0
const TREE_NEAR := 140.0
const GRASS_NEAR := 60.0
const TRUNK_R := {"pine": 0.34, "cypress": 0.24, "oak": 0.38, "olive": 0.32, "poplar": 0.32, "fig": 0.2}

var w: WorldBuilder
var rng := RandomNumberGenerator.new()
var spots: Dictionary = {}          # essence -> Array[Transform3D]
var counts: Dictionary = {}
var _occ := PackedByteArray()
var _ox := 0.0
var _oz := 0.0
var _ow := 0
var _oh := 0
var _half := 45.0
var _bank := 14.0
var _reserves: Array = []
var _gen: CityGenerator


func _init(world: WorldBuilder) -> void:
	w = world
	rng.seed = 16261118
	for sp in TreeBuilder.SPECIES:
		spots[sp] = []


func add(sp: String, pos: Vector3, scale: float = 1.0) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale * rng.randf_range(0.85, 1.15))
	(spots[sp] as Array).append(Transform3D(b, pos))


func _pick(table: Array) -> String:
	var tot := 0.0
	for e in table:
		tot += float(e[1])
	var r := rng.randf() * tot
	for e in table:
		r -= float(e[1])
		if r <= 0.0:
			return String(e[0])
	return String(table[0][0])


## Carte d'occupation des bâtiments (1 m), calculée une fois : les tests de plantation deviennent immédiats.
func _rasterize_buildings(gen: CityGenerator, b: Rect2) -> void:
	_ox = b.position.x
	_oz = b.position.y
	_ow = int(b.size.x) + 1
	_oh = int(b.size.y) + 1
	_occ.resize(_ow * _oh)
	_occ.fill(0)
	for poly in gen.building_polys:
		var mn: Vector2 = poly[0]
		var mx: Vector2 = poly[0]
		for q in poly:
			mn = Vector2(minf(mn.x, q.x), minf(mn.y, q.y))
			mx = Vector2(maxf(mx.x, q.x), maxf(mx.y, q.y))
		for iz in range(maxi(0, int(mn.y - _oz)), mini(_oh, int(mx.y - _oz) + 2)):
			for ix in range(maxi(0, int(mn.x - _ox)), mini(_ow, int(mx.x - _ox) + 2)):
				if Geometry2D.is_point_in_polygon(Vector2(_ox + ix + 0.5, _oz + iz + 0.5), poly):
					_occ[iz * _ow + ix] = 1


func _built(p: Vector2) -> bool:
	var ix := int(p.x - _ox)
	var iz := int(p.y - _oz)
	if ix < 0 or iz < 0 or ix >= _ow or iz >= _oh:
		return true
	return _occ[iz * _ow + ix] == 1


## Hauteur du terrain : plat, sauf la berge qui descend vers le lit du fleuve (même calcul que le terrain).
func ground_y(p: Vector2) -> float:
	var d := w.river_distance(p)
	if d < _half:
		return lerpf(-2.6, -1.4, smoothstep(0.0, _half, d))
	if d < _half + _bank:
		return lerpf(-1.4, 0.0, smoothstep(_half, _half + _bank, d))
	return 0.0


## Cellule de berge plantable : réservée seulement à cause du fleuve, loin des ponts, rues et monuments.
func _bank_ok(p: Vector2) -> bool:
	for r in _reserves:
		if r is Rect2 and (r as Rect2).has_point(p):
			return false
		if r is PackedVector2Array and Geometry2D.is_point_in_polygon(p, r):
			return false
	for bl in w._bridge_lines:
		if Geometry2D.get_closest_point_to_segment(p, bl[0], bl[1]).distance_to(p) < 12.0:
			return false
	return not _gen.near_street(p, 2.5)


func _free(gen: CityGenerator, p: Vector2, r: float, bank: bool = false) -> bool:
	for d in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var q: Vector2 = p + d
		var g := gen._grid_at(q)
		if g == 1:
			return false
		if g == 2 and not (bank and _bank_ok(q)):
			return false
		if _built(q):
			return false
	return true


func scatter(gen: CityGenerator, pack: CityPack) -> void:
	_gen = gen
	var b := pack.bounds()
	var rv: Dictionary = pack.section("river")
	_half = float(rv.get("half_width", 45.0))
	_bank = float(rv.get("bank", 14.0))
	for r in pack.list("reserve"):
		if r.has("rect"):
			_reserves.append(pack.rect(r["rect"]))
		elif r.has("poly"):
			_reserves.append(pack.poly(r["poly"]))
	_rasterize_buildings(gen, b)
	var noise := FastNoiseLite.new()
	noise.seed = 1626
	noise.frequency = 0.012
	var core := Rect2(-860, -40, 800, 210)
	# arbres, arbustes, roseaux
	var step := 6.0
	var z := b.position.y + 3.0
	while z < b.end.y - 3.0:
		var x := b.position.x + 3.0
		while x < b.end.x - 3.0:
			var p := Vector2(x + rng.randf_range(-2.4, 2.4), z + rng.randf_range(-2.4, 2.4))
			x += step
			var dr := w.river_distance(p) - _half
			if dr < 2.5:
				continue
			var grove := noise.get_noise_2dv(p) * 0.5 + 0.5
			var prob := 0.0
			var table: Array = []
			var bank := dr < _bank + 6.0
			if dr < 9.0:
				prob = 0.7
				table = [["reed", 8.0], ["bush", 1.0]]
			elif dr < 30.0:
				prob = 0.3
				table = [["poplar", 4.0], ["bush", 2.0], ["reed", 1.0], ["fig", 0.4], ["olive", 0.5]]
			elif p.x < -965.0:
				prob = 0.42 * (0.5 + grove)
				table = [["oak", 4.0], ["pine", 3.0], ["cypress", 1.5], ["bush", 2.0], ["olive", 0.6]]
			elif core.has_point(p):
				prob = 0.035
				table = [["fig", 2.0], ["bush", 3.0], ["cypress", 1.0], ["olive", 1.0]]
			else:
				prob = 0.22 * smoothstep(0.35, 0.8, grove) + 0.02
				table = [["olive", 4.0], ["pine", 2.5], ["oak", 1.5], ["cypress", 0.8], ["bush", 2.0]]
			if rng.randf() > prob * DENSITY:
				continue
			var sp := _pick(table)
			var r := 2.4 if TRUNK_R.has(sp) else (1.0 if sp == "bush" else 0.5)
			if not _free(gen, p, r, bank):
				continue
			add(sp, Vector3(p.x, ground_y(p), p.y))
		z += step
	# herbe : touffes en nappes, partout où le sol est libre
	var gstep := 2.5
	z = b.position.y + 1.0
	while z < b.end.y - 1.0:
		var x2 := b.position.x + 1.0
		while x2 < b.end.x - 1.0:
			var q := Vector2(x2 + rng.randf_range(-1.1, 1.1), z + rng.randf_range(-1.1, 1.1))
			x2 += gstep
			var g := gen._grid_at(q)
			if g == 1 or _built(q):
				continue
			var dr2 := w.river_distance(q) - _half
			if dr2 < 4.0:
				continue
			if g == 2 and not (dr2 < _bank + 6.0 and _bank_ok(q)):
				continue
			var patch := noise.get_noise_2d(q.x * 4.0, q.y * 4.0) * 0.5 + 0.5
			var pg := 0.25 + 0.6 * patch
			if core.has_point(q):
				pg *= 0.35
			if rng.randf() > pg * DENSITY:
				continue
			add("grass", Vector3(q.x, ground_y(q), q.y), rng.randf_range(0.8, 1.5))
		z += gstep


func flush() -> void:
	for sp in spots:
		var lst: Array = spots[sp]
		counts[sp] = lst.size()
		if lst.is_empty():
			continue
		var grass: bool = (sp == "grass")
		var cell := 36.0 if grass else CELL
		var chunks: Dictionary = {}
		for xf in lst:
			var key := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append(xf)
		var near_mesh := TreeBuilder.build(sp, 0, 7)
		var far_mesh: ArrayMesh = null if grass else TreeBuilder.build(sp, 1, 7)
		var near_end := GRASS_NEAR if grass else (60.0 if sp == "reed" or sp == "bush" else TREE_NEAR)
		for key in chunks:
			var items: Array = chunks[key]
			_mmi(near_mesh, items, 0.0, near_end, not grass)
			if far_mesh != null:
				_mmi(far_mesh, items, near_end, 2400.0 if sp != "reed" and sp != "bush" else 350.0, false)
			if TRUNK_R.has(sp):
				_trunks(items, float(TRUNK_R[sp]))


func _mmi(mesh: Mesh, items: Array, begin: float, end: float, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in range(items.size()):
		mm.set_instance_transform(i, items[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.add_to_group("perf_veg")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if begin > 0.0:
		mi.visibility_range_begin = begin
		mi.visibility_range_begin_margin = 8.0
	mi.visibility_range_end = end
	mi.visibility_range_end_margin = 8.0
	w.add_child(mi)


## Troncs : collisions cylindriques (un corps statique par zone).
func _trunks(items: Array, r: float) -> void:
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 3.0
	for xf in items:
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = (xf as Transform3D).origin + Vector3(0, 1.5, 0)
		body.add_child(cs)
	w.add_child(body)

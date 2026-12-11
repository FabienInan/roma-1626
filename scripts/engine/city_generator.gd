class_name CityGenerator
extends RefCounted
## Moteur de génération de ville historique. Il lit un CityPack (données datées et sourcées : rues, places,
## édifices connus, zones réservées, typologie) et construit le tissu urbain : rues courbes, places, édifices
## connus, maisons générées selon la typologie, murs d'enclos, jardins. Aucune coordonnée en dur : tout vient
## du paquet, à l'année du paquet. Chaque élément est enregistré avec son niveau de preuve (WorldBuilder.add_evidence).

const CELL := 1.0
const FLOOR_H := 4.0
const STREET_Y := 0.05
const HASH := 24.0
var CHUNK := 120.0                        # taille des zones de fusion des murs et des toits (m)
var _occ: Dictionary = {}                 # zone -> [sommets, indices] des volumes occulteurs

var w: WorldBuilder
var pack: CityPack
var rng: RandomNumberGenerator
var gx0 := 0.0
var gz0 := 0.0
var gw := 0
var gh_cells := 0
var grid := PackedByteArray()            # 0 libre, 1 rue/place, 2 réservé (monument, fleuve)
var streets: Array[Dictionary] = []
var piazzas: Array[PackedVector2Array] = []
var placed: Array[Dictionary] = []       # parcelles bâties (OBB)
var building_polys: Array[PackedVector2Array] = []
var houses: Array[Dictionary] = []       # maisons générées (pour la vue des preuves)
var portico_spots: Array[Transform3D] = []
var wall_spots: Array[Transform3D] = []
var stats := {"front": 0, "infill": 0, "garden": 0, "farm": 0, "doors": 0}
var typo: Dictionary = {}

var _sample_pos := PackedVector2Array()
var _sample_tan := PackedVector2Array()
var _sample_hw := PackedFloat32Array()
var _sample_street := PackedInt32Array()
var _sample_hash: Dictionary = {}
var _hash: Dictionary = {}
var _cur_chunk := Vector2i.ZERO
var _last_h := 0.0
var _wall_batches: Dictionary = {}
var _roof_batches: Dictionary = {}
var _roof_mats: Array[ShaderMaterial] = []
var _vd_wall: ShaderMaterial
var _wall_color := Color.WHITE
var _cur_seed := 0.0
var _gh := 4.0    # hauteur du rez-de-chaussée de la maison en cours
var _uh := 3.4    # hauteur d'un étage courant
var arch_spots: Array[Transform3D] = []
var _dkits: Dictionary = {}                # zone -> ArchKit (moulures des maisons, portée limitée)
var _trav: Material
var palazzetti := 0
var _has_cornice := false
var laundry_lines := 0
var split_count := 0
var attic_count := 0
var gallery_count := 0
var palazzo_spots: Array = []            # [façade, normale, hauteur] (vues de contrôle)

const WALL_PALETTE := ["d9b382", "c98f60", "e8d4a8", "c9825f", "c2a878", "d6a27a", "e3c49a", "b98760", "d9c2a0",
	"c8a07a", "d19a6a", "b9705a", "cfc2a6", "a89878", "c7b48e", "e0cba8", "bf9a6e", "d8b58c"]


# ================================================================ Point d'entrée

func build(world: WorldBuilder, city_pack: CityPack) -> void:
	if OS.get_environment("ROMA_CHUNK") != "":
		CHUNK = float(OS.get_environment("ROMA_CHUNK"))
	w = world
	pack = city_pack
	rng = w.rng
	typo = pack.section("typology")
	var b := pack.bounds()
	gx0 = b.position.x
	gz0 = b.position.y
	gw = int(ceil(b.size.x / CELL))
	gh_cells = int(ceil(b.size.y / CELL))
	grid.resize(gw * gh_cells)
	grid.fill(0)
	_vd_wall = w._sh("res://shaders/wall.gdshader", {"use_vertex_data": true})
	for col in ["9a5a44", "8a4e3a", "a86a4c"]:
		_roof_mats.append(w._sh("res://shaders/roof.gdshader", {"tile_color": Color(col), "use_vertex_data": true}))
	var t0 := Time.get_ticks_msec()
	_define_plan()
	_rasterize()
	_build_ground_surfaces()
	_place_specials()
	_place_frontage()
	var regions: Dictionary = pack.section("regions")
	for r in regions.get("infill", []):
		_place_infill(pack.rect(r["rect"]), int(r.get("attempts", 1000)))
	_place_fringe()
	_place_arches()
	_place_lamps()
	_laundry()
	_piazza_props()
	_flush_batches()
	print("[VILLE] %s : corps décalés %d, attiques %d, galeries %d, linges %d, palazzetti %d, front de rue %d, intercalaires %d, fermes %d, jardins %d, tours %d, passages voûtés %d, murs d'enclos %d (%d ms)" % [
		String(pack.meta().get("name", "?")), split_count, attic_count, gallery_count, laundry_lines, palazzetti, stats["front"], stats["infill"], stats["farm"], stats["garden"],
		int(stats.get("tower", 0)), int(stats.get("arches", 0)), int(stats.get("walls", 0)), Time.get_ticks_msec() - t0])


func _set_chunk(p: Vector2) -> void:
	_cur_chunk = Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))


static func poly_center(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for p in poly:
		c += p
	return c / maxf(1.0, float(poly.size()))


static func poly_extent(poly: PackedVector2Array) -> Vector2:
	var mn := poly[0]
	var mx := poly[0]
	for p in poly:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	return mx - mn


# ================================================================ Plan : rues et places (depuis le paquet)

func _define_plan() -> void:
	for p in pack.list("piazzas"):
		var poly := pack.poly(p["poly"])
		piazzas.append(poly)
		var pc := poly_center(poly)
		var pe := poly_extent(poly)
		w.add_evidence(String(p["name"]), String(p.get("evidence", "inferred")), p.get("sources", []),
			Vector3(pc.x, 0.2, pc.y), Vector3(pe.x, 0.4, pe.y), String(p.get("note", "")), "place")
	for s in pack.list("streets"):
		var ctrl: Array = []
		for c in s["ctrl"]:
			ctrl.append(pack.v2(c))
		_add_street(String(s["name"]), String(s.get("zone", "")), ctrl, float(s.get("width", 5.0)),
			bool(s.get("frontage", true)), float(s.get("portico", 0.0)))
		var st: Dictionary = streets[streets.size() - 1]
		st["evidence"] = String(s.get("evidence", "inferred"))
		st["sources"] = s.get("sources", [])
		st["note"] = String(s.get("note", ""))
	# Échantillons des axes de rue, indexés spatialement (requêtes de proximité rapides)
	for si in range(streets.size()):
		var pts: PackedVector2Array = streets[si]["pts"]
		for i in range(0, pts.size(), 3):
			var prev := pts[maxi(i - 1, 0)]
			var next := pts[mini(i + 1, pts.size() - 1)]
			var idx := _sample_pos.size()
			_sample_pos.append(pts[i])
			_sample_tan.append((next - prev).normalized())
			_sample_hw.append(streets[si]["hw"])
			_sample_street.append(si)
			var key := Vector2i(floori(pts[i].x / 40.0), floori(pts[i].y / 40.0))
			if not _sample_hash.has(key):
				_sample_hash[key] = []
			_sample_hash[key].append(idx)


func _cr(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _add_street(sname: String, zone: String, ctrl: Array, width: float, frontage: bool, portico: float = 0.0) -> void:
	var pts := PackedVector2Array()
	var ctrl_idx: Array[int] = []
	for i in range(ctrl.size() - 1):
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		var n := maxi(2, ceili(p1.distance_to(p2) / 2.5))
		for k in range(n):
			if k == 0:
				ctrl_idx.append(pts.size())
			pts.append(p1 if k == 0 else _cr(p0, p1, p2, p3, float(k) / float(n)))
	ctrl_idx.append(pts.size())
	pts.append(ctrl[ctrl.size() - 1])
	var cum := PackedFloat32Array()
	cum.append(0.0)
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
	streets.append({
		"name": sname, "zone": zone, "pts": pts, "cum": cum, "len": cum[cum.size() - 1],
		"hw": width * 0.5, "ctrl_idx": ctrl_idx, "frontage": frontage, "portico": portico})


## Position et tangente à l'abscisse curviligne s.
func _frame(s: Dictionary, dist: float) -> Dictionary:
	var cum: PackedFloat32Array = s["cum"]
	var pts: PackedVector2Array = s["pts"]
	var i := 0
	var hi := cum.size() - 1
	while i < hi - 1 and cum[i + 1] < dist:
		i += 1
	var seg := maxf(cum[i + 1] - cum[i], 0.0001)
	var t := clampf((dist - cum[i]) / seg, 0.0, 1.0)
	return {"pos": pts[i].lerp(pts[i + 1], t), "tan": (pts[i + 1] - pts[i]).normalized()}


func _street_by_name(sname: String) -> Dictionary:
	for s in streets:
		if s["name"] == sname:
			return s
	return {}


## Abscisse curviligne du point de la rue le plus proche de x (rues orientées est-ouest).
func _s_at_x(s: Dictionary, x: float) -> float:
	var pts: PackedVector2Array = s["pts"]
	var cum: PackedFloat32Array = s["cum"]
	var best := 0
	for i in range(pts.size()):
		if absf(pts[i].x - x) < absf(pts[best].x - x):
			best = i
	return cum[best]



# ================================================================ Grille d'occupation

# ================================================================ Grille d'occupation

func _idx(ix: int, iz: int) -> int:
	return iz * gw + ix


func _mark_disc(c: Vector2, r: float, v: int) -> void:
	var x0 := maxi(0, floori((c.x - r - gx0) / CELL))
	var x1 := mini(gw - 1, floori((c.x + r - gx0) / CELL))
	var z0 := maxi(0, floori((c.y - r - gz0) / CELL))
	var z1 := mini(gh_cells - 1, floori((c.y + r - gz0) / CELL))
	var r2 := r * r
	for iz in range(z0, z1 + 1):
		var pz := gz0 + (iz + 0.5) * CELL - c.y
		for ix in range(x0, x1 + 1):
			var px := gx0 + (ix + 0.5) * CELL - c.x
			if px * px + pz * pz <= r2:
				grid[_idx(ix, iz)] = v


func _mark_rect(r: Rect2, v: int) -> void:
	var x0 := maxi(0, floori((r.position.x - gx0) / CELL))
	var x1 := mini(gw - 1, floori((r.end.x - gx0) / CELL))
	var z0 := maxi(0, floori((r.position.y - gz0) / CELL))
	var z1 := mini(gh_cells - 1, floori((r.end.y - gz0) / CELL))
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			grid[_idx(ix, iz)] = v


func _mark_poly(poly: PackedVector2Array, v: int) -> void:
	var mn := poly[0]
	var mx := poly[0]
	for p in poly:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	var x0 := maxi(0, floori((mn.x - gx0) / CELL))
	var x1 := mini(gw - 1, floori((mx.x - gx0) / CELL))
	var z0 := maxi(0, floori((mn.y - gz0) / CELL))
	var z1 := mini(gh_cells - 1, floori((mx.y - gz0) / CELL))
	for iz in range(z0, z1 + 1):
		for ix in range(x0, x1 + 1):
			var p := Vector2(gx0 + (ix + 0.5) * CELL, gz0 + (iz + 0.5) * CELL)
			if Geometry2D.is_point_in_polygon(p, poly):
				grid[_idx(ix, iz)] = v


func _rasterize() -> void:
	# Zones réservées aux monuments (paquet)
	for r in pack.list("reserve"):
		if r.has("rect"):
			_mark_rect(pack.rect(r["rect"]), 2)
		elif r.has("poly"):
			_mark_poly(pack.poly(r["poly"]), 2)
	# Le fleuve et ses berges ne se bâtissent pas
	var rv: Dictionary = pack.section("river")
	var rr := float(rv.get("half_width", 40.0)) + float(rv.get("bank", 12.0)) + 4.0
	var rp: PackedVector2Array = w.river_pts
	for i in range(rp.size() - 1):
		var a := rp[i]
		var b := rp[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 15.0))
		for k in range(n + 1):
			_mark_disc(a.lerp(b, float(k) / float(n)), rr, 2)
	for p in piazzas:
		_mark_poly(p, 1)
	for s in streets:
		var pts: PackedVector2Array = s["pts"]
		var hw: float = s["hw"]
		for i in range(pts.size()):
			_mark_disc(pts[i], hw + 0.05, 1)
			if i + 1 < pts.size():
				_mark_disc(pts[i].lerp(pts[i + 1], 0.5), hw + 0.05, 1)


func _free_static(c: Vector2, half: Vector2, ang: float, margin: float) -> bool:
	var ex := Vector2(cos(ang), -sin(ang))
	var ez := Vector2(sin(ang), cos(ang))
	var hx := half.x + margin
	var hz := half.y + margin
	var ext_x := absf(ex.x) * hx + absf(ez.x) * hz
	var ext_z := absf(ex.y) * hx + absf(ez.y) * hz
	var x0 := floori((c.x - ext_x - gx0) / CELL)
	var x1 := floori((c.x + ext_x - gx0) / CELL)
	var z0 := floori((c.y - ext_z - gz0) / CELL)
	var z1 := floori((c.y + ext_z - gz0) / CELL)
	if x0 < 0 or z0 < 0 or x1 >= gw or z1 >= gh_cells:
		return false
	for iz in range(z0, z1 + 1):
		var pz := gz0 + (iz + 0.5) * CELL - c.y
		for ix in range(x0, x1 + 1):
			var px := gx0 + (ix + 0.5) * CELL - c.x
			var lx := px * ex.x + pz * ex.y
			var lz := px * ez.x + pz * ez.y
			if absf(lx) <= hx and absf(lz) <= hz and grid[_idx(ix, iz)] != 0:
				return false
	return true

func _hash_keys(c: Vector2, r: float) -> Array:
	var out: Array = []
	for ix in range(floori((c.x - r) / HASH), floori((c.x + r) / HASH) + 1):
		for iz in range(floori((c.y - r) / HASH), floori((c.y + r) / HASH) + 1):
			out.append(Vector2i(ix, iz))
	return out


func _candidates(c: Vector2, r: float) -> Dictionary:
	var out: Dictionary = {}
	for key in _hash_keys(c, r):
		if _hash.has(key):
			for i in _hash[key]:
				out[i] = true
	return out


func _free_placed(c: Vector2, half: Vector2, ang: float, margin: float) -> bool:
	var ex := Vector2(cos(ang), -sin(ang))
	var ez := Vector2(sin(ang), cos(ang))
	var h := half + Vector2(margin, margin)
	var r := h.length()
	for i in _candidates(c, r + 20.0):
		var p: Dictionary = placed[i]
		var d: Vector2 = p["c"] - c
		if d.length() > r + float(p["r"]):
			continue
		var ph: Vector2 = p["h"]
		var pex: Vector2 = p["ex"]
		var pez: Vector2 = p["ez"]
		var overlap := true
		for a in [ex, ez, pex, pez]:
			var a2: Vector2 = a
			var r1 := h.x * absf(ex.dot(a2)) + h.y * absf(ez.dot(a2))
			var r2 := ph.x * absf(pex.dot(a2)) + ph.y * absf(pez.dot(a2))
			if absf(d.dot(a2)) >= r1 + r2:
				overlap = false
				break
		if overlap:
			return false
	return true


func _register(c: Vector2, half: Vector2, ang: float) -> void:
	var ex := Vector2(cos(ang), -sin(ang))
	var ez := Vector2(sin(ang), cos(ang))
	var idx := placed.size()
	placed.append({"c": c, "h": half, "ex": ex, "ez": ez, "r": half.length()})
	for key in _hash_keys(c, half.length()):
		if not _hash.has(key):
			_hash[key] = []
		_hash[key].append(idx)
	var poly := PackedVector2Array([
		c - ex * half.x - ez * half.y, c + ex * half.x - ez * half.y,
		c + ex * half.x + ez * half.y, c - ex * half.x + ez * half.y])
	building_polys.append(poly)


func is_inside_building(p: Vector2, margin: float = 0.0) -> bool:
	for i in _candidates(p, margin + 1.0):
		var o: Dictionary = placed[i]
		var d: Vector2 = p - (o["c"] as Vector2)
		if d.length() > float(o["r"]) + margin:
			continue
		var h: Vector2 = o["h"]
		if absf(d.dot(o["ex"])) <= h.x + margin and absf(d.dot(o["ez"])) <= h.y + margin:
			return true
	return false


# ================================================================ Géométrie fusionnée (murs, toits)

## Lot de géométrie par matériau ET par zone de 120 m (le moteur peut écarter les zones hors champ).
func _batch(dict: Dictionary, mat: Material) -> SurfaceTool:
	if not dict.has(mat):
		dict[mat] = {}
	var per: Dictionary = dict[mat]
	if not per.has(_cur_chunk):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		per[_cur_chunk] = st
	return per[_cur_chunk]


## Triangle orienté pour que la face avant (sens horaire dans Godot) regarde dans la direction n.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3,
		col: Color = Color.WHITE, ua: Vector2 = Vector2.ZERO, ub: Vector2 = Vector2.ZERO, uc: Vector2 = Vector2.ZERO,
		with_uv: bool = false) -> void:
	var vb := b
	var vc := c
	var ub2 := ub
	var uc2 := uc
	if (b - a).cross(c - a).dot(n) > 0.0:
		vb = c
		vc = b
		ub2 = uc
		uc2 = ub
	var pts := [a, vb, vc]
	var uvs := [ua, ub2, uc2]
	for i in range(3):
		st.set_normal(n)
		if with_uv:
			st.set_color(col)
			st.set_uv(uvs[i])
			st.set_uv2(Vector2(_cur_seed, 0.0))
		else:
			st.set_color(_wall_color)
			st.set_uv(Vector2(_gh, _uh))
		st.add_vertex(pts[i])


## Boîte (sans face du dessous) dans le repère xf ; center = centre local.
func _box_xf(st: SurfaceTool, xf: Transform3D, center: Vector3, size: Vector3, bottom: bool = false) -> void:
	var h := size * 0.5
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for ai in range(3):
		for sgn in [-1.0, 1.0]:
			if ai == 1 and sgn < 0.0 and not bottom:
				continue
			var n: Vector3 = axes[ai] * sgn
			var u: Vector3 = axes[(ai + 1) % 3]
			var v: Vector3 = axes[(ai + 2) % 3]
			var hn: float = h[ai]
			var hu: float = h[(ai + 1) % 3]
			var hv: float = h[(ai + 2) % 3]
			var p0: Vector3 = xf * (center + n * hn - u * hu - v * hv)
			var p1: Vector3 = xf * (center + n * hn + u * hu - v * hv)
			var p2: Vector3 = xf * (center + n * hn + u * hu + v * hv)
			var p3: Vector3 = xf * (center + n * hn - u * hu + v * hv)
			var nw := (xf.basis * n).normalized()
			_tri(st, p0, p1, p2, nw)
			_tri(st, p0, p2, p3, nw)


func _collider(xf: Transform3D, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.transform = xf
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = center
	body.add_child(cs)
	w.add_child(body)


func _rp(xf: Transform3D, ridge_x: bool, c: float, y: float, a: float) -> Vector3:
	return xf * (Vector3(a, y, c) if ridge_x else Vector3(c, y, a))


## Toit à deux pentes (pignons dans le lot des murs) ou à croupes (quatre pans), pente variable.
func _roof(xf: Transform3D, hx: float, hz: float, base_y: float, wall: Material, roof: Material, hip: bool = false) -> Dictionary:
	var ridge_x := hx >= hz
	var wa := hx if ridge_x else hz
	var wc := hz if ridge_x else hx
	var ea := wa + 0.35
	var ec := wc + 0.5
	var slope := tan(deg_to_rad(rng.randf_range(16.0, 30.0)))
	var rh := ec * slope
	var sin_t := rh / sqrt(rh * rh + ec * ec)
	var off := rng.randf_range(0.0, 9.0)
	var rl := ea if not hip else maxf(ea - ec, 0.15)
	var rst := _batch(_roof_batches, roof)
	var el0 := _rp(xf, ridge_x, -ec, base_y, -ea)
	var el1 := _rp(xf, ridge_x, -ec, base_y, ea)
	var er0 := _rp(xf, ridge_x, ec, base_y, -ea)
	var er1 := _rp(xf, ridge_x, ec, base_y, ea)
	var rg0 := _rp(xf, ridge_x, 0.0, base_y + rh, -rl)
	var rg1 := _rp(xf, ridge_x, 0.0, base_y + rh, rl)
	var ln_l := Vector3(-rh, ec, 0.0).normalized() * 0.5 + Vector3(0.5, 0.5, 0.5)
	var ln_r := Vector3(rh, ec, 0.0).normalized() * 0.5 + Vector3(0.5, 0.5, 0.5)
	var col_l := Color(ln_l.x, ln_l.y, ln_l.z, 1.0)
	var col_r := Color(ln_r.x, ln_r.y, ln_r.z, 1.0)
	var n_l := (el1 - el0).cross(rg1 - el0).normalized()
	if n_l.y < 0.0:
		n_l = -n_l
	var n_r := (er1 - er0).cross(rg1 - er0).normalized()
	if n_r.y < 0.0:
		n_r = -n_r
	var uv_e0 := Vector2(-ea + off, 0.0)
	var uv_e1 := Vector2(ea + off, 0.0)
	var uv_r0 := Vector2(-rl + off, rh / sin_t)
	var uv_r1 := Vector2(rl + off, rh / sin_t)
	_tri(rst, el0, el1, rg1, n_l, col_l, uv_e0, uv_e1, uv_r1, true)
	_tri(rst, el0, rg1, rg0, n_l, col_l, uv_e0, uv_r1, uv_r0, true)
	_tri(rst, er0, er1, rg1, n_r, col_r, uv_e0, uv_e1, uv_r1, true)
	_tri(rst, er0, rg1, rg0, n_r, col_r, uv_e0, uv_r1, uv_r0, true)
	if hip:
		# Croupes : deux triangles inclinés aux extrémités
		for end in [-1.0, 1.0]:
			var ea0 := _rp(xf, ridge_x, -ec, base_y, ea * end)
			var ea1 := _rp(xf, ridge_x, ec, base_y, ea * end)
			var rge := _rp(xf, ridge_x, 0.0, base_y + rh, rl * end)
			var nn := (ea1 - ea0).cross(rge - ea0).normalized()
			if nn.y < 0.0:
				nn = -nn
			_tri(rst, ea0, ea1, rge, nn, col_l, Vector2(-ec + off, 0.0), Vector2(ec + off, 0.0), Vector2(off, rh / sin_t), true)
	else:
		# Pignons (au droit des murs) dans le lot des murs
		var wst := _batch(_wall_batches, wall)
		for sgn in [-1.0, 1.0]:
			var ga := _rp(xf, ridge_x, -wc, base_y, wa * sgn)
			var gb := _rp(xf, ridge_x, wc, base_y, wa * sgn)
			var gc := _rp(xf, ridge_x, 0.0, base_y + rh, wa * sgn)
			var gn := (xf.basis * (Vector3(sgn, 0, 0) if ridge_x else Vector3(0, 0, sgn))).normalized()
			_tri(wst, ga, gb, gc, gn)
	_roof_details(xf, ridge_x, ea, ec, wa, wc, base_y, rh, rl, hip, n_l, n_r)
	if not hip and ridge_x and ec >= 3.2 and wa >= 2.8 and rng.randf() < 0.22:
		_dormer(xf, rng.randf_range(-wa + 1.4, wa - 1.4), ec, base_y, slope)
	return {"ridge_x": ridge_x, "wa": wa, "wc": wc, "ec": ec, "slope": slope, "rh": rh, "rl": rl, "hip": hip}


## Tuiles canal de rive le long des égouts, tuiles faîtières, abouts de chevrons (maisons sans corniche).
func _roof_details(xf: Transform3D, ridge_x: bool, ea: float, ec: float, wa: float, wc: float, base_y: float, rh: float, rl: float,
		hip: bool, n_l: Vector3, n_r: Vector3) -> void:
	for sgn in [-1.0, 1.0]:
		var e0 := _rp(xf, ridge_x, ec * float(sgn), base_y, -ea)
		var e1 := _rp(xf, ridge_x, ec * float(sgn), base_y, ea)
		var outward := (_rp(xf, ridge_x, (ec + 1.0) * float(sgn), base_y, 0.0) - _rp(xf, ridge_x, ec * float(sgn), base_y, 0.0)).normalized()
		var n: Vector3 = n_r if sgn > 0.0 else n_l
		_strip_line(w._eaves, e0, e1, n, outward, -0.12)
		if not _has_cornice:
			var r0 := _rp(xf, ridge_x, wc * float(sgn), base_y - 0.12, -wa)
			var r1 := _rp(xf, ridge_x, wc * float(sgn), base_y - 0.12, wa)
			var along := (r1 - r0).normalized()
			var cnt := maxi(1, int(round(r0.distance_to(r1) / 2.0)))
			for i in range(cnt):
				var p := r0.lerp(r1, (float(i) + 0.5) / float(cnt))
				var bx := Vector3.UP.cross(outward)
				w._rafters.append(Transform3D(Basis(bx, Vector3.UP, outward).scaled(Vector3(r0.distance_to(r1) / float(cnt) / 2.0, 1.0, 1.0)), p))
	if hip:
		for end in [-1.0, 1.0]:
			var h0 := _rp(xf, ridge_x, -ec, base_y, ea * float(end))
			var h1 := _rp(xf, ridge_x, ec, base_y, ea * float(end))
			var rge := _rp(xf, ridge_x, 0.0, base_y + rh, rl * float(end))
			var outw := (_rp(xf, ridge_x, 0.0, base_y, (ea + 1.0) * float(end)) - _rp(xf, ridge_x, 0.0, base_y, ea * float(end))).normalized()
			var nn := (h1 - h0).cross(rge - h0).normalized()
			if nn.y < 0.0:
				nn = -nn
			_strip_line(w._eaves, h0, h1, nn, outw, -0.12)
	# faîtage
	var g0 := _rp(xf, ridge_x, 0.0, base_y + rh + 0.02, -rl)
	var g1 := _rp(xf, ridge_x, 0.0, base_y + rh + 0.02, rl)
	var gl := g0.distance_to(g1)
	if gl > 0.5:
		var ga := (g1 - g0) / gl
		var gz := ga.cross(Vector3.UP).normalized()
		var cnt2 := maxi(1, int(round(gl / 2.0)))
		for i in range(cnt2):
			w._ridges.append(Transform3D(Basis(ga, Vector3.UP, gz).scaled(Vector3(gl / float(cnt2) / 2.0, 1.0, 1.0)), g0.lerp(g1, (float(i) + 0.5) / float(cnt2))))


## Bandes de 2 m posées le long d'un égout, dans le plan du toit (normale n), tournées vers `outward`.
func _strip_line(list: Array, e0: Vector3, e1: Vector3, n: Vector3, outward: Vector3, inset: float) -> void:
	var ln := e0.distance_to(e1)
	var cnt := maxi(1, int(round(ln / 2.0)))
	var down := (outward - n * n.dot(outward)).normalized()
	var xax := n.cross(down).normalized()
	var basis := Basis(xax, n, down).scaled(Vector3(ln / float(cnt) / 2.0, 1.0, 1.0))
	for i in range(cnt):
		var p := e0.lerp(e1, (float(i) + 0.5) / float(cnt)) + down * inset + n * 0.02
		list.append(Transform3D(basis, p))

# ================================================================ Bâtiments

func _pick_color() -> Color:
	var base := Color(WALL_PALETTE[rng.randi() % WALL_PALETTE.size()])
	var hue := fposmod(base.h + rng.randf_range(-0.02, 0.02), 1.0)
	var sat := clampf(base.s + rng.randf_range(-0.12, 0.1), 0.1, 0.8)
	var val := clampf(base.v + rng.randf_range(-0.1, 0.08), 0.45, 0.97)
	return Color.from_hsv(hue, sat, val)


## Graine produisant un style de façade donné (voir wall.gdshader : fract(graine * 7,31)).
func _seed_for(style: String) -> float:
	for i in range(300):
		var sd := rng.randf()
		var ft := fmod(sd * 7.31, 1.0)
		match style:
			"plaster":
				if ft < 0.67 and fmod(sd * 3.17, 1.0) < 0.8:
					return sd
			"brick":
				if ft >= 0.67 and ft < 0.81:
					return sd
			"ashlar":
				if ft >= 0.81 and ft < 0.91:
					return sd
			"rubble":
				if ft >= 0.91:
					return sd
	return rng.randf()


func _pick_floors(core: bool) -> int:
	var weights: Array = typo.get("floors_core" if core else "floors_edge", [0.1, 0.45, 0.35, 0.1])
	var r := rng.randf()
	var acc := 0.0
	for i in range(weights.size()):
		acc += float(weights[i])
		if r < acc:
			return i + 1
	return weights.size()


## Hauteur totale (m) d'une maison de `n` étages avec le gabarit courant.
func _height(n: int) -> float:
	return _gh + (n - 1) * _uh


func _make_building(c: Vector2, size: Vector2, ang: float, floors: int, wall: Material, roof: Material, opts: Dictionary = {}) -> void:
	# Corps décalés : une même parcelle bâtie en deux volumes de hauteurs (et parfois de profondeurs) différentes,
	# même enduit et même style, comme une maison agrandie au fil des générations
	if not bool(opts.get("tower", false)) and not opts.has("name") and not bool(opts.get("no_split", false)) \
			and size.x >= 9.0 and floors >= 2 and rng.randf() < 0.34:
		var t := rng.randf_range(0.38, 0.62)
		var w1 := size.x * t
		var w2 := size.x - w1
		var ax := Vector2(cos(ang), -sin(ang))
		var az := Vector2(sin(ang), cos(ang))
		var col: Color = opts["color"] if opts.has("color") else _pick_color()
		var sd := rng.randf()
		var f2 := clampi(floors + (1 if rng.randf() < 0.55 else -1), 1, 5)
		var d2 := size.y * (rng.randf_range(0.72, 0.9) if rng.randf() < 0.45 else 1.0)
		var o1: Dictionary = opts.duplicate()
		var o2: Dictionary = opts.duplicate()
		for o in [o1, o2]:
			o["no_split"] = true
			o["color"] = col
			o["fixed_seed"] = sd
		o1["free_p"] = false
		o2["free_m"] = false
		split_count += 1
		_make_building(c + ax * (-size.x * 0.5 + w1 * 0.5), Vector2(w1, size.y), ang, floors, wall, roof, o1)
		_make_building(c + ax * (size.x * 0.5 - w2 * 0.5) + az * ((size.y - d2) * 0.5), Vector2(w2, d2), ang, f2, wall, roof, o2)
		return
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var xf := Transform3D(Basis(Vector3.UP, ang), Vector3(c.x, 0.0, c.y))
	_set_chunk(c)
	_register(c, Vector2(hx, hz), ang)
	var tower := bool(opts.get("tower", false))
	# Gabarit propre à la maison (typologie du paquet) : rez-de-chaussée haut (boutique), étages plus bas
	var g_rng: Array = typo.get("ground_h", [3.7, 4.7])
	var u_rng: Array = typo.get("upper_h", [2.9, 3.6])
	_gh = rng.randf_range(float(g_rng[0]), float(g_rng[1])) if not tower else rng.randf_range(4.2, 5.0)
	_uh = rng.randf_range(float(u_rng[0]), float(u_rng[1]))
	if tower:
		floors = rng.randi_range(5, 6)
	var h := _height(floors)
	_last_h = h
	if not opts.has("name"):
		houses.append({"c": c, "half": Vector2(hx, hz), "ang": ang, "h": h})
	# Chaque maison a sa couleur et son style de façade (graine dans l'alpha des sommets)
	var style := String(opts.get("style", ""))
	_cur_seed = _seed_for(style) if style != "" else rng.randf()
	if opts.has("fixed_seed"):
		_cur_seed = float(opts["fixed_seed"])
	var base_col: Color = opts["color"] if opts.has("color") else _pick_color()
	_wall_color = Color(base_col.r, base_col.g, base_col.b, _cur_seed)
	wall = _vd_wall
	var wst := _batch(_wall_batches, wall)
	var door_side := int(opts.get("door_side", -1))
	var commercial := bool(opts.get("commercial", false))
	var free_m := bool(opts.get("free_m", false))
	var free_p := bool(opts.get("free_p", false))
	var pd := 2.3
	var portico := false
	var jetty := 0.0
	if not tower and door_side == 0 and commercial and floors >= 2 and size.x >= 6.4 and size.y >= pd + 5.0:
		if rng.randf() < float(opts.get("portico_p", 0.0)):
			portico = true
		elif floors >= 3 and hx >= hz and rng.randf() < 0.35:
			jetty = 0.45
	var attic := not tower and not portico and jetty == 0.0 and floors >= 3 and size.y >= 7.0 and rng.randf() < 0.22
	var hb := h - _uh if attic else h
	if attic:
		attic_count += 1
	if portico:
		# Rez-de-chaussée en retrait derrière des arcades, étages à l'aplomb de la rue
		_box_xf(wst, xf, Vector3(0, _gh + (h - _gh) * 0.5, 0), Vector3(size.x, h - _gh, size.y), true)
		_box_xf(wst, xf, Vector3(0, _gh * 0.5, pd * 0.5), Vector3(size.x, _gh, size.y - pd))
		_collider(xf, Vector3(0, _gh * 0.5, pd * 0.5), Vector3(size.x, _gh, size.y - pd))
		_collider(xf, Vector3(0, _gh + (h - _gh) * 0.5, 0), Vector3(size.x, h - _gh, size.y))
		_arcade(xf, hx, hz, pd)
		portico_spots.append(Transform3D(xf.basis * Basis(Vector3.UP, PI), xf * Vector3(0, 0, -hz)))
	else:
		_box_xf(wst, xf, Vector3(0, hb * 0.5, 0), Vector3(size.x, hb, size.y))
		_collider(xf, Vector3(0, hb * 0.5, 0), Vector3(size.x, hb, size.y))
		_add_occluder(xf, size, hb)
		if jetty > 0.0:
			# Étages en surplomb (sporto) sur poutres
			_box_xf(wst, xf, Vector3(0, _gh + (h - _gh) * 0.5, -hz - jetty * 0.5), Vector3(size.x, h - _gh, jetty), true)
			var wood_st := _batch(_wall_batches, w.mats["wood"])
			var nb := maxi(2, int(size.x / 1.5))
			for i in range(nb):
				var bx := -hx + (i + 0.5) * size.x / float(nb)
				_box_xf(wood_st, xf, Vector3(bx, _gh - 0.2, -hz - jetty * 0.5), Vector3(0.22, 0.4, jetty))
	# Palazzetto : grande parcelle, au moins trois niveaux (générateur de palais)
	var palazzo := not tower and not portico and not attic and jetty == 0.0 and ((floors >= 3 and size.x >= 9.5 and rng.randf() < 0.55)
		or (floors >= 2 and size.x >= 14.0 and rng.randf() < 0.6))
	if palazzo:
		palazzetti += 1
		palazzo_spots.append([xf * Vector3(0, 0, -hz), xf.basis * Vector3(0, 0, -1), h])
	if not tower:
		_moldings(xf, hx, hz, hb, floors - (1 if attic else 0), palazzo, portico)
	var rd := {}
	var hip := false
	if tower:
		_crenellate(xf, hx, hz, h)
	elif attic:
		_attic(xf, hx, hz, hb, wall, roof, free_m, free_p)
	else:
		hip = rng.randf() < (0.45 if (free_m and free_p) else 0.12)
		rd = _roof(xf, hx, hz, h, wall, roof, hip)
	if opts.get("windows", true):
		_gen_windows(xf, hx, hz, floors - (1 if attic else 0), door_side, free_m, free_p, {"palazzo": palazzo,
			"recess": pd if portico else 0.0, "jetty": jetty, "shops": commercial and not tower,
			"balcony_p": 0.16 if commercial and not tower else 0.05, "tower": tower, "wide": size.x >= 7.0})
	if not tower and not portico and jetty == 0.0 and not palazzo and floors >= 2 and size.x >= 5.0 and rng.randf() < 0.14:
		_gallery(xf, hx, hz, _gh + (_uh if floors >= 3 and rng.randf() < 0.4 else 0.0))
	if not tower and not portico and not palazzo and rng.randf() < 0.12:
		_buttresses(xf, hx, hz, minf(_gh + 1.2, hb - 0.8))
	if not tower and rng.randf() < 0.14:
		_shed(xf, hx, hz)
	if not tower and door_side == 0 and (free_m or free_p) and floors >= 2 and rng.randf() < 0.3:
		var sx := (hx - 1.0) if free_p else -(hx - 1.0)
		w._shrines.append(Transform3D(xf.basis * Basis(Vector3.UP, PI), xf * Vector3(sx, _gh + 0.55, -hz - (jetty if jetty > 0.0 else 0.0))))
	if not tower and not attic and opts.get("chimney", true) and rng.randf() < 0.6:
		var span := float(rd["wa"]) * 0.55 if not hip else float(rd["rl"]) * 0.8
		var cc := rng.randf_range(-0.3, 0.3) * float(rd["ec"])
		var ca := rng.randf_range(-span, span)
		var y_r := h + (float(rd["ec"]) - absf(cc)) * float(rd["slope"])
		var local := Vector3(ca, y_r + 0.7, cc) if rd["ridge_x"] else Vector3(cc, y_r + 0.7, ca)
		_box_xf(_batch(_wall_batches, w.mats["brick"]), xf, local, Vector3(0.75, 2.2, 0.75))
	if not tower and not attic and not hip and opts.get("altana", true) and floors >= 3 and bool(rd["ridge_x"]) and size.x >= 8.0 and rng.randf() < 0.16:
		_altana(xf, h, rd, rng.randf_range(-hx + 2.4, hx - 2.4), wall, roof)
	if not tower and opts.get("annex", false):
		# Corps de bâtiment ajoutés au fil des siècles : une ou deux ailes sur l'arrière
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		if rng.randf() < 0.6 and _make_wing(xf, ang, hx, hz, floors, wall, roof, side):
			if rng.randf() < 0.3:
				_make_wing(xf, ang, hx, hz, floors, wall, roof, -side)
	if door_side < 0 and free_p and size.y >= 6.0 and rng.randf() < 0.25 and not tower:
		_stairs(xf, hx, hz)


## Corniche à mâchicoulis et créneaux (maison-tour).
func _crenellate(xf: Transform3D, hx: float, hz: float, h: float) -> void:
	var st := _batch(_wall_batches, w.mats["stone"])
	_box_xf(st, xf, Vector3(0, h + 0.05, 0), Vector3(hx * 2.0 + 0.7, 0.5, hz * 2.0 + 0.7), true)
	var y := h + 0.3 + 0.5
	for face in [[Vector3(0, 0, -1), hx * 2.0 + 0.5], [Vector3(0, 0, 1), hx * 2.0 + 0.5], [Vector3(-1, 0, 0), hz * 2.0 + 0.5], [Vector3(1, 0, 0), hz * 2.0 + 0.5]]:
		var dir: Vector3 = face[0]
		var length: float = face[1]
		var n := maxi(3, int(length / 1.5))
		var along := Vector3(dir.z, 0, -dir.x) if absf(dir.z) < 0.5 else Vector3(1, 0, 0)
		var off: float = (hz + 0.25) if absf(dir.z) > 0.5 else (hx + 0.25)
		for i in range(n):
			var t := -length * 0.5 + (i + 0.5) * length / float(n)
			var pos := dir * off + along * t + Vector3(0, y, 0)
			var sz := Vector3(0.85, 1.0, 0.45) if absf(dir.z) > 0.5 else Vector3(0.45, 1.0, 0.85)
			_box_xf(st, xf, pos, sz)


## Arcades du rez-de-chaussée : piliers, baies en plein cintre, voûte plate.
func _arcade(xf: Transform3D, hx: float, hz: float, pd: float) -> void:
	var width := hx * 2.0
	var st := _batch(_wall_batches, w.mats["stone"])
	# Sol dallé sous les arcades
	_box_xf(_batch(_wall_batches, w.mats["road"]), xf, Vector3(0, 0.025, -hz + pd * 0.5), Vector3(width, 0.05, pd))
	var n := clampi(int(round((width - 0.6) / 3.4)), 1, maxi(1, int((width - 0.6) / 2.4)))
	var pitch := (width - 0.6) / float(n)
	var r := (pitch - 0.6) * 0.5
	var spring := _gh - 0.1 - r
	for i in range(n + 1):
		var center := Vector3(-hx + 0.3 + i * pitch, _gh * 0.5, -hz + 0.3)
		_box_xf(st, xf, center, Vector3(0.6, _gh, 0.6))
		_collider(xf, center, Vector3(0.6, _gh, 0.6))
	for i in range(n):
		_arcade_bay(st, xf, -hx + 0.3 + (i + 0.5) * pitch, r, spring, _gh, -hz, pd)


func _arcade_bay(st: SurfaceTool, xf: Transform3D, cx: float, r: float, spring: float, top: float, zf: float, depth: float) -> void:
	var segs := 8
	var pts: Array[Vector2] = []
	for k in range(segs + 1):
		var th := PI - PI * float(k) / float(segs)
		pts.append(Vector2(cx + r * cos(th), spring + r * sin(th)))
	var nf := (xf.basis * Vector3(0, 0, -1)).normalized()
	for k in range(segs):
		var a := pts[k]
		var b := pts[k + 1]
		var p0 := xf * Vector3(a.x, a.y, zf)
		var p1 := xf * Vector3(b.x, b.y, zf)
		var p2 := xf * Vector3(b.x, top, zf)
		var p3 := xf * Vector3(a.x, top, zf)
		_tri(st, p0, p1, p2, nf)
		_tri(st, p0, p2, p3, nf)
		# Intrados de l'arc
		var q2 := xf * Vector3(b.x, b.y, zf + depth)
		var q3 := xf * Vector3(a.x, a.y, zf + depth)
		var mid := (a + b) * 0.5
		var nin := Vector2(cx - mid.x, spring - mid.y).normalized()
		var nl := (xf.basis * Vector3(nin.x, nin.y, 0.0)).normalized()
		_tri(st, p0, p1, q2, nl)
		_tri(st, p0, q2, q3, nl)


## Loggia sur le toit (altana), typique des maisons romaines.
func _altana(xf: Transform3D, h: float, rd: Dictionary, lx: float, wall: Material, roof: Material) -> void:
	var rh: float = rd["rh"]
	var ah := rh + 2.7
	var axf := Transform3D(xf.basis, xf * Vector3(lx, 0, 0))
	_box_xf(_batch(_wall_batches, wall), axf, Vector3(0, h + ah * 0.5, 0), Vector3(3.0, ah, 3.0))
	var dst := _batch(_wall_batches, w.mats["dark"])
	var oy := h + rh + 1.15
	for o in [[Vector3(1.53, oy, 0), Vector3(0.06, 1.5, 0.9)], [Vector3(-1.53, oy, 0), Vector3(0.06, 1.5, 0.9)],
			[Vector3(0, oy, 1.53), Vector3(0.9, 1.5, 0.06)], [Vector3(0, oy, -1.53), Vector3(0.9, 1.5, 0.06)]]:
		_box_xf(dst, axf, o[0], o[1])
	_roof(axf, 1.5, 1.5, h + ah, wall, roof)


## Escalier extérieur de pierre menant à une porte à l'étage (maisons en retrait de la rue).
func _stairs(xf: Transform3D, hx: float, hz: float) -> void:
	var st := _batch(_wall_batches, w.mats["stone"])
	var steps := 8
	var rise := _gh / float(steps)
	var z0 := -hz + 0.9
	for k in range(steps):
		var hh := rise * (k + 1)
		_box_xf(st, xf, Vector3(hx + 0.55, hh * 0.5, z0 + k * 0.35), Vector3(1.1, hh, 0.35))
	var zl := z0 + (steps - 1) * 0.35 + 0.75
	_box_xf(st, xf, Vector3(hx + 0.55, _gh - 0.07, zl), Vector3(1.1, 0.14, 1.2))
	w._doors.append(Transform3D(xf.basis * Basis(Vector3.UP, PI * 0.5), xf * Vector3(hx, _gh, zl)))


## Aile ajoutée sur l'arrière (volume plus bas, toit souvent perpendiculaire : plan en L). Renvoie true si construite.
func _make_wing(xf: Transform3D, ang: float, hx: float, hz: float, floors: int, wall: Material, roof: Material, side: float) -> bool:
	var aw := rng.randf_range(3.6, maxf(3.7, minf(7.0, hx * 2.0 * 0.8)))
	var ad := rng.randf_range(3.8, 7.5)
	var ox := side * (hx - aw * 0.5)
	var wc3 := xf * Vector3(ox, 0.0, hz + ad * 0.5)
	var ac := Vector2(wc3.x, wc3.z)
	var half := Vector2(aw * 0.5, ad * 0.5)
	if not _free_static(ac, half, ang, 0.0) or not _free_placed(ac, half, ang, -0.06):
		return false
	var af := maxi(1, floors - rng.randi_range(1, 2))
	var ah := _height(af)
	var axf := Transform3D(xf.basis, wc3)
	_register(ac, half, ang)
	_box_xf(_batch(_wall_batches, wall), axf, Vector3(0, ah * 0.5, 0), Vector3(aw, ah, ad))
	_collider(axf, Vector3(0, ah * 0.5, 0), Vector3(aw, ah, ad))
	_roof(axf, half.x, half.y, ah, wall, roof, rng.randf() < 0.35)
	return true


func _gen_windows(xf: Transform3D, hx: float, hz: float, floors: int, door_side: int, free_m: bool, free_p: bool, opt: Dictionary = {}) -> void:
	var recess := float(opt.get("recess", 0.0))
	var jetty := float(opt.get("jetty", 0.0))
	var shops := bool(opt.get("shops", false))
	var balc_p := float(opt.get("balcony_p", 0.0))
	var tower := bool(opt.get("tower", false))
	var wide := bool(opt.get("wide", false))
	var palazzo := bool(opt.get("palazzo", false))
	# Variantes propres à la maison : volets, portes, auvents, forme des fenêtres
	var npal := WorldBuilder.WIN_STYLES.size()
	var pal := rng.randi() % npal
	var vdoor := rng.randi() % WorldBuilder.DOOR_STYLES.size()
	var vshop := rng.randi() % WorldBuilder.SHOP_STYLES.size()
	var rs := rng.randf()
	var shape_g := 0 if rs < 0.45 else (1 if rs < 0.75 else 2)          # rez-de-chaussée : rect / arc / petite
	var ru := rng.randf()
	var shape_u := 0 if ru < 0.5 else (1 if ru < 0.82 else 2)           # étages
	var biforate_floor := 1 if (floors >= 3 and wide and rng.randf() < 0.22) else -1
	if tower:
		shape_g = 2
		shape_u = 2
	# face : [centre local, axe local, longueur, base d'orientation, identifiant, générer ?]
	var faces: Array = [
		[Vector3(0, 0, -hz), Vector3.RIGHT, hx * 2.0, Basis(Vector3.UP, PI), 0, true],
		[Vector3(0, 0, hz), Vector3.RIGHT, hx * 2.0, Basis(), 1, true],
		[Vector3(-hx, 0, 0), Vector3.BACK, hz * 2.0, Basis(Vector3.UP, -PI * 0.5), 2, free_m],
		[Vector3(hx, 0, 0), Vector3.BACK, hz * 2.0, Basis(Vector3.UP, PI * 0.5), 3, free_p],
	]
	for f in faces:
		if not bool(f[5]):
			continue
		var origin: Vector3 = f[0]
		var axis: Vector3 = f[1]
		var length: float = f[2]
		var fb: Basis = f[3]
		var face_id: int = f[4]
		var n := maxi(1, int((length - 0.4) / (3.5 if not tower else 4.2)))
		var door_i := rng.randi() % n if face_id == door_side else -1
		for fl in range(floors):
			# hauteur du centre de la fenêtre : au milieu de la partie haute du rez-de-chaussée, ou au milieu de l'étage
			var y := _gh * 0.58 if fl == 0 else _gh + (fl - 1) * _uh + _uh * 0.55
			var o := origin
			if face_id == 0:
				o.z += recess if fl == 0 else -jetty
			var floor_shift := rng.randf_range(-0.45, 0.45)     # les travées ne sont pas alignées d'un étage à l'autre
			var shape := shape_g if fl == 0 else (3 if fl == biforate_floor else shape_u)
			if palazzo:
				shape = 2 if fl == 0 else (0 if fl != 1 else 4)
			for i in range(n):
				var u := -length * 0.5 + (i + 0.5) * length / float(n) + floor_shift * 0.5 + rng.randf_range(-0.3, 0.3)
				u = clampf(u, -length * 0.5 + 0.9, length * 0.5 - 0.9)
				var local := o + axis * u + Vector3(0, y + rng.randf_range(-0.12, 0.12), 0)
				# Côtés d'un portique : pas de fenêtre là où le rez-de-chaussée est en retrait (vide sous l'arcade)
				if face_id >= 2 and recess > 0.0 and fl == 0 and local.z < -hz + recess + 0.9:
					continue
				var bw := xf.basis * fb
				if fl == 0 and i == door_i:
					var dpos := xf * Vector3(local.x, 0.0, local.z)
					if rng.randf() < 0.12:
						w._lanterns.append(Transform3D(bw, dpos + bw * Vector3(1.05, 3.0, 0.0)))
					if not palazzo and rng.randf() < 0.22:
						var lst: Array = w._barrels if rng.randf() < 0.5 else w._crates
						var sdx := 1.5 if rng.randf() < 0.5 else -1.5
						lst.append(Transform3D(bw * Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), dpos + bw * Vector3(sdx, 0.0, 0.6)))
					if palazzo:
						w._portals.append(Transform3D(bw, xf * Vector3(local.x, 0.0, local.z)))
					else:
						w._door_variants[vdoor].append(Transform3D(bw, xf * Vector3(local.x, 0.0, local.z)))
				elif fl == 0 and shops and face_id == door_side and n >= 2 and rng.randf() < 0.6:
					w._shop_variants[vshop].append(Transform3D(bw, xf * Vector3(local.x, 0.0, local.z)))
					if rng.randf() < 0.45:
						(w._signs[rng.randi() % 3] as Array).append(Transform3D(bw * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.UP, -PI * 0.5),
							xf * Vector3(local.x, 0.0, local.z) + bw * Vector3(0.95, _gh - 0.25, 0.0)))
				elif rng.randf() > (0.07 if not tower else 0.45):
					var sc := Vector3(rng.randf_range(0.88, 1.1), rng.randf_range(0.9, 1.15), 1.0)
					var wb: Basis = bw * Basis.from_scale(sc)
					var shp := shape
					if shape == 4 and i % 2 == 1:
						shp = 5                                          # frontons alternés triangulaire / cintré
					w._win_variants[shp * npal + pal].append(Transform3D(wb if not palazzo else bw, xf * local))
					if fl >= 1 and shp != 2 and rng.randf() < 0.16:
						w._pots.append(Transform3D(bw * Basis(Vector3.UP, rng.randf() * TAU), xf * local + bw * Vector3(rng.randf_range(-0.3, 0.3), -0.74, 0.2)))
					if fl >= 1 and face_id == door_side and shape != 3 and rng.randf() < balc_p:
						w._balconies.append(Transform3D(bw, xf * local))


## Mur d'enclos continu (jardin, cour) entre deux maisons, avec portail, chaperon de pierre et verdure derrière.
## Il épouse exactement le vide entre les façades voisines et s'aligne sur elles.
func _boundary_wall(s: Dictionary, side: float, a: float, b: float) -> void:
	var hw: float = s["hw"]
	_set_chunk(_frame(s, (a + b) * 0.5)["pos"])
	# Un mur d'enclos protège quelque chose : il faut de la place derrière (pas le Passetto, une place ou une rue)
	var probe := _frame(s, (a + b) * 0.5)
	var pt: Vector2 = probe["tan"]
	var pp: Vector2 = probe["pos"]
	var behind := pp + Vector2(-pt.y, pt.x) * side * (hw + 4.0)
	if not _free_static(behind, Vector2(2.0, 2.0), 0.0, 0.0):
		return
	var wseed := _seed_for("rubble" if rng.randf() < 0.55 else "ashlar")
	var base := _pick_color()
	_cur_seed = wseed
	_wall_color = Color(base.r, base.g, base.b, wseed)
	var st := _batch(_wall_batches, _vd_wall)
	var cop := _batch(_wall_batches, w.mats["stone"])
	var h := rng.randf_range(3.1, 3.4)
	var count := maxi(2, int(round((b - a) / 2.5)))
	var step := (b - a) / float(count)
	var gate_i := count / 2
	# 1) Le mur est construit en entier ou pas du tout : jamais de tronçon isolé qui flotte entre deux maisons
	var segs: Array[Dictionary] = []
	for i in range(count):
		var fr := _frame(s, a + (i + 0.5) * step)
		var tan: Vector2 = fr["tan"]
		var pos: Vector2 = fr["pos"]
		var nz := Vector2(-tan.y, tan.x) * side
		var c := pos + nz * (hw + 0.2 + 0.25)
		var ang := atan2(-tan.y, tan.x)
		var half := Vector2(step * 0.5 + 0.05, 0.25)
		# Le mur est mince (50 cm) : on teste une bande plus large, décalée du côté opposé à la rue,
		# pour ne jamais barrer l'entrée d'une ruelle
		var wprobe := c + nz * 0.35
		if not _free_static(wprobe, Vector2(half.x, 0.6), ang, 0.0) or not _free_placed(c, half, ang, -0.2):
			return
		segs.append({"c": c, "ang": ang, "half": half, "nz": nz, "pos": pos})
	# 2) Construction
	var built := 0
	for i in range(count):
		var sg: Dictionary = segs[i]
		var c2: Vector2 = sg["c"]
		var ang2: float = sg["ang"]
		var half2: Vector2 = sg["half"]
		var nz2: Vector2 = sg["nz"]
		var pos2: Vector2 = sg["pos"]
		var xf := Transform3D(Basis(Vector3.UP, ang2), Vector3(c2.x, 0.0, c2.y))
		_register(c2, half2, ang2)
		_box_xf(st, xf, Vector3(0, h * 0.5, 0), Vector3(step + 0.1, h, 0.5))
		_box_xf(cop, xf, Vector3(0, h + 0.07, 0), Vector3(step + 0.14, 0.14, 0.72))
		_collider(xf, Vector3(0, h * 0.5, 0), Vector3(step + 0.1, h, 0.5))
		built += 1
		if i == gate_i:
			var out_dir := -nz2
			var yaw := atan2(out_dir.x, out_dir.y)
			var dp := pos2 + nz2 * (hw + 0.2 + 0.52)
			w._door_variants[rng.randi() % WorldBuilder.DOOR_STYLES.size()].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(dp.x, 0.0, dp.y)))
	# Verdure derrière le mur : un arbre ou deux dépassent du mur
	if built >= 2:
		var mid := _frame(s, (a + b) * 0.5)
		var mpos: Vector2 = mid["pos"]
		var mtan: Vector2 = mid["tan"]
		var wout := -Vector2(-mtan.y, mtan.x) * side
		wall_spots.append(Transform3D(Basis(Vector3.UP, atan2(wout.x, wout.y)), Vector3(mpos.x, 0, mpos.y)))
		var mt: Vector2 = mid["tan"]
		var mp: Vector2 = mid["pos"]
		var mn := Vector2(-mt.y, mt.x) * side
		for k in range(2):
			var tp := mp + mn * (hw + 2.6 + k * 2.2) + mt * rng.randf_range(-(b - a) * 0.25, (b - a) * 0.25)
			if _free_static(tp, Vector2(1.0, 1.0), 0.0, 0.3) and _free_placed(tp, Vector2(1.0, 1.0), 0.0, 0.3):
				w._add_cypress(Vector3(tp.x, 0.0, tp.y))
	stats["walls"] = int(stats.get("walls", 0)) + built

# ================================================================ Rues et places (sol)

func _build_ground_surfaces() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	for s in streets:
		var pts: PackedVector2Array = s["pts"]
		var hw: float = s["hw"]
		var count := pts.size()
		var lefts: Array[Vector3] = []
		var rights: Array[Vector3] = []
		for i in range(count):
			var prev := pts[maxi(i - 1, 0)]
			var next := pts[mini(i + 1, count - 1)]
			var t := (next - prev).normalized()
			var nrm := Vector2(-t.y, t.x)
			lefts.append(Vector3(pts[i].x + nrm.x * hw, STREET_Y, pts[i].y + nrm.y * hw))
			rights.append(Vector3(pts[i].x - nrm.x * hw, STREET_Y, pts[i].y - nrm.y * hw))
		for i in range(count - 1):
			_tri(st, lefts[i], rights[i], rights[i + 1], up)
			_tri(st, lefts[i], rights[i + 1], lefts[i + 1], up)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly in piazzas:
		var tris := Geometry2D.triangulate_polygon(poly)
		for k in range(0, tris.size(), 3):
			var a := poly[tris[k]]
			var b := poly[tris[k + 1]]
			var c := poly[tris[k + 2]]
			# 4 mm au-dessus des rues : même matériau, mais jamais deux surfaces au même niveau exact (pas de z-fighting)
			_tri(st2, Vector3(a.x, STREET_Y + 0.004, a.y), Vector3(b.x, STREET_Y + 0.004, b.y), Vector3(c.x, STREET_Y + 0.004, c.y), up)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = w.mats["road"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	# places : même matériau que les rues
	var mi2 := MeshInstance3D.new()
	mi2.mesh = st2.commit()
	mi2.material_override = w.mats["road"]
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi2)
	_build_plaza_mask()

# ================================================================ Édifices connus (depuis le paquet)

## Place un édifice connu ; avertit si le terrain n'est pas libre.
func _special(label: String, c: Vector2, size: Vector2, ang: float, floors: int, roof_i: int, opts: Dictionary = {}) -> bool:
	var half := size * 0.5
	if not _free_static(c, half, ang, 0.2) or not _free_placed(c, half, ang, 0.2):
		push_warning("Ville : emplacement non libre pour %s" % label)
		print("[VILLE] AVERTISSEMENT emplacement non libre : ", label)
		return false
	opts["chimney"] = opts.get("chimney", false)
	opts["name"] = label
	_make_building(c, size, ang, floors, _vd_wall, _roof_mats[roof_i], opts)
	return true


func _place_specials() -> void:
	for b in pack.list("buildings"):
		var c := pack.pos_of(b)
		var label := String(b["name"])
		var level := String(b.get("evidence", "inferred"))
		var note := String(b.get("note", ""))
		if String(b.get("builder", "")) == "pyramid":
			var base := float((b["size"] as Array)[0])
			var height := float(b.get("height", 22.0))
			_build_meta_romuli(c, base, height)
			w.add_evidence(label, level, b.get("sources", []), Vector3(c.x, height * 0.5, c.y), Vector3(base, height, base), note, "edifice")
			continue
		var size := pack.v2(b["size"])
		var opts := {"door_side": int(b.get("door_side", -1)), "windows": bool(b.get("windows", true)),
			"style": String(b.get("style", "plaster")), "color": Color(String(b.get("color", "d8c8a8")))}
		var ang := float(b.get("angle", 0.0))
		if _special(label, c, size, ang, int(b.get("floors", 3)), int(b.get("roof", 1)), opts):
			var h := _last_h
			if bool(b.get("lantern", false)):
				w._add_cylinder(Vector3(c.x, h + 4.5, c.y), 2.7, 8.0, w.mats["stone"], false)
				w._add_cylinder(Vector3(c.x, h + 9.5, c.y), 3.0, 3.0, w.mats["bronze"], false, 0.2)
			w.add_evidence(label, level, b.get("sources", []), Vector3(c.x, h * 0.5, c.y), Vector3(size.x, h, size.y), note, "edifice")
			w.landmark_rects.append({"rect": Rect2(c - size * 0.5, size), "color": Color(0.72, 0.62, 0.48)})


func _build_meta_romuli(c: Vector2, base: float, height: float) -> void:
	var half := base * 0.5
	var pts := PackedVector3Array([
		Vector3(c.x - half, 0, c.y - half), Vector3(c.x + half, 0, c.y - half),
		Vector3(c.x + half, 0, c.y + half), Vector3(c.x - half, 0, c.y + half),
		Vector3(c.x, height, c.y)])
	var apex := pts[4]
	_set_chunk(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a := pts[i]
		var b := pts[(i + 1) % 4]
		var mid := (a + b) * 0.5
		var out := Vector3(mid.x - c.x, 0.0, mid.z - c.y).normalized()
		var n := ((b - a).cross(apex - a)).normalized()
		if n.dot(out) < 0.0:
			n = -n
		_tri(st, a, b, apex, n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = w.mats["meta"]
	w.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	body.add_child(cs)
	w.add_child(body)
	w.landmark_rects.append({"rect": Rect2(c.x - half, c.y - half, base, base), "color": Color(0.8, 0.72, 0.55)})
	w.meta_romuli_pos = Vector3(c.x, 0, c.y)



# ================================================================ Maisons en front de rue

func _place_frontage() -> void:
	for s in streets:
		if not bool(s["frontage"]):
			continue
		for side in [1.0, -1.0]:
			_run(s, side)


func _run(s: Dictionary, side: float) -> void:
	var length: float = s["len"]
	var hw: float = s["hw"]
	var core: bool = s["zone"] != ""
	var d := 0.0
	var prev_gap := 99.0     # distance libre côté « arrière » (au début de la rangée : mur libre)
	var gap_a := -1.0
	var gaps: Array[Vector2] = []
	while d < length - 2.5:
		var next_gap := 0.0 if rng.randf() < 0.8 else rng.randf_range(1.0, 2.2)
		var placed_ok := false
		var wd := rng.randf_range(5.0, 10.0)
		var dp := rng.randf_range(8.0, 13.0)
		# Maison-tour médiévale (torre) : rare, carrée, très haute, couronnée de créneaux
		var tower_try := core and int(stats.get("tower", 0)) < 7 and d > 6.0 and rng.randf() < 0.045
		for attempt in range(3):
			if attempt == 0 and tower_try:
				wd = rng.randf_range(6.0, 7.4)
				dp = wd
			elif attempt > 0:
				wd = rng.randf_range(4.2, 6.0)
				dp = rng.randf_range(6.5, 9.5) if attempt == 1 else rng.randf_range(5.0, 7.0)
			var mid := d + wd * 0.5
			if mid > length:
				break
			var fr := _frame(s, mid)
			var tan: Vector2 = fr["tan"]
			var pos: Vector2 = fr["pos"]
			var nz := Vector2(-tan.y, tan.x) * side
			var c := pos + nz * (hw + 0.2 + dp * 0.5)
			var ang := atan2(-tan.y, tan.x) + (0.0 if side > 0.0 else PI)
			var half := Vector2(wd * 0.5, dp * 0.5)
			if _free_static(c, half, ang, 0.0) and _free_placed(c, half, ang, -0.06):
				var back_free := prev_gap > 0.9
				var fwd_free := next_gap > 0.9 or d + wd > length - 3.0
				# local +X = tangente (côté > 0) ou son opposé (côté < 0)
				var free_p := fwd_free if side > 0.0 else back_free
				var free_m := back_free if side > 0.0 else fwd_free
				if gap_a >= 0.0:
					gaps.append(Vector2(gap_a, d))
					gap_a = -1.0
				var is_tower := tower_try and attempt == 0
				if is_tower:
					stats["tower"] = int(stats.get("tower", 0)) + 1
					_make_building(c, Vector2(wd, dp), ang, 5, w.wall_mats[0], _roof_mats[0],
						{"door_side": 0, "free_m": free_m, "free_p": free_p, "tower": true,
						"style": "rubble" if rng.randf() < 0.5 else "ashlar", "color": Color("bdb199"), "chimney": false})
				else:
					_make_building(c, Vector2(wd, dp), ang, _pick_floors(core), w.wall_mats[rng.randi() % w.wall_mats.size()],
						_roof_mats[rng.randi() % _roof_mats.size()],
						{"door_side": 0, "free_m": free_m, "free_p": free_p, "annex": true,
						"commercial": core, "portico_p": float(s["portico"])})
				stats["front"] += 1
				d += wd + next_gap
				prev_gap = next_gap
				placed_ok = true
				break
		if not placed_ok:
			if gap_a < 0.0:
				gap_a = d
			d += 2.0
			prev_gap = 99.0
	if gap_a >= 0.0:
		gaps.append(Vector2(gap_a, minf(d, length)))
	for g in gaps:
		if g.y - g.x >= 6.0:
			_boundary_wall(s, side, g.x, g.y)

# ================================================================ Maisons intercalaires, fermes, jardins

func _nearest_sample(p: Vector2) -> int:
	var best := -1
	var bd := 1.0e12
	var kx := floori(p.x / 40.0)
	var kz := floori(p.y / 40.0)
	for ix in range(kx - 1, kx + 2):
		for iz in range(kz - 1, kz + 2):
			var key := Vector2i(ix, iz)
			if not _sample_hash.has(key):
				continue
			for i in _sample_hash[key]:
				var dd := _sample_pos[i].distance_squared_to(p)
				if dd < bd:
					bd = dd
					best = i
	return best


func _place_infill(region: Rect2, attempts: int) -> void:
	for k in range(attempts):
		var p := Vector2(rng.randf_range(region.position.x, region.end.x), rng.randf_range(region.position.y, region.end.y))
		var ns := _nearest_sample(p)
		if ns < 0:
			continue
		var edge := _sample_pos[ns].distance_to(p) - _sample_hw[ns]
		if edge > 36.0 or edge < 2.5:
			continue
		var size := Vector2(rng.randf_range(5.5, 9.5), rng.randf_range(6.5, 11.0))
		var tan := _sample_tan[ns]
		var nz := Vector2(-tan.y, tan.x)
		var to_street := (_sample_pos[ns] - p).normalized()
		var ang := atan2(-tan.y, tan.x)
		if to_street.dot(nz) > 0.0:
			ang += PI
		ang += rng.randf_range(-0.12, 0.12)
		var half := size * 0.5
		if not _free_static(p, half, ang, 0.6) or not _free_placed(p, half, ang, 0.6):
			continue
		var core := edge < 14.0
		_make_building(p, size, ang, _pick_floors(core), w.wall_mats[rng.randi() % w.wall_mats.size()],
			_roof_mats[rng.randi() % _roof_mats.size()],
			{"door_side": 0 if edge < 14.0 else -1, "free_m": true, "free_p": true, "annex": true})
		stats["infill"] += 1

func _garden(c: Vector2, size: Vector2, ang: float) -> void:
	var half := size * 0.5
	_set_chunk(c)
	_register(c, half, ang)
	var xf := Transform3D(Basis(Vector3.UP, ang), Vector3(c.x, 0.0, c.y))
	# Sol cultivé
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box_xf(st, xf, Vector3(0, 0.04, 0), Vector3(size.x, 0.08, size.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = w.mats["garden"]
	w.add_child(mi)
	# Murets de clôture
	var wall_st := _batch(_wall_batches, w.mats["stone"])
	var t := 0.35
	var hh := 1.3
	var parts := [
		[Vector3(0, hh * 0.5, -half.y), Vector3(size.x, hh, t)],
		[Vector3(0, hh * 0.5, half.y), Vector3(size.x, hh, t)],
		[Vector3(-half.x, hh * 0.5, 0), Vector3(t, hh, size.y)],
		[Vector3(half.x, hh * 0.5, 0), Vector3(t, hh, size.y)],
	]
	for p in parts:
		_box_xf(wall_st, xf, p[0], p[1])
		_collider(xf, p[0], p[1])
	# Arbres et rangs de vigne
	for i in range(rng.randi_range(2, 4)):
		var lp := xf * Vector3(rng.randf_range(-half.x + 1.5, half.x - 1.5), 0.0, rng.randf_range(-half.y + 1.5, half.y - 1.5))
		w.add_garden_tree(lp)
	stats["garden"] += 1

func _place_fringe() -> void:
	# Franges : jardins, vignes et fermes isolées (régions du paquet)
	var regions: Dictionary = pack.section("regions")
	for fr in regions.get("fringe", []):
		var r := pack.rect(fr["rect"])
		var ng := int(fr.get("gardens", 8))
		var nf := int(fr.get("farms", 6))
		var gc := 0
		var fc := 0
		for k in range(int(fr.get("attempts", 400))):
			var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			var ang := rng.randf_range(-0.4, 0.4)
			if gc < ng and rng.randf() < 0.5:
				var size := Vector2(rng.randf_range(10.0, 17.0), rng.randf_range(9.0, 15.0))
				if _free_static(p, size * 0.5, ang, 1.0) and _free_placed(p, size * 0.5, ang, 1.2):
					_garden(p, size, ang)
					gc += 1
			elif fc < nf:
				var size2 := Vector2(rng.randf_range(6.0, 9.0), rng.randf_range(7.5, 11.0))
				if _free_static(p, size2 * 0.5, ang, 1.0) and _free_placed(p, size2 * 0.5, ang, 2.0):
					_make_building(p, size2, ang, rng.randi_range(1, 2), _vd_wall,
						_roof_mats[rng.randi() % _roof_mats.size()], {"door_side": -1, "free_m": true, "free_p": true})
					fc += 1
		stats["farm"] += fc


func _place_arches() -> void:
	var made := 0
	for tries in range(4000):
		if made >= 8:
			break
		var s: Dictionary = streets[rng.randi() % streets.size()]
		if not bool(s["frontage"]) or float(s["len"]) < 30.0 or float(s["hw"]) > 3.6:
			continue
		var length: float = s["len"]
		var d := rng.randf_range(8.0, length - 8.0)
		var fr := _frame(s, d)
		var tan: Vector2 = fr["tan"]
		var pos: Vector2 = fr["pos"]
		var hw: float = s["hw"]
		var nz := Vector2(-tan.y, tan.x)
		var depth := rng.randf_range(3.4, 4.8)
		var ok := true
		for k in [-1.0, 0.0, 1.0]:
			var q: Vector2 = pos + tan * (depth * 0.5 * float(k))
			if not is_inside_building(q + nz * (hw + 0.7)) or not is_inside_building(q - nz * (hw + 0.7)):
				ok = false
		var pts: PackedVector2Array = s["pts"]
		for ci in s["ctrl_idx"]:
			if pts[ci].distance_to(pos) < 9.0:
				ok = false
		for a in arch_spots:
			if Vector2(a.origin.x, a.origin.z).distance_to(pos) < 20.0:
				ok = false
		if not ok:
			continue
		_overpass(pos, tan, hw, depth)
		arch_spots.append(Transform3D(Basis(Vector3.UP, atan2(tan.x, tan.y)), Vector3(pos.x, 0, pos.y)))
		made += 1
	stats["arches"] = made


func _overpass(pos: Vector2, tan: Vector2, hw: float, depth: float) -> void:
	var nz := Vector2(-tan.y, tan.x)
	var ang := atan2(-nz.y, nz.x)           # axe X local = travers de la rue, Z local = sens de la rue
	var xf := Transform3D(Basis(Vector3.UP, ang), Vector3(pos.x, 0.0, pos.y))
	_set_chunk(pos)
	var r := hw + 0.2
	var spring := 3.0
	var crown := spring + r
	_gh = 4.0
	_uh = 3.4
	_cur_seed = _seed_for("plaster")
	var base_col := _pick_color()
	_wall_color = Color(base_col.r, base_col.g, base_col.b, _cur_seed)
	var top := crown + rng.randf_range(2.8, 3.4)
	var st := _batch(_wall_batches, _vd_wall)
	var segs := 10
	var pts: Array[Vector2] = []
	for k in range(segs + 1):
		var th := PI - PI * float(k) / float(segs)
		pts.append(Vector2(r * cos(th), spring + r * sin(th)))
	for zside in [-1.0, 1.0]:
		var z: float = depth * 0.5 * float(zside)
		var nf := (xf.basis * Vector3(0, 0, float(zside))).normalized()
		for k in range(segs):
			var a := pts[k]
			var b := pts[k + 1]
			var p0 := xf * Vector3(a.x, a.y, z)
			var p1 := xf * Vector3(b.x, b.y, z)
			var p2 := xf * Vector3(b.x, top, z)
			var p3 := xf * Vector3(a.x, top, z)
			_tri(st, p0, p1, p2, nf)
			_tri(st, p0, p2, p3, nf)
	# Intrados de la voûte
	for k in range(segs):
		var a2 := pts[k]
		var b2 := pts[k + 1]
		var q0 := xf * Vector3(a2.x, a2.y, -depth * 0.5)
		var q1 := xf * Vector3(b2.x, b2.y, -depth * 0.5)
		var q2 := xf * Vector3(b2.x, b2.y, depth * 0.5)
		var q3 := xf * Vector3(a2.x, a2.y, depth * 0.5)
		var mid := (a2 + b2) * 0.5
		var nin := Vector2(-mid.x, spring - mid.y).normalized()
		var nl := (xf.basis * Vector3(nin.x, nin.y, 0.0)).normalized()
		_tri(st, q0, q1, q2, nl)
		_tri(st, q0, q2, q3, nl)
	_collider(xf, Vector3(0, (crown + 0.3 + top) * 0.5, 0), Vector3(r * 2.0, top - crown - 0.3, depth))
	# Couvrement : dalle plate avec corniche (un toit à pentes sur un passage si étroit se lisait mal)
	_box_xf(st, xf, Vector3(0, top + 0.12, 0), Vector3(r * 2.0 + 0.5, 0.25, depth + 0.5), true)
	_box_xf(_batch(_wall_batches, w.mats["stone"]), xf, Vector3(0, top + 0.37, 0), Vector3(r * 2.0 + 0.7, 0.25, depth + 0.7), true)
	# Une fenêtre sur chaque face de l'étage habité
	var wy := crown + (top - crown) * 0.5
	var npal := WorldBuilder.WIN_STYLES.size()
	var pal := rng.randi() % npal
	w._win_variants[pal].append(Transform3D(xf.basis * Basis(Vector3.UP, PI), xf * Vector3(0, wy, -depth * 0.5)))
	w._win_variants[pal].append(Transform3D(xf.basis, xf * Vector3(0, wy, depth * 0.5)))

func _place_lamps() -> void:
	# Pas d'éclairage public à l'époque : seulement des lanternes aux points indiqués par le paquet
	var lp: Dictionary = pack.section("lamps")
	for p in lp.get("points", []):
		w._add_lamp(pack.v3(p))


func _flush_batches() -> void:
	_flush_occluders()
	for key in _dkits:
		(_dkits[key] as ArchKit).flush(true, 230.0)
	for dict in [_wall_batches, _roof_batches]:
		for mat in dict:
			var per: Dictionary = dict[mat]
			for key in per:
				var mi := MeshInstance3D.new()
				mi.mesh = (per[key] as SurfaceTool).commit()
				mi.material_override = mat
				w.add_child(mi)


# ================================================================ Graphe de navigation

## Polylignes (points 3D au sol) pour le graphe des PNJ : points de contrôle + un point tous les ~5 m.
func graph_polylines() -> Array:
	var out: Array = []
	for s in streets:
		var pts: PackedVector2Array = s["pts"]
		var ctrl_idx: Array = s["ctrl_idx"]
		var line: Array = []
		var last := -10
		for i in range(pts.size()):
			if ctrl_idx.has(i) or i - last >= 2 or i == pts.size() - 1:
				line.append(Vector3(pts[i].x, 0.0, pts[i].y))
				last = i
		out.append(line)
	return out

## Moulures d'une maison (générateur de palais) : corniche couronnante, cordons d'étage, socle, chaînes d'angle
## et refends au rez-de-chaussée des palazzetti. Géométrie regroupée par zone, affichée jusqu'à 230 m.
func _moldings(xf: Transform3D, hx: float, hz: float, h: float, floors: int, palazzo: bool, portico: bool) -> void:
	if not _dkits.has(_cur_chunk):
		var k := ArchKit.new(w)
		_dkits[_cur_chunk] = k
	var kit: ArchKit = _dkits[_cur_chunk]
	if _trav == null:
		_trav = w.mats["trav"]
	var corners := [Vector3(-hx, 0, hz), Vector3(hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)]
	var loop := func(y: float) -> Array:
		var out: Array = []
		for c in corners:
			out.append(xf * ((c as Vector3) + Vector3(0, y, 0)))
		return out
	var center := xf * Vector3.ZERO
	# corniche sous le toit (toutes les maisons à étage, plus forte pour les palazzetti)
	_has_cornice = false
	if floors >= 2 and (palazzo or rng.randf() < 0.75):
		_has_cornice = true
		var ch := 1.05 if palazzo else clampf(0.32 + 0.1 * float(floors), 0.4, 0.75)
		kit.sweep_wall(_trav, ArchKit.cornice_profile(ch, ch * (0.85 if palazzo else 0.7)), loop.call(h - ch), true, center)
	# cordons d'étage
	if not portico and (palazzo or (floors >= 3 and rng.randf() < 0.45)):
		var y := _gh
		for f in range(1, floors):
			kit.sweep_wall(_trav, ArchKit.cornice_profile(0.24, 0.16), loop.call(y - 0.24), true, center)
			y += _uh
	# socle
	if palazzo or rng.randf() < 0.4:
		kit.sweep_wall(_trav, ArchKit.base_profile(0.55, 0.12), loop.call(0.0), true, center)
	# chaînes d'angle
	if palazzo or rng.randf() < 0.18:
		for ci in range(4):
			var c0: Vector3 = corners[ci]
			var nxt: Vector3 = corners[(ci + 1) % 4]
			var prv: Vector3 = corners[(ci + 3) % 4]
			var d1 := (nxt - c0).normalized()
			var d2 := (prv - c0).normalized()
			var y2 := 0.5
			var k2 := 0
			while y2 < h - 1.2:
				var l1 := 0.9 if k2 % 2 == 0 else 0.55
				var l2 := 0.55 if k2 % 2 == 0 else 0.9
				var bas := xf.basis
				kit.box(_trav, xf * (c0 + d1 * (l1 * 0.5) - d2 * 0.04 + Vector3(0, y2, 0)), Vector3(l1, 0.5, 0.1), bas * Basis(d1, Vector3.UP, -d2))
				kit.box(_trav, xf * (c0 + d2 * (l2 * 0.5) - d1 * 0.04 + Vector3(0, y2, 0)), Vector3(l2, 0.5, 0.1), bas * Basis(d2, Vector3.UP, -d1))
				y2 += 0.56
				k2 += 1
	# trous de boulin (échafaudages) et ancres de tirants en fer sur les façades modestes
	var dark: Material = w.mats["dark"]
	var iron: Material = HouseDetails.mat("2a2420", 0.5, 0.4)
	if not palazzo:
		for ci in range(4):
			var a3: Vector3 = corners[ci]
			var b3: Vector3 = corners[(ci + 1) % 4]
			var d3 := b3 - a3
			var ln3 := d3.length()
			var dn3 := d3 / ln3
			var o3 := Vector3(dn3.z, 0, -dn3.x)
			if o3.dot(a3 + b3) < 0.0:
				o3 = -o3
			if rng.randf() < 0.55:
				var yy := _gh + 0.35
				while yy < h - 1.4:
					var u := 0.7
					while u < ln3 - 0.7:
						if rng.randf() < 0.45:
							var pc := a3 + dn3 * u + o3 * 0.008 + Vector3(0, yy, 0)
							kit.quad_f(dark, xf * (pc - dn3 * 0.07 - Vector3(0, 0.06, 0)), xf * (pc + dn3 * 0.07 - Vector3(0, 0.06, 0)),
								xf * (pc + dn3 * 0.07 + Vector3(0, 0.06, 0)), xf * (pc - dn3 * 0.07 + Vector3(0, 0.06, 0)), xf.basis * o3)
						u += 1.55
					yy += 1.35
			if rng.randf() < 0.45 and floors >= 2:
				for fl in range(1, floors):
					var ya := _gh + float(fl - 1) * _uh - 0.18
					for end in [0.65, ln3 - 0.65]:
						var pa := a3 + dn3 * float(end) + o3 * 0.03 + Vector3(0, ya, 0)
						var bs := xf.basis * Basis(dn3, Vector3.UP, o3)
						kit.box(iron, xf * pa, Vector3(0.06, 0.5, 0.03), bs)
						kit.box(iron, xf * (pa + Vector3(0, 0.22, 0) + dn3 * 0.06), Vector3(0.16, 0.05, 0.03), bs)
						kit.box(iron, xf * (pa - Vector3(0, 0.22, 0) - dn3 * 0.06), Vector3(0.16, 0.05, 0.03), bs)
	# refends au rez-de-chaussée (palazzetti)
	if palazzo:
		var rows := int((_gh - 0.6) / 0.5)
		for ci in range(4):
			var a: Vector3 = corners[ci]
			var b: Vector3 = corners[(ci + 1) % 4]
			var dd := (b - a)
			var ln := dd.length()
			var dn := dd / ln
			var o := Vector3(dn.z, 0, -dn.x)
			if o.dot(a + b) < 0.0:
				o = -o
			for r in range(rows):
				var yy := 0.6 + (float(r) + 0.5) * (_gh - 0.6) / float(rows)
				kit.box(_trav, xf * ((a + b) * 0.5 + o * 0.05 + Vector3(0, yy, 0)), Vector3(ln, (_gh - 0.6) / float(rows) - 0.035, 0.1),
					xf.basis * Basis(dn, Vector3.UP, o))


## Cordes à linge tendues au-dessus des ruelles étroites, entre deux maisons qui se font face.
func _laundry() -> void:
	var cloth := [HouseDetails.mat("e8e2d2"), HouseDetails.mat("d9c9a0"), HouseDetails.mat("b04a3a"), HouseDetails.mat("4a6a8a"), HouseDetails.mat("f0ece2")]
	var rope := HouseDetails.mat("5a4a38")
	var i := 0
	while i < _sample_pos.size():
		var hw := _sample_hw[i]
		if hw < 4.3 and rng.randf() < 0.3:
			var p := _sample_pos[i]
			var t := _sample_tan[i]
			var pp := Vector2(-t.y, t.x)
			var l2 := p + pp * (hw + 0.15)
			var r2 := p - pp * (hw + 0.15)
			if is_inside_building(l2 + pp * 1.0) and is_inside_building(r2 - pp * 1.0):
				_set_chunk(p)
				if not _dkits.has(_cur_chunk):
					_dkits[_cur_chunk] = ArchKit.new(w)
				var kit: ArchKit = _dkits[_cur_chunk]
				var y := rng.randf_range(5.6, 7.4)
				var a := Vector3(l2.x, y, l2.y)
				var b := Vector3(r2.x, y, r2.y)
				var sag := 0.35 + 0.1 * hw
				var prev := a
				var pts: Array = [a]
				for k in range(1, 9):
					var tt := float(k) / 8.0
					var q := a.lerp(b, tt) - Vector3(0, sag * 4.0 * tt * (1.0 - tt), 0)
					pts.append(q)
					var seg := q - prev
					kit.box(rope, (q + prev) * 0.5, Vector3(0.018, 0.018, seg.length()), Basis.looking_at(seg.normalized(), Vector3.UP))
					prev = q
				var ln := a.distance_to(b)
				var dirv := (b - a) / ln
				var u := 0.4
				while u < ln - 0.5:
					var wd := rng.randf_range(0.4, 0.9)
					var hh := rng.randf_range(0.5, 1.1)
					var tt2 := (u + wd * 0.5) / ln
					var top := a.lerp(b, tt2) - Vector3(0, sag * 4.0 * tt2 * (1.0 - tt2), 0)
					var bs := Basis(dirv, Vector3.UP, dirv.cross(Vector3.UP)).rotated(dirv, rng.randf_range(-0.08, 0.08))
					kit.box(cloth[rng.randi() % cloth.size()], top - Vector3(0, hh * 0.5, 0), Vector3(wd, hh, 0.012), bs)
					u += wd + rng.randf_range(0.1, 0.5)
				laundry_lines += 1
			i += 7
		else:
			i += 3


## Charrettes et marchandises sur les places.
func _piazza_props() -> void:
	for poly in piazzas:
		var mn := poly[0]
		var mx := poly[0]
		for p in poly:
			mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
			mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
		var n := clampi(int((mx - mn).length() / 45.0), 1, 4)
		var placed_n := 0
		var tries := 0
		while placed_n < n and tries < 40:
			tries += 1
			var q := Vector2(rng.randf_range(mn.x, mx.x), rng.randf_range(mn.y, mx.y))
			if not Geometry2D.is_point_in_polygon(q, poly):
				continue
			# près du bord de la place, pour ne pas barrer les passages
			var edge := 1e9
			for k in range(poly.size()):
				edge = minf(edge, Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()]).distance_to(q))
			if edge > 9.0 or edge < 3.0:
				continue
			var ang := rng.randf() * TAU
			w._carts.append(Transform3D(Basis(Vector3.UP, ang), Vector3(q.x, 0.0, q.y)))
			w._crates.append(Transform3D(Basis(Vector3.UP, ang + 1.2), Vector3(q.x, 0.0, q.y) + Basis(Vector3.UP, ang) * Vector3(1.8, 0, 0.5)))
			w._barrels.append(Transform3D(Basis(Vector3.UP, ang + 2.0), Vector3(q.x, 0.0, q.y) + Basis(Vector3.UP, ang) * Vector3(-1.6, 0, -0.8)))
			placed_n += 1


func _dkit() -> ArchKit:
	if not _dkits.has(_cur_chunk):
		_dkits[_cur_chunk] = ArchKit.new(w)
	return _dkits[_cur_chunk]


## Dernier étage en retrait : terrasse à parapet sur la façade, étage bas couvert d'un toit, treille parfois.
func _attic(xf: Transform3D, hx: float, hz: float, hb: float, wall: Material, roof: Material, free_m: bool, free_p: bool) -> void:
	var sb := rng.randf_range(1.9, 2.8)
	var da := hz * 2.0 - sb
	var wst := _batch(_wall_batches, _vd_wall)
	var xa := Transform3D(xf.basis, xf * Vector3(0, hb, sb * 0.5))
	_box_xf(wst, xa, Vector3(0, _uh * 0.5, 0), Vector3(hx * 2.0, _uh, da))
	_collider(xa, Vector3(0, _uh * 0.5, 0), Vector3(hx * 2.0, _uh, da))
	_roof(xa, hx, da * 0.5, _uh, wall, roof, rng.randf() < 0.3)
	var gh := _gh
	_gh = _uh
	_gen_windows(xa, hx, da * 0.5, 1, -1, free_m, free_p, {"wide": hx * 2.0 >= 7.0})
	_gh = gh
	# sol de la terrasse et parapet enduit
	var kit := _dkit()
	kit.box(HouseDetails.mat("a8603f"), xf * Vector3(0, hb + 0.04, -hz + sb * 0.5), Vector3(hx * 2.0, 0.08, sb), xf.basis)
	_box_xf(wst, xf, Vector3(0, hb + 0.45, -hz + 0.13), Vector3(hx * 2.0, 0.9, 0.26))
	for sx in [-1.0, 1.0]:
		_box_xf(wst, xf, Vector3(float(sx) * (hx - 0.13), hb + 0.45, -hz + sb * 0.5), Vector3(0.26, 0.9, sb))
	kit.box(_trav if _trav != null else w.mats["trav"], xf * Vector3(0, hb + 0.93, -hz + 0.13), Vector3(hx * 2.0 + 0.06, 0.08, 0.34), xf.basis)
	# treille de vigne sur poteaux
	if rng.randf() < 0.45:
		var wood := HouseDetails.mat("5a3e26")
		var vine := HouseDetails.mat("4b6a2e")
		var n := maxi(2, int(hx * 2.0 / 2.2))
		for i in range(n + 1):
			var x := -hx + 0.35 + float(i) * (hx * 2.0 - 0.7) / float(n)
			kit.box(wood, xf * Vector3(x, hb + 1.15, -hz + 0.35), Vector3(0.1, 2.3, 0.1), xf.basis)
			kit.box(wood, xf * Vector3(x, hb + 2.3, -hz + sb * 0.5), Vector3(0.08, 0.1, sb), xf.basis)
		kit.box(wood, xf * Vector3(0, hb + 2.3, -hz + 0.35), Vector3(hx * 2.0 - 0.5, 0.1, 0.1), xf.basis)
		for i in range(int(hx * 2.0 * 2.5)):
			var vx := rng.randf_range(-hx + 0.4, hx - 0.4)
			var vz := rng.randf_range(-hz + 0.3, -hz + sb - 0.2)
			kit.box(vine, xf * Vector3(vx, hb + 2.38 + rng.randf() * 0.1, vz), Vector3(rng.randf_range(0.4, 0.9), 0.16, rng.randf_range(0.4, 0.8)),
				xf.basis * Basis(Vector3.UP, rng.randf() * PI))
		for i in range(3):
			var vx2 := -hx + 0.35 + float(i % (n + 1)) * (hx * 2.0 - 0.7) / float(n)
			kit.box(vine, xf * Vector3(vx2, hb + 1.4, -hz + 0.38), Vector3(0.2, 1.8, 0.16), xf.basis)


## Lucarne sur le pan avant du toit : petit corps enduit, fenêtre, toit à deux pans.
func _dormer(xf: Transform3D, a: float, ec: float, base_y: float, slope: float) -> void:
	var zf := -ec * 0.52
	var yr := base_y + (ec - absf(zf)) * slope
	var wst := _batch(_wall_batches, _vd_wall)
	var depth := 1.7
	var top := yr + 1.55
	_box_xf(wst, xf, Vector3(a, (yr - 0.3 + top) * 0.5, zf + depth * 0.5), Vector3(1.5, top - yr + 0.3, depth))
	var kit := _dkit()
	var tile := HouseDetails.mat("9e5638")
	var p0 := xf * Vector3(a - 0.92, top, zf - 0.18)
	var p1 := xf * Vector3(a + 0.92, top, zf - 0.18)
	var ap := xf * Vector3(a, top + 0.55, zf - 0.18)
	kit.prism(tile, p0, p1, ap, xf.basis * Vector3(0, 0, depth + 0.3))
	var npal := WorldBuilder.WIN_STYLES.size()
	var bw := xf.basis * Basis(Vector3.UP, PI)
	w._win_variants[2 * npal + rng.randi() % npal].append(Transform3D(bw, xf * Vector3(a, yr + 0.75, zf)))


## Galerie de bois en encorbellement sur la façade : plancher sur jambes de force, poteaux, garde-corps, auvent de tuiles.
func _gallery(xf: Transform3D, hx: float, hz: float, y0: float) -> void:
	var kit := _dkit()
	var wood := HouseDetails.mat("5a3e26")
	var dark := HouseDetails.mat("44301e")
	var tile := HouseDetails.mat("9e5638")
	var ln := hx * 2.0 - 0.8
	var dep := 1.1
	var b := xf.basis
	kit.box(wood, xf * Vector3(0, y0 + 0.06, -hz - dep * 0.5), Vector3(ln, 0.12, dep), b)
	var n := maxi(2, int(ln / 1.8))
	for i in range(n + 1):
		var x := -ln * 0.5 + float(i) * ln / float(n)
		kit.box(dark, xf * Vector3(x, y0 - 0.45, -hz - 0.48), Vector3(0.11, 0.11, 1.3), b * Basis(Vector3.RIGHT, -0.78))   # jambe de force
		kit.box(dark, xf * Vector3(x, y0 + 1.25, -hz - dep + 0.06), Vector3(0.11, 2.5, 0.11), b)                            # poteau
	kit.box(dark, xf * Vector3(0, y0 + 1.0, -hz - dep + 0.06), Vector3(ln, 0.08, 0.1), b)
	kit.box(dark, xf * Vector3(0, y0 + 0.2, -hz - dep + 0.06), Vector3(ln, 0.06, 0.08), b)
	var u := -ln * 0.5 + 0.12
	while u < ln * 0.5:
		kit.box(wood, xf * Vector3(u, y0 + 0.6, -hz - dep + 0.06), Vector3(0.04, 0.78, 0.03), b)
		u += 0.17
	var sl := atan2(0.4, dep + 0.2)
	kit.box(tile, xf * Vector3(0, y0 + 2.75, -hz - (dep + 0.2) * 0.5), Vector3(ln + 0.4, 0.07, sqrt(0.16 + (dep + 0.2) * (dep + 0.2))), b * Basis(Vector3.RIGHT, -sl))
	gallery_count += 1


## Contreforts en talus aux angles de la façade.
func _buttresses(xf: Transform3D, hx: float, hz: float, ht: float) -> void:
	var kit := _dkit()
	var stone: Material = w.mats["stone"]
	for sx in [-1.0, 1.0]:
		var x := float(sx) * (hx - 0.45)
		kit.prism(stone, xf * Vector3(x - 0.35, 0.0, -hz), xf * Vector3(x - 0.35, 0.0, -hz - 0.85), xf * Vector3(x - 0.35, ht, -hz), xf.basis * Vector3(0.7, 0, 0))
		_collider(xf, Vector3(x, ht * 0.25, -hz - 0.25), Vector3(0.7, ht * 0.5, 0.5))


## Appentis de bois à l'arrière, si la place est libre : poteaux, toit de tuiles, bois empilé.
func _shed(xf: Transform3D, hx: float, hz: float) -> void:
	var dep := rng.randf_range(1.8, 2.6)
	var wd := minf(hx * 2.0 - 0.6, rng.randf_range(3.0, 5.0))
	var cx := rng.randf_range(-hx + wd * 0.5 + 0.3, hx - wd * 0.5 - 0.3)
	for corner in [Vector3(cx - wd * 0.5, 0, hz + dep), Vector3(cx + wd * 0.5, 0, hz + dep), Vector3(cx, 0, hz + dep * 0.5)]:
		var q := xf * (corner as Vector3)
		if is_inside_building(Vector2(q.x, q.z), 0.3) or _grid_at(Vector2(q.x, q.z)) != 0:
			return
	var kit := _dkit()
	var wood := HouseDetails.mat("5a3e26")
	var tile := HouseDetails.mat("9e5638")
	var b := xf.basis
	for sx in [-1.0, 1.0]:
		kit.box(wood, xf * Vector3(cx + float(sx) * (wd * 0.5 - 0.1), 1.15, hz + dep - 0.1), Vector3(0.12, 2.3, 0.12), b)
	kit.box(wood, xf * Vector3(cx, 2.3, hz + dep - 0.1), Vector3(wd, 0.12, 0.12), b)
	var sl := atan2(0.55, dep)
	kit.box(tile, xf * Vector3(cx, 2.62, hz + dep * 0.5), Vector3(wd + 0.3, 0.07, sqrt(0.3 + dep * dep)), b * Basis(Vector3.RIGHT, sl))
	for i in range(rng.randi_range(4, 9)):
		kit.box(HouseDetails.mat("7a5a38"), xf * Vector3(cx + rng.randf_range(-wd * 0.4, wd * 0.4), 0.12 + 0.2 * float(i / 3), hz + 0.35 + rng.randf() * 0.3),
			Vector3(rng.randf_range(0.9, 1.4), 0.18, 0.18), b * Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)))


## Valeur de la grille d'occupation au point p (0 libre, 1 rue/place, 2 réservé) ; hors grille : 2.
func _grid_at(p: Vector2) -> int:
	var ix := int((p.x - gx0) / CELL)
	var iz := int((p.y - gz0) / CELL)
	if ix < 0 or iz < 0 or ix >= gw or iz >= gh_cells:
		return 2
	return grid[_idx(ix, iz)]


## Vrai si p est à moins de (demi-largeur + marge) d'une rue (index spatial des échantillons de rue).
func near_street(p: Vector2, margin: float) -> bool:
	var kx := floori(p.x / 40.0)
	var kz := floori(p.y / 40.0)
	for ix in range(kx - 1, kx + 2):
		for iz in range(kz - 1, kz + 2):
			var key := Vector2i(ix, iz)
			if not _sample_hash.has(key):
				continue
			for i in _sample_hash[key]:
				var lim := _sample_hw[i] + margin
				if _sample_pos[i].distance_squared_to(p) < lim * lim:
					return true
	return false


## Carte des places (R8, 2 m par pixel, 1 = place) lissée par deux passes de flou : le shader du sol s'en sert pour passer
## des petits pavés d'une place aux gros pavés d'une rue sans coupure.
func _build_plaza_mask() -> void:
	var b := pack.bounds()
	var px := 2.0
	var iw := int(ceil(b.size.x / px))
	var ih := int(ceil(b.size.y / px))
	var data := PackedFloat32Array()
	data.resize(iw * ih)
	var rx0 := iw
	var ry0 := ih
	var rx1 := 0
	var ry1 := 0
	for poly in piazzas:
		var mn: Vector2 = poly[0]
		var mx: Vector2 = poly[0]
		for q in poly:
			mn = mn.min(q)
			mx = mx.max(q)
		var x0 := maxi(0, int((mn.x - b.position.x) / px) - 1)
		var y0 := maxi(0, int((mn.y - b.position.y) / px) - 1)
		var x1 := mini(iw - 1, int((mx.x - b.position.x) / px) + 1)
		var y1 := mini(ih - 1, int((mx.y - b.position.y) / px) + 1)
		rx0 = mini(rx0, x0)
		ry0 = mini(ry0, y0)
		rx1 = maxi(rx1, x1)
		ry1 = maxi(ry1, y1)
		for iy in range(y0, y1 + 1):
			for ix in range(x0, x1 + 1):
				var c := Vector2(b.position.x + (float(ix) + 0.5) * px, b.position.y + (float(iy) + 0.5) * px)
				if Geometry2D.is_point_in_polygon(c, poly):
					data[iy * iw + ix] = 1.0
	# flou 3×3, deux passes, dans la zone des places (élargie)
	rx0 = maxi(1, rx0 - 3)
	ry0 = maxi(1, ry0 - 3)
	rx1 = mini(iw - 2, rx1 + 3)
	ry1 = mini(ih - 2, ry1 + 3)
	for pass_i in range(2):
		var src := data.duplicate()
		for iy in range(ry0, ry1 + 1):
			for ix in range(rx0, rx1 + 1):
				var s := 0.0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						s += src[(iy + dy) * iw + ix + dx]
				data[iy * iw + ix] = s / 9.0
	var bytes := PackedByteArray()
	bytes.resize(iw * ih)
	for i in range(iw * ih):
		bytes[i] = int(clampf(data[i], 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(iw, ih, false, Image.FORMAT_R8, bytes)
	var road: ShaderMaterial = w.mats["road"]
	road.set_shader_parameter("plaza_mask", ImageTexture.create_from_image(img))
	road.set_shader_parameter("mask_rect", Vector4(b.position.x, b.position.y, float(iw) * px, float(ih) * px))
	road.set_shader_parameter("mask_on", 1.0)


## Volume occulteur d'une maison (boîte du corps, rétrécie de 20 cm) : Godot s'en sert pour ne pas dessiner les objets
## entièrement cachés derrière. L'image ne change pas ; on évite seulement de traiter des triangles invisibles.
func _add_occluder(xf: Transform3D, size: Vector2, h: float) -> void:
	if size.x < 4.0 or size.y < 4.0 or h < 4.0:
		return
	if not _occ.has(_cur_chunk):
		_occ[_cur_chunk] = [PackedVector3Array(), PackedInt32Array()]
	var d: Array = _occ[_cur_chunk]
	var v: PackedVector3Array = d[0]
	var ix: PackedInt32Array = d[1]
	var b := v.size()
	var hx := size.x * 0.5 - 0.2
	var hz := size.y * 0.5 - 0.2
	for sy in [0.05, h - 0.1]:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				v.append(xf * Vector3(sx * hx, sy, sz * hz))
	for t in [[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]]:
		ix.append(b + t[0])
		ix.append(b + t[1])
		ix.append(b + t[2])
	d[0] = v
	d[1] = ix


func _flush_occluders() -> void:
	var n := 0
	for key in _occ:
		var d: Array = _occ[key]
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(d[0], d[1])
		var oi := OccluderInstance3D.new()
		oi.occluder = occ
		w.add_child(oi)
		n += (d[1] as PackedInt32Array).size() / 3
	print("[OCCLUSION] %d zones, %d triangles d'occulteurs" % [_occ.size(), n])

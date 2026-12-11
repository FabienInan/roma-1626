class_name WorldBuilder
extends Node3D
## Construit tout le Borgo de façon procédurale (aucun asset externe) :
## sol, Tibre, Ponte Sant'Angelo, Castel Sant'Angelo, Passetto di Borgo,
## ancienne basilique Saint-Pierre, palais apostolique, maisons, graphe de rues.
##
## Repère : +X vers l'est (le Tibre), +Z vers le sud, +Y vers le haut. Unité : mètre.

const CITY_PACK := "res://data/rome_1626/city.json"
const PASSETTO_TOP := 10.0

var rng := RandomNumberGenerator.new()
var city := CityGraph.new()
var mats: Dictionary = {}
var wall_mats: Array[ShaderMaterial] = []
var roof_mats: Array[ShaderMaterial] = []
var window_mat: StandardMaterial3D
var lamps: Array[OmniLight3D] = []

var gen: CityGenerator
var pack: CityPack
var river_pts := PackedVector2Array()          # axe du fleuve (local, densifié)
var river_half_width := 45.0
var evidence: Array[Dictionary] = []            # éléments et niveau de preuve (vue F3)
var evidence_overlay: Node3D
var _bridge_lines: Array = []
var _passetto_line: Array = []
var meta_romuli_pos := Vector3.ZERO
var building_rects: Array[Rect2] = []   # bâtiments alignés (rive est) ; le Borgo est dans gen.building_polys
var landmark_rects: Array[Dictionary] = []   # {rect, color} pour la minimap
var zones: Array[Dictionary] = []

var spawn_point := Vector3.ZERO
var spawn_yaw := 0.0                      # orientation de départ (0 = vers le nord, −Z)
var respawn_point := Vector3.ZERO

var _windows: Array[Transform3D] = []          # variante 0 (volets bruns)
var _doors: Array[Transform3D] = []            # variante 0
var _shops: Array[Transform3D] = []            # variante 0
var _win_variants: Array = []                  # tableaux de transformations, un par variante
var _door_variants: Array = []
var _shop_variants: Array = []
const WIN_STYLES := [
	{"shutter": "5b3b22", "rail": "402a18", "frame": "cdbfa4", "shutters": true},
	{"shutter": "3f5a3a", "rail": "2c4129", "frame": "d4c8ae", "shutters": true},
	{"shutter": "66767f", "rail": "4a5960", "frame": "c4bfb2", "shutters": true},
	{"shutter": "7e4a2e", "rail": "56301d", "frame": "d8c9a8", "shutters": true},
	{"shutter": "2d2824", "rail": "1b1816", "frame": "bdb4a2", "shutters": true},
	{"shutter": "5b3b22", "rail": "402a18", "frame": "cabfa6", "shutters": false},
]
const WIN_SHAPES := ["rect", "arch", "small", "biforate", "ped_tri", "ped_seg"]
const DOOR_STYLES := [
	{"wood": "3b2615", "iron": "22170d"}, {"wood": "5a3a20", "iron": "2a1c10"},
	{"wood": "2f4a32", "iron": "1c2a1e"}, {"wood": "52241f", "iron": "2b1512"},
]
const SHOP_STYLES := [
	{"awning": "a2442f", "under": "6e2c20"}, {"awning": "c7952f", "under": "8a6620"},
	{"awning": "3d6a46", "under": "274833"}, {"awning": "5d7a8c", "under": "3d5160"},
	{"awning": "d8cfb0", "under": "a39a7e"},
]
var _balconies: Array[Transform3D] = []
var _portals: Array = []                     # portails à bossages des palazzetti
# détails des maisons et de la rue (instanciés)
var _eaves: Array = []
var _ridges: Array = []
var _rafters: Array = []
var _pots: Array = []
var _signs: Array = [[], [], []]
var _lanterns: Array = []
var _shrines: Array = []
var _barrels: Array = []
var _crates: Array = []
var _carts: Array = []
var _bridge_paths: Array = []
var veg: Vegetation                # profils 3D des ponts (graphe des PNJ)


func build() -> void:
	rng.seed = 1497
	_win_variants = [_windows]
	for i in range(WIN_STYLES.size() * WIN_SHAPES.size() - 1):
		var l: Array[Transform3D] = []
		_win_variants.append(l)
	_door_variants = [_doors]
	for i in range(DOOR_STYLES.size() - 1):
		var l2: Array[Transform3D] = []
		_door_variants.append(l2)
	_shop_variants = [_shops]
	for i in range(SHOP_STYLES.size() - 1):
		var l3: Array[Transform3D] = []
		_shop_variants.append(l3)
	pack = CityPack.new()
	if not pack.load_pack(CITY_PACK):
		return
	_make_materials()
	_build_terrain_and_river()
	_build_bridges()
	veg = Vegetation.new(self)
	gen = CityGenerator.new()
	gen.build(self, pack)
	# Végétation : cyprès et arbres de jardin posés par le générateur, puis plantation par milieux
	var tv := Time.get_ticks_msec()
	veg.scatter(gen, pack)
	veg.flush()
	print("[VÉGÉTATION] %s (%d ms)" % [str(veg.counts), Time.get_ticks_msec() - tv])
	_build_monuments()
	_build_boundaries()
	_build_graph()
	_flush_windows()
	_define_zones()
	spawn_point = pack.point("spawn")
	spawn_yaw = float(pack.data.get("points", {}).get("spawn_yaw", -PI * 0.5))
	respawn_point = pack.point("respawn")
	_build_evidence_overlay()


## Point nommé du paquet (missions, apparition…).
func point(name: String) -> Vector3:
	return pack.point(name)


## Enregistre un élément et son niveau de preuve : documented, inferred, typology, invented.
func add_evidence(name: String, level: String, sources: Array, center: Vector3, size: Vector3, note: String = "", kind: String = "") -> void:
	evidence.append({"name": name, "level": level, "sources": sources, "center": center, "size": size, "note": note, "kind": kind})


# ================================================================ Matériaux

func _mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _sh(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_inject_textures(m, path)
	return m


static var _tex_cache: Dictionary = {}


## Textures ambientCG préparées (tools/textures/prep.py) : <nom>_c.webp (couleur + hauteur) et <nom>_n.jpg (normale + rugosité).
func tex(name: String) -> Texture2D:
	if not _tex_cache.has(name):
		_tex_cache[name] = load("res://textures/" + name)
	return _tex_cache[name]


func set_texture_set(m: ShaderMaterial, prefix: String, set_name: String) -> void:
	m.set_shader_parameter(prefix + "_c", tex(set_name + "_c.webp"))
	m.set_shader_parameter(prefix + "_n", tex(set_name + "_n.jpg"))


func _inject_textures(m: ShaderMaterial, path: String) -> void:
	if path.ends_with("/cobble.gdshader"):
		set_texture_set(m, "rub", "PavingStones153")
		set_texture_set(m, "fan", "PavingStones151")
		set_texture_set(m, "dirt", "Ground103")
		set_texture_set(m, "grav", "Ground108")
	elif path.ends_with("/earth.gdshader"):
		set_texture_set(m, "dirt", "Ground103")
		set_texture_set(m, "grav", "Ground108")
	elif path.ends_with("/wall.gdshader"):
		set_texture_set(m, "pl", "Plaster001")
		set_texture_set(m, "pp", "PaintedPlaster007")
		set_texture_set(m, "br", "Bricks094")
		set_texture_set(m, "as", "Bricks076A")
		set_texture_set(m, "rk", "Rocks025")
	elif path.ends_with("/roof.gdshader"):
		set_texture_set(m, "rt", "RoofingTiles014B")
		set_texture_set(m, "rm", "RoofingTiles011C")
	elif path.ends_with("/masonry.gdshader"):
		set_texture_set(m, "ma", "Bricks076A")
		set_texture_set(m, "mb", "Bricks094")
	elif path.ends_with("/travertine.gdshader"):
		set_texture_set(m, "tv", "Travertine009")


func _fountain_water(splash: float) -> ShaderMaterial:
	return _sh("res://shaders/water.gdshader", {
		"shallow_color": Color("63b2b4"), "deep_color": Color("21707a"), "absorb": 1.2, "murk": 2.6,
		"use_depth": false, "fixed_depth": 0.8, "flow_speed": 0.3, "stretch": Vector2(1.0, 1.0),
		"wave_scale": 5.0, "wave_height": 0.0, "foam_amount": 0.2, "normal_strength": 0.9,
		"ripple_amount": 0.07, "splash_radius": splash, "splash_foam": 0.8})


func _add_fountain(pos: Vector3, kind: Fountain.Kind) -> void:
	var f := Fountain.new()
	f.kind = kind
	f.position = pos
	add_child(f)


func _make_materials() -> void:
	# --- Matériaux procéduraux (voir le dossier shaders/)
	mats["ground"] = _sh("res://shaders/earth.gdshader", {"grass_amount": 0.55})
	mats["mud"] = _sh("res://shaders/earth.gdshader", {"earth_color": Color("4d4231"), "grass_amount": 0.0})
	mats["road"] = _sh("res://shaders/cobble.gdshader")      # rues ET places : un seul matériau, le shader fond les pavés selon la carte des places
	mats["stone"] = _sh("res://shaders/masonry.gdshader", {
		"tint": Color("c4b79c"), "course": 0.45, "block_len": 0.9})
	mats["meta"] = _sh("res://shaders/masonry.gdshader", {
		"tint": Color("cbbf9e"), "course": 0.7, "block_len": 1.4, "mortar_color": Color("8a8068")})
	mats["castel"] = _sh("res://shaders/masonry.gdshader", {
		"tint": Color("a89a80"), "course": 0.5, "block_len": 1.2})
	mats["passetto"] = _sh("res://shaders/masonry.gdshader", {
		"tint": Color("b8956c"), "mortar_color": Color("7a6a55"), "course": 0.32, "block_len": 0.75})
	mats["brick"] = _sh("res://shaders/masonry.gdshader", {
		"kind": 1, "tint": Color("a85d42"), "mortar_color": Color("b3a690"), "course": 0.14, "block_len": 0.32,
		"tint_variation": 0.55, "mortar_width": 0.018, "bump_strength": 0.6})
	# --- Matériaux simples
	mats["trav"] = _sh("res://shaders/travertine.gdshader")
	mats["marble"] = _sh("res://shaders/marble.gdshader", {"tint": Color(0.86, 0.84, 0.79), "pit_amount": 0.08, "roughness_base": 0.86, "weathering": 0.6})
	mats["gold"] = _mat(Color("d6b25a"), 0.4)
	mats["gold"].metallic = 0.8
	mats["bronze"] = _mat(Color("7a5a2a"), 0.4)
	mats["bronze"].metallic = 0.6
	mats["dark"] = _mat(Color("2a211b"))
	mats["wood"] = _mat(Color("6a4a2a"))
	mats["cloth"] = _mat(Color("a8322f"))
	mats["cloth2"] = _mat(Color("c9a43a"))
	mats["green"] = _mat(Color("2e4a2a"))
	mats["garden"] = _sh("res://shaders/earth.gdshader", {"grass_amount": 1.0, "grass_color": Color("4a5f2a"), "earth_color": Color("5a4a30")})
	var water := _mat(Color(0.2, 0.38, 0.4, 0.78), 0.15)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.metallic = 0.25
	mats["water"] = water
	mats["riverbed"] = _sh("res://shaders/earth.gdshader", {"earth_color": Color("8f8268"), "grass_amount": 0.0})
	mats["river"] = _sh("res://shaders/water.gdshader", {"bridge": false, "flow_dir": Vector2(-0.9, 0.42).normalized()})
	# Façades (enduits de couleurs différentes) et toits (tuiles de teintes différentes)
	var plasters := ["d9b382", "c98f60", "e8d4a8", "c9825f", "c2a878", "d6a27a"]
	var stones := ["a39a86", "9a9080", "b0a690", "8f8676", "a8a090", "9a9484"]
	for i in range(plasters.size()):
		wall_mats.append(_sh("res://shaders/wall.gdshader", {
			"plaster_color": Color(plasters[i]), "stone_color": Color(stones[i])}))
	for c in ["9a5a44", "8a4e3a", "a86a4c"]:
		roof_mats.append(_sh("res://shaders/roof.gdshader", {"tile_color": Color(c)}))
	window_mat = _mat(Color("3a3028"), 0.25)
	window_mat.emission_enabled = true
	window_mat.emission = Color("ff9a3a")
	window_mat.emission_energy_multiplier = 0.0


# ================================================================ Primitives

func _add_box_xf(xf: Transform3D, size: Vector3, mat: Material, collide: bool = true) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.transform = xf
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		add_child(body)
		return body
	mi.transform = xf
	add_child(mi)
	return mi


func _add_box(center: Vector3, size: Vector3, mat: Material, collide: bool = true) -> Node3D:
	return _add_box_xf(Transform3D(Basis(), center), size, mat, collide)


func _add_cylinder(center: Vector3, radius: float, height: float, mat: Material,
		collide: bool = true, top_radius: float = -1.0) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 24
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.position = center
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		add_child(body)
		return body
	mi.position = center
	add_child(mi)
	return mi


## Boîte inclinée dont la face supérieure suit le segment a -> b (rampes, pentes).
## `a.z` donne le centre en Z ; `width` est l'extension en Z.
func _add_slope(a: Vector3, b: Vector3, width: float, thick: float, mat: Material) -> void:
	var x_axis := (b - a).normalized()
	var z_axis := Vector3(0, 0, 1)
	var y_axis := z_axis.cross(x_axis).normalized()
	var center := (a + b) * 0.5 - y_axis * thick * 0.5
	_add_box_xf(Transform3D(Basis(x_axis, y_axis, z_axis), center),
		Vector3(a.distance_to(b), thick, width), mat)


func _add_roof(base_center: Vector3, footprint: Vector2, rh: float, mat: Material) -> void:
	var prism := PrismMesh.new()
	var mi := MeshInstance3D.new()
	if footprint.x >= footprint.y:
		prism.size = Vector3(footprint.y + 1.0, rh, footprint.x + 1.0)
		mi.rotation.y = PI * 0.5
	else:
		prism.size = Vector3(footprint.x + 1.0, rh, footprint.y + 1.0)
	mi.mesh = prism
	mi.material_override = mat
	mi.position = base_center + Vector3(0, rh * 0.5, 0)
	add_child(mi)


func _add_flat(rect: Rect2, mat: Material, y: float = 0.03, thick: float = 0.06) -> void:
	_add_box(Vector3(rect.position.x + rect.size.x * 0.5, y, rect.position.y + rect.size.y * 0.5),
		Vector3(rect.size.x, thick, rect.size.y), mat, false)


## Ajoute une boîte (sans sa face arrière, collée au mur) à un SurfaceTool, avec une couleur de sommet.
static func _box_faces(st: SurfaceTool, c: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var axes: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for ai in range(3):
		for sgn in [-1.0, 1.0]:
			if ai == 2 and sgn < 0.0:
				continue
			var n: Vector3 = axes[ai] * sgn
			var u: Vector3 = axes[(ai + 1) % 3]
			var v: Vector3 = axes[(ai + 2) % 3]
			var hn: float = h[ai]
			var hu: float = h[(ai + 1) % 3]
			var hv: float = h[(ai + 2) % 3]
			var p0: Vector3 = c + n * hn - u * hu - v * hv
			var p1: Vector3 = c + n * hn + u * hu - v * hv
			var p2: Vector3 = c + n * hn + u * hu + v * hv
			var p3: Vector3 = c + n * hn - u * hu + v * hv
			var pts: Array[Vector3] = [p0, p1, p2, p3]
			if (p1 - p0).cross(p2 - p0).dot(n) > 0.0:   # Godot : face avant = sens horaire
				pts = [p0, p3, p2, p1]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(pts[idx])


func _vertex_color_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	return m


## Fenêtre selon sa forme : "rect" (architrave, linteau, corniche), "arch" (baie en plein cintre),
## "small" (petite ouverture sans volets), "biforate" (deux baies en arc séparées par une colonnette).
## Origine = centre de la vitre, sur le plan du mur ; le modèle regarde +Z.
func _build_window_mesh(style: Dictionary = {}, shape: String = "rect") -> ArrayMesh:
	var stone := Color(style.get("frame", "cdbfa4"))
	var wood := Color(style.get("shutter", "5b3b22"))
	var rail := Color(style.get("rail", "402a18"))
	var bar := Color("463a2e")
	var has_shutters: bool = style.get("shutters", true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gl := SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass_col := Color.WHITE
	match shape:
		"arch":
			for sx in [-1.0, 1.0]:
				_box_faces(st, Vector3(sx * 0.55, -0.15, 0.045), Vector3(0.14, 1.2, 0.09), stone)
				if has_shutters:
					_box_faces(st, Vector3(sx * 0.92, -0.1, 0.025), Vector3(0.46, 1.3, 0.05), wood)
					_box_faces(st, Vector3(sx * 0.92, -0.4, 0.055), Vector3(0.46, 0.08, 0.02), rail)
			_arch_ring(st, 0.0, 0.45, 0.45, 0.63, 0.09, stone, 8)
			_box_faces(st, Vector3(0.0, -0.8, 0.08), Vector3(1.4, 0.1, 0.16), stone)
			_box_faces(st, Vector3(0.0, -0.9, 0.04), Vector3(1.0, 0.1, 0.08), stone)
			_box_faces(st, Vector3(0.0, -0.15, 0.045), Vector3(0.04, 1.8, 0.03), bar)
			_box_faces(st, Vector3(0.0, 0.1, 0.045), Vector3(0.9, 0.04, 0.03), bar)
			_quad_o(gl, Vector3(-0.45, -0.7, 0.02), Vector3(0.45, -0.7, 0.02), Vector3(0.45, 0.45, 0.02), Vector3(-0.45, 0.45, 0.02), Vector3.BACK, glass_col)
			for k in range(8):
				var t0 := PI - PI * float(k) / 8.0
				var t1 := PI - PI * float(k + 1) / 8.0
				_tri_o(gl, Vector3(0, 0.45, 0.02), Vector3(0.45 * cos(t0), 0.45 + 0.45 * sin(t0), 0.02), Vector3(0.45 * cos(t1), 0.45 + 0.45 * sin(t1), 0.02), Vector3.BACK, glass_col)
		"small":
			for sx in [-1.0, 1.0]:
				_box_faces(st, Vector3(sx * 0.33, 0.0, 0.035), Vector3(0.1, 0.78, 0.07), stone)
			_box_faces(st, Vector3(0.0, 0.43, 0.04), Vector3(0.78, 0.1, 0.08), stone)
			_box_faces(st, Vector3(0.0, -0.43, 0.06), Vector3(0.82, 0.08, 0.12), stone)
			_box_faces(st, Vector3(0.0, 0.0, 0.04), Vector3(0.03, 0.8, 0.03), bar)
			_box_faces(st, Vector3(0.0, 0.05, 0.04), Vector3(0.56, 0.03, 0.03), bar)
			_quad_o(gl, Vector3(-0.28, -0.38, 0.02), Vector3(0.28, -0.38, 0.02), Vector3(0.28, 0.38, 0.02), Vector3(-0.28, 0.38, 0.02), Vector3.BACK, glass_col)
		"biforate":
			for sx in [-1.0, 1.0]:
				_box_faces(st, Vector3(sx * 0.82, -0.05, 0.05), Vector3(0.14, 1.3, 0.1), stone)
			_box_faces(st, Vector3(0.0, 0.67, 0.06), Vector3(1.8, 0.14, 0.12), stone)
			_box_faces(st, Vector3(0.0, -0.74, 0.08), Vector3(1.8, 0.1, 0.16), stone)
			_box_faces(st, Vector3(0.0, -0.05, 0.05), Vector3(0.12, 1.2, 0.1), stone)         # colonnette
			_box_faces(st, Vector3(0.0, 0.5, 0.06), Vector3(0.2, 0.08, 0.12), stone)           # chapiteau
			for cx in [-0.41, 0.41]:
				_arch_ring(st, cx, 0.2, 0.26, 0.38, 0.08, stone, 6)
				_quad_o(gl, Vector3(cx - 0.26, -0.6, 0.02), Vector3(cx + 0.26, -0.6, 0.02), Vector3(cx + 0.26, 0.2, 0.02), Vector3(cx - 0.26, 0.2, 0.02), Vector3.BACK, glass_col)
				for k in range(6):
					var t0 := PI - PI * float(k) / 6.0
					var t1 := PI - PI * float(k + 1) / 6.0
					_tri_o(gl, Vector3(cx, 0.2, 0.02), Vector3(cx + 0.26 * cos(t0), 0.2 + 0.26 * sin(t0), 0.02), Vector3(cx + 0.26 * cos(t1), 0.2 + 0.26 * sin(t1), 0.02), Vector3.BACK, glass_col)
		_:
			for sx in [-1.0, 1.0]:
				_box_faces(st, Vector3(sx * 0.53, 0.0, 0.045), Vector3(0.16, 1.5, 0.09), stone)       # montant
				if has_shutters:
					_box_faces(st, Vector3(sx * 0.9, 0.0, 0.025), Vector3(0.5, 1.62, 0.05), wood)      # volet à plat
					for ry in [-0.45, 0.45]:
						_box_faces(st, Vector3(sx * 0.9, ry, 0.055), Vector3(0.5, 0.09, 0.02), rail)   # traverse
			_box_faces(st, Vector3(0.0, 0.85, 0.065), Vector3(1.5, 0.2, 0.13), stone)                  # linteau
			_box_faces(st, Vector3(0.0, 0.985, 0.085), Vector3(1.64, 0.07, 0.17), stone)               # corniche
			_box_faces(st, Vector3(0.0, -0.8, 0.085), Vector3(1.5, 0.1, 0.17), stone)                  # appui
			_box_faces(st, Vector3(0.0, -0.91, 0.04), Vector3(1.2, 0.12, 0.08), stone)                 # corbeau
			_box_faces(st, Vector3(0.0, 0.0, 0.045), Vector3(0.04, 1.5, 0.03), bar)                    # croisillon vertical
			_box_faces(st, Vector3(0.0, 0.2, 0.045), Vector3(0.9, 0.04, 0.03), bar)                    # croisillon horizontal
			_quad_o(gl, Vector3(-0.45, -0.75, 0.02), Vector3(0.45, -0.75, 0.02), Vector3(0.45, 0.75, 0.02), Vector3(-0.45, 0.75, 0.02), Vector3.BACK, glass_col)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	gl.commit(mesh)
	mesh.surface_set_material(0, _vertex_color_mat())
	mesh.surface_set_material(1, window_mat)
	return mesh


static func _quad_o(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	var pts: Array[Vector3] = [a, b, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:   # Godot : face avant = sens horaire
		pts = [a, d, c, b]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(pts[idx])


static func _tri_o(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var pts: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(n) > 0.0:
		pts = [a, c, b]
	for p in pts:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)


## Arc en plein cintre extrudé sur la profondeur `depth` (z de 0 à depth), face avant à z = depth.
static func _arch_ring(st: SurfaceTool, cx: float, cy: float, r_in: float, r_out: float, depth: float, col: Color, segs: int = 8) -> void:
	for k in range(segs):
		var t0 := PI - PI * float(k) / float(segs)
		var t1 := PI - PI * float(k + 1) / float(segs)
		var i0 := Vector2(cx + r_in * cos(t0), cy + r_in * sin(t0))
		var i1 := Vector2(cx + r_in * cos(t1), cy + r_in * sin(t1))
		var o0 := Vector2(cx + r_out * cos(t0), cy + r_out * sin(t0))
		var o1 := Vector2(cx + r_out * cos(t1), cy + r_out * sin(t1))
		_quad_o(st, Vector3(i0.x, i0.y, depth), Vector3(i1.x, i1.y, depth), Vector3(o1.x, o1.y, depth), Vector3(o0.x, o0.y, depth), Vector3.BACK, col)
		var mi := (i0 + i1) * 0.5
		var n_in := Vector3(cx - mi.x, cy - mi.y, 0.0).normalized()
		_quad_o(st, Vector3(i0.x, i0.y, 0), Vector3(i1.x, i1.y, 0), Vector3(i1.x, i1.y, depth), Vector3(i0.x, i0.y, depth), n_in, col)
		var mo := (o0 + o1) * 0.5
		var n_out := Vector3(mo.x - cx, mo.y - cy, 0.0).normalized()
		_quad_o(st, Vector3(o0.x, o0.y, 0), Vector3(o1.x, o1.y, 0), Vector3(o1.x, o1.y, depth), Vector3(o0.x, o0.y, depth), n_out, col)


## Boutique (bottega) : ouverture en arc, comptoir de pierre, auvent de bois. Origine = pied du mur.
func _build_shop_mesh(style: Dictionary = {}) -> ArrayMesh:
	var stone := Color("cdbfa4")
	var dark := Color("120d09")
	var wood := Color("5b3b22")
	var wood2 := Color(style.get("awning", "a2442f"))   # auvent de toile (dessus)
	var cloth_under := Color(style.get("under", "6e2c20"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		_box_faces(st, Vector3(sx * 1.04, 0.95, 0.08), Vector3(0.28, 1.9, 0.16), stone)          # piédroits
	_arch_ring(st, 0.0, 1.9, 0.9, 1.18, 0.16, stone, 8)
	# fond sombre : rectangle + demi-disque
	_quad_o(st, Vector3(-0.9, 0.0, 0.02), Vector3(0.9, 0.0, 0.02), Vector3(0.9, 1.9, 0.02), Vector3(-0.9, 1.9, 0.02), Vector3.BACK, dark)
	for k in range(8):
		var t0 := PI - PI * float(k) / 8.0
		var t1 := PI - PI * float(k + 1) / 8.0
		_tri_o(st, Vector3(0.0, 1.9, 0.02), Vector3(0.9 * cos(t0), 1.9 + 0.9 * sin(t0), 0.02), Vector3(0.9 * cos(t1), 1.9 + 0.9 * sin(t1), 0.02), Vector3.BACK, dark)
	_box_faces(st, Vector3(0.0, 0.4, 0.3), Vector3(1.7, 0.8, 0.45), wood)                         # comptoir
	_box_faces(st, Vector3(0.0, 0.835, 0.3), Vector3(1.95, 0.07, 0.6), stone)                    # tablette
	# auvent incliné
	var a0 := Vector3(-1.25, 3.15, 0.1)
	var a1 := Vector3(1.25, 3.15, 0.1)
	var a2 := Vector3(1.25, 2.75, 1.05)
	var a3 := Vector3(-1.25, 2.75, 1.05)
	_quad_o(st, a0, a1, a2, a3, Vector3(0.0, 0.92, 0.38).normalized(), wood2)
	_quad_o(st, a0, a1, a2, a3, Vector3(0.0, -0.92, -0.38).normalized(), cloth_under)
	for sx in [-1.0, 1.0]:
		_box_faces(st, Vector3(sx * 1.2, 2.45, 1.0), Vector3(0.07, 0.6, 0.07), wood)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, _vertex_color_mat())
	return mesh


## Balcon de bois et de pierre sous une fenêtre. Origine = centre de la fenêtre.
func _build_balcony_mesh() -> ArrayMesh:
	var stone := Color("cdbfa4")
	var wood := Color("4a3220")
	var iron := Color("2b2622")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box_faces(st, Vector3(0.0, -1.08, 0.38), Vector3(2.0, 0.1, 0.76), stone)                    # dalle
	for sx in [-0.7, 0.7]:
		_box_faces(st, Vector3(sx, -1.33, 0.2), Vector3(0.14, 0.4, 0.4), wood)                   # consoles
	_box_faces(st, Vector3(0.0, -0.3, 0.72), Vector3(2.0, 0.06, 0.06), iron)                      # lisse haute
	for i in range(7):
		_box_faces(st, Vector3(-0.9 + i * 0.3, -0.69, 0.72), Vector3(0.04, 0.78, 0.04), iron)    # barreaux
	for sx in [-0.97, 0.97]:
		_box_faces(st, Vector3(sx, -0.3, 0.38), Vector3(0.06, 0.06, 0.68), iron)                 # côtés
		_box_faces(st, Vector3(sx, -0.69, 0.72), Vector3(0.05, 0.78, 0.05), iron)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, _vertex_color_mat())
	return mesh


## Porte : montants et linteau en pierre, vantail en bois cloué, ferrures, marche. Origine = pied de porte.
func _build_door_mesh(style: Dictionary = {}) -> ArrayMesh:
	var stone := Color("cdbfa4")
	var wood := Color(style.get("wood", "3b2615"))
	var iron := Color(style.get("iron", "22170d"))
	var bronze := Color("8a6a30")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		_box_faces(st, Vector3(sx * 0.62, 1.3, 0.06), Vector3(0.2, 2.6, 0.12), stone)
	_box_faces(st, Vector3(0.0, 2.73, 0.08), Vector3(1.64, 0.26, 0.16), stone)
	_box_faces(st, Vector3(0.0, 2.92, 0.1), Vector3(1.8, 0.1, 0.2), stone)
	_box_faces(st, Vector3(0.0, 1.25, 0.025), Vector3(1.04, 2.5, 0.05), wood)
	for by in [0.6, 1.9]:
		_box_faces(st, Vector3(0.0, by, 0.03), Vector3(1.04, 0.1, 0.06), iron)
	_box_faces(st, Vector3(0.35, 1.2, 0.07), Vector3(0.08, 0.08, 0.06), bronze)
	_box_faces(st, Vector3(0.0, 0.07, 0.17), Vector3(1.7, 0.14, 0.34), stone)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, _vertex_color_mat())
	return mesh


func _flush_windows() -> void:
	# Deux niveaux de détail : maillage détaillé (boîte à outils) de près, modèle simple au-delà
	var trav: Material = mats["trav"]
	for sh in range(WIN_SHAPES.size()):
		for pal in range(WIN_STYLES.size()):
			var lst: Array = _win_variants[sh * WIN_STYLES.size() + pal]
			if lst.size() > 0:
				var simple_shape: String = WIN_SHAPES[sh] if sh < 4 else "rect"
				_flush_multimesh(HouseParts.window(WIN_STYLES[pal], WIN_SHAPES[sh], trav, window_mat), lst, 0.0, 70.0, 40.0)
				_flush_multimesh(_build_window_mesh(WIN_STYLES[pal], simple_shape), lst, 70.0, 150.0, 70.0)
	for i in range(DOOR_STYLES.size()):
		_flush_multimesh(HouseParts.door(DOOR_STYLES[i], trav), _door_variants[i], 0.0, 80.0, 40.0)
		_flush_multimesh(_build_door_mesh(DOOR_STYLES[i]), _door_variants[i], 80.0, 150.0, 70.0)
	if _portals.size() > 0:
		_flush_multimesh(HouseParts.door(DOOR_STYLES[0], trav, true), _portals, 0.0, 160.0, 60.0)
	for i in range(SHOP_STYLES.size()):
		_flush_multimesh(_build_shop_mesh(SHOP_STYLES[i]), _shop_variants[i])
	_flush_multimesh(_build_balcony_mesh(), _balconies)
	# Détails des maisons et de la rue
	_flush_multimesh(HouseDetails.eave_strip(), _eaves, 0.0, 170.0, 70.0)
	_flush_multimesh(HouseDetails.ridge_strip(), _ridges, 0.0, 170.0, 70.0)
	_flush_multimesh(HouseDetails.rafter_strip(), _rafters, 0.0, 100.0, 50.0)
	_flush_multimesh(HouseDetails.pot(), _pots, 0.0, 70.0, 40.0)
	var paints := ["7a2a22", "2c4a6e", "3d5a2e"]
	for i in range(3):
		_flush_multimesh(HouseDetails.sign_mesh(paints[i]), _signs[i], 0.0, 90.0, 50.0)
	_flush_multimesh(HouseDetails.lantern(), _lanterns, 0.0, 90.0, 50.0)
	_flush_multimesh(HouseDetails.shrine(mats["trav"]), _shrines, 0.0, 120.0, 60.0)
	_flush_multimesh(HouseDetails.barrels(), _barrels, 0.0, 90.0, 50.0)
	_flush_multimesh(HouseDetails.crates(), _crates, 0.0, 90.0, 50.0)
	_flush_multimesh(HouseDetails.cart(), _carts, 0.0, 150.0, 70.0)


## Instances groupées par carrés de `cell` mètres : le moteur n'affiche que les lots visibles, entre `begin` et `end`.
func _flush_multimesh(mesh: Mesh, xforms: Array, begin: float = 0.0, end: float = 150.0, cell: float = 70.0) -> void:
	var chunks: Dictionary = {}
	for xf in xforms:
		var key := Vector2i(floori(xf.origin.x / cell), floori(xf.origin.z / cell))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(xf)
	for key in chunks:
		var list: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in range(list.size()):
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.add_to_group("perf_details")
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if begin > 0.0:
			mmi.visibility_range_begin = begin
			mmi.visibility_range_begin_margin = 5.0
		mmi.visibility_range_end = end
		mmi.visibility_range_end_margin = 5.0
		add_child(mmi)


func _add_lamp(pos: Vector3) -> void:
	_add_cylinder(pos + Vector3(0, 1.6, 0), 0.08, 3.2, mats["dark"], false)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	bulb.mesh = sm
	var em := _mat(Color("ffb04a"))
	em.emission_enabled = true
	em.emission = Color("ffb04a")
	em.emission_energy_multiplier = 2.0
	bulb.material_override = em
	bulb.position = pos + Vector3(0, 3.3, 0)
	add_child(bulb)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 3.3, 0)
	light.light_color = Color("ffb868")
	light.omni_range = 14.0
	light.light_energy = 0.0
	add_child(light)
	lamps.append(light)


# ================================================================ Terrain, Tibre, ponts (depuis le paquet)

func _catmull(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(pts.size() - 1):
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(2, ceili(p1.distance_to(p2) / step))
		for k in range(n):
			var t := float(k) / float(n)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 1])
	return out


## Triangle orienté vers le haut (Godot : face avant = sens horaire vu de dessus).
static func _tri_up(idx: PackedInt32Array, v: PackedVector3Array, a: int, b: int, c: int) -> void:
	if (v[b] - v[a]).cross(v[c] - v[a]).y > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


func river_distance(p: Vector2) -> float:
	var best := 1.0e9
	for i in range(0, river_pts.size() - 1):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, river_pts[i], river_pts[i + 1]).distance_to(p))
	return best


func _build_terrain_and_river() -> void:
	var rv: Dictionary = pack.section("river")
	var raw := PackedVector2Array()
	for ll in rv.get("ll", []):
		raw.append(pack.ll_to_local(float(ll[0]), float(ll[1])))
	river_pts = _catmull(raw, 8.0)
	river_half_width = float(rv.get("half_width", 45.0))
	var bank := float(rv.get("bank", 14.0))
	var water_y := float(rv.get("water_y", -0.9))
	var b := pack.bounds()
	var step := 5.0
	var nx := int(b.size.x / step) + 1
	var nz := int(b.size.y / step) + 1
	# Distance à l'axe du fleuve, estampillée segment par segment
	var dist := PackedFloat32Array()
	dist.resize(nx * nz)
	dist.fill(1.0e9)
	var reach := river_half_width + bank + step * 2.0
	for i in range(river_pts.size() - 1):
		var a := river_pts[i]
		var c := river_pts[i + 1]
		var x0 := maxi(0, int((minf(a.x, c.x) - reach - b.position.x) / step))
		var x1 := mini(nx - 1, int((maxf(a.x, c.x) + reach - b.position.x) / step) + 1)
		var z0 := maxi(0, int((minf(a.y, c.y) - reach - b.position.y) / step))
		var z1 := mini(nz - 1, int((maxf(a.y, c.y) + reach - b.position.y) / step) + 1)
		for iz in range(z0, z1 + 1):
			for ix in range(x0, x1 + 1):
				var p := Vector2(b.position.x + ix * step, b.position.y + iz * step)
				var d := Geometry2D.get_closest_point_to_segment(p, a, c).distance_to(p)
				var k := iz * nx + ix
				if d < dist[k]:
					dist[k] = d
	var heights := PackedFloat32Array()
	heights.resize(nx * nz)
	for k in range(nx * nz):
		var d := dist[k]
		var hgt := 0.0
		if d < river_half_width:
			hgt = lerpf(-2.6, -1.4, smoothstep(0.0, river_half_width, d))
		elif d < river_half_width + bank:
			hgt = lerpf(-1.4, 0.0, smoothstep(river_half_width, river_half_width + bank, d))
		heights[k] = hgt
	# Maillage du terrain
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	for iz in range(nz):
		for ix in range(nx):
			var k := iz * nx + ix
			verts[k] = Vector3(b.position.x + ix * step, heights[k], b.position.y + iz * step)
			var hl := heights[iz * nx + maxi(ix - 1, 0)]
			var hr := heights[iz * nx + mini(ix + 1, nx - 1)]
			var hd := heights[maxi(iz - 1, 0) * nx + ix]
			var hu := heights[mini(iz + 1, nz - 1) * nx + ix]
			norms[k] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
	var idx := PackedInt32Array()
	for iz in range(nz - 1):
		for ix in range(nx - 1):
			var k00 := iz * nx + ix
			_tri_up(idx, verts, k00, k00 + 1, k00 + nx + 1)
			_tri_up(idx, verts, k00, k00 + nx + 1, k00 + nx)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats["ground"]
	add_child(mi)
	# Collision : champ de hauteur au pas de 5 m (échelle uniforme 5, hauteurs divisées d'autant)
	var hs := HeightMapShape3D.new()
	hs.map_width = nx
	hs.map_depth = nz
	var hd2 := PackedFloat32Array()
	hd2.resize(nx * nz)
	for k in range(nx * nz):
		hd2[k] = heights[k] / step
	hs.map_data = hd2
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = hs
	cs.scale = Vector3(step, step, step)
	body.position = Vector3(b.position.x + (nx - 1) * step * 0.5, 0.0, b.position.y + (nz - 1) * step * 0.5)
	body.add_child(cs)
	add_child(body)
	# Eau : ruban qui suit le cours du fleuve
	var wv := PackedVector3Array()
	var wn := PackedVector3Array()
	var widx := PackedInt32Array()
	var across := 6
	var hwid := river_half_width + bank * 0.35
	for i in range(river_pts.size()):
		var prev := river_pts[maxi(i - 1, 0)]
		var next := river_pts[mini(i + 1, river_pts.size() - 1)]
		var t := (next - prev).normalized()
		var nrm := Vector2(-t.y, t.x)
		for j in range(across + 1):
			var q := river_pts[i] + nrm * lerpf(-hwid, hwid, float(j) / float(across))
			wv.append(Vector3(q.x, water_y, q.y))
			wn.append(Vector3.UP)
	for i in range(river_pts.size() - 1):
		for j in range(across):
			var k0 := i * (across + 1) + j
			var k2 := k0 + across + 1
			_tri_up(widx, wv, k0, k0 + 1, k2 + 1)
			_tri_up(widx, wv, k0, k2 + 1, k2)
	var warr := []
	warr.resize(Mesh.ARRAY_MAX)
	warr[Mesh.ARRAY_VERTEX] = wv
	warr[Mesh.ARRAY_NORMAL] = wn
	warr[Mesh.ARRAY_INDEX] = widx
	var wmesh := ArrayMesh.new()
	wmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, warr)
	var water := MeshInstance3D.new()
	water.mesh = wmesh
	water.material_override = mats["river"]
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	var mn := river_pts[0]
	var mx := river_pts[0]
	for p in river_pts:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	add_evidence(String(rv.get("name", "Fleuve")), String(rv.get("evidence", "inferred")), rv.get("sources", []),
		Vector3((mn.x + mx.x) * 0.5, water_y, (mn.y + mx.y) * 0.5), Vector3(mx.x - mn.x, 0.6, mx.y - mn.y), String(rv.get("note", "")), "fleuve")


func _build_bridges() -> void:
	for br in pack.list("bridges"):
		var c := pack.pos_of(br)
		var axis := pack.v2(br.get("axis", [0, 1])).normalized()
		var length := float(br.get("length", 100.0))
		var width := float(br.get("width", 10.0))
		var a := c - axis * length * 0.5
		var e := c + axis * length * 0.5
		# Arches, avant-becs, rampes, parapets et statues : scripts/monuments/ponte.gd
		var path: Array = PonteSantAngelo.new().build(self, br, pack)
		_bridge_lines.append([a, e])
		_bridge_paths.append(path)
		var ext := Vector2(absf(axis.x) * length + absf(axis.y) * width, absf(axis.y) * length + absf(axis.x) * width)
		landmark_rects.append({"rect": Rect2(c - ext * 0.5, ext), "color": Color(0.62, 0.57, 0.47)})

# ================================================================ Rues et maisons

func _add_cypress(pos: Vector3) -> void:
	if rng.randf() < Vegetation.DENSITY:
		veg.add("cypress", pos)


## Arbre de jardin clos : olivier, figuier, cyprès ou arbuste.
func add_garden_tree(pos: Vector3) -> void:
	if rng.randf() > Vegetation.DENSITY:
		return
	var r := rng.randf()
	veg.add("olive" if r < 0.35 else ("fig" if r < 0.6 else ("cypress" if r < 0.8 else "bush")), pos)


# ================================================================ Monuments (depuis le paquet)

func _build_monuments() -> void:
	for m in pack.list("monuments"):
		match String(m.get("builder", "")):
			"castel":
				_m_castel(m)
			"castel_1626":
				Castel1626.new().build(self, m, pack)
			"vatican_palace_1626":
				VaticanPalace1626.new().build(self, m, pack)
			"passetto":
				_m_passetto(m)
			"st_peters_1532":
				_m_st_peters_1532(m)
			"st_peters_1626":
				StPeters1626.new().build(self, m, pack)
			"piazza_1626":
				Piazza1626.new().build(self, m, pack)
			"vatican_palace":
				_m_palace(m)
			_:
				push_warning("Constructeur de monument inconnu : %s" % String(m.get("builder", "")))


func _ev(m: Dictionary, name: String, center: Vector3, size: Vector3, level: String = "", note: String = "") -> void:
	add_evidence(name, level if level != "" else String(m.get("evidence", "inferred")), m.get("sources", []),
		center, size, note if note != "" else String(m.get("note", "")), "monument")


func _m_castel(m: Dictionary) -> void:
	var c2 := pack.pos_of(m)
	var c := Vector3(c2.x, 0.0, c2.y)
	var s := float(m.get("base", 84.0))
	var hs := s * 0.5
	var mat: Material = mats["castel"]
	_add_box(c + Vector3(0, 7, 0), Vector3(s, 14, s), mat)                          # soubassement carré du mausolée
	_add_cylinder(c + Vector3(0, 24, 0), 32.0, 20.0, mat)                           # tambour d'Hadrien
	_add_cylinder(c + Vector3(0, 39, 0), 15.0, 10.0, mat)                           # logis pontifical
	_add_cylinder(c + Vector3(0, 47.5, 0), 3.5, 7.0, mats["bronze"], false, 0.2)     # ange (simplifié)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_add_cylinder(c + Vector3(float(cx) * hs, 11, float(cz) * hs), 9.0, 22.0, mat)
	_add_box(c + Vector3(0, 14.6, hs - 0.3), Vector3(s, 1.2, 0.5), mat)
	_add_box(c + Vector3(0, 14.6, -hs + 0.3), Vector3(s, 1.2, 0.5), mat)
	_add_box(c + Vector3(hs - 0.3, 14.6, 0), Vector3(0.5, 1.2, s), mat)
	_add_box(c + Vector3(-hs + 0.3, 14.6, 0), Vector3(0.5, 1.2, s), mat)
	_add_box(c + Vector3(0, 4, hs + 0.1), Vector3(8, 8, 0.4), mats["dark"], false)    # porte face au pont
	landmark_rects.append({"rect": Rect2(c2.x - hs - 9, c2.y - hs - 9, s + 18, s + 18), "color": Color(0.75, 0.66, 0.45)})
	_ev(m, String(m["name"]), c + Vector3(0, 25, 0), Vector3(s + 18, 50, s + 18))


func _m_passetto(m: Dictionary) -> void:
	var a := pack.v2(m["a"])
	var b := pack.v2(m["b"])
	var top := float(m.get("height", PASSETTO_TOP))
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))          # Z local = sens du mur
	var right := Vector3(dir.y, 0.0, -dir.x)                       # côté nord
	var ramp_len := 28.0
	var r_top := a + dir * ramp_len
	# Rampe d'accès (côté Vatican)
	var f := Vector3(dir.x * ramp_len, top, dir.y * ramp_len).normalized()
	var xr := right
	var up := f.cross(xr)
	if up.y < 0.0:
		xr = -xr
		up = f.cross(xr)
	var rmid := Vector3((a.x + r_top.x) * 0.5, top * 0.5, (a.y + r_top.y) * 0.5) - up * 0.5
	_add_box_xf(Transform3D(Basis(xr, up, f), rmid), Vector3(3.0, 1.0, sqrt(ramp_len * ramp_len + top * top)), mats["passetto"])
	# Mur surélevé et parapets
	var wl := length - ramp_len
	var wc := r_top + dir * wl * 0.5
	_add_box_xf(Transform3D(basis, Vector3(wc.x, top * 0.5, wc.y)), Vector3(3.0, top, wl), mats["passetto"])
	for sx in [-1.4, 1.4]:
		_add_box_xf(Transform3D(basis, Vector3(wc.x, top + 0.6, wc.y) + right * float(sx)), Vector3(0.4, 1.2, wl), mats["passetto"])
	# Arcades sur la face sud (une seule instance multiple)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 6.0, 3.0)
	mm.mesh = bm
	var n := int(wl / 7.0)
	mm.instance_count = n
	for i in range(n):
		var p := r_top + dir * (3.5 + i * 7.0)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(p.x, 3.0, p.y) - right * 1.55))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mats["dark"]
	add_child(mmi)
	_passetto_line = [Vector3(a.x, 0.1, a.y), Vector3(r_top.x, top + 0.1, r_top.y), Vector3(b.x, top + 0.1, b.y)]
	landmark_rects.append({"rect": Rect2(minf(a.x, b.x), minf(a.y, b.y) - 1.5, absf(b.x - a.x), absf(b.y - a.y) + 3.0), "color": Color(0.8, 0.7, 0.5)})
	_ev(m, String(m["name"]), Vector3((a.x + b.x) * 0.5, top * 0.5, (a.y + b.y) * 0.5), Vector3(absf(b.x - a.x), top, absf(b.y - a.y) + 3.0))


## Arc en plein cintre d'épaisseur `depth` reposant sur deux piliers (portée `span`), plein jusqu'à `top`.
func _arch_block(center: Vector3, yaw: float, span: float, depth: float, spring: float, top: float, mat: Material) -> void:
	var r := span * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var pts: Array[Vector2] = []
	for k in range(segs + 1):
		var th := PI - PI * float(k) / float(segs)
		pts.append(Vector2(r * cos(th), spring + r * sin(th)))
	var col := Color.WHITE
	for zs in [-1.0, 1.0]:
		var z := depth * 0.5 * float(zs)
		var nf := Vector3(0, 0, float(zs))
		for k in range(segs):
			var p0 := pts[k]
			var p1 := pts[k + 1]
			_quad_o(st, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, top, z), Vector3(p0.x, top, z), nf, col)
	for k in range(segs):
		var q0 := pts[k]
		var q1 := pts[k + 1]
		var mid := (q0 + q1) * 0.5
		var nin := Vector3(-mid.x, spring - mid.y, 0.0).normalized()
		_quad_o(st, Vector3(q0.x, q0.y, -depth * 0.5), Vector3(q1.x, q1.y, -depth * 0.5), Vector3(q1.x, q1.y, depth * 0.5), Vector3(q0.x, q0.y, depth * 0.5), nin, col)
	_quad_o(st, Vector3(-r, top, -depth * 0.5), Vector3(r, top, -depth * 0.5), Vector3(r, top, depth * 0.5), Vector3(-r, top, depth * 0.5), Vector3.UP, col)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), center)
	add_child(mi)
	var crown := spring + r
	var body := StaticBody3D.new()
	body.transform = mi.transform
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(span, top - crown, depth)
	cs.shape = shape
	cs.position = Vector3(0, (crown + top) * 0.5, 0)
	body.add_child(cs)
	add_child(body)


func _m_st_peters_1532(m: Dictionary) -> void:
	# Reconstitution détaillée : scripts/monuments/st_peters_1532.gd (Alfarano, dessin du chantier, Brewer, Lees-Milne)
	StPeters1532.new().build(self, m, pack)


func _m_palace(m: Dictionary) -> void:
	var r := pack.rect(m["rect"])
	var depth := 18.0
	var h := 18.0
	var wings := [
		Rect2(r.position.x, r.end.y - depth, r.size.x, depth),
		Rect2(r.position.x, r.position.y, r.size.x, depth),
		Rect2(r.position.x, r.position.y + depth, depth, r.size.y - depth * 2.0),
		Rect2(r.end.x - depth, r.position.y + depth, depth, r.size.y - depth * 2.0),
	]
	for wg in wings:
		var wr: Rect2 = wg
		var c := wr.get_center()
		_add_box(Vector3(c.x, h * 0.5, c.y), Vector3(wr.size.x, h, wr.size.y), mats["stone"])
		_add_roof(Vector3(c.x, h, c.y), wr.size, 4.0, roof_mats[2])
	# Fenêtres des façades sud et est
	var nwin := int(r.size.x / 5.0)
	for fl in range(3):
		for i in range(nwin):
			_windows.append(Transform3D(Basis(), Vector3(r.position.x + 2.5 + i * 5.0, 3.6 + fl * 5.0, r.end.y)))
		for i in range(int(r.size.y / 5.0)):
			_windows.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(r.end.x, 3.6 + fl * 5.0, r.position.y + 2.5 + i * 5.0)))
	# Tour Borgia (angle nord-est)
	_add_box(Vector3(r.end.x - 8.0, 15.0, r.position.y + 8.0), Vector3(12.0, 30.0, 12.0), mats["brick"])
	_add_roof(Vector3(r.end.x - 8.0, 30.0, r.position.y + 8.0), Vector2(12.0, 12.0), 5.0, roof_mats[0])
	_ev(m, String(m["name"]), Vector3(r.get_center().x, h * 0.5, r.get_center().y), Vector3(r.size.x, h, r.size.y))
	# Chapelle Sixtine (1477-1481), positionnée par ses coordonnées
	if m.has("sistine_ll"):
		var sc := pack.pos_of(m, "sistine_ll")
		_add_box(Vector3(sc.x, 10.35, sc.y), Vector3(40.9, 20.7, 13.4), mats["brick"])
		_add_roof(Vector3(sc.x, 20.7, sc.y), Vector2(40.9, 13.4), 2.5, roof_mats[2])
		_ev(m, "Chapelle Sixtine", Vector3(sc.x, 10, sc.y), Vector3(41, 21, 14), "inferred", "Coordonnées approximatives ; volume extérieur simplifié.")
	landmark_rects.append({"rect": r, "color": Color(0.8, 0.75, 0.6)})


# ================================================================ Limites, graphe, zones

func _build_boundaries() -> void:
	var b := pack.bounds()
	var inv := _mat(Color(0, 0, 0, 0))
	var c := b.get_center()
	_add_box(Vector3(b.position.x - 0.5, 5, c.y), Vector3(1, 12, b.size.y), inv, true).visible = false
	_add_box(Vector3(b.end.x + 0.5, 5, c.y), Vector3(1, 12, b.size.y), inv, true).visible = false
	_add_box(Vector3(c.x, 5, b.position.y - 0.5), Vector3(b.size.x, 12, 1), inv, true).visible = false
	_add_box(Vector3(c.x, 5, b.end.y + 0.5), Vector3(b.size.x, 12, 1), inv, true).visible = false


## Relie un point au nœud du graphe le plus proche (hors lui-même).
func _link_nearest(p: Vector3) -> void:
	var self_id := city.get_or_add(p)
	var best := -1
	var bd := 30.0
	for id in city.ground_ids:
		if id == self_id:
			continue
		var d := city.position_of(id).distance_to(p)
		if d < bd and d > 0.3:
			bd = d
			best = id
	if best >= 0:
		city.polyline([p, city.position_of(best)], 100.0)


func _build_graph() -> void:
	for line in gen.graph_polylines():
		city.polyline(line, 100.0)
	for path in _bridge_paths:
		# le graphe suit le profil du pont (rampes et palier)
		city.polyline(path, 12.0)
		_link_nearest(path[0])
		_link_nearest(path[path.size() - 1])
	for link in pack.data.get("graph_links", []):
		var pts: Array = []
		for q in link:
			var v := pack.v2(q)
			pts.append(Vector3(v.x, 0, v.y))
		city.polyline(pts, 12.0)
		_link_nearest(pts[0])
		_link_nearest(pts[pts.size() - 1])
	if _passetto_line.size() == 3:
		city.polyline(_passetto_line, 9.0)
		_link_nearest(_passetto_line[0])


func _define_zones() -> void:
	zones = []
	var generic: Array = []
	for z in pack.data.get("zones", []):
		var e := {"name": String(z["name"]), "min_y": float(z.get("min_y", -9.0))}
		if z.has("rect"):
			e["rect"] = pack.rect(z["rect"])
		elif z.has("poly"):
			e["poly"] = pack.poly(z["poly"])
		if e["name"] in ["Il Borgo", "Rione Ponte"]:
			generic.append(e)
		else:
			zones.append(e)
	for s in gen.streets:
		if s["zone"] != "":
			zones.append({"name": s["zone"], "street": s, "min_y": -9.0})
	zones.append({"name": String(pack.section("river").get("name", "Fleuve")), "river": true, "min_y": -9.0})
	zones.append_array(generic)


func zone_at(pos: Vector3) -> String:
	var p := Vector2(pos.x, pos.z)
	for z in zones:
		if pos.y < z["min_y"]:
			continue
		if z.has("street"):
			var s: Dictionary = z["street"]
			var pts: PackedVector2Array = s["pts"]
			var lim: float = float(s["hw"]) + 3.0
			for i in range(0, pts.size() - 1, 2):
				var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
				if q.distance_to(p) < lim:
					return z["name"]
		elif z.has("poly"):
			if Geometry2D.is_point_in_polygon(p, z["poly"]):
				return z["name"]
		elif z.has("river"):
			if river_distance(p) < river_half_width:
				return z["name"]
		elif z["rect"].has_point(p):
			return z["name"]
	return "Campagne romaine"


# ================================================================ Vue des preuves (F3)

const EVIDENCE_COLORS := {
	"documented": Color(0.2, 0.85, 0.35, 0.42), "inferred": Color(0.98, 0.82, 0.2, 0.42),
	"typology": Color(1.0, 0.55, 0.15, 0.35), "invented": Color(0.92, 0.22, 0.22, 0.45),
}
const EVIDENCE_LABELS := {
	"documented": "documenté", "inferred": "déduit des sources", "typology": "généré selon la typologie", "invented": "inventé",
}


func _ev_mat(level: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = EVIDENCE_COLORS.get(level, Color(1, 1, 1, 0.3))
	return m


func _build_evidence_overlay() -> void:
	evidence_overlay = Node3D.new()
	evidence_overlay.visible = false
	add_child(evidence_overlay)
	var ev_mats := {}
	for lvl in EVIDENCE_COLORS:
		ev_mats[lvl] = _ev_mat(lvl)
	for e in evidence:
		var bm := BoxMesh.new()
		bm.size = (e["size"] as Vector3) + Vector3(0.6, 0.6, 0.6)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = ev_mats.get(e["level"], ev_mats["inferred"])
		mi.position = e["center"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		evidence_overlay.add_child(mi)
	# Maisons générées selon la typologie
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = unit
	mm.instance_count = gen.houses.size()
	for i in range(gen.houses.size()):
		var hh: Dictionary = gen.houses[i]
		var half: Vector2 = hh["half"]
		var hgt: float = hh["h"]
		var c: Vector2 = hh["c"]
		var bs := Basis(Vector3.UP, float(hh["ang"])) * Basis.from_scale(Vector3(half.x * 2.0 + 0.4, hgt + 0.4, half.y * 2.0 + 0.4))
		mm.set_instance_transform(i, Transform3D(bs, Vector3(c.x, hgt * 0.5, c.y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = ev_mats["typology"]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	evidence_overlay.add_child(mmi)
	# Rues : rubans colorés selon la preuve de leur tracé
	var per_level := {}
	for s in gen.streets:
		var lvl := String(s.get("evidence", "inferred"))
		if not per_level.has(lvl):
			per_level[lvl] = []
		var pts: PackedVector2Array = s["pts"]
		var hw: float = s["hw"]
		for i in range(pts.size() - 1):
			var d := pts[i + 1] - pts[i]
			var mid := (pts[i] + pts[i + 1]) * 0.5
			var bs2 := Basis(Vector3.UP, atan2(d.x, d.y)) * Basis.from_scale(Vector3(hw * 2.0, 0.3, d.length() + 0.2))
			per_level[lvl].append(Transform3D(bs2, Vector3(mid.x, 0.3, mid.y)))
	for lvl in per_level:
		var lst: Array = per_level[lvl]
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.mesh = unit
		smm.instance_count = lst.size()
		for i in range(lst.size()):
			smm.set_instance_transform(i, lst[i])
		var smi := MultiMeshInstance3D.new()
		smi.multimesh = smm
		smi.material_override = ev_mats.get(lvl, ev_mats["inferred"])
		evidence_overlay.add_child(smi)


## Élément documenté le plus proche (pour le panneau de la vue des preuves).
func nearest_evidence(pos: Vector3) -> Dictionary:
	var best := {}
	var bd := 60.0
	for e in evidence:
		var sz: Vector3 = e["size"]
		if sz.x > 600.0:
			continue
		var c: Vector3 = e["center"]
		var d := Vector2(c.x - pos.x, c.z - pos.z).length() - maxf(sz.x, sz.z) * 0.5
		if d < bd:
			bd = d
			best = e
	return best

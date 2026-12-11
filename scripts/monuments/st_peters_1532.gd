class_name StPeters1532
extends RefCounted
## Saint-Pierre du Vatican en juin 1532.
##
## Sources (voir le paquet de ville) :
##  - Plan de Tiberio Alfarano (1590) : proportions et positions (5 vaisseaux, 22 colonnes par rangée, transept,
##    abside, atrium à quatre portiques et fontaine, porterie, escalier, campanile, rotondes, obélisque).
##    Mesuré sur l'image : 200 palmes romaines = échelle graphique ; 1 palme = 0,2234 m.
##  - Dessin du chantier vers 1533-1536 (attribué à M. van Heemskerck) : depuis la vieille nef on voit, à l'ouest,
##    l'arc à caissons de Bramante, le « tegurio » dorique qui protège le maître-autel et, derrière, l'abside
##    constantinienne encore debout ; l'extrémité ouest de la nef n'a plus de toit.
##  - H. W. Brewer, reconstitution de l'état vers 1450 (1891) : élévations de la façade, de l'atrium, de la porterie
##    et du campanile.
##  - J. Lees-Milne : cantharus = édicule carré à coupole de bronze doré sur huit colonnes de porphyre.
## Repère : x vers l'est (façade), z vers le sud ; origine = maître-autel, sur la corde de l'abside.

var w: WorldBuilder
var pack: CityPack
var m: Dictionary
var ax := 0.0
var az := 0.0
var fy := 3.0                 # niveau du sol de la basilique et de l'atrium (podium)
var rng := RandomNumberGenerator.new()
var _batches: Dictionary = {}
var _cols: Dictionary = {}

var marble: StandardMaterial3D
var porphyry: StandardMaterial3D
var tiles: StandardMaterial3D
var timber: StandardMaterial3D
var mosaic_blue: StandardMaterial3D
var lead: StandardMaterial3D


func build(world: WorldBuilder, monument: Dictionary, city_pack: CityPack) -> void:
	w = world
	m = monument
	pack = city_pack
	rng.seed = 1532
	var alt := pack.pos_of(m, "altar_ll")
	ax = alt.x
	az = alt.y
	var dims: Dictionary = m.get("dims", {})
	fy = float(dims.get("podium", 3.0))
	marble = w._mat(Color("dcd5c6"), 0.45)
	porphyry = w._mat(Color("6e2a2c"), 0.3)
	tiles = w._mat(Color("a2583c"), 0.85)
	timber = w._mat(Color("4a3322"), 0.9)
	mosaic_blue = w._mat(Color("35607e"), 0.35)
	lead = w._mat(Color("7d8288"), 0.5)
	_podium_and_steps()
	_gatehouse_and_loggia()
	_atrium()
	_cantharus()
	_facade()
	_nave()
	_crossing()
	_tegurio()
	_apse_and_transept_ruins()
	_campanile()
	_rotundas_and_obelisk()
	_flush()
	w.landmark_rects.append({"rect": Rect2(ax - 30, az - 48, 262, 96), "color": Color(0.62, 0.45, 0.33)})


# ---------------------------------------------------------------- utilitaires

func P(dx: float, y: float, dz: float) -> Vector3:
	return Vector3(ax + dx, y, az + dz)


func _st(mat: Material) -> SurfaceTool:
	if not _batches.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[mat] = st
	return _batches[mat]


func _q(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	WorldBuilder._quad_o(_st(mat), a, b, c, d, n, Color.WHITE)


## Quadrilatère visible des deux côtés.
func _q2(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_q(mat, a, b, c, d, n)
	_q(mat, a, b, c, d, -n)


## Boîte alignée sur les axes, six faces.
func _box(mat: Material, c: Vector3, s: Vector3) -> void:
	var h := s * 0.5
	var x0 := c.x - h.x
	var x1 := c.x + h.x
	var y0 := c.y - h.y
	var y1 := c.y + h.y
	var z0 := c.z - h.z
	var z1 := c.z + h.z
	_q(mat, Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3.RIGHT)
	_q(mat, Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3.LEFT)
	_q(mat, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP)
	_q(mat, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN)
	_q(mat, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK)
	_q(mat, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.FORWARD)


func _collider(c: Vector3, s: Vector3, basis: Basis = Basis()) -> void:
	var body := StaticBody3D.new()
	body.transform = Transform3D(basis, c)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = s
	cs.shape = shape
	body.add_child(cs)
	w.add_child(body)


func _solid(mat: Material, c: Vector3, s: Vector3) -> void:
	_box(mat, c, s)
	_collider(c, s)


## Colonne (fût cylindrique) + base et chapiteau.
func _column(mat: Material, base: Vector3, r: float, h: float, collide: bool = false) -> void:
	if not _cols.has(mat):
		_cols[mat] = []
	_cols[mat].append(Transform3D(Basis.from_scale(Vector3(r * 2.0, h - 0.7, r * 2.0)), base + Vector3(0, 0.35 + (h - 0.7) * 0.5, 0)))
	_box(marble, base + Vector3(0, 0.17, 0), Vector3(r * 2.6, 0.35, r * 2.6))
	_box(marble, base + Vector3(0, h - 0.17, 0), Vector3(r * 2.8, 0.35, r * 2.8))
	if collide:
		_collider(base + Vector3(0, h * 0.5, 0), Vector3(r * 1.8, h, r * 1.8))


## Arcade sur colonnes entre a et b (ligne parallèle à X ou à Z), mur plein au-dessus jusqu'à `top`.
func _arcade(mat: Material, a: Vector3, b: Vector3, n: int, spring: float, top: float, thick: float, cr: float, col_mat: Material) -> void:
	var d := b - a
	d.y = 0.0
	var length := d.length()
	var dir := d / length
	var perp := Vector3(-dir.z, 0, dir.x)
	var bay := length / float(n)
	var r := bay * 0.5 - cr
	var segs := 8
	for i in range(n + 1):
		var cp := a + dir * (i * bay)
		_column(col_mat, Vector3(cp.x, a.y, cp.z), cr, spring - a.y)
		var pier_c := cp + Vector3(0, (spring + top) * 0.5 - a.y, 0)
		var sz := Vector3(absf(dir.x) * cr * 2.0 + absf(perp.x) * thick, top - spring, absf(dir.z) * cr * 2.0 + absf(perp.z) * thick)
		_box(mat, Vector3(pier_c.x, (spring + top) * 0.5, pier_c.z), sz)
	for i in range(n):
		var c0 := a + dir * (i * bay + bay * 0.5)
		var pts: Array[Vector3] = []
		for k in range(segs + 1):
			var th := PI - PI * float(k) / float(segs)
			pts.append(Vector3(c0.x, spring, c0.z) + dir * (r * cos(th)) + Vector3.UP * (r * sin(th)))
		for side in [-1.0, 1.0]:
			var off := perp * thick * 0.5 * float(side)
			for k in range(segs):
				var p0 := pts[k] + off
				var p1 := pts[k + 1] + off
				_q(mat, p0, p1, Vector3(p1.x, top, p1.z), Vector3(p0.x, top, p0.z), perp * float(side))
		for k in range(segs):
			var mid := (pts[k] + pts[k + 1]) * 0.5
			var nin := (Vector3(c0.x, spring, c0.z) - mid).normalized()
			_q(mat, pts[k] + perp * thick * 0.5, pts[k + 1] + perp * thick * 0.5, pts[k + 1] - perp * thick * 0.5, pts[k] - perp * thick * 0.5, nin)
	var e := b + Vector3(0, 0, 0)
	_q(mat, Vector3(a.x, top, a.z) + perp * thick * 0.5, Vector3(e.x, top, e.z) + perp * thick * 0.5,
		Vector3(e.x, top, e.z) - perp * thick * 0.5, Vector3(a.x, top, a.z) - perp * thick * 0.5, Vector3.UP)


## Toit en appentis (visible des deux côtés) entre deux lignes parallèles à X.
func _lean_x(x0: float, x1: float, z_hi: float, y_hi: float, z_lo: float, y_lo: float) -> void:
	var n := Vector3(0, absf(z_lo - z_hi), (y_hi - y_lo) * signf(z_lo - z_hi)).normalized()
	_q2(tiles, P(x0, y_hi, z_hi), P(x1, y_hi, z_hi), P(x1, y_lo, z_lo), P(x0, y_lo, z_lo), n)


## Toit en appentis entre deux lignes parallèles à Z.
func _lean_z(z0: float, z1: float, x_hi: float, y_hi: float, x_lo: float, y_lo: float) -> void:
	var n := Vector3((y_hi - y_lo) * signf(x_lo - x_hi), absf(x_lo - x_hi), 0).normalized()
	_q2(tiles, P(x_hi, y_hi, z0), P(x_hi, y_hi, z1), P(x_lo, y_lo, z1), P(x_lo, y_lo, z0), n)


## Toit à deux pentes le long de X, avec sous-face en bois (charpente apparente de l'intérieur).
func _gable_x(x0: float, x1: float, half_w: float, y_eave: float, rh: float, under: bool = true) -> void:
	for sz in [-1.0, 1.0]:
		var s := float(sz)
		var n := Vector3(0, half_w, rh * s).normalized()
		_q(tiles, P(x0, y_eave, half_w * s), P(x1, y_eave, half_w * s), P(x1, y_eave + rh, 0), P(x0, y_eave + rh, 0), n)
		if under:
			_q(timber, P(x0, y_eave - 0.05, half_w * s), P(x1, y_eave - 0.05, half_w * s), P(x1, y_eave + rh - 0.05, 0), P(x0, y_eave + rh - 0.05, 0), -n)
	for xe in [x0, x1]:
		WorldBuilder._tri_o(_st(w.mats["brick"]), P(xe, y_eave, -half_w), P(xe, y_eave, half_w), P(xe, y_eave + rh, 0),
			Vector3(1 if xe == x1 else -1, 0, 0), Color.WHITE)


func _ev(name: String, center: Vector3, size: Vector3, level: String, sources: Array, note: String) -> void:
	w.add_evidence(name, level, sources, center, size, note, "monument")


func _flush() -> void:
	for mat in _batches:
		var mi := MeshInstance3D.new()
		mi.mesh = (_batches[mat] as SurfaceTool).commit()
		mi.material_override = mat
		w.add_child(mi)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 12
	for mat in _cols:
		var lst: Array = _cols[mat]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cyl
		mm.instance_count = lst.size()
		for i in range(lst.size()):
			mm.set_instance_transform(i, lst[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		w.add_child(mmi)


# ---------------------------------------------------------------- podium, escalier

func _podium_and_steps() -> void:
	var stone: Material = w.mats["stone"]
	# Podium : la basilique et l'atrium sont plus hauts que la place (escalier d'Alfarano, « N »)
	_solid(stone, P(158.0, fy * 0.5, 0), Vector3(98.0, fy, 66.0))           # atrium, porterie, palier
	_solid(stone, P(69.5, fy * 0.5, 0), Vector3(85.0, fy, 66.0))            # corps de la basilique
	_solid(stone, P(-0.5, fy * 0.5, 0), Vector3(55.0, fy, 96.0))            # croisée, transept, abside
	_box(w.mats["stone"], P(69.5, fy + 0.02, 0), Vector3(85.0, 0.04, 62.0))  # dallage de pierre de la nef
	# Escalier : 16 marches de la place jusqu'au palier
	var x_top := 207.0
	var x_bot := 231.0
	var n := 16
	var run := (x_bot - x_top) / float(n)
	for i in range(n):
		var hgt := fy * float(n - i) / float(n)
		_box(stone, P(x_top + (i + 0.5) * run, hgt * 0.5, 0), Vector3(run + 0.02, hgt, 43.0))
	# Rampe invisible sous les marches (le personnage peut monter)
	var slope_len := sqrt((x_bot - x_top) * (x_bot - x_top) + fy * fy)
	var ang := atan2(fy, x_bot - x_top)
	_collider(P((x_top + x_bot) * 0.5, fy * 0.5 - 0.25, 0), Vector3(slope_len, 0.5, 43.0), Basis(Vector3.BACK, ang))
	for sz in [-1.0, 1.0]:
		_solid(stone, P((x_top + x_bot) * 0.5, fy * 0.5 + 0.5, 22.2 * float(sz)), Vector3(x_bot - x_top, fy + 1.0, 1.4))
	_ev("Escalier et podium de Saint-Pierre", P(219, fy * 0.5, 0), Vector3(24, fy, 43), "inferred", ["alfarano_1590", "brewer_1891"],
		"Escalier « N » du plan d'Alfarano (largeur et longueur mesurées). La hauteur du podium (3 m) et le nombre de marches sont déduits.")


# ---------------------------------------------------------------- porterie, loggia de la Bénédiction

func _gatehouse_and_loggia() -> void:
	var stone: Material = w.mats["stone"]
	var brick: Material = w.mats["brick"]
	# Mur est de l'atrium, avec le passage central
	_solid(brick, P(179.0, fy + 7.0, 18.5), Vector3(2.0, 14.0, 27.0))
	_solid(brick, P(179.0, fy + 7.0, -18.5), Vector3(2.0, 14.0, 27.0))
	_box(brick, P(179.0, fy + 11.0, 0), Vector3(2.0, 6.0, 10.0))
	# Tour sud de la porterie (« M » d'Alfarano, élévation d'après Brewer)
	_solid(brick, P(189.0, fy + 8.0, 13.0), Vector3(18.0, 16.0, 13.0))
	w._add_roof(P(189.0, fy + 16.0, 13.0), Vector2(18.0, 13.0), 3.5, w.roof_mats[1])
	for k in range(3):
		_box(w.mats["dark"], P(198.05, fy + 4.0 + k * 4.0, 9.0 + k * 0.0), Vector3(0.12, 2.6, 2.0))
		_box(w.mats["dark"], P(198.05, fy + 4.0 + k * 4.0, 17.0), Vector3(0.12, 2.6, 2.0))
	# Passage voûté vers l'atrium
	_box(brick, P(189.0, fy + 11.5, 0), Vector3(18.0, 9.0, 13.0))
	_collider(P(189.0, fy + 11.5, 0), Vector3(18.0, 9.0, 13.0))
	_box(w.mats["dark"], P(198.05, fy + 3.5, 0), Vector3(0.1, 7.0, 6.0))
	# Loggia de la Bénédiction (Pie II 1463 - Innocent VIII 1492) : trois étages d'arcades en travertin
	var lx0 := 180.0
	var lx1 := 198.0
	_solid(w.mats["castel"], P((lx0 + lx1) * 0.5, fy + 10.0, -19.5), Vector3(lx1 - lx0, 20.0, 25.0))
	for row in range(3):
		var yb := fy + 1.0 + row * 6.3
		for k in range(4):
			var zc := -29.0 + k * 6.3
			_box(w.mats["dark"], P(lx1 + 0.06, yb + 2.4, zc), Vector3(0.12, 4.6, 3.6))
			_box(marble, P(lx1 + 0.25, yb + 0.1, zc), Vector3(0.5, 0.25, 4.2))          # balustrade
			_box(marble, P(lx1 + 0.15, yb + 4.85, zc), Vector3(0.3, 0.5, 4.4))           # archivolte
			_box(marble, P(lx1 + 0.2, yb + 2.6, zc - 2.55), Vector3(0.4, 5.4, 0.7))      # pilastre
		_box(marble, P(lx1 + 0.3, yb + 5.4, -19.5), Vector3(0.6, 0.45, 25.4))             # corniche
	_ev("Loggia de la Bénédiction", P(189, fy + 10, -19.5), Vector3(18, 20, 25), "inferred", ["lees_milne", "alfarano_1590"],
		"Commencée par Pie II (1463), achevée par Innocent VIII (1484-1492) sur le front est de l'atrium, au nord de l'entrée. Trois étages d'arcades ; dimensions déduites.")
	_ev("Porterie de l'atrium", P(189, fy + 8, 8), Vector3(18, 16, 26), "inferred", ["alfarano_1590", "brewer_1891"],
		"Bâtiment d'entrée « M » du plan d'Alfarano ; élévation d'après la reconstitution de Brewer (état vers 1450).")


# ---------------------------------------------------------------- atrium (quadriportique)

func _atrium() -> void:
	var stone: Material = w.mats["stone"]
	var brick: Material = w.mats["brick"]
	var xw := 121.0      # bord ouest de la cour
	var xe := 168.0      # bord est de la cour
	var zc := 22.0       # demi-largeur de la cour
	var zo := 32.0       # demi-largeur extérieure
	_box(w.mats["road"], P((xw + xe) * 0.5, fy + 0.02, 0), Vector3(xe - xw, 0.04, zc * 2.0))
	# Murs extérieurs nord et sud
	for sz in [-1.0, 1.0]:
		var s := float(sz)
		_solid(brick, P((112.0 + 179.0) * 0.5, fy + 5.0, zo * s), Vector3(67.0, 10.0, 1.4))
		# Portiques latéraux (K, L) : arcades sur la cour, toit en appentis
		_arcade(stone, P(xw, fy, zc * s), P(xe, fy, zc * s), 9, fy + 5.0, fy + 7.5, 1.0, 0.35, marble)
		_lean_x(112.0, 178.0, zo * s - 0.7 * s, fy + 10.0, zc * s, fy + 7.5)
	# Portique ouest (narthex, « I ») devant la façade, et portique est (« M »)
	_arcade(stone, P(xw, fy, -zc), P(xw, fy, zc), 9, fy + 5.0, fy + 7.5, 1.0, 0.35, marble)
	_lean_z(-zo, zo, 112.0, fy + 10.0, xw, fy + 7.5)
	_arcade(stone, P(xe, fy, -zc), P(xe, fy, zc), 9, fy + 5.0, fy + 7.5, 1.0, 0.35, marble)
	# Au-dessus de l'arcade est, face à la cour : la Navicella de Giotto (1305-1313)
	_box(brick, P(xe + 0.6, fy + 11.0, 0), Vector3(1.2, 7.0, zc * 2.0))
	_box(mosaic_blue, P(xe - 0.05, fy + 11.0, 0), Vector3(0.12, 5.0, 18.0))
	_box(w.mats["gold"], P(xe - 0.03, fy + 13.7, 0), Vector3(0.1, 0.4, 18.6))
	_box(w.mats["gold"], P(xe - 0.03, fy + 8.3, 0), Vector3(0.1, 0.4, 18.6))
	_lean_z(-zo, zo, 178.0, fy + 14.5, xe + 1.2, fy + 14.0)
	_ev("Atrium (« Jardin du Paradis »)", P((xw + xe) * 0.5, fy + 5, 0), Vector3(67, 10, 64), "inferred", ["alfarano_1590", "lees_milne", "brewer_1891"],
		"Quadriportique mesuré sur le plan d'Alfarano (cour d'environ 47 × 44 m, portiques d'environ 10 m). Arcades et toits d'après Brewer.")
	_ev("Mosaïque de la Navicella (Giotto)", P(xe, fy + 11, 0), Vector3(1, 5, 18), "documented", ["wp_old_stpeters"],
		"Au-dessus de l'arcade d'entrée, face à la cour (1305-1313). Représentée ici par un panneau simplifié.")


func _cantharus() -> void:
	var cx := 142.0
	var c := P(cx, fy, 0)
	# Bassin et Pigna (pomme de pin de bronze) sous l'édicule
	w._add_cylinder(c + Vector3(0, 0.5, 0), 3.4, 1.0, w.mats["stone"])
	w._add_cylinder(c + Vector3(0, 1.02, 0), 3.0, 0.06, w._fountain_water(2.0), false)
	w._add_cylinder(c + Vector3(0, 2.9, 0), 1.25, 3.8, w.mats["bronze"], false, 0.25)
	w._add_fountain(c + Vector3(0, 1.05, 0), Fountain.Kind.CANTHARUS)
	# Édicule carré : huit colonnes de porphyre, coupole de bronze doré (Lees-Milne)
	var h := 4.2
	for p in [Vector2(-4, -4), Vector2(0, -4), Vector2(4, -4), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4), Vector2(-4, 4), Vector2(-4, 0)]:
		_column(porphyry, c + Vector3(p.x, 0, p.y), 0.28, 6.0, true)
	_box(marble, c + Vector3(0, 6.3, 0), Vector3(8.9, 0.6, 8.9))
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = h
	sm.height = h
	sm.is_hemisphere = true
	dome.mesh = sm
	dome.material_override = w.mats["gold"]
	dome.position = c + Vector3(0, 6.6, 0)
	w.add_child(dome)
	_ev("Cantharus (fontaine de l'atrium)", c + Vector3(0, 4, 0), Vector3(9, 11, 9), "documented", ["lees_milne", "brewer_1891", "alfarano_1590"],
		"Édicule carré à coupole de bronze doré sur huit colonnes de porphyre, abritant la Pigna. Position au centre de la cour (plan d'Alfarano).")


# ---------------------------------------------------------------- façade et nef

func _facade() -> void:
	var brick: Material = w.mats["brick"]
	var xf := 111.0
	# Partie basse : murs entre les cinq portes (passages ouverts)
	var doors := [[-27.0, 3.0], [-17.5, 3.5], [0.0, 5.0], [17.5, 3.5], [27.0, 3.0]]
	var z := -32.0
	for d in doors:
		var dz: float = d[0]
		var dw: float = d[1]
		var z1 := dz - dw * 0.5
		if z1 > z:
			_solid(brick, P(xf, fy + 4.0, (z + z1) * 0.5), Vector3(2.0, 8.0, z1 - z))
		z = dz + dw * 0.5
	_solid(brick, P(xf, fy + 4.0, (z + 32.0) * 0.5), Vector3(2.0, 8.0, 32.0 - z))
	# Partie haute : nef centrale jusqu'au pignon, bas-côtés plus bas
	_solid(brick, P(xf, fy + 17.5, 0), Vector3(2.0, 19.0, 26.0))
	for sz in [-1.0, 1.0]:
		_solid(brick, P(xf, fy + 12.5, 17.5 * float(sz)), Vector3(2.0, 9.0, 9.0))
		_solid(brick, P(xf, fy + 10.0, 27.0 * float(sz)), Vector3(2.0, 4.0, 10.0))
	WorldBuilder._tri_o(_st(brick), P(xf + 1.0, fy + 27.0, -13.0), P(xf + 1.0, fy + 27.0, 13.0), P(xf + 1.0, fy + 33.0, 0), Vector3.RIGHT, Color.WHITE)
	# Trois grandes fenêtres, bande de mosaïques dorées, oculus du pignon (d'après Brewer)
	for dz2 in [-7.0, 0.0, 7.0]:
		_box(w.mats["dark"], P(xf + 1.05, fy + 15.5, dz2), Vector3(0.12, 7.0, 3.0))
	_box(w.mats["gold"], P(xf + 1.05, fy + 23.5, 0), Vector3(0.12, 6.0, 24.0))
	var ocu := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 0.15
	ocu.mesh = cm
	ocu.material_override = w.mats["dark"]
	ocu.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), P(xf + 1.05, fy + 29.5, 0))
	w.add_child(ocu)
	_ev("Façade de la basilique", P(xf, fy + 16, 0), Vector3(2, 33, 64), "inferred", ["brewer_1891", "wp_old_stpeters"],
		"Façade à mosaïques sur l'atrium (fenêtres, bande dorée et oculus d'après Brewer). Cinq portes vers les cinq vaisseaux (Wikipedia).")


func _nave() -> void:
	var brick: Material = w.mats["brick"]
	var stone: Material = w.mats["stone"]
	var x_east := 110.0
	var x_west := 29.0          # au-delà commencent les piliers de Bramante
	var x_roof := 45.0          # l'extrémité ouest n'a plus de toit (dessin du chantier)
	var zin := 12.25            # rangées intérieures (nef centrale d'environ 24,5 m)
	var zout := 21.5            # rangées extérieures
	var zwall := 31.5
	var step := 3.65
	var n := 22
	for sz in [-1.0, 1.0]:
		var s := float(sz)
		# Rangées intérieures : colonnes de remploi portant un entablement (architrave)
		for i in range(n):
			var x := 108.4 - i * step
			if x < x_west:
				break
			_column(marble, P(x, fy, zin * s), 0.55, 9.0, true)
		_box(marble, P((x_west + x_east) * 0.5, fy + 9.9, zin * s), Vector3(x_east - x_west, 1.8, 1.4))
		# Mur de la nef au-dessus (fenêtres hautes : onze par côté)
		_box(brick, P((x_west + x_east) * 0.5, fy + 18.9, zin * s), Vector3(x_east - x_west, 16.2, 1.2))
		for k in range(11):
			var wx := x_east - 4.0 - k * (x_east - x_west - 8.0) / 10.0
			_box(w.mats["dark"], P(wx, fy + 22.5, zin * s), Vector3(2.3, 5.0, 1.3))
		# Rangées extérieures : arcades
		_arcade(stone, P(x_east, fy, zout * s), P(x_west + 2.0, fy, zout * s), 21, fy + 7.0, fy + 15.0, 1.0, 0.45, marble)
		# Mur extérieur et ses fenêtres
		_solid(brick, P((x_west + x_east) * 0.5, fy + 6.5, zwall * s), Vector3(x_east - x_west, 13.0, 1.2))
		for k in range(16):
			_box(w.mats["dark"], P(x_east - 4.0 - k * 4.9, fy + 9.0, zwall * s), Vector3(1.8, 3.2, 1.3))
		# Toits des bas-côtés (appentis), seulement sur la partie encore couverte
		_lean_x(x_roof, x_east, (zin + 0.6) * s, fy + 19.0, zout * s, fy + 15.0)
		_lean_x(x_roof, x_east, zout * s, fy + 15.0, (zwall + 0.6) * s, fy + 13.0)
	# Grand toit de la nef (charpente apparente), entraits
	_gable_x(x_roof, x_east, zin + 0.6, fy + 27.0, 6.0)
	var bx := x_roof + 1.5
	while bx < x_east:
		_box(timber, P(bx, fy + 26.8, 0), Vector3(0.5, 0.5, zin * 2.0 + 1.0))
		bx += step
	# Arêtes ruinées des murs, côté chantier (pas de toit à l'ouest)
	for sz in [-1.0, 1.0]:
		var s2 := float(sz)
		var x := x_west
		while x < x_roof:
			_box(brick, P(x + 1.0, fy + 27.0 + rng.randf_range(0.0, 1.5), zin * s2), Vector3(2.0, rng.randf_range(0.4, 2.0), 1.2))
			x += 2.0
	_ev("Nef constantinienne (partie encore en service)", P((x_west + x_east) * 0.5, fy + 15, 0), Vector3(x_east - x_west, 33, 64), "inferred",
		["alfarano_1590", "heemskerck_1533", "lees_milne", "wp_old_stpeters", "spb_chrono"],
		"Cinq vaisseaux mesurés sur le plan d'Alfarano ; 22 colonnes par rangée (Lees-Milne et le plan ; Wikipedia en compte 21) ; rangées intérieures sous architrave, extérieures en arcades ; onze fenêtres hautes par côté. En 1532 l'extrémité ouest n'a plus de toit (dessin du chantier) ; le mur de séparation n'est élevé qu'en 1538. Hauteurs déduites.")


# ---------------------------------------------------------------- croisée de Bramante, tegurio, abside

func _crossing() -> void:
	var stone: Material = w.mats["stone"]
	var po := 18.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := P(po * float(sx), fy + 14.0, po * float(sz))
			_solid(stone, c, Vector3(16.0, 28.0, 16.0))
			_box(marble, c + Vector3(0, 13.4, 0), Vector3(16.8, 1.2, 16.8))         # corniche d'imposte
			for face in [Vector3(8.05, 0, 0), Vector3(-8.05, 0, 0)]:
				_box(marble, c + face + Vector3(0, -2.0, 3.5), Vector3(0.12, 22.0, 2.0))   # pilastres
				_box(marble, c + face + Vector3(0, -2.0, -3.5), Vector3(0.12, 22.0, 2.0))
	w._arch_block(P(0, fy, -po), 0.0, 21.0, 16.0, 28.0, 46.0, stone)
	w._arch_block(P(0, fy, po), 0.0, 21.0, 16.0, 28.0, 46.0, stone)
	w._arch_block(P(-po, fy, 0), PI * 0.5, 21.0, 16.0, 28.0, 46.0, stone)
	w._arch_block(P(po, fy, 0), PI * 0.5, 21.0, 16.0, 28.0, 46.0, stone)
	# Caissons de l'arc est (visibles depuis la nef sur le dessin du chantier)
	var r := 10.5
	for k in range(2, 8):
		var th := PI * float(k) / 9.0
		for xx in [-5.0, -1.7, 1.7, 5.0]:
			_box(w.mats["dark"], P(po + float(xx), fy + 28.0 + r * sin(th) - 0.08, r * cos(th)), Vector3(1.6, 0.12, 1.4))
	_ev("Croisée de Bramante (piliers et arcs, 1506-1514)", P(0, fy + 23, 0), Vector3(53, 46, 53), "documented",
		["eng_piers", "heemskerck_1533", "brit_stpeters"],
		"Quatre piliers (environ 90 pieds) reliés par des arcs à caissons (environ 150 pieds), achevés en 1514 ; la croisée n'a pas de toit. Section des piliers approximative.")


func _tegurio() -> void:
	# Édicule dorique de Bramante qui protège le maître-autel (dessin du chantier) : trois arcades entre colonnes jumelées,
	# entablement à triglyphes, attique à panneaux, fronton.
	var xf := 6.0
	var xb := -2.0
	var hw := 10.0
	_arcade(marble, P(xf, fy, -hw), P(xf, fy, hw), 3, fy + 7.5, fy + 9.5, 1.2, 0.5, marble)
	for zc in [-hw, -hw / 3.0, hw / 3.0, hw]:
		_column(marble, P(xf + 1.1, fy, float(zc)), 0.45, 9.5)
	for sz in [-1.0, 1.0]:
		_solid(marble, P((xf + xb) * 0.5, fy + 4.75, hw * float(sz)), Vector3(xf - xb, 9.5, 1.2))
	_box(marble, P((xf + xb) * 0.5 + 0.6, fy + 10.5, 0), Vector3(xf - xb + 2.4, 2.0, hw * 2.0 + 1.6))       # entablement
	for k in range(13):
		_box(w.mats["dark"], P(xf + 1.85, fy + 10.6, -hw + k * hw * 2.0 / 12.0), Vector3(0.1, 1.0, 0.45))   # triglyphes
	_box(marble, P((xf + xb) * 0.5 + 0.3, fy + 13.3, 0), Vector3(xf - xb + 1.6, 3.6, hw * 2.0 + 0.8))      # attique
	for zc2 in [-6.5, 0.0, 6.5]:
		_box(w.mats["stone"], P(xf + 1.15, fy + 13.3, float(zc2)), Vector3(0.1, 2.2, 5.0))
	var top := fy + 15.1
	WorldBuilder._tri_o(_st(marble), P(xf + 1.1, top, -hw - 0.4), P(xf + 1.1, top, hw + 0.4), P(xf + 1.1, top + 3.8, 0), Vector3.RIGHT, Color.WHITE)
	for sz in [-1.0, 1.0]:
		var s := float(sz)
		_q(lead, P(xb, top, (hw + 0.4) * s), P(xf + 1.1, top, (hw + 0.4) * s), P(xf + 1.1, top + 3.8, 0), P(xb, top + 3.8, 0), Vector3(0, hw, 3.8 * s).normalized())
	_box(w.mats["gold"], P(0.5, fy + 1.0, 0), Vector3(3.0, 2.0, 4.5))      # autel
	_ev("Tegurio de Bramante (protection du maître-autel)", P(2, fy + 9, 0), Vector3(10, 19, 21), "documented", ["heemskerck_1533"],
		"Visible sur le dessin du chantier : édicule dorique à trois arcades, triglyphes, attique et fronton, devant l'abside constantinienne. Dimensions déduites du dessin.")


func _apse_and_transept_ruins() -> void:
	var brick: Material = w.mats["brick"]
	var r := 10.2
	var t := 1.6
	var y_spring := fy + 20.0
	var segs := 14
	# Mur semi-circulaire de l'abside (à l'ouest de la corde x = 0)
	for k in range(segs):
		var a0 := PI * 0.5 + PI * float(k) / float(segs)
		var a1 := PI * 0.5 + PI * float(k + 1) / float(segs)
		var i0 := P(r * cos(a0), fy, r * sin(a0))
		var i1 := P(r * cos(a1), fy, r * sin(a1))
		var o0 := P((r + t) * cos(a0), fy, (r + t) * sin(a0))
		var o1 := P((r + t) * cos(a1), fy, (r + t) * sin(a1))
		var nin := Vector3(-cos((a0 + a1) * 0.5), 0, -sin((a0 + a1) * 0.5))
		_q(brick, i0, i1, i1 + Vector3(0, y_spring - fy, 0), i0 + Vector3(0, y_spring - fy, 0), nin)
		_q(brick, o0, o1, o1 + Vector3(0, y_spring - fy, 0), o0 + Vector3(0, y_spring - fy, 0), -nin)
		_collider((i0 + o1) * 0.5 + Vector3(0, (y_spring - fy) * 0.5, 0), Vector3(2.0, y_spring - fy, 2.0))
	# Demi-coupole (cul-de-four) : surface intérieure dorée (mosaïque), extérieure couverte de plomb
	var rings := 6
	for i in range(rings):
		var e0 := PI * 0.5 * float(i) / float(rings)
		var e1 := PI * 0.5 * float(i + 1) / float(rings)
		for k in range(segs):
			var a0 := PI * 0.5 + PI * float(k) / float(segs)
			var a1 := PI * 0.5 + PI * float(k + 1) / float(segs)
			for layer in [[r, true], [r + t, false]]:
				var rr: float = layer[0]
				var inner: bool = layer[1]
				var p00 := P(rr * cos(e0) * cos(a0), y_spring + rr * sin(e0), rr * cos(e0) * sin(a0))
				var p01 := P(rr * cos(e0) * cos(a1), y_spring + rr * sin(e0), rr * cos(e0) * sin(a1))
				var p11 := P(rr * cos(e1) * cos(a1), y_spring + rr * sin(e1), rr * cos(e1) * sin(a1))
				var p10 := P(rr * cos(e1) * cos(a0), y_spring + rr * sin(e1), rr * cos(e1) * sin(a0))
				var mid := (p00 + p11) * 0.5
				var nrm := (mid - P(0, y_spring, 0)).normalized()
				_q(w.mats["gold"] if inner else lead, p00, p01, p11, p10, -nrm if inner else nrm)
	# Mur de l'arc de l'abside, côté est (ouverture sur la croisée)
	_arcade(brick, P(0.8, fy, -10.6), P(0.8, fy, 10.6), 1, y_spring, y_spring + 12.0, 1.6, 0.4, brick)
	for sz in [-1.0, 1.0]:
		_solid(brick, P(0.8, fy + (y_spring + 12.0 - fy) * 0.5, 16.4 * float(sz)), Vector3(1.6, y_spring + 12.0 - fy, 11.6))
	_ev("Abside constantinienne", P(-5, fy + 15, 0), Vector3(24, 32, 26), "inferred", ["alfarano_1590", "heemskerck_1533"],
		"Encore debout en 1532, derrière le tegurio (dessin du chantier) ; rayon mesuré sur le plan d'Alfarano (environ 10 m). Hauteurs déduites.")
	# Transept : en partie démoli pour le chantier ; seuls subsistent des pans de mur ruinés (état déduit)
	var segs_t := [[Vector3(10.0, 0, -47.0), Vector3(20.0, 0, 0.0)], [Vector3(10.0, 0, 47.0), Vector3(20.0, 0, 0.0)],
		[Vector3(0.8, 0, -36.0), Vector3(0.0, 0, 22.0)], [Vector3(0.8, 0, 36.0), Vector3(0.0, 0, 22.0)]]
	for sg in segs_t:
		var c0: Vector3 = sg[0]
		var ext: Vector3 = sg[1]
		var along_x := ext.x > 0.0
		var length := ext.x if along_x else ext.z
		var nseg := int(length / 2.5)
		for i in range(nseg):
			var hgt := rng.randf_range(3.0, 12.0)
			var off := -length * 0.5 + (i + 0.5) * length / float(nseg)
			var cc := c0 + (Vector3(off, 0, 0) if along_x else Vector3(0, 0, off))
			_solid(brick, P(cc.x, fy + hgt * 0.5, cc.z), Vector3(2.6 if along_x else 1.6, hgt, 1.6 if along_x else 2.6))
	_ev("Transept constantinien (vestiges)", P(10, fy + 6, 0), Vector3(20, 12, 94), "inferred", ["alfarano_1590", "heemskerck_1533"],
		"Emprise mesurée sur le plan d'Alfarano (environ 92 × 20 m). Son état exact en 1532 n'est pas documenté ici : représenté par des pans ruinés.")


# ---------------------------------------------------------------- campanile, rotondes, obélisque

func _campanile() -> void:
	var c := P(189.0, 0.0, -43.0)
	var stone: Material = w.mats["stone"]
	_solid(stone, c + Vector3(0, 22.5, 0), Vector3(9.0, 45.0, 9.0))
	for lvl in range(4):
		var y := 20.0 + lvl * 6.5
		for face in [Vector3(4.55, 0, 0), Vector3(-4.55, 0, 0)]:
			for dz in [-1.6, 1.6]:
				_box(w.mats["dark"], c + face + Vector3(0, y, float(dz)), Vector3(0.12, 3.4, 1.2))
		for face2 in [Vector3(0, 0, 4.55), Vector3(0, 0, -4.55)]:
			for dx in [-1.6, 1.6]:
				_box(w.mats["dark"], c + face2 + Vector3(float(dx), y, 0), Vector3(1.2, 3.4, 0.12))
		_box(marble, c + Vector3(0, y + 2.6, 0), Vector3(9.6, 0.4, 9.6))
	w._add_cylinder(c + Vector3(0, 51.0, 0), 5.6, 12.0, lead, false, 0.15)
	_ev("Campanile", c + Vector3(0, 28, 0), Vector3(9, 57, 9), "inferred", ["alfarano_1590", "brewer_1891"],
		"« Turris campanaria » (n° 151) du plan d'Alfarano, au nord de l'entrée ; tour romane à flèche d'après Brewer. Hauteur déduite.")


func _rotundas_and_obelisk() -> void:
	var brick: Material = w.mats["brick"]
	for spec in [[6.6, "Rotonde de Sant'Andrea (Santa Maria della Febbre)"], [49.5, "Rotonde de Santa Petronilla"]]:
		var dx: float = spec[0]
		var c := P(dx, 0.0, 62.7)
		w._add_cylinder(c + Vector3(0, 8.0, 0), 12.0, 16.0, brick)
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 12.4
		sm.height = 9.0
		sm.is_hemisphere = true
		dome.mesh = sm
		dome.material_override = lead
		dome.position = c + Vector3(0, 16.0, 0)
		w.add_child(dome)
		_ev(String(spec[1]), c + Vector3(0, 10, 0), Vector3(25, 21, 25), "inferred", ["alfarano_1590"],
			"Rotonde antique au sud du transept, position et diamètre mesurés sur le plan d'Alfarano ; élévation déduite.")
	_solid(brick, P(28.0, 5.0, 62.7), Vector3(19.0, 10.0, 7.0))
	var ob := P(70.4, 0.0, 62.7)
	_solid(w.mats["stone"], ob + Vector3(0, 0.75, 0), Vector3(5.0, 1.5, 5.0))
	_solid(w.mats["castel"], ob + Vector3(0, 1.5 + 12.75, 0), Vector3(2.6, 25.5, 2.6))
	w._add_cylinder(ob + Vector3(0, 1.5 + 26.5, 0), 1.8, 2.0, w.mats["castel"], false, 0.05)
	_ev("Obélisque du Vatican", ob + Vector3(0, 13, 0), Vector3(6, 28, 6), "documented", ["alfarano_1590"],
		"Sur la spina du cirque de Néron, au sud de la basilique (n° 171 du plan d'Alfarano) ; déplacé en 1586.")

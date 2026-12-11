class_name HouseDetails
extends RefCounted
## Petites pièces qui font vivre les maisons et les rues : tuiles canal en rive et au faîtage, abouts de chevrons,
## pots de fleurs, enseignes, lanternes à potence, niches de Madone (edicole sacre), tonneaux, caisses, charrettes.
## Toutes construites avec ArchKit puis instanciées ; origine et orientation précisées pour chaque pièce.

static var _m: Dictionary = {}


static func mat(col: String, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var key := col + str(rough) + str(metal)
	if not _m.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(col)
		m.roughness = rough
		m.metallic = metal
		_m[key] = m
	return _m[key]


## Demi-tuile canal (coppo) : axe local +Z, largeur w, longueur ln, ouverte vers le bas.
static func _coppo(k: ArchKit, m: Material, c: Vector3, w: float, ln: float, taper: float = 0.85) -> void:
	var f := func(u: float, v: float) -> Vector3:
		var a := PI * u
		var r := w * 0.5 * lerpf(1.0, taper, v)
		return c + Vector3(cos(a) * r, sin(a) * r * 0.8, (v - 0.5) * ln)
	var ins := func(_u: float, v: float) -> Vector3:
		return c + Vector3(0, -0.2, (v - 0.5) * ln)
	k.surface(m, f, 5, 1, ins)
	# about visible (épaisseur de la tuile)
	for i in range(5):
		var a0 := PI * float(i) / 5.0
		var a1 := PI * float(i + 1) / 5.0
		var r := w * 0.5
		var p := c + Vector3(0, 0, ln * 0.5)
		k.quad_f(m, p + Vector3(cos(a0) * r, sin(a0) * r * 0.8, 0), p + Vector3(cos(a1) * r, sin(a1) * r * 0.8, 0),
			p + Vector3(cos(a1) * r * 0.8, sin(a1) * r * 0.64, 0), p + Vector3(cos(a0) * r * 0.8, sin(a0) * r * 0.64, 0), Vector3.BACK)


## Rive de toit : 2 m de tuiles canal (couvrantes) qui dépassent de l'égout. Local : X le long de l'égout,
## Z vers l'extérieur dans le plan du toit (déjà incliné par l'instance), Y normale du toit.
static func eave_strip() -> ArrayMesh:
	var k := ArchKit.new()
	var tiles := [mat("a35a3a"), mat("9a5236"), mat("ad6444"), mat("8e4c34")]
	var n := 11
	for i in range(n):
		var x := -1.0 + (float(i) + 0.5) * 2.0 / float(n)
		_coppo(k, tiles[(i * 7) % 4], Vector3(x, 0.03, -0.05), 0.17, 0.55)
		# tuile de dessous (courante) entre deux couvrantes
		k.box(tiles[(i * 3) % 4], Vector3(x + 1.0 / float(n), 0.0, -0.08), Vector3(0.12, 0.02, 0.5))
	k.box(mat("6e3b28"), Vector3(0, -0.03, -0.2), Vector3(2.0, 0.04, 0.3))           # lit de mortier sous la rive
	return k.commit_mesh()


## Faîtage : tuiles faîtières sur 2 m. Local : X le long du faîte, Y vers le haut.
static func ridge_strip() -> ArrayMesh:
	var k := ArchKit.new()
	var tiles := [mat("a35a3a"), mat("94503a"), mat("ad6444")]
	for i in range(5):
		var x := -1.0 + (float(i) + 0.5) * 0.4
		var f := func(u: float, v: float) -> Vector3:
			var a := PI * u
			return Vector3(x + (v - 0.5) * 0.46, sin(a) * 0.11, cos(a) * 0.14 * lerpf(1.0, 0.85, v))
		var ins := func(_u: float, v: float) -> Vector3:
			return Vector3(x + (v - 0.5) * 0.46, -0.3, 0)
		k.surface(tiles[i % 3], f, 6, 1, ins)
	k.box(mat("c9b79a"), Vector3(0, -0.01, 0), Vector3(2.0, 0.05, 0.26))               # mortier
	return k.commit_mesh()


## Abouts de chevrons sous l'avant-toit : local X le long de l'égout, Z vers l'extérieur.
static func rafter_strip() -> ArrayMesh:
	var k := ArchKit.new()
	var wood := mat("5c3f28")
	for i in range(3):
		var x := -1.0 + (float(i) + 0.5) * 2.0 / 3.0
		k.box(wood, Vector3(x, 0.0, 0.2), Vector3(0.12, 0.14, 0.62))
		k.box(wood, Vector3(x, -0.02, 0.49), Vector3(0.12, 0.1, 0.06), Basis(Vector3.RIGHT, 0.5))
	k.box(mat("4a3220"), Vector3(0, 0.09, 0.25), Vector3(2.0, 0.03, 0.66))               # voligeage
	return k.commit_mesh()


## Pot de terre cuite et sa plante (géraniums, basilic) : origine au fond du pot.
static func pot() -> ArrayMesh:
	var k := ArchKit.new()
	var terra := mat("b0603c")
	k.lathe(terra, ArchKit._cat([Vector2(0.07, 0.0), Vector2(0.1, 0.17), Vector2(0.115, 0.18), Vector2(0.115, 0.21), Vector2(0.095, 0.21), Vector2(0.09, 0.19)]), Vector3.ZERO, 10)
	var leaf := mat("3d5e2c")
	var flower := mat("c23a3a")
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var c := Vector3(cos(a) * 0.06, 0.26 + 0.04 * float(i % 2), sin(a) * 0.06)
		var f := func(u: float, v: float) -> Vector3:
			var t := u * TAU
			var e := (v - 0.5) * PI
			return c + Vector3(cos(t) * cos(e) * 0.07, sin(e) * 0.05, sin(t) * cos(e) * 0.07)
		var ins := func(_u: float, _v: float) -> Vector3:
			return c
		k.surface(leaf, f, 6, 4, ins)
	for i in range(4):
		var a2 := TAU * float(i) / 4.0 + 0.4
		k.box(flower, Vector3(cos(a2) * 0.07, 0.33, sin(a2) * 0.07), Vector3(0.04, 0.04, 0.04))
	return k.commit_mesh()


## Enseigne suspendue à une potence de fer : origine au point d'ancrage sur le mur, la potence sort vers +Z.
static func sign_mesh(paint: String) -> ArrayMesh:
	var k := ArchKit.new()
	var iron := mat("2a2522", 0.5, 0.4)
	k.box(iron, Vector3(0, 0, 0.45), Vector3(0.04, 0.04, 0.9))
	k.box(iron, Vector3(0, -0.2, 0.2), Vector3(0.03, 0.03, 0.5), Basis(Vector3.RIGHT, -0.7))
	k.box(iron, Vector3(0, 0.02, 0.02), Vector3(0.12, 0.3, 0.03))
	for z in [0.25, 0.75]:
		k.box(iron, Vector3(0, -0.1, z), Vector3(0.015, 0.2, 0.015))
	k.box(mat("6b4a2c"), Vector3(0, -0.45, 0.5), Vector3(0.05, 0.5, 0.62))
	k.box(mat(paint, 0.7), Vector3(0.03, -0.45, 0.5), Vector3(0.012, 0.36, 0.46))
	k.box(mat("d8b04a", 0.5), Vector3(0.04, -0.45, 0.5), Vector3(0.01, 0.12, 0.2))
	return k.commit_mesh()


## Lanterne à potence : origine au mur, sort vers +Z.
static func lantern() -> ArrayMesh:
	var k := ArchKit.new()
	var iron := mat("25201c", 0.5, 0.4)
	k.box(iron, Vector3(0, 0, 0.25), Vector3(0.035, 0.035, 0.5))
	k.box(iron, Vector3(0, -0.15, 0.12), Vector3(0.025, 0.025, 0.36), Basis(Vector3.RIGHT, -0.8))
	k.box(iron, Vector3(0, -0.08, 0.46), Vector3(0.015, 0.16, 0.015))
	var c := Vector3(0, -0.36, 0.46)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.85, 0.55)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.7, 0.35)
	glass.emission_energy_multiplier = 0.6
	k.lathe(glass, PackedVector2Array([Vector2(0.07, -0.12), Vector2(0.1, 0.06), Vector2(0.0, 0.06)]), c, 6)
	k.lathe(iron, PackedVector2Array([Vector2(0.11, 0.06), Vector2(0.06, 0.14), Vector2(0.015, 0.2), Vector2(0.0, 0.2)]), c, 6)
	k.lathe(iron, PackedVector2Array([Vector2(0.0, -0.16), Vector2(0.075, -0.12)]), c, 6)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		k.box(iron, c + Vector3(cos(a) * 0.085, -0.03, sin(a) * 0.085), Vector3(0.012, 0.18, 0.012))
	return k.commit_mesh()


## Niche de Madone (edicola sacra) : cadre de stuc mouluré, image peinte, petit auvent, lampe votive.
## Origine sur le mur, au bas du cadre ; regarde +Z.
static func shrine(trav: Material) -> ArrayMesh:
	var k := ArchKit.new()
	var w := 0.75
	var h := 1.0
	k.sweep_frame(trav, ArchKit.frame_profile(0.14, 0.08), [Vector3(-w * 0.5, 0, 0), Vector3(-w * 0.5, h * 0.75, 0)] + _arc(w * 0.5, h * 0.75) + [Vector3(w * 0.5, 0, 0)],
		Vector3.BACK, Vector3(0, h * 0.5, 0))
	k.quad_f(mat("2f4f86", 0.8), Vector3(-w * 0.5, 0, 0.01), Vector3(w * 0.5, 0, 0.01), Vector3(w * 0.5, h * 0.75, 0.01), Vector3(-w * 0.5, h * 0.75, 0.01), Vector3.BACK)
	# la Vierge : manteau bleu, voile, visage, auréole dorée
	k.box(mat("1f3d7a", 0.8), Vector3(0, 0.33, 0.02), Vector3(0.26, 0.5, 0.01))
	k.box(mat("b23a3a", 0.8), Vector3(0, 0.3, 0.025), Vector3(0.1, 0.36, 0.01))
	k.box(mat("e2c9a8", 0.7), Vector3(0, 0.62, 0.025), Vector3(0.08, 0.1, 0.01))
	k.lathe(mat("d9b04a", 0.4, 0.6), PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.13, 0.0)]), Vector3(0, 0.64, 0.02), 16)
	k.box(trav, Vector3(0, -0.06, 0.12), Vector3(w + 0.4, 0.1, 0.28))                          # tablette
	for sx in [-1.0, 1.0]:
		k.box(trav, Vector3(float(sx) * (w * 0.5 + 0.1), -0.22, 0.08), Vector3(0.1, 0.24, 0.16))  # consoles
	k.prism(mat("8e4c34"), Vector3(-w * 0.5 - 0.25, h + 0.12, 0.42), Vector3(w * 0.5 + 0.25, h + 0.12, 0.42), Vector3(0, h + 0.38, 0.42), Vector3(0, 0, -0.42))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.6, 0.3)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.55, 0.25)
	glass.emission_energy_multiplier = 1.2
	k.lathe(glass, PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.05, 0.08), Vector2(0.0, 0.1)]), Vector3(0, 0.0, 0.2), 6)
	return k.commit_mesh()


static func _arc(r: float, y: float) -> Array:
	var out: Array = []
	for i in range(1, 12):
		var t := PI - PI * float(i) / 12.0
		out.append(Vector3(cos(t) * r, y + sin(t) * r * 0.6, 0))
	out.append(Vector3(r, y, 0))
	return out


## Groupe de tonneaux cerclés (origine au sol).
static func barrels() -> ArrayMesh:
	var k := ArchKit.new()
	var wood := mat("6d4a2c")
	var hoop := mat("2c2621", 0.5, 0.5)
	for b in [[Vector3(0, 0, 0), 0.9], [Vector3(0.62, 0, 0.1), 0.8], [Vector3(0.3, 0, -0.55), 0.9]]:
		var c: Vector3 = b[0]
		var h: float = b[1]
		k.lathe(wood, ArchKit._cat([Vector2(0.25, 0.0), ArchKit.curve(Vector2(0.25, 0.0), Vector2(0.31, h * 0.5), "ovolo", 3),
			ArchKit.curve(Vector2(0.31, h * 0.5), Vector2(0.25, h), "cavetto", 3), Vector2(0.0, h)]), c, 12)
		for y in [0.1, 0.32, h - 0.32, h - 0.1]:
			var r := 0.25 + 0.06 * sin(PI * float(y) / h) + 0.008
			k.lathe(hoop, PackedVector2Array([Vector2(r, float(y) - 0.03), Vector2(r, float(y) + 0.03)]), c, 12)
	return k.commit_mesh()


## Pile de caisses de bois (origine au sol).
static func crates() -> ArrayMesh:
	var k := ArchKit.new()
	var wood := mat("8a6a44")
	var dark := mat("5e452c")
	for cdef in [[Vector3(0, 0.3, 0), 0.6, 0.0], [Vector3(0.65, 0.25, 0.05), 0.5, 0.2], [Vector3(0.1, 0.85, 0.02), 0.5, -0.15]]:
		var c: Vector3 = cdef[0]
		var s: float = cdef[1]
		var bas := Basis(Vector3.UP, float(cdef[2]))
		k.box(wood, c, Vector3(s, s, s), bas)
		for e in [-1.0, 1.0]:
			k.box(dark, c + bas * Vector3(0, float(e) * s * 0.45, s * 0.51), Vector3(s * 1.02, s * 0.1, 0.02), bas)
			k.box(dark, c + bas * Vector3(float(e) * s * 0.45, 0, s * 0.51), Vector3(s * 0.1, s * 1.02, 0.02), bas)
	k.lathe(mat("c8b07a"), ArchKit._cat([Vector2(0.22, 0.0), Vector2(0.27, 0.25), Vector2(0.18, 0.5), Vector2(0.0, 0.55)]), Vector3(-0.55, 0, 0.15), 8)   # sac
	return k.commit_mesh()


## Charrette à bras (origine au sol, timon vers +Z).
static func cart() -> ArrayMesh:
	var k := ArchKit.new()
	var wood := mat("6e5034")
	var iron := mat("2a2520", 0.5, 0.4)
	k.box(wood, Vector3(0, 0.75, 0), Vector3(1.3, 0.08, 2.0))
	for sx in [-1.0, 1.0]:
		k.box(wood, Vector3(float(sx) * 0.63, 0.98, 0), Vector3(0.06, 0.4, 2.0))
		k.box(wood, Vector3(float(sx) * 0.3, 0.72, 1.9), Vector3(0.08, 0.08, 1.9))
		var wc := Vector3(float(sx) * 0.78, 0.55, -0.2)
		var f := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			return wc + Vector3((v - 0.5) * 0.1, sin(a) * 0.55, cos(a) * 0.55)
		var ins := func(_u: float, _v: float) -> Vector3:
			return wc
		k.surface(iron, f, 16, 1, ins)
		for i in range(6):
			var a2 := PI * float(i) / 6.0
			k.box(wood, wc, Vector3(0.05, 1.05, 0.06), Basis(Vector3.RIGHT, a2))
	k.box(wood, Vector3(0, 0.55, -0.2), Vector3(1.6, 0.08, 0.08))
	for i in range(4):
		k.box(mat("c8b07a"), Vector3(-0.3 + 0.2 * float(i % 2), 0.95, -0.5 + 0.35 * float(i)), Vector3(0.4, 0.3, 0.3), Basis(Vector3.UP, 0.3 * float(i)))
	return k.commit_mesh()

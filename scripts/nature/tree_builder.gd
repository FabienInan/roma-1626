class_name TreeBuilder
extends RefCounted
## Arbres et plantes procéduraux, essences présentes à Rome au XVIIe siècle :
## pin parasol (Pinus pinea), cyprès, chêne vert (yeuse), olivier, peuplier (berges du Tibre), figuier, arbuste,
## touffe d'herbe, roseaux.
## Chaque maillage a deux surfaces : écorce (bark.gdshader) et feuillage en cartes (foliage.gdshader).
## Couleur des sommets : r = poids de balancement (0 au pied, 1 au sommet), g = phase, b = frémissement.
## Deux niveaux de détail : lod 0 (près, environ 250 cartes) et lod 1 (loin, quelques dizaines de grandes cartes).

const SPECIES := ["pine", "cypress", "oak", "olive", "poplar", "fig", "bush", "grass", "reed"]

static var _mats: Dictionary = {}


static func materials(sp: String) -> Array:
	if _mats.has(sp):
		return _mats[sp]
	var bark := ShaderMaterial.new()
	bark.shader = load("res://shaders/bark.gdshader")
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://shaders/foliage.gdshader")
	var p: Array = {
		"pine": [0, Color(0.13, 0.22, 0.09), Color(0.27, 0.35, 0.14), 5.0, 0.6, 0.22, 0.03, Color(0.38, 0.27, 0.2), 1.0],
		"cypress": [1, Color(0.08, 0.15, 0.06), Color(0.18, 0.27, 0.1), 12.0, 0.7, 0.45, 0.02, Color(0.33, 0.25, 0.19), 0.0],
		"oak": [1, Color(0.11, 0.19, 0.08), Color(0.25, 0.32, 0.14), 8.0, 0.74, 0.2, 0.035, Color(0.26, 0.23, 0.2), 0.0],
		"olive": [1, Color(0.32, 0.37, 0.26), Color(0.56, 0.59, 0.46), 9.0, 0.45, 0.25, 0.04, Color(0.42, 0.39, 0.33), 0.0],
		"poplar": [2, Color(0.2, 0.33, 0.11), Color(0.46, 0.56, 0.2), 6.0, 0.55, 0.42, 0.07, Color(0.55, 0.53, 0.47), 0.0],
		"fig": [2, Color(0.18, 0.31, 0.1), Color(0.38, 0.5, 0.18), 4.0, 0.6, 0.25, 0.05, Color(0.5, 0.48, 0.43), 0.0],
		"bush": [1, Color(0.14, 0.24, 0.09), Color(0.3, 0.4, 0.16), 8.0, 0.65, 0.15, 0.04, Color(0.3, 0.25, 0.2), 0.0],
		"grass": [3, Color(0.3, 0.36, 0.16), Color(0.54, 0.55, 0.3), 7.0, 0.6, 0.3, 0.02, Color(0.3, 0.3, 0.2), 0.0],
		"reed": [3, Color(0.42, 0.46, 0.23), Color(0.72, 0.68, 0.42), 7.0, 0.6, 0.55, 0.03, Color(0.4, 0.4, 0.3), 0.0],
	}[sp]
	leaf.set_shader_parameter("leaf_type", int(p[0]))
	leaf.set_shader_parameter("color_a", p[1])
	leaf.set_shader_parameter("color_b", p[2])
	leaf.set_shader_parameter("leaf_scale", float(p[3]))
	leaf.set_shader_parameter("coverage", float(p[4]))
	leaf.set_shader_parameter("sway_amount", float(p[5]))
	leaf.set_shader_parameter("flutter_amount", float(p[6]))
	bark.set_shader_parameter("bark_color", p[7])
	bark.set_shader_parameter("plates", float(p[8]))
	bark.set_shader_parameter("sway_amount", float(p[5]))
	_mats[sp] = [bark, leaf]
	return _mats[sp]


# ---------------------------------------------------------------- primitives

## Branche : cylindre effilé de a à b (rayons r0, r1), poids de balancement selon la hauteur.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, h: float, phase: float, sides: int) -> void:
	var ax := (b - a).normalized()
	b += ax * 0.12                                  # chevauchement : pas de jour entre deux segments
	var side := ax.cross(Vector3.FORWARD if absf(ax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(ax).normalized()
	var ln := a.distance_to(b)
	for i in range(sides):
		var t0 := TAU * float(i) / float(sides)
		var t1 := TAU * float(i + 1) / float(sides)
		var d0 := side * cos(t0) + up * sin(t0)
		var d1 := side * cos(t1) + up * sin(t1)
		var p := [a + d0 * r0, a + d1 * r0, b + d1 * r1, b + d0 * r1]
		var n := [d0, d1, d1, d0]
		var uv := [Vector2(float(i) / sides, 0), Vector2(float(i + 1) / sides, 0), Vector2(float(i + 1) / sides, ln), Vector2(float(i) / sides, ln)]
		var wts := [clampf(a.y / h, 0, 1), clampf(a.y / h, 0, 1), clampf(b.y / h, 0, 1), clampf(b.y / h, 0, 1)]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color(wts[k], phase, 0.0))
			st.set_normal(n[k])
			st.set_uv(uv[k])
			st.add_vertex(p[k])


## Carte de feuillage centrée en p, de taille s, orientée par (right, up) ; normale d'éclairage « sphérique ».
static func _card(st: SurfaceTool, p: Vector3, s: float, right: Vector3, up: Vector3, nrm: Vector3, h: float, phase: float, flutter: float = 1.0) -> void:
	var r := right * s * 0.5
	var u := up * s * 0.5
	var q := [p - r + u, p + r + u, p + r - u, p - r - u]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k in [0, 1, 2, 0, 2, 3]:
		var qk: Vector3 = q[k]
		st.set_color(Color(clampf(qk.y / h, 0.0, 1.0), phase, flutter))
		st.set_normal(nrm)
		st.set_uv(uv[k])
		st.add_vertex(qk)


static func _rand_card(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, center: Vector3, s: float, h: float, facing_up: float) -> void:
	var out := (p - center)
	out.y *= 0.6
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var nrm := (out + Vector3.UP * 0.35).normalized()
	# plan de la carte : tourné au hasard, plus ou moins couché (facing_up : 0 vertical, 1 horizontal)
	var yaw := rng.randf() * TAU
	var tilt := lerpf(rng.randf_range(-0.5, 0.5), PI * 0.5 + rng.randf_range(-0.4, 0.4), facing_up)
	var right := Vector3(cos(yaw), 0, sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, cos(yaw))
	var up := (Vector3.UP * cos(tilt) + fwd * sin(tilt)).normalized()
	_card(st, p, s * rng.randf_range(0.8, 1.2), right, up, nrm, h, rng.randf())


## Point sur (ou un peu sous) la surface d'un ellipsoïde.
static func _shell(rng: RandomNumberGenerator, c: Vector3, r: Vector3, depth: float, upper_only: bool = false) -> Vector3:
	var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
	if upper_only and d.y < -0.2:
		d.y = -d.y * 0.4
	var k := 1.0 - depth * pow(rng.randf(), 1.5)
	return c + Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * k


# ---------------------------------------------------------------- essences

static func build(sp: String, lod: int, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near := lod == 0
	var sides := 7 if near else 4
	var H := 10.0
	match sp:
		"pine":
			var T := rng.randf_range(9.0, 12.5)
			H = T + 3.5
			var lean := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
			var prev := Vector3.ZERO
			for i in range(1, 5):
				var t := float(i) / 4.0
				var p := lean * t * t + Vector3(0, T * t, 0) + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)) * float(i < 4)
				_limb(bark, prev, p, lerpf(0.34, 0.2, t - 0.25), lerpf(0.34, 0.2, t), H, 0.0, sides)
				prev = p
			var R := rng.randf_range(4.8, 6.4)
			var C := prev + Vector3(0, 2.3, 0)
			for k in range(5 if near else 3):
				var a := TAU * float(k) / 5.0 + rng.randf() * 0.5
				var tip := C + Vector3(cos(a) * R * 0.55, -0.4, sin(a) * R * 0.55)
				var mid := prev.lerp(tip, 0.5) + Vector3(0, 0.6, 0)
				_limb(bark, prev - Vector3(0, 0.8, 0), mid, 0.17, 0.11, H, float(k) * 0.17, sides)
				_limb(bark, mid, tip, 0.11, 0.05, H, float(k) * 0.17, sides)
			var n := 230 if near else 46
			for i in range(n):
				var rr := R * sqrt(rng.randf())
				var a2 := rng.randf() * TAU
				var y := 1.1 * (1.0 - pow(rr / R, 2.0)) - rng.randf() * 0.9
				var p2 := C + Vector3(cos(a2) * rr, y, sin(a2) * rr)
				_rand_card(leaf, rng, p2, C - Vector3(0, 1.5, 0), 2.0 if near else 3.8, H, 0.75)
		"cypress":
			H = rng.randf_range(9.0, 14.0)
			var Rm := rng.randf_range(0.85, 1.25)
			_limb(bark, Vector3.ZERO, Vector3(0, H * 0.8, 0), 0.24, 0.08, H, 0.0, sides)
			var n2 := 180 if near else 32
			for i in range(n2):
				var y := 0.6 + pow(rng.randf(), 0.85) * (H - 0.6)
				var t := y / H
				var rad := Rm * pow(sin(PI * clampf(t * 0.92 + 0.06, 0, 1)), 0.55) * (1.0 - 0.45 * t)
				var a3 := rng.randf() * TAU
				var p3 := Vector3(cos(a3) * rad * sqrt(rng.randf() * 0.6 + 0.4), y, sin(a3) * rad * sqrt(rng.randf() * 0.6 + 0.4))
				_rand_card(leaf, rng, p3, Vector3(0, y, 0), 1.15 if near else 2.0, H, 0.1)
		"oak":
			H = 9.5
			var fork := Vector3(rng.randf_range(-0.3, 0.3), 2.6, rng.randf_range(-0.3, 0.3))
			_limb(bark, Vector3.ZERO, fork, 0.38, 0.27, H, 0.0, sides)
			var C2 := Vector3(0, 5.9, 0)
			for k in range(4 if near else 2):
				var a4 := TAU * float(k) / 4.0 + rng.randf() * 0.6
				var tip2 := C2 + Vector3(cos(a4) * 2.2, rng.randf_range(-0.6, 0.8), sin(a4) * 2.2)
				_limb(bark, fork, tip2, 0.2, 0.08, H, float(k) * 0.21, sides)
			var n3 := 340 if near else 56
			for i in range(n3):
				_rand_card(leaf, rng, _shell(rng, C2, Vector3(4.2, 3.1, 4.2), 0.45), C2, 1.5 if near else 2.9, H, 0.35)
		"olive":
			H = 5.5
			var prev2 := Vector3.ZERO
			for i in range(1, 4):
				var p4 := Vector3(rng.randf_range(-0.35, 0.35), 0.65 * float(i), rng.randf_range(-0.35, 0.35))
				_limb(bark, prev2, p4, lerpf(0.34, 0.2, float(i - 1) / 3.0), lerpf(0.34, 0.2, float(i) / 3.0), H, 0.0, sides)
				prev2 = p4
			var C3 := Vector3(0, 3.6, 0)
			for k in range(3):
				var a5 := TAU * float(k) / 3.0 + rng.randf()
				_limb(bark, prev2, C3 + Vector3(cos(a5) * 1.6, rng.randf_range(-0.3, 0.6), sin(a5) * 1.6), 0.15, 0.05, H, float(k) * 0.3, sides)
			var n4 := 170 if near else 34
			for i in range(n4):
				_rand_card(leaf, rng, _shell(rng, C3, Vector3(2.8, 1.8, 2.8), 0.5), C3, 1.15 if near else 2.2, H, 0.4)
		"poplar":
			H = rng.randf_range(15.0, 19.0)
			_limb(bark, Vector3.ZERO, Vector3(0, H * 0.85, 0), 0.32, 0.08, H, 0.0, sides)
			var C4 := Vector3(0, H * 0.58, 0)
			var n5 := 250 if near else 44
			for i in range(n5):
				_rand_card(leaf, rng, _shell(rng, C4, Vector3(2.0, H * 0.4, 2.0), 0.55), C4, 1.25 if near else 2.4, H, 0.15)
		"fig":
			H = 5.0
			var C5 := Vector3(0, 3.1, 0)
			for k in range(3):
				var a6 := TAU * float(k) / 3.0 + rng.randf()
				var top := Vector3(cos(a6) * 1.3, 2.4, sin(a6) * 1.3)
				_limb(bark, Vector3(cos(a6) * 0.15, 0, sin(a6) * 0.15), top, 0.13, 0.07, H, float(k) * 0.3, sides)
			var n6 := 130 if near else 28
			for i in range(n6):
				_rand_card(leaf, rng, _shell(rng, C5, Vector3(3.0, 1.8, 3.0), 0.5), C5, 1.4 if near else 2.5, H, 0.5)
		"bush":
			H = 2.0
			var C6 := Vector3(0, 0.75, 0)
			var n7 := 46 if near else 12
			for i in range(n7):
				_rand_card(leaf, rng, _shell(rng, C6, Vector3(1.25, 0.85, 1.25), 0.5, true), C6, 0.95 if near else 1.6, H, 0.4)
		"grass", "reed":
			var reed := sp == "reed"
			var hgt := 2.2 if reed else 0.5
			var wid := 0.65 if reed else 1.3
			H = hgt
			var nq := (6 if near else 2) if reed else 5
			for i in range(nq):
				var a7 := PI * float(i) / float(nq) + rng.randf() * 0.3
				var right := Vector3(cos(a7), 0, sin(a7))
				var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)) * (2.0 if reed else 2.5)
				_card_grass(leaf, off + Vector3(0, hgt * 0.5, 0), wid, hgt, right, rng.randf())
	var mesh := ArrayMesh.new()
	var mats := materials(sp)
	if sp != "bush" and sp != "grass" and sp != "reed":
		bark.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[0])
	leaf.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mats[1])
	return mesh


## Touffe : carte verticale, poids de balancement 1 en haut et 0 au pied (l'herbe se couche, la base reste).
static func _card_grass(st: SurfaceTool, c: Vector3, w: float, h: float, right: Vector3, phase: float) -> void:
	var r := right * w * 0.5
	var u := Vector3.UP * h * 0.5
	var q := [c - r + u, c + r + u, c + r - u, c - r - u]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var wt := [1.0, 1.0, 0.0, 0.0]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(wt[k], phase, 0.3))
		st.set_normal(Vector3.UP)
		st.set_uv(uv[k])
		st.add_vertex(q[k])

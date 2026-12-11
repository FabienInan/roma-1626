class_name Piazza1626
extends RefCounted
## La place devant Saint-Pierre en 1626 : obélisque du Vatican (déplacé par Domenico Fontana en 1586) et fontaine
## de Carlo Maderno (1612-1614). La colonnade du Bernin (1656-1667) et la seconde fontaine (1675-1677) n'existent pas.

var w: WorldBuilder
var kit: ArchKit
var trav: ShaderMaterial
var granite: StandardMaterial3D


func build(world: WorldBuilder, m: Dictionary, pack: CityPack) -> void:
	w = world
	kit = ArchKit.new(w)
	trav = w._sh("res://shaders/travertine.gdshader")
	granite = w._mat(Color("8e8378"), 0.55)
	var ob := pack.pos_of(m, "obelisk_ll")
	_obelisk(Vector3(ob.x, 0, ob.y))
	var f: Array = m.get("fountain", [0, 0])
	_fountain(Vector3(float(f[0]), 0, float(f[1])))
	kit.flush()


func _obelisk(c: Vector3) -> void:
	# piédestal mouluré
	var steps := [[7.2, 0.5], [6.4, 0.5], [5.6, 0.5]]
	var y := 0.0
	for s in steps:
		kit.box(trav, c + Vector3(0, y + float(s[1]) * 0.5, 0), Vector3(float(s[0]), float(s[1]), float(s[0])))
		y += float(s[1])
	var half := 2.2
	var sq := [c + Vector3(-half, 0, -half), c + Vector3(half, 0, -half), c + Vector3(half, 0, half), c + Vector3(-half, 0, half)]
	var base: Array = []
	for p in sq:
		base.append((p as Vector3) + Vector3(0, y, 0))
	kit.sweep_wall(trav, ArchKit.base_profile(0.9, 0.5), base, true, c)
	kit.box(trav, c + Vector3(0, y + 2.9, 0), Vector3(half * 2.0, 5.8, half * 2.0))
	var top: Array = []
	for p in sq:
		top.append((p as Vector3) + Vector3(0, y + 5.0, 0))
	kit.sweep_wall(trav, ArchKit.cornice_profile(0.9, 0.6), top, true, c)
	y += 5.9
	# quatre lions de bronze couchés aux angles, qui portent l'obélisque
	for k in range(4):
		var a := TAU * (float(k) + 0.5) / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		_lion(c + o * 1.75 + Vector3(0, y, 0), o, 1.45)
	y += 1.55
	# fût monolithe (25,31 m) légèrement pyramidal, pyramidion
	var b0 := 1.3
	var b1 := 0.95
	var hs := 23.6
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in range(4):
		var p0: Vector2 = corners[i]
		var p1: Vector2 = corners[(i + 1) % 4]
		var a0 := c + Vector3(p0.x * b0, y, p0.y * b0)
		var a1 := c + Vector3(p1.x * b0, y, p1.y * b0)
		var t1 := c + Vector3(p1.x * b1, y + hs, p1.y * b1)
		var t0 := c + Vector3(p0.x * b1, y + hs, p0.y * b1)
		var n := (a1 - a0).cross(t0 - a0).normalized()
		if n.dot((a0 + a1) * 0.5 - c - Vector3(0, y, 0)) < 0.0:
			n = -n
		kit.quad_f(granite, a0, a1, t1, t0, n)
		kit.tri(granite, t0, t1, c + Vector3(0, y + hs + 1.7, 0), n + Vector3(0, 0.6, 0), n + Vector3(0, 0.6, 0), n + Vector3(0, 0.6, 0))
	y += hs + 1.7
	# croix de bronze posée par Fontana (l'étoile et les monts des Chigi sont postérieurs)
	kit.box(w.mats["bronze"], c + Vector3(0, y + 1.6, 0), Vector3(0.22, 3.2, 0.22))
	kit.box(w.mats["bronze"], c + Vector3(0, y + 2.4, 0), Vector3(1.4, 0.2, 0.2))
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(7.2, 8.0, 7.2)
	cs.shape = bs
	col.add_child(cs)
	col.position = c + Vector3(0, 4.0, 0)
	w.add_child(col)
	w.add_evidence("Obélisque du Vatican", "documented", ["wp_obelisks", "stpb_square"], c + Vector3(0, 18, 0), Vector3(8, 36, 8),
		"Déplacé au milieu de la place par Domenico Fontana en 1586 ; fût d'environ 25,3 m sur quatre lions de bronze. Les sources donnent des coordonnées qui diffèrent de plusieurs dizaines de mètres : position de Wikipedia retenue.", "monument")


## Lion couché, tourné vers `o` : corps, crinière, tête, pattes avant.
func _lion(p: Vector3, o: Vector3, k: float = 1.0) -> void:
	var br: Material = w.mats["bronze"]
	var side := Vector3.UP.cross(o)
	var ell := func(cen: Vector3, rx: float, ry: float, rz: float) -> void:
		var f := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var e := (v - 0.5) * PI
			return cen + o * (cos(a) * cos(e) * rx) + side * (sin(a) * cos(e) * rz) + Vector3(0, sin(e) * ry, 0)
		var ins := func(_u: float, _v: float) -> Vector3:
			return cen
		kit.surface(br, f, 14, 8, ins)
	ell.call(p - o * 0.25 * k + Vector3(0, 0.42 * k, 0), 0.75 * k, 0.4 * k, 0.42 * k)          # corps
	ell.call(p + o * 0.45 * k + Vector3(0, 0.72 * k, 0), 0.38 * k, 0.45 * k, 0.44 * k)         # crinière
	ell.call(p + o * 0.72 * k + Vector3(0, 0.7 * k, 0), 0.24 * k, 0.24 * k, 0.22 * k)          # mufle
	for s2 in [-1.0, 1.0]:
		kit.box(br, p + o * 0.85 * k + side * (float(s2) * 0.2 * k) + Vector3(0, 0.09 * k, 0), Vector3(0.5, 0.18, 0.16) * k, Basis(o, Vector3.UP, o.cross(Vector3.UP)))
	kit.box(br, p - o * 1.0 * k + side * 0.25 * k + Vector3(0, 0.08 * k, 0), Vector3(0.6, 0.12, 0.12) * k, Basis(side, Vector3.UP, o))   # queue


func _fountain(c: Vector3) -> void:
	# bassin (granit et travertin), pied balustre, grande vasque renversée « en champignon », petite vasque, jet
	kit.lathe(trav, ArchKit._cat([Vector2(8.6, 0.0), Vector2(8.6, 0.6), ArchKit.curve(Vector2(8.6, 0.6), Vector2(8.9, 0.95), "torus", 4),
		Vector2(8.1, 0.95), Vector2(8.1, 0.2), Vector2(0.0, 0.2)]), c, 48)
	w._add_cylinder(c + Vector3(0, 0.62, 0), 8.0, 0.04, w._fountain_water(1.5), false)
	kit.lathe(granite, ArchKit._cat([Vector2(1.6, 0.2), Vector2(1.6, 0.6), ArchKit.curve(Vector2(1.3, 0.7), Vector2(0.9, 2.2), "cavetto", 5),
		Vector2(0.8, 3.0), Vector2(1.1, 3.2)]), c, 24)
	kit.lathe(granite, ArchKit._cat([Vector2(0.9, 3.2), ArchKit.curve(Vector2(1.0, 3.2), Vector2(4.6, 3.9), "cavetto", 6),
		Vector2(4.8, 4.05), ArchKit.curve(Vector2(4.8, 4.05), Vector2(0.8, 5.2), "ovolo", 8), Vector2(0.6, 5.3)]), c, 40)
	kit.lathe(granite, ArchKit._cat([Vector2(0.6, 5.3), Vector2(0.45, 6.2), ArchKit.curve(Vector2(0.5, 6.2), Vector2(2.2, 6.9), "cavetto", 5),
		Vector2(2.3, 7.15), Vector2(2.0, 7.15), Vector2(0.4, 6.8)]), c, 32)
	# nappe d'eau qui déborde de la grande vasque
	var sheet := StandardMaterial3D.new()
	sheet.albedo_color = Color(0.75, 0.85, 0.9, 0.35)
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.roughness = 0.05
	sheet.metallic_specular = 0.9
	kit.lathe(sheet, ArchKit._cat([Vector2(0.9, 5.32), ArchKit.curve(Vector2(0.9, 5.32), Vector2(4.95, 4.1), "cavetto", 8), Vector2(5.4, 1.6), Vector2(5.8, 0.65)]), c, 40)
	w._add_fountain(c + Vector3(0, 0.65, 0), Fountain.Kind.TIERED)
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 8.9
	sh.height = 1.0
	cs.shape = sh
	col.add_child(cs)
	col.position = c + Vector3(0, 0.5, 0)
	w.add_child(col)
	w.add_evidence("Fontaine de Maderno", "inferred", ["wp_fountains_sp", "columbia_fountains"], c + Vector3(0, 4, 0), Vector3(18, 8, 18),
		"Fontaine de granit de Carlo Maderno (1612-1614), à vasque en champignon. Le Bernin l'a déplacée plus tard : sa position de 1626 est déduite.", "monument")

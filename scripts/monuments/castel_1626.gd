class_name Castel1626
extends RefCounted
## Castel Sant'Angelo en 1626, construit avec ArchKit.
##
## Documenté : soubassement carré du mausolée (84 à 89 m de côté, 10 à 15 m de haut), tambour de 64 m de diamètre
## (environ 20 m), quatre bastions d'angle d'Alexandre VI (Antonio da Sangallo l'Ancien) dédiés aux évangélistes,
## enceinte pentagonale de Pie IV (Francesco Laparelli, années 1560), tour ronde d'Alexandre VI devant le pont
## (démolie par Urbain VIII vers 1628-1630 avec les défenses frontales ; l'entrée était alors au sud), loggias de
## Jules II (face au pont) et de Paul III, ange de marbre de Raffaello da Montelupo (1544, remplacé en 1753).
## Déduit : volumes des logis pontificaux, tracé exact de l'enceinte (adapté au plan du jeu), hauteurs de détail.

var w: WorldBuilder
var kit: ArchKit
var c := Vector3.ZERO
var trav: ShaderMaterial
var brick: Material
var peperino: ShaderMaterial
var plaster: ShaderMaterial
var tiles: StandardMaterial3D
var dark: StandardMaterial3D
var marble: ShaderMaterial


func build(world: WorldBuilder, m: Dictionary, pack: CityPack) -> void:
	w = world
	kit = ArchKit.new(w)
	kit.detail_range = 260.0
	var c2 := pack.pos_of(m)
	c = Vector3(c2.x, 0.0, c2.y)
	trav = w._sh("res://shaders/travertine.gdshader")
	marble = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.93, 0.92, 0.88), "pit_amount": 0.2})
	plaster = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.86, 0.72, 0.52), "pit_amount": 0.15, "roughness_base": 0.9})
	brick = w.mats["brick"]
	peperino = w._sh("res://shaders/masonry.gdshader", {"tint": Color("a99c84"), "mortar_color": Color("8b8170"),
		"course": 0.62, "block_len": 1.5, "tint_variation": 0.3})
	tiles = w._mat(Color("a65a3c"), 0.85)
	dark = w._mat(Color("201a16"), 0.95)
	var s := float(m.get("base", 84.0))
	var t0 := Time.get_ticks_msec()
	_base(s)
	_bastions(s)
	_drum()
	_apartments()
	_angel()
	_alexander_tower(s)
	var enc: Array = m.get("enceinte", [])
	if not enc.is_empty() and pack.year >= float(m.get("enceinte_from", 1565)):
		_enceinte(enc, m.get("passetto_gap", [-90.0, -14.0]))
	kit.flush()
	print("[CASTEL 1626] %d triangles environ, %d ms" % [kit.tris, Time.get_ticks_msec() - t0])
	w.landmark_rects.append({"rect": Rect2(c.x - 55, c.y - 55, 110, 125), "color": Color(0.75, 0.66, 0.45)})
	w.add_evidence("Mausolée d'Hadrien (soubassement et tambour)", "documented", ["corvinus_castel", "archeoroma_castel", "ahs_castel"],
		c + Vector3(0, 17, 0), Vector3(s, 34, s),
		"Soubassement carré d'environ 84 à 89 m de côté et 10 à 15 m de haut ; tambour de 64 m de diamètre et d'environ 20 m. Le revêtement de marbre antique a disparu depuis longtemps.", "monument")


func _collider_cyl(p: Vector3, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = p + Vector3(0, h * 0.5, 0)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	body.add_child(cs)
	w.add_child(body)


func _collider_box(p: Vector3, size: Vector3, basis: Basis = Basis()) -> void:
	var body := StaticBody3D.new()
	body.transform = Transform3D(basis, p)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	w.add_child(body)


## Profil de mur fortifié : glacis (escarpe), cordon, parapet arrondi, chemin de ronde.
static func scarp_profile(h: float, batter: float, walk: float) -> PackedVector2Array:
	return ArchKit._cat([Vector2(batter, 0.0), Vector2(0.0, h * 0.8), Vector2(0.0, h * 0.8 + 0.1),
		ArchKit.curve(Vector2(0.0, h * 0.8 + 0.1), Vector2(0.0, h * 0.8 + 0.8), "torus", 5),
		Vector2(0.0, h), ArchKit.curve(Vector2(0.0, h), Vector2(-1.4, h + 0.7), "ovolo", 4), Vector2(-2.2, h + 0.4),
		Vector2(-2.3, h - 0.6), Vector2(-walk, h - 0.6), Vector2(-walk, 0.0)])


func _base(s: float) -> void:
	var hs := s * 0.5
	var h := 13.0
	var path := [c + Vector3(-hs, 0, hs), c + Vector3(hs, 0, hs), c + Vector3(hs, 0, -hs), c + Vector3(-hs, 0, -hs)]
	kit.sweep_wall(brick, scarp_profile(h, 1.6, 6.0), path, true, c)
	kit.poly(peperino, PackedVector3Array([c + Vector3(-hs + 5, h - 0.6, hs - 5), c + Vector3(hs - 5, h - 0.6, hs - 5),
		c + Vector3(hs - 5, h - 0.6, -hs + 5), c + Vector3(-hs + 5, h - 0.6, -hs + 5)]), Vector3.UP)
	_collider_box(c + Vector3(0, h * 0.5, 0), Vector3(s, h, s))
	# portail principal au sud, face au pont (l'entrée ne passe à l'est qu'après 1628)
	_gate(c + Vector3(0, 0, hs + 3.0), Vector3.BACK, 7.4, 4.6, 11.2, 4.6, 7.2, false)


func _bastions(s: float) -> void:
	var hs := s * 0.5
	var names := ["San Matteo", "San Marco", "San Luca", "San Giovanni"]
	var k := 0
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var p := c + Vector3(float(cx) * hs, 0, float(cz) * hs)
			var pr := ArchKit._cat([Vector2(12.8, 0.0), Vector2(11.0, 10.0), Vector2(11.0, 10.1),
				ArchKit.curve(Vector2(11.0, 10.1), Vector2(11.0, 10.9), "torus", 5), Vector2(11.0, 14.0),
				ArchKit.curve(Vector2(11.0, 14.0), Vector2(9.8, 14.8), "ovolo", 4), Vector2(8.8, 14.4), Vector2(8.8, 13.2), Vector2(0.0, 13.2)])
			kit.lathe(brick, pr, p, 28)
			# embrasures pour l'artillerie
			for e in range(7):
				var a := TAU * float(e) / 7.0
				var o := Vector3(cos(a), 0, sin(a))
				if o.dot(Vector3(float(cx), 0, float(cz)).normalized()) < -0.2:
					continue
				kit.box(dark, p + o * 11.05 + Vector3(0, 12.4, 0), Vector3(1.1, 1.1, 0.4), Basis(Vector3.UP.cross(o), Vector3.UP, o))
			_collider_cyl(p, 12.0, 14.0)
			w.add_evidence("Bastion " + names[k], "inferred", ["archeoroma_castel", "turismo_castel", "enc_castel"], p + Vector3(0, 7, 0), Vector3(26, 15, 26),
				"Bastion d'angle d'Alexandre VI (Antonio da Sangallo l'Ancien), retouché par Pie IV. Les sources le disent rond, octogonal ou pentagonal : forme circulaire retenue, dimensions déduites.", "monument")
			k += 1


func _drum() -> void:
	var r := 32.0
	var y0 := 12.4
	var y1 := 33.0
	kit.lathe(peperino, PackedVector2Array([Vector2(r, y0), Vector2(r, y1 - 2.2)]), c, 72)
	kit.lathe(brick, PackedVector2Array([Vector2(r, y1 - 2.2), Vector2(r, y1)]), c, 72)
	kit.lathe(trav, ArchKit._cat([Vector2(r, y1 - 0.2), ArchKit.curve(Vector2(r, y1 - 0.2), Vector2(r + 0.9, y1 + 0.6), "cavetto", 4),
		Vector2(r + 0.9, y1 + 0.9), Vector2(r - 1.5, y1 + 1.3), Vector2(r - 1.5, y1 + 2.4), Vector2(r - 1.7, y1 + 2.4), Vector2(0.0, y1 + 2.4)]), c, 72)
	# quelques baies percées dans le tambour, une porte voûtée vers la rampe intérieure
	for i in range(10):
		var a := TAU * (float(i) + 0.3) / 10.0
		var o := Vector3(cos(a), 0, sin(a))
		kit.window(trav, dark, c + o * r + Vector3(0, 23.0 + float(i % 2) * 3.0, 0), o, Vector3.UP.cross(o), 1.5, 2.2, "none", false, 0.25)
	_collider_cyl(c, r, y1 + 2.4)


func _apartments() -> void:
	var yb := 35.4
	var pal := Palazzo.new(kit, plaster, trav, dark, tiles, w)
	# logis pontifical (Paul III) au nord, aile de Jules II au sud ; cour de l'Ange au milieu
	pal.block(Rect2(c.x - 18, c.z - 24, 36, 15), yb, {"floors": [5.0, 5.4], "bay": 4.4, "rustic": false, "door_face": -1})
	pal.block(Rect2(c.x - 14, c.z + 6, 28, 8.4), yb, {"floors": [4.6, 4.2], "bay": 4.6, "rustic": false, "door_face": -1, "skip": [0]})
	pal.block(Rect2(c.x - 18, c.z - 9, 7, 15), yb, {"floors": [4.4, 4.0], "bay": 4.0, "rustic": false, "door_face": -1})
	pal.block(Rect2(c.x + 11, c.z - 9, 7, 15), yb, {"floors": [4.4, 4.0], "bay": 4.0, "rustic": false, "door_face": -1})
	# loggia de Jules II, tournée vers le pont (cinq arcades)
	kit.arcade_wall(trav, dark, c + Vector3(-14, yb, 18.0), c + Vector3(14, yb, 18.0), Vector3.BACK,
		[{"h": 6.4, "pil": true, "bal": true}], 5.6, 3.6)
	kit.hip_roof(tiles, c.x - 14, c.x + 14, c.z + 14.4, c.z + 18, yb + 6.4, 1.2, 0.5)
	# loggia de Paul III, au nord, au-dessus du logis
	kit.box(plaster, c + Vector3(0, yb + 2.5, -25.4), Vector3(20.0, 5.0, 2.8))
	kit.arcade_wall(trav, dark, c + Vector3(10, yb + 5.0, -26.8), c + Vector3(-10, yb + 5.0, -26.8), Vector3.FORWARD,
		[{"h": 5.4, "pil": true, "bal": true}], 4.0, 2.8)
	kit.hip_roof(tiles, c.x - 10, c.x + 10, c.z - 26.8, c.z - 24.0, yb + 10.4, 0.9, 0.4)
	# donjon central (noyau du mausolée) et terrasse de l'Ange
	var pr := ArchKit._cat([Vector2(10.5, yb), Vector2(10.5, yb + 9.0), Vector2(10.9, yb + 9.2),
		ArchKit.curve(Vector2(10.9, yb + 9.2), Vector2(11.4, yb + 9.9), "ovolo", 3), Vector2(11.4, yb + 10.1), Vector2(10.6, yb + 10.1),
		Vector2(10.6, yb + 11.2), Vector2(10.2, yb + 11.2), Vector2(0.0, yb + 11.2)])
	kit.lathe(brick, pr, c + Vector3(0, 0, -2.0), 40)
	kit.balustrade(trav, c + Vector3(-7, yb + 11.2, 8.2), c + Vector3(7, yb + 11.2, 8.2), 1.0, 3.5)
	w.add_evidence("Logis pontificaux, loggias de Jules II et de Paul III", "inferred", ["romeartlover_castel", "vasi_castel"],
		c + Vector3(0, 42, 0), Vector3(40, 16, 44),
		"La loggia de Jules II regarde le pont ; l'appartement de Paul III a sa propre loggia (Raffaello da Montelupo). Volumes et nombre d'arcades déduits.", "monument")


func _angel() -> void:
	var p := c + Vector3(0, 46.6, -2.0)
	kit.lathe(trav, ArchKit._cat([Vector2(1.6, 0.0), Vector2(1.6, 0.4), ArchKit.curve(Vector2(1.3, 0.5), Vector2(1.0, 1.4), "cavetto", 3),
		Vector2(1.0, 2.2), Vector2(1.4, 2.4), Vector2(1.4, 2.7), Vector2(0.0, 2.7)]), p, 16)
	var base := p + Vector3(0, 2.7, 0)
	Statues.add(w, "angel", [Statues.xform(base, Vector3.BACK, 5.4)], w.mats["marble"], 140.0)
	w.add_evidence("Ange de Raffaello da Montelupo (1544)", "documented", ["corvinus_castel", "wp_castel_angel"], base + Vector3(0, 2.5, 0), Vector3(5, 5, 5),
		"Ange de marbre au sommet du Castel jusqu'en 1752-1753 (remplacé par le bronze de Verschaffelt). Figure sculptée par le moteur (ailes, drapé, épée qu'il rengaine), pas une copie de l'original.", "monument")


func _alexander_tower(s: float) -> void:
	var p := c + Vector3(12.0, 0, 58.0)
	var r := 11.5
	var pr := ArchKit._cat([Vector2(r + 1.8, 0.0), Vector2(r, 9.0), Vector2(r, 9.1), ArchKit.curve(Vector2(r, 9.1), Vector2(r, 9.9), "torus", 5),
		Vector2(r, 16.0), Vector2(r + 0.7, 16.2), Vector2(r + 0.7, 17.0), Vector2(r - 0.4, 17.0), Vector2(0.0, 17.0)])
	kit.lathe(brick, pr, p, 36)
	# mâchicoulis et merlons
	for i in range(24):
		var a := TAU * float(i) / 24.0
		var o := Vector3(cos(a), 0, sin(a))
		kit.box(trav, p + o * (r + 0.45) + Vector3(0, 15.6, 0), Vector3(0.5, 0.9, 0.7), Basis(Vector3.UP.cross(o), Vector3.UP, o))
		if i % 2 == 0:
			kit.box(brick, p + o * (r + 0.3) + Vector3(0, 17.8, 0), Vector3(2.2, 1.6, 0.8), Basis(Vector3.UP.cross(o), Vector3.UP, o))
	# porte du pont et courtine jusqu'au soubassement
	_gate(p + Vector3(0, 0, r + 3.3), Vector3.BACK, 7.6, 4.8, 9.6, 4.0, 6.4, true)
	kit.box(brick, c + Vector3(12.0, 6.0, (s * 0.5 + 58.0 - r) * 0.5 + 1.0), Vector3(14.0, 12.0, 58.0 - r - s * 0.5 + 2.0))
	_collider_cyl(p, r + 0.8, 17.0)
	_collider_box(c + Vector3(12.0, 6.0, (s * 0.5 + 58.0 - r) * 0.5 + 1.0), Vector3(14.0, 12.0, 58.0 - r - s * 0.5 + 2.0))
	w.add_evidence("Tour ronde d'Alexandre VI (tête du pont)", "inferred", ["archeoroma_castel", "romeartlover_castel"], p + Vector3(0, 8, 0), Vector3(26, 18, 26),
		"Défense frontale tournée vers le pont, démolie par Urbain VIII vers 1628-1630 : elle existe donc en 1626. Diamètre et hauteur déduits.", "monument")

## Porche d'entrée en saillie : bloc de maçonnerie à face verticale, plus avancé que le talus du mur ou du tambour
## (les murs du Castel ont du fruit : une porte plaquée contre eux s'enfonce dans la paroi). L'arc s'ouvre dans la face
## plane ; chaînes d'angle, corniche, armoiries, et créneaux si `crenel`.
## `front` : milieu du bas de la face avant ; `out` : vers l'extérieur.
func _gate(front: Vector3, out: Vector3, width: float, depth: float, height: float, arch_w: float, arch_h: float, crenel: bool) -> void:
	var along := Vector3.UP.cross(out)
	var basis := Basis(along, Vector3.UP, out)
	var hw := width * 0.5
	kit.box(brick, front - out * depth * 0.5 + Vector3(0, height * 0.5, 0), Vector3(width, height, depth), basis)
	_collider_box(front - out * depth * 0.5 + Vector3(0, height * 0.5, 0), Vector3(width, height, depth), basis)
	# chaînes d'angle en travertin sur les deux arêtes de la face avant
	for sx in [-1.0, 1.0]:
		var y := 0.0
		var k := 0
		while y < height - 0.9:
			var lf := 1.0 if k % 2 == 0 else 0.6
			var ld := 0.6 if k % 2 == 0 else 1.0
			kit.box(trav, front + along * (float(sx) * (hw - lf * 0.5 + 0.04)) + Vector3(0, y + 0.3, 0.0) + out * 0.04,
				Vector3(lf, 0.56, 0.12), basis)
			kit.box(trav, front + along * (float(sx) * (hw + 0.04)) - out * (ld * 0.5 - 0.04) + Vector3(0, y + 0.3, 0.0),
				Vector3(0.12, 0.56, ld), basis)
			y += 0.62
			k += 1
	# corniche couronnante sur les trois côtés visibles
	var yc := height - 0.6
	var loop := [front - along * hw - out * depth + Vector3(0, yc, 0), front - along * hw + Vector3(0, yc, 0),
		front + along * hw + Vector3(0, yc, 0), front + along * hw - out * depth + Vector3(0, yc, 0)]
	kit.sweep_wall(trav, ArchKit.cornice_profile(0.6, 0.5), loop, false, front - out * depth * 0.5 + Vector3(0, yc, 0))
	kit.poly(brick, PackedVector3Array([front - along * hw - out * depth + Vector3(0, height + 0.02, 0), front - along * hw + Vector3(0, height + 0.02, 0),
		front + along * hw + Vector3(0, height + 0.02, 0), front + along * hw - out * depth + Vector3(0, height + 0.02, 0)]), Vector3.UP)
	if crenel:
		var n := int(width / 1.5)
		for i in range(n):
			var u := -hw + (float(i) + 0.5) * width / float(n)
			if i % 2 == 0:
				kit.box(brick, front + along * u + Vector3(0, height + 0.8, 0) - out * 0.3, Vector3(1.1, 1.6, 0.6), basis)
	# l'arc, dans la face plane
	kit.window(trav, dark, front, out, along, arch_w, arch_h, "none", true, 0.55)
	# armoiries au-dessus de l'arc
	var ya := arch_h + 0.9 + (arch_w * 0.0)
	if ya + 1.4 < height - 0.7:
		kit.box(trav, front + Vector3(0, ya + 0.7, 0) + out * 0.1, Vector3(1.8, 1.4, 0.22), basis)
		kit.box(HouseDetails.mat("7a2a22"), front + Vector3(0, ya + 0.7, 0) + out * 0.22, Vector3(1.2, 1.0, 0.04), basis)


## Enceinte pentagonale de Pie IV : cinq bastions en pointe de flèche reliés par des courtines en retrait.
## `tips` : pointes des bastions (x, z) dans l'ordre. Une brèche laisse passer le Passetto.
func _enceinte(tips: Array, gap_at: Array) -> void:
	var n := tips.size()
	var V: Array = []
	for t in tips:
		V.append(Vector2(float(t[0]), float(t[1])))
	var cen := Vector2.ZERO
	for v in V:
		cen += v
	cen /= float(n)
	var outline: Array = []
	for i in range(n):
		var vp: Vector2 = V[(i - 1 + n) % n]
		var v: Vector2 = V[i]
		var vn: Vector2 = V[(i + 1) % n]
		var sa := v + (vp - v).normalized() * 30.0
		var sb := v + (vn - v).normalized() * 30.0
		var in_a := (cen - sa).normalized()
		var in_b := (cen - sb).normalized()
		outline.append(sa + in_a * 9.0)     # flanc
		outline.append(sa)                  # épaule
		outline.append(v)                   # saillant
		outline.append(sb)
		outline.append(sb + in_b * 9.0)
	# brèche du Passetto : on ouvre le côté le plus proche du point de passage
	var gp := Vector2(float(gap_at[0]), float(gap_at[1]))
	var best := 0
	var bd := 1e9
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var d := Geometry2D.get_closest_point_to_segment(gp, a, b).distance_to(gp)
		if d < bd:
			bd = d
			best = i
	var path: Array = []
	var m := outline.size()
	var ga: Vector2 = outline[best]
	var gb: Vector2 = outline[(best + 1) % m]
	var gd := (gb - ga).normalized()
	var gproj := Geometry2D.get_closest_point_to_segment(gp, ga, gb)
	path.append(Vector3(gproj.x + gd.x * 3.5, 0, gproj.y + gd.y * 3.5))
	for k in range(1, m + 1):
		var q: Vector2 = outline[(best + k) % m]
		path.append(Vector3(q.x, 0, q.y))
	path.append(Vector3(gproj.x - gd.x * 3.5, 0, gproj.y - gd.y * 3.5))
	kit.sweep_wall(brick, scarp_profile(10.0, 2.0, 10.0), path, false, Vector3(cen.x, 0, cen.y))
	for i in range(path.size() - 1):
		var a3: Vector3 = path[i]
		var b3: Vector3 = path[i + 1]
		var d3 := b3 - a3
		var l := d3.length()
		if l < 0.5:
			continue
		var dd := d3 / l
		var o3 := Vector3(dd.z, 0, -dd.x)
		if o3.dot((a3 + b3) * 0.5 - Vector3(cen.x, 0, cen.y)) < 0.0:
			o3 = -o3
		_collider_box((a3 + b3) * 0.5 - o3 * 2.5 + Vector3(0, 5.5, 0), Vector3(l, 11.0, 5.0), Basis(dd, Vector3.UP, o3))
	w.add_evidence("Enceinte pentagonale de Pie IV", "inferred", ["romeartlover_castel", "speculum_castel"], Vector3(cen.x, 5, cen.y), Vector3(200, 11, 190),
		"Cinq bastions dessinés par Francesco Laparelli dans les années 1560 ; deux longeaient le fleuve. Tracé exact non relevé : adapté aux rues du jeu.", "monument")

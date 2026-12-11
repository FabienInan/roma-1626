class_name VaticanPalace1626
extends RefCounted
## Le palais apostolique en 1626, construit avec ArchKit et Palazzo.
##
## Documenté (voir les sources du paquet) : chapelle Sixtine (Sixte IV, 40,9 × 13,4 × 20,7 m) ; loggias de Bramante sur la
## cour Saint-Damase, la troisième ajoutée par Raphaël ; aile de Grégoire XIII fermant le nord de la cour ; palais de
## Sixte V par Domenico Fontana (commencé le 30 avril 1589) sur le côté est de la cour ; cour du Belvédère de Bramante,
## achevée par Pirro Ligorio (1562-1565, grande niche), coupée par l'aile de la Bibliothèque de Sixte V (1587-1589,
## trois niveaux) ; villa du Belvédère d'Innocent VIII (1484).
## Positions : coordonnées du palais, de la cour du Belvédère, des musées et de la Sixtine. Le palais de Sixte V est décalé
## d'une vingtaine de mètres vers le nord pour garder l'accès au Passetto. Volumes et rythmes des baies : déduits.

var w: WorldBuilder
var kit: ArchKit
var pal: Palazzo
var trav: ShaderMaterial
var plaster: ShaderMaterial
var plaster2: ShaderMaterial
var brick: Material
var tiles: StandardMaterial3D
var dark: StandardMaterial3D
var paving: Material


func build(world: WorldBuilder, m: Dictionary, pack: CityPack) -> void:
	w = world
	kit = ArchKit.new(w)
	kit.detail_range = 230.0
	trav = w._sh("res://shaders/travertine.gdshader")
	plaster = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.88, 0.76, 0.56), "pit_amount": 0.15, "roughness_base": 0.9})
	plaster2 = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.84, 0.70, 0.52), "pit_amount": 0.1, "roughness_base": 0.92})
	brick = w.mats["brick"]
	tiles = w._mat(Color("a65a3c"), 0.85)
	dark = w._mat(Color("201a16"), 0.95)
	paving = w.mats["road"]
	pal = Palazzo.new(kit, plaster, trav, dark, tiles, w)
	var t0 := Time.get_ticks_msec()
	var sc := pack.pos_of(m, "sistine_ll")
	_south(sc)
	_damaso()
	_sixtus()
	_belvedere()
	kit.flush()
	print("[PALAIS 1626] %d triangles environ, %d ms" % [kit.tris, Time.get_ticks_msec() - t0])
	w.landmark_rects.append({"rect": Rect2(-1005, -400, 190, 410), "color": Color(0.8, 0.72, 0.56)})


func _ev(name: String, r: Rect2, h: float, level: String, sources: Array, note: String) -> void:
	w.add_evidence(name, level, sources, Vector3(r.get_center().x, h * 0.5, r.get_center().y), Vector3(r.size.x, h, r.size.y), note, "monument")


func _south(sc: Vector2) -> void:
	# Chapelle Sixtine : boîte de brique enduite, fenêtres cintrées hautes, couronnement crénelé
	var sr := Rect2(sc.x - 20.45, sc.y - 6.7, 40.9, 13.4)
	var sist := Palazzo.new(kit, plaster2, trav, dark, tiles, w)
	sist.block(sr, 0.0, {"floors": [9.0, 11.7], "bay": 6.8, "rustic": false, "quoins": false, "crenel": true, "arched": true, "door_face": -1, "win_scale": 1.25})
	_ev("Chapelle Sixtine (1477-1481)", sr, 22.3, "documented", ["wp_sistine"],
		"Dimensions intérieures 40,9 × 13,4 × 20,7 m ; extérieur austère à couronnement crénelé et hautes fenêtres cintrées. Décor extérieur simplifié.")
	# Sala Regia et chapelle Pauline (Antonio da Sangallo le Jeune), entre la Sixtine et la basilique
	var rr := Rect2(-962, -14, 32, 28)
	pal.block(rr, 0.0, {"floors": [8.0, 8.0, 5.0], "bay": 6.0, "rustic": false, "door_face": -1, "skip": [3]})
	var pr := Rect2(-960, 14, 22, 26)
	pal.block(pr, 0.0, {"floors": [9.0, 8.0], "bay": 6.0, "rustic": false, "door_face": 1, "arched": true})
	_ev("Sala Regia et chapelle Pauline", Rect2(-962, -14, 32, 54), 21.0, "inferred", ["brit_vatican"],
		"Salles d'apparat entre la Sixtine et la basilique ; volumes déduits.")
	# Ancien palais (Nicolas V : Stanze de Raphaël, appartements Borgia) et tour Borgia
	var mr := Rect2(-990, -60, 55, 52)
	pal.block(mr, 0.0, {"floors": [6.0, 6.5, 6.5, 5.0], "bay": 5.6, "rustic": false, "crenel": true, "door_face": -1, "skip": [1]})
	var tr := Rect2(-1001, -67, 13, 13)
	pal.block(tr, 0.0, {"floors": [8.0, 8.0, 8.0, 8.0], "bay": 5.0, "rustic": false, "crenel": true, "door_face": -1})
	_ev("Palais de Nicolas V (Stanze, appartements Borgia) et tour Borgia", Rect2(-1001, -67, 66, 59), 32.0, "inferred", ["brit_vatican", "wp_apostolic"],
		"Noyau médiéval et du XVe siècle, au sud de la cour du Belvédère, avec la tour Borgia. Emprise approximative.")


func _damaso() -> void:
	# Loggias de Bramante et de Raphaël : trois niveaux d'arcades tournés vers la cour, face à la ville
	var x := -925.0
	pal.block(Rect2(-935, -78, 5.5, 60), 0.0, {"floors": [7.0, 6.5, 6.5, 4.0], "bay": 5.0, "door_face": -1, "skip": [0, 1, 2, 3]})
	kit.arcade_wall(trav, dark, Vector3(x, 0, -18), Vector3(x, 0, -78), Vector3.RIGHT,
		[{"h": 7.0, "pil": true}, {"h": 6.5, "pil": true, "bal": true}, {"h": 6.5, "pil": true, "bal": true}], 5.0, 4.5)
	kit.hip_roof(tiles, -929.5, -925.0, -78, -18, 20.0, 1.0, 0.8)
	# Aile de Grégoire XIII, au nord de la cour, avec ses loggias tournées vers le sud
	pal.block(Rect2(-935, -90, 55, 7.5), 0.0, {"floors": [7.0, 6.5, 6.5, 4.0], "bay": 5.0, "door_face": -1, "skip": [0]})
	kit.arcade_wall(trav, dark, Vector3(-925, 0, -78), Vector3(-880, 0, -78), Vector3.BACK,
		[{"h": 7.0, "pil": true}, {"h": 6.5, "pil": true, "bal": true}, {"h": 6.5, "pil": true, "bal": true}], 5.0, 4.5)
	kit.hip_roof(tiles, -925, -880, -82.5, -78, 20.0, 1.0, 0.8)
	# Aile basse au sud de la cour (entrée depuis la place)
	pal.block(Rect2(-925, -18, 45, 10), 0.0, {"floors": [6.0, 5.5], "bay": 5.0, "door_face": 0})
	# Pavement de la cour
	kit.poly(paving, PackedVector3Array([Vector3(-925, 0.04, -78), Vector3(-880, 0.04, -78), Vector3(-880, 0.04, -18), Vector3(-925, 0.04, -18)]), Vector3.UP)
	_ev("Loggias de Bramante et de Raphaël (cour Saint-Damase)", Rect2(-935, -78, 10, 60), 20.0, "documented", ["brit_vatican", "wp_apostolic"],
		"Galeries superposées de Bramante, la troisième par Raphaël, décorées des 52 scènes bibliques de Raphaël. Nombre de travées et hauteurs déduits.")
	_ev("Aile de Grégoire XIII", Rect2(-935, -90, 55, 12), 24.0, "documented", ["brit_vatican"],
		"Ferme le côté nord de la cour Saint-Damase (1572-1585). Volumes déduits.")


func _sixtus() -> void:
	var r := Rect2(-880, -88, 60, 52)
	pal.block(r, 0.0, {"floors": [6.0, 6.6, 6.0, 5.0, 4.2], "bay": 5.0, "court": Rect2(-862, -72, 24, 20), "door_face": 0, "skip": [3]})
	_ev("Palais de Sixte V (Domenico Fontana, 1589)", r, 30.0, "documented", ["wp_apostolic", "brit_vatican"],
		"Commencé le 30 avril 1589 sur le côté est de la cour Saint-Damase, autour de sa propre cour. Position décalée d'une vingtaine de mètres pour garder l'accès au Passetto ; volumes déduits.")


func _belvedere() -> void:
	var xw := -990.0
	var xe := -930.0
	var z_s := -66.0
	var z_lib0 := -180.0
	var z_lib1 := -196.0
	var z_n := -345.0
	var ty := 6.0
	# Cour basse
	kit.poly(w.mats["earth"] if w.mats.has("earth") else paving, PackedVector3Array([Vector3(xw, 0.04, z_lib0), Vector3(xe, 0.04, z_lib0), Vector3(xe, 0.04, z_s), Vector3(xw, 0.04, z_s)]), Vector3.UP)
	# Corridors de Bramante : trois niveaux d'arcades sur la cour basse
	var tiers3 := [{"h": 6.5, "pil": true}, {"h": 6.0, "pil": true, "bal": true}, {"h": 6.0, "pil": true, "bal": true}]
	pal.block(Rect2(xe + 4.5, z_lib0, 5.5, -60.0 - z_lib0 - 30.0), 0.0, {"floors": [6.5, 6.0, 6.0], "bay": 5.0, "door_face": -1, "skip": [0, 3]})
	kit.arcade_wall(trav, dark, Vector3(xe, 0, z_lib0), Vector3(xe, 0, -90.0), Vector3.LEFT, tiers3, 6.0, 4.5)
	pal.block(Rect2(xw - 10.0, z_lib0, 5.5, -67.0 - z_lib0), 0.0, {"floors": [6.5, 6.0, 6.0], "bay": 5.0, "door_face": -1, "skip": [0, 1]})
	kit.arcade_wall(trav, dark, Vector3(xw, 0, -67.0), Vector3(xw, 0, z_lib0), Vector3.RIGHT, tiers3, 6.0, 4.5)
	for side in [[xe, xe + 4.5], [xw - 4.5, xw]]:
		kit.hip_roof(tiles, float(side[0]), float(side[1]), z_lib0, -67.0, 18.5, 0.8, 0.6)
	# Aile de la Bibliothèque de Sixte V (1587-1589), en travers de la cour
	pal.block(Rect2(xw - 10.0, z_lib1, 80.0, 16.0), 0.0, {"floors": [6.0, 7.5, 6.0], "bay": 5.2, "door_face": 0, "rustic": false})
	_ev("Aile de la Bibliothèque de Sixte V (1587-1589)", Rect2(xw - 10.0, z_lib1, 80.0, 16.0), 21.0, "documented", ["wp_belvedere", "vatlib_history"],
		"Trois niveaux élevés par Domenico Fontana en travers de la cour de Bramante, qu'elle coupe en deux. Hauteurs déduites.")
	# Terrasse haute (cour de la Pigna) et corridors d'un niveau
	var plat := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	var z_far := -398.0
	var x_e2 := -890.0
	sh.size = Vector3(x_e2 - (xw - 10.0), ty, z_lib1 - z_far)
	cs.shape = sh
	plat.add_child(cs)
	plat.position = Vector3((xw - 10.0 + x_e2) * 0.5, ty * 0.5, (z_lib1 + z_far) * 0.5)
	w.add_child(plat)
	kit.box(w.mats["stone"], plat.position, sh.size)
	kit.sweep_wall(trav, ArchKit.cornice_profile(0.6, 0.45), [Vector3(xw - 10.0, ty - 0.6, z_lib1), Vector3(x_e2, ty - 0.6, z_lib1),
		Vector3(x_e2, ty - 0.6, z_far), Vector3(xw - 10.0, ty - 0.6, z_far)], true, Vector3((xw + x_e2) * 0.5, 0, (z_lib1 + z_far) * 0.5))
	kit.poly(w.mats["garden"], PackedVector3Array([Vector3(xw + 4, ty + 0.03, z_n + 4), Vector3(xe - 4, ty + 0.03, z_n + 4), Vector3(xe - 4, ty + 0.03, z_lib1 - 4), Vector3(xw + 4, ty + 0.03, z_lib1 - 4)]), Vector3.UP)
	for sd in [[xe, Vector3.LEFT, xe + 4.5, xe + 10.0], [xw, Vector3.RIGHT, xw - 10.0, xw - 4.5]]:
		var xx: float = sd[0]
		var o: Vector3 = sd[1]
		pal.block(Rect2(float(sd[2]), z_n, 5.5, z_lib1 - z_n), ty, {"floors": [7.0], "bay": 6.0, "door_face": -1, "skip": [0, 1, 2, 3], "roof": false})
		var a := Vector3(xx, ty, z_n) if o == Vector3.LEFT else Vector3(xx, ty, z_lib1)
		var b := Vector3(xx, ty, z_lib1) if o == Vector3.LEFT else Vector3(xx, ty, z_n)
		kit.arcade_wall(trav, dark, a, b, o, [{"h": 7.0, "pil": true}], 6.0, 4.5)
		kit.hip_roof(tiles, minf(float(sd[2]), xx), maxf(float(sd[3]), xx), z_n, z_lib1, ty + 7.0, 0.9, 0.6)
	# Grande niche de Pirro Ligorio (1562-1565) au nord
	_nicchione(Vector3((xw + xe) * 0.5, ty, z_n), xe - xw + 20.0)
	# Villa du Belvédère d'Innocent VIII (1484), crénelée
	pal.block(Rect2(-930, -392, 36, 24), ty, {"floors": [5.0, 5.0, 4.0], "bay": 4.6, "crenel": true, "rustic": false, "door_face": 0})
	_ev("Cour du Belvédère (Bramante, achevée par Ligorio)", Rect2(xw - 10.0, z_n - 20.0, 80.0, z_s - z_n + 20.0), 20.0, "inferred",
		["wp_belvedere", "brit_vatican", "wp_belvedere_coords"],
		"Longue cour en terrasses reliant le palais à la villa du Belvédère ; corridors d'arcades de Bramante ; grande niche de Ligorio (1562-1565). Position du centre documentée ; longueur, largeur et niveaux déduits.")
	_ev("Villa du Belvédère (Innocent VIII, 1484)", Rect2(-930, -392, 36, 24), 20.0, "inferred", ["wp_belvedere"],
		"Commencée en 1484 sur la hauteur ; position et volume approximatifs.")


func _nicchione(c: Vector3, width: float) -> void:
	var depth := 16.0
	var h := 22.0
	var r := 7.5
	# mur de fond, percé de la niche
	var z0 := c.z
	var xl := c.x - width * 0.5
	var xr := c.x + width * 0.5
	kit.box(plaster, Vector3((xl + c.x - r) * 0.5, c.y + h * 0.5, z0 - depth * 0.5), Vector3(c.x - r - xl, h, depth))
	kit.box(plaster, Vector3((xr + c.x + r) * 0.5, c.y + h * 0.5, z0 - depth * 0.5), Vector3(xr - c.x - r, h, depth))
	var spring := c.y + h - r - 2.5
	kit.box(plaster, Vector3(c.x, (spring + r + c.y + h) * 0.5 + 0.0, z0 - depth * 0.5 - 0.0), Vector3(2.0 * r, c.y + h - spring - r, depth))
	# demi-cylindre et cul-de-four
	kit.lathe(plaster2, PackedVector2Array([Vector2(r, 0.0), Vector2(r, spring - c.y)]), Vector3(c.x, c.y, z0), 20, PI, TAU)
	var conch := func(u: float, v: float) -> Vector3:
		var a := PI + u * PI
		var e := v * PI * 0.5
		return Vector3(c.x + cos(a) * cos(e) * r, spring + sin(e) * r, z0 + sin(a) * cos(e) * r)
	var cin := func(_u: float, _v: float) -> Vector3:
		return Vector3(c.x, spring - 20.0, z0 - 40.0)
	kit.surface(plaster2, conch, 16, 8, cin)
	var arc: Array = []
	for k in range(17):
		var th := PI - PI * float(k) / 16.0
		arc.append(Vector3(c.x + cos(th) * (r + 0.05), spring + sin(th) * (r + 0.05), z0 + 0.05))
	kit.sweep_frame(trav, ArchKit.frame_profile(1.0, 0.5), arc, Vector3.BACK, Vector3(c.x, spring, z0), false, true)
	kit.sweep_wall(trav, ArchKit.cornice_profile(1.2, 1.0), [Vector3(xl, c.y + h - 1.2, z0), Vector3(xr, c.y + h - 1.2, z0)], false, Vector3(c.x, 0, z0 - 10))
	kit.balustrade(trav, Vector3(xl + 1.0, c.y + h, z0 - 0.6), Vector3(xr - 1.0, c.y + h, z0 - 0.6), 1.1, 6.0)
	for sx in [-1.0, 1.0]:
		var px := c.x + float(sx) * (r + 2.2)
		kit.add_instance("pil_nicchione", Vector3(px, c.y, z0), Basis(), trav, func(k2: ArchKit, mm: Material) -> void:
			k2.corinthian_pilaster(mm, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, 1.6, spring - c.y - 0.5, 0.5))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, h, depth)
	cs.shape = sh
	body.add_child(cs)
	body.position = Vector3(c.x, c.y + h * 0.5, z0 - depth * 0.5)
	w.add_child(body)
	_ev("Grande niche du Belvédère (Pirro Ligorio, 1562-1565)", Rect2(xl, z0 - depth, width, depth), h, "inferred", ["wp_belvedere"],
		"Exèdre qui ferme au nord la terrasse haute. Dimensions déduites.")

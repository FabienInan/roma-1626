class_name Palazzo
extends RefCounted
## Générateur de palais romains (XVe-XVIIe siècle) construit avec ArchKit.
##
## Un bloc rectangulaire (aligné sur les axes) : murs enduits, soubassement à refends, chaînes d'angle en travertin,
## cordons à chaque étage, corniche couronnante, fenêtres à chambranle (frontons alternés à l'étage noble), portail,
## toit en croupe ou toit d'aile autour d'une cour. Les faces listées dans `skip` ne sont pas décorées (mitoyennes).
##
## opts : floors (hauteurs d'étages), bay (entraxe des fenêtres), court (Rect2 de la cour, facultatif),
##        rustic (bool), quoins (bool), door_face (0 sud, 1 est, 2 nord, 3 ouest ; -1 aucun), skip (Array d'indices de faces),
##        crenel (bool : créneaux au lieu de corniche et de toit), roof (bool), win_scale (float)

var kit: ArchKit
var wall: Material
var stone: Material
var dark: Material
var roof: Material
var bodies: Node3D


func _init(k: ArchKit, wall_mat: Material, stone_mat: Material, dark_mat: Material, roof_mat: Material, parent: Node3D) -> void:
	kit = k
	wall = wall_mat
	stone = stone_mat
	dark = dark_mat
	roof = roof_mat
	bodies = parent


func _collider(c: Vector3, s: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = c
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	body.add_child(cs)
	bodies.add_child(body)


## Faces d'un rectangle : [a, b, out] avec a → b parcouru de gauche à droite vu de l'extérieur.
static func faces(r: Rect2, y: float) -> Array:
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	return [
		[Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3.BACK],      # 0 sud
		[Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3.RIGHT],     # 1 est
		[Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3.FORWARD],   # 2 nord
		[Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3.LEFT]]      # 3 ouest


func block(r: Rect2, base_y: float, opts: Dictionary = {}) -> float:
	var floors: Array = opts.get("floors", [5.5, 6.0, 4.8])
	var bay: float = opts.get("bay", 5.2)
	var skip: Array = opts.get("skip", [])
	var court = opts.get("court", null)
	var crenel: bool = opts.get("crenel", false)
	var ws: float = opts.get("win_scale", 1.0)
	var h := 0.0
	for f in floors:
		h += float(f)
	var top := base_y + h
	_collider(Vector3(r.get_center().x, base_y + h * 0.5, r.get_center().y), Vector3(r.size.x, h, r.size.y))
	# Soubassement jusqu'au sol : un bâtiment posé en hauteur (terrasse, socle) ne doit jamais flotter
	if base_y > 0.05 and base_y <= 12.0 and opts.get("foundation", true):
		kit.box(stone, Vector3(r.get_center().x, base_y * 0.5 - 0.3, r.get_center().y), Vector3(r.size.x + 0.3, base_y + 0.6, r.size.y + 0.3))
		_collider(Vector3(r.get_center().x, base_y * 0.5, r.get_center().y), Vector3(r.size.x, base_y, r.size.y))
	var fs := faces(r, base_y)
	for fi in range(4):
		var f: Array = fs[fi]
		_facade(f[0], f[1], f[2], base_y, floors, bay, ws, fi in skip, opts, fi)
	if court != null:
		var cr: Rect2 = court
		var cf := faces(cr, base_y)
		for fi in range(4):
			var f2: Array = cf[fi]
			# la face intérieure regarde vers la cour : on inverse le sens
			_facade(f2[1], f2[0], -(f2[2] as Vector3), base_y, floors, bay * 1.1, ws * 0.9, false, {"rustic": false, "quoins": false, "door_face": -1}, fi)
	# corniche couronnante (ou créneaux)
	var loop: Array = []
	for f3 in fs:
		loop.append(f3[0] + Vector3(0, h, 0))
	if crenel:
		kit.sweep_wall(stone, ArchKit.cornice_profile(0.6, 0.45), _lift(loop, -0.6), true, Vector3(r.get_center().x, 0, r.get_center().y))
		_merlons(r, top)
		kit.poly(roof, PackedVector3Array([Vector3(r.position.x, top - 0.1, r.position.y), Vector3(r.end.x, top - 0.1, r.position.y),
			Vector3(r.end.x, top - 0.1, r.end.y), Vector3(r.position.x, top - 0.1, r.end.y)]), Vector3.UP)
		return top + 1.6
	var ch := clampf(h * 0.06, 0.9, 2.2)
	kit.sweep_wall(stone, ArchKit.cornice_profile(ch, ch * 0.95), _lift(loop, -ch), true, Vector3(r.get_center().x, 0, r.get_center().y))
	if opts.get("roof", true):
		if court != null:
			kit.court_roof(roof, r, court, top, minf(r.size.x, r.size.y) * 0.09)
			var cr2: Rect2 = court
			var cloop: Array = []
			for f4 in faces(cr2, top):
				cloop.append(f4[0])
			kit.sweep_wall(stone, ArchKit.cornice_profile(0.8, 0.7), _lift(cloop, -0.8), true, Vector3(r.position.x - 1000.0, 0, 0))
		else:
			kit.hip_roof(roof, r.position.x, r.end.x, r.position.y, r.end.y, top, minf(r.size.x, r.size.y) * 0.22, ch * 0.8)
	return top


func _lift(pts: Array, dy: float) -> Array:
	var out: Array = []
	for p in pts:
		out.append((p as Vector3) + Vector3(0, dy, 0))
	return out


func _merlons(r: Rect2, top: float) -> void:
	for f in faces(r, top):
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var out: Vector3 = f[2]
		var length := a.distance_to(b)
		var n := int(length / 2.4)
		var dir := (b - a) / length
		for i in range(n):
			var c := a + dir * ((float(i) + 0.5) * length / float(n)) - out * 0.3
			kit.box(wall, c + Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 0.6), Basis(dir, Vector3.UP, out))


func _facade(a: Vector3, b: Vector3, out: Vector3, base_y: float, floors: Array, bay: float, ws: float, plain: bool, opts: Dictionary, fi: int) -> void:
	var h := 0.0
	for f in floors:
		h += float(f)
	var length := a.distance_to(b)
	var dir := (b - a) / length
	kit.quad_f(wall, a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0), out)
	if plain:
		return
	var basis := Basis(dir, Vector3.UP, out)
	var rustic: bool = opts.get("rustic", true)
	var quoins: bool = opts.get("quoins", true)
	var f0: float = floors[0]
	# soubassement à refends (bossages en bandes) au rez-de-chaussée
	if rustic:
		var rows := int(f0 / 0.55)
		for i in range(rows):
			kit.box(stone, a + dir * (length * 0.5) + Vector3(0, (float(i) + 0.5) * f0 / float(rows), 0) + out * 0.06,
				Vector3(length, f0 / float(rows) - 0.07, 0.12), basis)
	kit.sweep_wall(stone, ArchKit.base_profile(0.9, 0.35), [a, b], false, a - out)
	# chaînes d'angle
	if quoins:
		for e in [a, b]:
			var into := dir if e == a else -dir
			var y := 0.0
			var k := 0
			while y < h - 0.5:
				var ql := 1.1 if k % 2 == 0 else 0.7
				kit.box(stone, (e as Vector3) + into * (ql * 0.5) + Vector3(0, y + 0.3, 0) + out * 0.06, Vector3(ql, 0.56, 0.14), basis)
				y += 0.62
				k += 1
	# baies
	var nb := maxi(1, int((length - 2.0) / bay))
	var bw := length / float(nb)
	var door_face: int = opts.get("door_face", 0)
	var door_i := nb / 2
	var y0 := base_y
	for fl in range(floors.size()):
		var fh: float = floors[fl]
		for i in range(nb):
			var c := a + dir * ((float(i) + 0.5) * bw) + Vector3(0, y0 - base_y, 0)
			if fl == 0:
				if fi == door_face and i == door_i:
					kit.window(stone, dark, c, out, dir, minf(3.2, bw * 0.6), fh * 0.82, "none", true, 0.5)
				else:
					kit.window(stone, dark, c + Vector3(0, fh * 0.42, 0), out, dir, bw * 0.24 * ws, fh * 0.34 * ws, "none", false, 0.22)
			elif fl == floors.size() - 1 and floors.size() > 2:
				kit.window(stone, dark, c + Vector3(0, fh * 0.28, 0), out, dir, bw * 0.28 * ws, fh * 0.44 * ws, "none", false, 0.22)
			elif opts.get("arched", false):
				kit.window(stone, dark, c + Vector3(0, fh * 0.2, 0), out, dir, bw * 0.3 * ws, fh * 0.62 * ws, "none", true, 0.3)
			else:
				var ped := "none"
				if fl == 1:
					ped = "tri" if i % 2 == 0 else "seg"
				kit.window(stone, dark, c + Vector3(0, fh * 0.16, 0), out, dir, bw * 0.34 * ws, fh * 0.56 * ws, ped, false, 0.28)
		y0 += fh
		# cordon d'étage
		if fl < floors.size() - 1:
			kit.sweep_wall(stone, ArchKit.cornice_profile(0.42, 0.3), [a + Vector3(0, y0 - base_y - 0.42, 0), b + Vector3(0, y0 - base_y - 0.42, 0)], false, a - out)

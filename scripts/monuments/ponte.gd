class_name PonteSantAngelo
extends RefCounted
## Ponte Sant'Angelo (pont Aelius), construit avec ArchKit.
##
## Documenté (paquet) : 135 m de long, cinq arches dont trois romaines ; statues de saint Pierre et de saint Paul
## posées sous Clément VII (1534-1535) à l'entrée côté ville ; les anges du Bernin ne viendront qu'en 1669.
## Déduit : portées (trois grandes arches d'environ 18 m, deux petites sous les rampes), hauteur du tablier, rampes,
## forme des avant-becs, hauteur des statues.
## Repère local : s de 0 (extrémité nord, côté Castel) à L (sud, côté Banchi), lat vers l'est.

var w: WorldBuilder
var kit: ArchKit
var a := Vector2.ZERO
var dir := Vector2(0, 1)
var perp := Vector3.RIGHT
var L := 135.0
var hw := 5.5
var H := 10.6
var ramp := 31.0
var yb := -7.0
var spring := -0.6
var arches: Array = []      # [centre s, rayon]


func P(s: float, y: float, lat: float) -> Vector3:
	var p := a + dir * s
	return Vector3(p.x, y, p.y) + perp * lat


func deck(s: float) -> float:
	if s <= ramp:
		return H * s / ramp
	if s >= L - ramp:
		return H * (L - s) / ramp
	return H


func build(world: WorldBuilder, br: Dictionary, pack: CityPack) -> Array:
	w = world
	kit = ArchKit.new(w)
	kit.detail_range = 260.0
	var c := pack.pos_of(br)
	dir = pack.v2(br.get("axis", [0, 1])).normalized()
	L = float(br.get("length", 135.0))
	hw = float(br.get("width", 11.0)) * 0.5
	a = c - dir * L * 0.5
	perp = Vector3(-dir.y, 0, dir.x)
	if perp.x < 0.0:
		perp = -perp
	var mid := L * 0.5
	var big := 9.2
	var pier := 8.0
	var step := 2.0 * big + pier          # entraxe des grandes arches
	var side := step + big + 7.0 + 5.0     # petites arches (portée 10 m) sous les rampes, piles de 7 m
	arches = [[mid - side, 5.0], [mid - step, big], [mid, big], [mid + step, big], [mid + side, 5.0]]
	var stone: Material = w.mats["stone"]
	var trav: Material = w.mats["trav"]
	_faces(stone)
	_soffits(stone)
	_archivolts(trav)
	_cutwaters(stone, trav)
	var path := _deck_and_parapets(trav)
	if pack.year >= 1535.0:
		_statues(trav)
	kit.flush()
	w.add_evidence(String(br["name"]), String(br.get("evidence", "documented")), br.get("sources", []),
		Vector3(c.x, 3.0, c.y), Vector3(16, 18, L), String(br.get("note", "")), "pont")
	return path


func _profile_samples() -> Array:
	var out: Array = []
	var ss := [0.0, ramp * 0.25, ramp * 0.5, ramp * 0.75, ramp]
	var n := 6
	for i in range(1, n):
		ss.append(ramp + (L - 2.0 * ramp) * float(i) / float(n))
	for x in [L - ramp, L - ramp * 0.75, L - ramp * 0.5, L - ramp * 0.25, L]:
		ss.append(x)
	for s in ss:
		out.append(s)
	return out


## Tympans des deux faces : un seul polygone par face (piles, arches, tablier).
func _faces(mat: Material) -> void:
	var pts := PackedVector2Array()
	pts.append(Vector2(0.0, yb))
	for ar in arches:
		var cs: float = ar[0]
		var r: float = ar[1]
		pts.append(Vector2(cs - r, yb))
		pts.append(Vector2(cs - r, spring))
		for k in range(1, 16):
			var t := PI - PI * float(k) / 16.0
			pts.append(Vector2(cs + cos(t) * r, spring + sin(t) * r))
		pts.append(Vector2(cs + r, spring))
		pts.append(Vector2(cs + r, yb))
	pts.append(Vector2(L, yb))
	var top := _profile_samples()
	for i in range(top.size() - 1, -1, -1):
		var s: float = top[i]
		pts.append(Vector2(s, deck(s) - 0.05))
	var idx := Geometry2D.triangulate_polygon(pts)
	for side in [-1.0, 1.0]:
		var n := perp * float(side)
		for i in range(0, idx.size(), 3):
			var p0 := pts[idx[i]]
			var p1 := pts[idx[i + 1]]
			var p2 := pts[idx[i + 2]]
			kit.tri(mat, P(p0.x, p0.y, hw * float(side)), P(p1.x, p1.y, hw * float(side)), P(p2.x, p2.y, hw * float(side)), n, n, n)


func _soffits(mat: Material) -> void:
	var fwd := Vector3(dir.x, 0, dir.y)
	for ar in arches:
		var cs: float = ar[0]
		var r: float = ar[1]
		for k in range(16):
			var t0 := PI - PI * float(k) / 16.0
			var t1 := PI - PI * float(k + 1) / 16.0
			var nn := -(fwd * cos((t0 + t1) * 0.5) + Vector3.UP * sin((t0 + t1) * 0.5))
			kit.quad_f(mat, P(cs + cos(t0) * r, spring + sin(t0) * r, -hw), P(cs + cos(t1) * r, spring + sin(t1) * r, -hw),
				P(cs + cos(t1) * r, spring + sin(t1) * r, hw), P(cs + cos(t0) * r, spring + sin(t0) * r, hw), nn)
		kit.quad_f(mat, P(cs - r, yb, -hw), P(cs - r, spring, -hw), P(cs - r, spring, hw), P(cs - r, yb, hw), fwd)
		kit.quad_f(mat, P(cs + r, yb, -hw), P(cs + r, spring, -hw), P(cs + r, spring, hw), P(cs + r, yb, hw), -fwd)


func _archivolts(trav: Material) -> void:
	for side in [-1.0, 1.0]:
		var lat := hw * float(side)
		var o := perp * float(side)
		for ar in arches:
			var cs: float = ar[0]
			var r: float = ar[1]
			var path: Array = []
			for k in range(17):
				var t := PI - PI * float(k) / 16.0
				path.append(P(cs + cos(t) * (r + 0.02), spring + sin(t) * (r + 0.02), lat))
			kit.sweep_frame(trav, ArchKit.frame_profile(r * 0.13, 0.22), path, o, P(cs, spring, lat), false, true)
			var top := P(cs, spring + r + r * 0.07, lat) + o * 0.12
			kit.box(trav, top, Vector3(0.9, r * 0.16, 0.3), Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, o))        # clef


## Avant-becs triangulaires devant chaque pile, en amont et en aval, coiffés d'un chaperon pyramidal.
func _cutwaters(stone: Material, trav: Material) -> void:
	for i in range(arches.size() - 1):
		var s0: float = (arches[i][0] as float) + (arches[i][1] as float)
		var s1: float = (arches[i + 1][0] as float) - (arches[i + 1][1] as float)
		var sm := (s0 + s1) * 0.5
		var top := spring + 2.8
		var pier_body := StaticBody3D.new()
		var pier_cs := CollisionShape3D.new()
		var pier_sh := BoxShape3D.new()
		pier_sh.size = Vector3(hw * 2.0 + (s1 - s0) * 1.1, spring - yb, s1 - s0)
		pier_cs.shape = pier_sh
		pier_body.add_child(pier_cs)
		pier_body.transform = Transform3D(Basis(perp, Vector3.UP, Vector3(dir.x, 0, dir.y)), P(sm, (spring + yb) * 0.5, 0.0))
		w.add_child(pier_body)
		for side in [-1.0, 1.0]:
			var lat := hw * float(side)
			var nose := (hw + (s1 - s0) * 0.55) * float(side)
			var pa := P(s0, yb, lat)
			var pb := P(s1, yb, lat)
			var pc := P(sm, yb, nose)
			kit.prism(stone, pa, pb, pc, Vector3(0, top - yb, 0))
			var apex := P(sm, top + 2.2, lat)
			var ta := pa + Vector3(0, top - yb, 0)
			var tb := pb + Vector3(0, top - yb, 0)
			var tc := pc + Vector3(0, top - yb, 0)
			for e in [[ta, tb], [tb, tc], [tc, ta]]:
				var q0: Vector3 = e[0]
				var q1: Vector3 = e[1]
				var nn := (q1 - q0).cross(apex - q0).normalized()
				if nn.y < 0.0:
					nn = -nn
				kit.tri(trav, q0, q1, apex, nn, nn, nn)


## Tablier (pavé, avec collisions qui suivent les rampes), corniche sous les parapets, parapets à chaperon.
func _deck_and_parapets(trav: Material) -> Array:
	var ss := _profile_samples()
	var road: Material = w.mats["road"]
	var fwd := Vector3(dir.x, 0, dir.y)
	var path3: Array = []
	for i in range(ss.size()):
		var s: float = ss[i]
		path3.append(P(s, deck(s), 0.0))
	for i in range(ss.size() - 1):
		var s0: float = ss[i]
		var s1: float = ss[i + 1]
		var y0 := deck(s0)
		var y1 := deck(s1)
		var n := (Vector3.UP * (s1 - s0) - fwd * (y1 - y0)).normalized()
		kit.quad_f(road, P(s0, y0, -hw), P(s1, y1, -hw), P(s1, y1, hw), P(s0, y0, hw), n)
		# collision : dalle inclinée qui suit le profil
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		var seg := Vector3(0, y1 - y0, 0) + fwd * (s1 - s0)
		sh.size = Vector3(hw * 2.0, 0.6, seg.length() + 0.05)
		cs.shape = sh
		body.add_child(cs)
		var zax := seg.normalized()
		var yax := n
		var xax := yax.cross(zax).normalized()
		body.transform = Transform3D(Basis(xax, yax, zax), (P(s0, y0, 0) + P(s1, y1, 0)) * 0.5 - n * 0.3)
		w.add_child(body)
		for side in [-1.0, 1.0]:
			var lat := (hw - 0.35) * float(side)
			var c0 := P(s0, y0, lat)
			var c1 := P(s1, y1, lat)
			var pb := StaticBody3D.new()
			var pcs := CollisionShape3D.new()
			var psh := BoxShape3D.new()
			psh.size = Vector3(0.7, 1.2, seg.length())
			pcs.shape = psh
			pb.add_child(pcs)
			pb.transform = Transform3D(Basis(xax, yax, zax), (c0 + c1) * 0.5 + yax * 0.6)
			w.add_child(pb)
	for side in [-1.0, 1.0]:
		var o := perp * float(side)
		var pts: Array = []
		var outs: Array = []
		var ups: Array = []
		var cpts: Array = []
		var couts: Array = []
		var cups: Array = []
		for s in ss:
			pts.append(P(s, deck(s), hw * float(side)))
			outs.append(o)
			ups.append(Vector3.UP)
			cpts.append(P(s, deck(s) - 0.75, hw * float(side)))
			couts.append(o)
			cups.append(Vector3.UP)
		# corniche sous le parapet (sur la face extérieure)
		kit.sweep(trav, ArchKit.cornice_profile(0.75, 0.5), cpts, couts, cups, false, false, true)
		# parapet : face extérieure, chaperon arrondi, face intérieure
		var pp := ArchKit._cat([Vector2(0.0, 0.0), Vector2(0.0, 1.0), ArchKit.curve(Vector2(0.06, 1.0), Vector2(-0.35, 1.25), "ovolo", 4),
			ArchKit.curve(Vector2(-0.35, 1.25), Vector2(-0.76, 1.0), "cavetto", 4), Vector2(-0.7, 1.0), Vector2(-0.7, 0.0)])
		kit.sweep(trav, pp, pts, outs, ups, false, false, true)
	return path3


## Statues de saint Pierre (clefs) et de saint Paul (épée) sur leurs piédestaux, à l'entrée côté ville.
func _statues(trav: Material) -> void:
	var s := L - 1.6
	var fwd := Vector3(dir.x, 0, dir.y)
	var gilt: Material = w.mats["gold"]
	for side in [-1.0, 1.0]:
		var base := P(s, deck(s), (hw - 0.9) * float(side))
		var sq := [base + fwd * 1.0 + perp * 1.0, base + fwd * 1.0 - perp * 1.0, base - fwd * 1.0 - perp * 1.0, base - fwd * 1.0 + perp * 1.0]
		kit.sweep_wall(trav, ArchKit.base_profile(0.5, 0.2), sq, true, base)
		kit.box(trav, base + Vector3(0, 1.4, 0), Vector3(1.8, 2.8, 1.8), Basis(perp, Vector3.UP, fwd))
		var top: Array = []
		for q in sq:
			top.append((q as Vector3) + Vector3(0, 2.6, 0))
		kit.sweep_wall(trav, ArchKit.cornice_profile(0.45, 0.3), top, true, base)
		var foot := base + Vector3(0, 2.92, 0)
		# saint Pierre (clefs et livre) à l'ouest, saint Paul (épée et livre) à l'est, tournés vers la ville
		Statues.add(w, "peter" if side < 0.0 else "paul", [Statues.xform(foot, fwd, 3.8, 0.12 * float(side))], w.mats["marble"], 80.0)
	w.add_evidence("Statues de saint Pierre et de saint Paul (1534-1535)", "documented", ["wp_ponte", "ah_ponte"],
		P(s, deck(s) + 3.0, 0.0), Vector3(12, 7, 3),
		"Posées sous Clément VII à l'entrée du pont côté ville (Lorenzetto, Paolo Romano). Sculptées par le moteur (drapé, visage, attributs) : ce ne sont pas des copies des originaux ; hauteur déduite.", "monument")

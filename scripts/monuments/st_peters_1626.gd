class_name StPeters1626
extends RefCounted
## La basilique Saint-Pierre achevée, consacrée le 18 novembre 1626, construite avec ArchKit.
##
## Dimensions documentées (voir les sources du paquet) :
##  - façade de Maderno (1607-1614) : 114,69 m × 45,55 m, ordre corinthien géant, colonnes de 27,48 m
##    (circonférence 8,70 m), fronton de 30 × 7,50 m, attique à huit fenêtres carrées et petits pilastres, balustrade
##    et 13 statues (1612-1614 ; 5,65 m, le Christ 6 m), inscription de Paul V (1612) en lettres d'un mètre ;
##  - longueur extérieure environ 220 m, largeur environ 150 m ;
##  - pilastres géants de Michel-Ange : 108 pieds avec l'entablement, attique de 39 pieds autour de tout l'édifice ;
##  - coupole : diamètre intérieur 41,47 m, extérieur 58,90 m, 133,30 m du sol de la rue au sommet de la croix ;
##    tambour à colonnes jumelées ; lanternon d'environ 19 m, boule de 2,50 m, croix de 3,33 m.
## Proportions de détail (entraxes, fenêtres, plan des bras) : déduites.
## Repère : x vers l'est (façade), z vers le sud, origine au centre de la croisée (maître-autel).

var w: WorldBuilder
var pack: CityPack
var m: Dictionary
var kit: ArchKit
var ax := 0.0
var az := 0.0

var trav: ShaderMaterial
var ashlar: ShaderMaterial
var lead: StandardMaterial3D
var dark: StandardMaterial3D
var gilt: StandardMaterial3D
var bronze: StandardMaterial3D

const H_ATTIC_TOP := 44.5
const Y_ENT := 28.8
const H_ENT := 5.2
const XF := 145.0          # nu de la façade (est)
const XB := 127.0          # arrière du corps de façade
const HALF_F := 57.35      # demi-largeur de la façade
const CORNER := 37.75      # axe des chapelles d'angle (petites coupoles), commun avec l'intérieur


func build(world: WorldBuilder, monument: Dictionary, city_pack: CityPack) -> void:
	w = world
	m = monument
	pack = city_pack
	var alt := pack.pos_of(m, "altar_ll")
	ax = alt.x
	az = alt.y
	kit = ArchKit.new(w)
	kit.detail_range = 320.0
	trav = w._sh("res://shaders/travertine.gdshader")
	ashlar = w._sh("res://shaders/masonry.gdshader", {"tint": Color("dccaa2"), "mortar_color": Color("b5a88c"),
		"course": 1.1, "block_len": 2.6, "mortar_width": 0.012, "tint_variation": 0.18, "bump_strength": 0.5})
	lead = w._mat(Color("8b9196"), 0.5)
	lead.metallic = 0.35
	dark = w._mat(Color("231c17"), 0.95)
	gilt = w.mats["gold"]
	bronze = w.mats["bronze"]
	var t0 := Time.get_ticks_msec()
	_body()
	_facade()
	_dome()
	_minor_domes()
	_roofs()
	kit.flush()
	print("[SAINT-PIERRE 1626] %d triangles environ, %d ms" % [kit.tris, Time.get_ticks_msec() - t0])
	# intérieur (nef, croisée, coupole, portique) : scripts/monuments/st_peters_1626_interior.gd
	StPeters1626Interior.new().build(self)
	w.landmark_rects.append({"rect": Rect2(ax - 75, az - 75, 235, 150), "color": Color(0.82, 0.76, 0.62)})


func P(dx: float, y: float, dz: float) -> Vector3:
	return Vector3(ax + dx, y, az + dz)


func _ev(name: String, center: Vector3, size: Vector3, level: String, sources: Array, note: String) -> void:
	w.add_evidence(name, level, sources, center, size, note, "monument")


func _collider(a: Vector3, b: Vector3, h: float, thick: float) -> void:
	var d := b - a
	d.y = 0
	var length := d.length()
	if length < 0.01:
		return
	var body := StaticBody3D.new()
	var basis := Basis(d / length, Vector3.UP, (d / length).cross(Vector3.UP))
	body.transform = Transform3D(basis, (a + b) * 0.5 + Vector3(0, h * 0.5, 0))
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(length, h, thick)
	cs.shape = sh
	body.add_child(cs)
	w.add_child(body)


# ================================================================ corps (Michel-Ange + nef de Maderno)

## Contour du corps, en (dx, dz). Les arcs sont marqués pour placer pilastres et fenêtres.
## Croix grecque de Michel-Ange (carré à pans coupés, trois absides) prolongée à l'est par la nef de Maderno.
func _outline() -> Array:
	var segs: Array = []   # chaque élément : {"pts": [Vector2...], "arc": bool, "center": Vector2}
	var R := 23.0
	var S := 52.0
	segs.append({"pts": [Vector2(XB, 42), Vector2(S, 42)], "arc": false})
	segs.append({"pts": [Vector2(S, 42), Vector2(42, S)], "arc": false})
	segs.append({"pts": [Vector2(42, S), Vector2(R, S)], "arc": false})
	segs.append({"pts": _arc(Vector2(0, S), R, 0.0, PI, 1), "arc": true, "center": Vector2(0, S)})
	segs.append({"pts": [Vector2(-R, S), Vector2(-42, S)], "arc": false})
	segs.append({"pts": [Vector2(-42, S), Vector2(-S, 42)], "arc": false})
	segs.append({"pts": [Vector2(-S, 42), Vector2(-S, R)], "arc": false})
	segs.append({"pts": _arc(Vector2(-S, 0), R, PI * 0.5, PI * 1.5, 1), "arc": true, "center": Vector2(-S, 0)})
	segs.append({"pts": [Vector2(-S, -R), Vector2(-S, -42)], "arc": false})
	segs.append({"pts": [Vector2(-S, -42), Vector2(-42, -S)], "arc": false})
	segs.append({"pts": [Vector2(-42, -S), Vector2(-R, -S)], "arc": false})
	segs.append({"pts": _arc(Vector2(0, -S), R, PI, TAU, 1), "arc": true, "center": Vector2(0, -S)})
	segs.append({"pts": [Vector2(R, -S), Vector2(42, -S)], "arc": false})
	segs.append({"pts": [Vector2(42, -S), Vector2(S, -42)], "arc": false})
	segs.append({"pts": [Vector2(S, -42), Vector2(XB, -42)], "arc": false})
	return segs


## Arc de cercle dans le plan (dx, dz) : point = centre + (cos a, sin a)·r, a de a0 à a1
## (0 → est, π/2 → sud, π → ouest, 3π/2 → nord).
func _arc(cen: Vector2, r: float, a0: float, a1: float, _dir: int) -> Array:
	var out: Array = []
	var n := 16
	for i in range(n + 1):
		var a := a0 + (a1 - a0) * float(i) / float(n)
		out.append(cen + Vector2(cos(a), sin(a)) * r)
	return out


func _body() -> void:
	var segs := _outline()
	var path: Array = []       # contour fermé, en 3D au sol
	for s in segs:
		var pts: Array = s["pts"]
		for i in range(pts.size() - 1):
			var p: Vector2 = pts[i]
			path.append(P(p.x, 0, p.y))
	var last_pts: Array = segs[segs.size() - 1]["pts"]
	var lp: Vector2 = last_pts[last_pts.size() - 1]
	path.append(P(lp.x, 0, lp.y))
	var inside := P(40, 0, 0)
	var wall_out := ArchKit.outward_normals(path, true)
	# Murs (appareil de travertin), collisions et occulteurs. Le dernier côté (x = XB, derrière la façade) est omis :
	# le portique et la nef s'ouvrent l'un sur l'autre à travers le revers de la façade (voir l'intérieur).
	var n := path.size()
	for i in range(n - 1):
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var o: Vector3 = wall_out[i]
		kit.quad_f(ashlar, a, b, b + Vector3(0, H_ATTIC_TOP, 0), a + Vector3(0, H_ATTIC_TOP, 0), o)
		_collider(a, b, H_ATTIC_TOP, 1.0)
		_occluder(a - o * 0.6, b - o * 0.6, 0.5, H_ATTIC_TOP - 1.0)
	# Socle, entablement géant, corniche de l'attique (balayés sur tout le contour, arcs compris)
	kit.sweep_wall(trav, ArchKit.base_profile(1.8, 0.9), path, false, inside)
	var p_ent: Array = []
	var p_att: Array = []
	for p in path:
		p_ent.append((p as Vector3) + Vector3(0, Y_ENT, 0))
		p_att.append((p as Vector3) + Vector3(0, H_ATTIC_TOP - 1.7, 0))
	kit.sweep_wall(trav, ArchKit.entablature_profile(H_ENT, 0.36), p_ent, false, inside)
	kit.sweep_wall(trav, ArchKit.cornice_profile(1.7, 1.1), p_att, false, inside)
	# Ordre géant : pilastres et baies (trois niveaux) dans chaque travée
	var win_i := 0
	for s in segs:
		var pts: Array = s["pts"]
		var a2: Vector2 = pts[0]
		var b2: Vector2 = pts[pts.size() - 1]
		if a2.x >= XB - 1.0 and b2.x >= XB - 1.0:
			continue
		var stations: Array = []   # [pos (dx,dz), tangent, out]
		if s["arc"]:
			var cen: Vector2 = s["center"]
			for k in range(5):
				var idx := int(round(float(k) * float(pts.size() - 1) / 4.0))
				var pp: Vector2 = pts[idx]
				var o2 := (pp - cen).normalized()
				stations.append([pp, Vector2(-o2.y, o2.x), o2])
		else:
			var dvec := b2 - a2
			var length := dvec.length()
			var t2 := dvec / length
			var o3 := Vector2(t2.y, -t2.x)
			var mid := (a2 + b2) * 0.5
			if o3.dot(mid - Vector2(40, 0)) < 0.0:
				o3 = -o3
			var nb := maxi(1, int(round((length - 3.4) / 12.5)))
			for k in range(nb + 1):
				var tt := lerpf(1.7, length - 1.7, float(k) / float(nb))
				stations.append([a2 + t2 * tt, t2, o3])
		for k in range(stations.size()):
			var st: Array = stations[k]
			var pp2: Vector2 = st[0]
			var o4: Vector2 = st[2]
			var out := Vector3(o4.x, 0, o4.y)
			var along := Vector3.UP.cross(out)
			kit.add_instance("pil_giant", P(pp2.x, 1.8, pp2.y), Basis(along, Vector3.UP, out), trav,
				func(k2: ArchKit, mm: Material) -> void:
					k2.corinthian_pilaster(mm, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, 3.0, Y_ENT - 1.8, 0.75),
				func(k3: ArchKit, mm: Material) -> void:
					k3.pilaster_proxy(mm, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, 3.0, Y_ENT - 1.8, 0.75))
			# lésène de l'attique au-dessus de chaque pilastre
			kit.box(trav, P(pp2.x, Y_ENT + H_ENT + (H_ATTIC_TOP - 1.7 - Y_ENT - H_ENT) * 0.5, pp2.y) + out * 0.3,
				Vector3(2.6, H_ATTIC_TOP - 1.7 - Y_ENT - H_ENT, 0.6), Basis(along, Vector3.UP, out))
			if k == stations.size() - 1:
				continue
			# baies entre ce pilastre et le suivant
			var nxt: Array = stations[k + 1]
			var q2: Vector2 = nxt[0]
			var mid2 := (pp2 + q2) * 0.5
			var o5: Vector2 = (o4 + (nxt[2] as Vector2)).normalized()
			if s["arc"]:
				var cen2: Vector2 = s["center"]
				mid2 = cen2 + (mid2 - cen2).normalized() * (pp2 - cen2).length()
				o5 = (mid2 - cen2).normalized()
			var outm := Vector3(o5.x, 0, o5.y)
			var alongm := Vector3.UP.cross(outm)
			var bay := (q2 - pp2).length()
			if bay < 7.0:
				continue
			var ww := minf(3.6, bay * 0.36)
			var c0 := P(mid2.x, 7.5, mid2.y)
			kit.window(trav, dark, c0, outm, alongm, ww, ww * 2.0, "tri" if win_i % 2 == 0 else "seg")
			kit.window(trav, dark, P(mid2.x, 19.5, mid2.y), outm, alongm, ww * 0.8, ww * 1.2, "none")
			kit.window(trav, dark, P(mid2.x, Y_ENT + H_ENT + 2.2, mid2.y), outm, alongm, ww * 0.75, ww * 0.75, "none")
			win_i += 1
	# Terrasse (plomb) au sommet de l'attique, toit de la nef
	var roof := PackedVector3Array()
	for p in path:
		roof.append((p as Vector3) + Vector3(0, H_ATTIC_TOP - 0.05, 0))
	kit.poly(lead, roof, Vector3.UP)
	var y0 := H_ATTIC_TOP
	for sz in [-1.0, 1.0]:
		var s3 := float(sz)
		kit.quad_f(lead, P(56, y0, 30 * s3), P(XB, y0, 30 * s3), P(XB, y0 + 8.0, 0), P(56, y0 + 8.0, 0), Vector3(0, 30, 8 * s3).normalized())
	kit.tri(lead, P(56, y0, -30), P(56, y0, 30), P(56, y0 + 8.0, 0), Vector3.LEFT, Vector3.LEFT, Vector3.LEFT)
	_ev("Corps de Michel-Ange (absides et ordre géant)", P(0, 22, 0), Vector3(150, 45, 150), "inferred",
		["cec_dims", "benjie_dims", "stpb_facade"],
		"Pilastres corinthiens géants de 108 pieds avec l'entablement et attique de 39 pieds sur tout l'édifice ; largeur d'environ 150 m. Plan (carré à pans coupés et trois absides) et rythme des baies : simplifiés.")
	_ev("Nef de Maderno", P(90, 22, 0), Vector3(75, 50, 84), "inferred", ["wondermondo", "benjie_dims"],
		"Prolongement de la croix grecque vers l'est sous Paul V ; longueur extérieure totale d'environ 220 m. Largeur du corps déduite.")


# ================================================================ façade de Maderno

func _facade() -> void:
	var out := Vector3.RIGHT
	var along := Vector3.UP.cross(out)      # = (0, 0, -1)
	var basis := Basis(along, Vector3.UP, out)
	var base_y := 1.5
	var col_h := 27.48
	var col_r := 8.70 / TAU
	var y_ent := base_y + col_h
	var h_ent := 6.0
	var y_att := y_ent + h_ent
	var top := 45.55
	var xc := XF + 2.2          # avant-corps central
	# Masse de la façade (creuse : le portique est derrière) et avant-corps, percés des cinq baies du portique.
	# Les embrasures, le portique et les collisions des piles sont construits avec l'intérieur.
	var fopen: Array = StPeters1626Interior.FACADE_OPEN
	var holes_f: Array = [{"u0": -15.5, "u1": 15.5, "v0": 0.0, "v1": y_att, "arch": false}]
	var holes_c: Array = []
	for f in fopen:
		var hh := {"u0": float(f[0]) - float(f[1]) * 0.5, "u1": float(f[0]) + float(f[1]) * 0.5, "v0": base_y, "v1": base_y + float(f[2]), "arch": false}
		if bool(f[3]):
			holes_c.append(hh)
		else:
			holes_f.append(hh)
	var fmap := func(u: float, v: float) -> Vector3:
		return P(XF, v, u)
	var cmap := func(u: float, v: float) -> Vector3:
		return P(xc, v, u)
	var nx := func(_u: float, _v: float) -> Vector3:
		return Vector3.RIGHT
	kit.pwall(ashlar, fmap, nx, -HALF_F, HALF_F, 0.0, func(_u: float) -> float: return top, holes_f)
	kit.pwall(ashlar, cmap, nx, -15.5, 15.5, 0.0, func(_u: float) -> float: return y_att, holes_c)
	kit.quad_f(ashlar, P(XF, y_att, -15.5), P(xc, y_att, -15.5), P(xc, y_att, 15.5), P(XF, y_att, 15.5), Vector3.UP)
	kit.quad_f(ashlar, P(XB, top, -HALF_F), P(XF, top, -HALF_F), P(XF, top, HALF_F), P(XB, top, HALF_F), Vector3.UP)
	for sz in [-1.0, 1.0]:
		var zf := float(sz)
		kit.quad_f(ashlar, P(XF, 0, 15.5 * zf), P(xc, 0, 15.5 * zf), P(xc, y_att, 15.5 * zf), P(XF, y_att, 15.5 * zf), Vector3(0, 0, zf))
		kit.quad_f(ashlar, P(XB, 0, HALF_F * zf), P(XF, 0, HALF_F * zf), P(XF, top, HALF_F * zf), P(XB, top, HALF_F * zf), Vector3(0, 0, zf))
		kit.quad_f(ashlar, P(XB, 0, 42.0 * zf), P(XB, 0, HALF_F * zf), P(XB, top, HALF_F * zf), P(XB, top, 42.0 * zf), Vector3.LEFT)
	kit.quad_f(ashlar, P(XB, H_ATTIC_TOP, -42.0), P(XB, H_ATTIC_TOP, 42.0), P(XB, top, 42.0), P(XB, top, -42.0), Vector3.LEFT)
	_collider(P(XB, 0, -HALF_F), P(XF, 0, -HALF_F), top, 2.0)
	_collider(P(XB, 0, HALF_F), P(XF, 0, HALF_F), top, 2.0)
	# Soubassement (stylobate) et emmarchement
	var fpath := [P(XB, base_y, -HALF_F), P(XF, base_y, -HALF_F), P(XF, base_y, -15.5), P(xc, base_y, -15.5),
		P(xc, base_y, 15.5), P(XF, base_y, 15.5), P(XF, base_y, HALF_F), P(XB, base_y, HALF_F)]
	var inside := P(XB - 5.0, 0, 0)
	kit.box(trav, P(XF + 6.0, base_y * 0.5, 0), Vector3(12.0, base_y, 92.0))
	for i in range(5):
		var hh := base_y * float(5 - i) / 5.0
		kit.box(trav, P(XF + 12.0 + (i + 0.5) * 0.9, hh * 0.5, 0), Vector3(0.92, hh, 92.0))
	var ramp := StaticBody3D.new()
	var rcs := CollisionShape3D.new()
	var rsh := BoxShape3D.new()
	rsh.size = Vector3(6.0, 0.4, 92.0)
	rcs.shape = rsh
	ramp.add_child(rcs)
	ramp.transform = Transform3D(Basis(Vector3.BACK, -atan2(base_y, 4.5)), P(XF + 14.2, base_y * 0.5 - 0.2, 0))
	w.add_child(ramp)
	var plat := StaticBody3D.new()
	var pcs := CollisionShape3D.new()
	var psh := BoxShape3D.new()
	psh.size = Vector3(12.0, base_y, 92.0)
	pcs.shape = psh
	plat.add_child(pcs)
	plat.position = P(XF + 6.0, base_y * 0.5, 0)
	w.add_child(plat)
	# Colonnes (huit) et pilastres de l'ordre géant
	var cols := [[-13.95, true], [-4.65, true], [4.65, true], [13.95, true], [-33.3, false], [-24.0, false], [24.0, false], [33.3, false]]
	for cdef in cols:
		var zc: float = cdef[0]
		var central: bool = cdef[1]
		var xcol := (xc if central else XF) + col_r * 0.55
		kit.add_instance("col_facade", P(xcol, base_y, zc), Basis(), trav, func(k2: ArchKit, mm: Material) -> void:
			k2.corinthian_column(mm, Vector3.ZERO, col_h, col_r), Callable(), 0.0)
	for zp in [-52.0, -43.0, 43.0, 52.0]:
		var xx := XF if absf(float(zp)) > 16.0 else XF
		kit.add_instance("pil_facade", P(xx, base_y, float(zp)), basis, trav, func(k2: ArchKit, mm: Material) -> void:
			k2.corinthian_pilaster(mm, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, col_r * 2.0, col_h, 0.9), Callable(), 0.0)
	# Entablement sur toute la façade (ressauts de l'avant-corps, retours latéraux)
	var epath: Array = []
	for p in fpath:
		epath.append((p as Vector3) + Vector3(0, y_ent - base_y, 0))
	kit.sweep_wall(trav, ArchKit.entablature_profile(h_ent, 0.40), epath, false, inside)
	# Inscription de Paul V dans la frise (lettres d'un mètre)
	var fy := y_ent + h_ent * 0.435
	for part in [["IN HONOREM PRINCIPIS APOST", 36.4, XF], ["PAVLVS V BVRGHESIVS ROMANVS", 0.0, xc], ["PONT MAX AN MDCXII PONT VII", -36.4, XF]]:
		var lbl := Label3D.new()
		lbl.text = String(part[0])
		lbl.font_size = 64
		lbl.pixel_size = 0.0156
		lbl.modulate = Color(0.22, 0.19, 0.16)
		lbl.outline_size = 0
		lbl.shaded = true
		lbl.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), P(float(part[2]) + 0.06, fy, float(part[1])))
		w.add_child(lbl)
	# Attique : corniche, huit fenêtres carrées à petits pilastres, fronton central
	var apath: Array = []
	for p in fpath:
		apath.append((p as Vector3) + Vector3(0, top - 1.6 - base_y, 0))
	kit.sweep_wall(trav, ArchKit.cornice_profile(1.6, 1.3), apath, false, inside)
	for za in [-47.5, -38.15, -28.65, -19.0, 19.0, 28.65, 38.15, 47.5]:
		var c := P(XF, y_att + 2.2, float(za))
		kit.window(trav, dark, c, out, along, 3.0, 3.0, "none", false, 0.35)
		for sx in [-1.0, 1.0]:
			kit.box(trav, c + along * (float(sx) * 2.35) + Vector3(0, 1.6, 0) + out * 0.2, Vector3(0.55, 4.6, 0.4), basis)
	kit.pediment_tri(trav, P(xc, y_att, 15.5), P(xc, y_att, -15.5), 7.5, out, 1.6, 1.6)
	# Rez-de-chaussée : cinq portails, arcs latéraux ; mezzanine ; étage noble avec la loggia des Bénédictions
	var bays := [[-47.5, XF, "arch"], [-38.15, XF, "niche"], [-28.65, XF, "niche"], [-19.0, XF, "portal"], [-9.3, xc, "portal"],
		[0.0, xc, "main"], [9.3, xc, "portal"], [19.0, XF, "portal"], [28.65, XF, "niche"], [38.15, XF, "niche"], [47.5, XF, "arch"]]
	var alt_i := 0
	for bd in bays:
		var zb: float = bd[0]
		var xw: float = bd[1]
		var kind: String = bd[2]
		var cb := P(xw, base_y, zb)
		match kind:
			"main":
				kit.window(trav, bronze, cb, out, along, 5.6, 11.0, "none", false, 0.9, false)
				kit.box(trav, cb + Vector3(0, 13.2, 0) + out * 0.25, Vector3(8.0, 2.6, 0.5), basis)     # relief au-dessus du portail
			"portal":
				kit.window(trav, bronze, cb, out, along, 4.0, 8.6, "seg" if alt_i % 2 == 0 else "tri", false, 0.6, false)
			"arch":
				kit.window(trav, dark, cb, out, along, 6.2, 13.5, "none", true, 0.8)
			"niche":
				kit.window(trav, dark, cb + Vector3(0, 1.2, 0), out, along, 3.4, 7.2, "tri" if alt_i % 2 == 0 else "seg", false, 0.5)
		alt_i += 1
		if kind != "arch":
			kit.window(trav, dark, P(xw, 14.6, zb), out, along, 2.6, 1.9, "none", false, 0.3)
		# étage noble
		var cu := P(xw, 18.2, zb)
		if kind == "main":
			kit.window(trav, dark, cu, out, along, 6.0, 8.8, "tri", true, 0.7)
			kit.balustrade(trav, cu + out * 1.6 + along * 4.2, cu + out * 1.6 - along * 4.2, 1.1, 4.0)
			kit.box(trav, cu + out * 1.0 - Vector3(0, 0.25, 0), Vector3(9.6, 0.5, 2.2), basis)
		elif kind == "arch":
			kit.window(trav, dark, cu, out, along, 4.2, 7.0, "seg", true, 0.5)
		else:
			kit.window(trav, dark, cu, out, along, 3.6, 6.4, "tri" if alt_i % 2 == 0 else "seg", false, 0.5)
			kit.balustrade(trav, cu + out * 0.9 + along * 2.6, cu + out * 0.9 - along * 2.6, 1.0, 3.0)
			kit.box(trav, cu + out * 0.55 - Vector3(0, 0.2, 0), Vector3(6.0, 0.4, 1.3), basis)
	# Balustrade du couronnement et 13 statues (le Christ au centre)
	kit.balustrade(trav, P(XF + 0.6, top, HALF_F - 0.5), P(XF + 0.6, top, -HALF_F + 0.5), 2.0, 9.3)
	var apostles: Array = []
	var christ_xf: Array = []
	for i in range(13):
		var zs := -55.8 + float(i) * 9.3
		var christ := i == 6
		var hs := 6.0 if christ else 5.65
		var xs := (xc if absf(zs) < 15.0 else XF) + 0.6
		var ys := top + 2.0
		kit.box(trav, P(xs, ys + 0.4, zs), Vector3(2.2, 0.8, 2.2))
		var t := Statues.xform(P(xs, ys + 0.8, zs), Vector3.RIGHT, hs, (float(i % 3) - 1.0) * 0.15 + (0.12 if zs > 0.0 else -0.12))
		if christ:
			christ_xf.append(t)
		else:
			apostles.append(t)
	Statues.add(w, "christ", christ_xf, w.mats["marble"], 120.0)
	var a_book: Array = []
	var a_staff: Array = []
	for i in range(apostles.size()):
		(a_book if i % 2 == 0 else a_staff).append(apostles[i])
	Statues.add(w, "apostle_book", a_book, w.mats["marble"], 120.0)
	Statues.add(w, "apostle_staff", a_staff, w.mats["marble"], 120.0)
	_ev("Façade de Maderno (1607-1614)", P(XF, 23, 0), Vector3(20, 52, HALF_F * 2.0), "documented",
		["vat_facade", "pbase_facade", "stpb_facade", "stpb_statues"],
		"114,69 m × 45,55 m ; colonnes corinthiennes de 27,48 m ; fronton de 30 × 7,50 m ; attique à huit fenêtres carrées ; 13 statues (1612-1614) ; inscription de Paul V (1612). Pas d'horloges en 1626 (ajoutées bien plus tard). Disposition exacte des baies : approximative.")


# ================================================================ coupole

func _dome() -> void:
	var c := P(0, 0, 0)
	var y_pod := H_ATTIC_TOP
	var y_drum := 51.0
	var y_cols_top := 67.5
	var y_drum_top := 72.0
	var y_dome := 78.5
	var r_drum := 26.0
	# Socle du tambour
	kit.lathe(trav, ArchKit._cat([Vector2(31.0, y_pod), Vector2(31.0, y_pod + 3.6),
		ArchKit.curve(Vector2(31.0, y_pod + 3.6), Vector2(30.0, y_pod + 4.6), "cyma", 3), Vector2(29.6, y_pod + 4.8),
		Vector2(29.6, y_drum - 0.6), Vector2(30.2, y_drum - 0.3), Vector2(30.2, y_drum), Vector2(r_drum, y_drum)]), c, 64)
	# Mur du tambour, percé de seize fenêtres (la lumière du jour entre dans la coupole)
	var dholes: Array = []
	for k0 in range(16):
		var amh := TAU * float(k0) / 16.0 + PI / 16.0
		dholes.append({"u0": amh * r_drum - 1.5, "u1": amh * r_drum + 1.5, "v0": 55.0, "v1": 61.6, "arch": false})
	var dmap := func(u: float, v: float) -> Vector3:
		return c + Vector3(cos(u / r_drum) * r_drum, v, sin(u / r_drum) * r_drum)
	var dn := func(u: float, _v: float) -> Vector3:
		return Vector3(cos(u / r_drum), 0, sin(u / r_drum))
	kit.pwall(ashlar, dmap, dn, 0.0, TAU * r_drum, y_drum, func(_u: float) -> float: return y_drum_top, dholes, 1.2)
	# Seize contreforts à colonnes jumelées, seize fenêtres à frontons alternés
	var nb := 16
	var star: Array = []
	for k in range(nb):
		var a := TAU * float(k) / float(nb)
		var o := Vector3(cos(a), 0, sin(a))
		var t := Vector3(-sin(a), 0, cos(a))
		kit.box(ashlar, c + o * (r_drum + 1.6) + Vector3(0, (y_drum + y_cols_top) * 0.5, 0), Vector3(3.2, y_cols_top - y_drum, 3.6), Basis(o, Vector3.UP, t))
		for s in [-1.0, 1.0]:
			kit.add_instance("col_drum", c + o * (r_drum + 3.1) + t * (float(s) * 2.3) + Vector3(0, y_drum, 0), Basis(Vector3.UP, -a), trav,
				func(k2: ArchKit, mm: Material) -> void:
					k2.corinthian_column(mm, Vector3.ZERO, y_cols_top - y_drum, 0.82),
					func(k3: ArchKit, mm: Material) -> void:
						k3.column_proxy(mm, Vector3.ZERO, y_cols_top - y_drum, 0.82))
		# contour de l'entablement : ressaut au droit de chaque contrefort
		var a0 := a - 0.075
		var a1 := a + 0.075
		star.append(c + Vector3(cos(a0), 0, sin(a0)) * (r_drum + 0.2) + Vector3(0, y_cols_top, 0))
		star.append(c + Vector3(cos(a0), 0, sin(a0)) * (r_drum + 4.3) + Vector3(0, y_cols_top, 0))
		star.append(c + Vector3(cos(a1), 0, sin(a1)) * (r_drum + 4.3) + Vector3(0, y_cols_top, 0))
		star.append(c + Vector3(cos(a1), 0, sin(a1)) * (r_drum + 0.2) + Vector3(0, y_cols_top, 0))
		# fenêtre entre deux contreforts
		var am := a + PI / float(nb)
		var om := Vector3(cos(am), 0, sin(am))
		var tm := Vector3.UP.cross(om)
		kit.window(trav, dark, c + om * r_drum + Vector3(0, 55.0, 0), om, tm, 3.0, 6.6, "tri" if k % 2 == 0 else "seg", false, 0.45, false)
	kit.sweep_wall(trav, ArchKit.entablature_profile(y_drum_top - y_cols_top, 0.3), star, true, c + Vector3(0, y_cols_top, 0))
	# Attique du tambour, piédestaux au droit des contreforts, candélabres
	kit.lathe(trav, ArchKit._cat([Vector2(r_drum + 0.3, y_drum_top), Vector2(r_drum + 0.3, y_dome - 1.4),
		ArchKit.curve(Vector2(r_drum + 0.3, y_dome - 1.4), Vector2(r_drum + 1.1, y_dome - 0.3), "cavetto", 3),
		Vector2(r_drum + 1.1, y_dome), Vector2(r_drum - 0.4, y_dome)]), c, 64)
	for k in range(nb):
		var a2 := TAU * float(k) / float(nb)
		var o2 := Vector3(cos(a2), 0, sin(a2))
		kit.box(trav, c + o2 * (r_drum + 1.8) + Vector3(0, (y_drum_top + y_dome) * 0.5, 0), Vector3(2.6, y_dome - y_drum_top, 7.0), Basis(o2, Vector3.UP, Vector3.UP.cross(o2)))
		kit.add_instance("candelabrum", c + o2 * (r_drum + 2.2) + Vector3(0, y_dome, 0), Basis(), trav, func(k2: ArchKit, mm: Material) -> void:
			k2.lathe(mm, ArchKit._cat([Vector2(0.7, 0), Vector2(0.7, 0.4), Vector2(0.35, 0.6), ArchKit.curve(Vector2(0.35, 0.6), Vector2(0.8, 1.6), "ovolo", 4),
				Vector2(0.3, 2.0), Vector2(0.3, 2.6), Vector2(0.55, 2.8), Vector2(0.0, 3.4)]), Vector3.ZERO, 12))
	# Calotte (profil surhaussé : arc de cercle de rayon 33 m centré hors de l'axe)
	var R := 33.0
	var r0 := r_drum + 0.4
	var rc := r0 - R
	var phi_max := acos((8.0 - rc) / R)
	var shell := func(u: float, v: float) -> Vector3:
		var ph := v * phi_max
		var rr := rc + R * cos(ph)
		var a3 := u * TAU
		return c + Vector3(cos(a3) * rr, y_dome + R * sin(ph), sin(a3) * rr)
	var shell_in := func(_u: float, v: float) -> Vector3:
		return c + Vector3(0, y_dome + R * sin(v * phi_max) - 6.0, 0)
	kit.surface(lead, shell, 96, 18, shell_in)
	var y_top: float = y_dome + R * sin(phi_max)
	# Nervures doublées (16 paires) dans l'axe des contreforts
	var rib := PackedVector2Array([Vector2(0, -0.75), Vector2(0.45, -0.75), Vector2(0.75, -0.45), Vector2(0.75, 0.45), Vector2(0.45, 0.75), Vector2(0, 0.75)])
	for k in range(nb):
		for s in [-1.0, 1.0]:
			var a4 := TAU * float(k) / float(nb) + float(s) * 0.028
			var pts: Array = []
			var outs: Array = []
			var ups: Array = []
			for j in range(19):
				var v := float(j) / 18.0
				var p: Vector3 = shell.call(a4 / TAU, v)
				var pu: Vector3 = shell.call(a4 / TAU, minf(v + 0.01, 1.0)) - shell.call(a4 / TAU, maxf(v - 0.01, 0.0))
				var side := Vector3(-sin(a4), 0, cos(a4))
				var nrm := side.cross(pu).normalized()
				if nrm.dot(p - (c + Vector3(0, y_dome, 0))) < 0.0:
					nrm = -nrm
				pts.append(p)
				outs.append(nrm)
				ups.append(side)
			kit.sweep(trav, rib, pts, outs, ups, false, true, true)
	# Lucarnes : trois rangs de seize, entre les nervures
	for tier in range(3):
		var v2: float = [0.16, 0.42, 0.66][tier]
		var sc: float = [1.0, 0.8, 0.6][tier]
		for k in range(nb):
			var a5 := TAU * (float(k) + 0.5) / float(nb)
			var p2: Vector3 = shell.call(a5 / TAU, v2)
			var o5 := Vector3(cos(a5), 0, sin(a5))
			var t5 := Vector3.UP.cross(o5)
			var bs := Basis(t5, Vector3.UP, o5)
			kit.box(trav, p2 + o5 * (0.5 * sc) + Vector3(0, 1.2 * sc, 0), Vector3(2.2 * sc, 2.6 * sc, 2.0 * sc), bs)
			kit.box(dark, p2 + o5 * (1.52 * sc) + Vector3(0, 1.1 * sc, 0), Vector3(1.2 * sc, 1.7 * sc, 0.06), bs)
			kit.prism(lead, p2 + o5 * (1.5 * sc) + t5 * (-1.3 * sc) + Vector3(0, 2.5 * sc, 0), p2 + o5 * (1.5 * sc) + t5 * (1.3 * sc) + Vector3(0, 2.5 * sc, 0),
				p2 + o5 * (1.5 * sc) + Vector3(0, 3.4 * sc, 0), -o5 * (2.2 * sc))
	# Lanternon (Fontana) : socle, tambour à colonnes jumelées, attique, cupolette, boule et croix
	var yl := y_top
	kit.lathe(trav, ArchKit._cat([Vector2(9.2, yl - 0.6), Vector2(9.2, yl + 1.2), Vector2(8.4, yl + 1.4), Vector2(8.4, yl + 2.0), Vector2(5.0, yl + 2.0)]), c, 32)
	var ylc := yl + 2.0
	kit.lathe(ashlar, PackedVector2Array([Vector2(4.6, ylc), Vector2(4.6, ylc + 7.6)]), c, 32)
	for k in range(8):
		var a6 := TAU * float(k) / 8.0
		var o6 := Vector3(cos(a6), 0, sin(a6))
		var t6 := Vector3(-sin(a6), 0, cos(a6))
		kit.box(ashlar, c + o6 * 5.4 + Vector3(0, ylc + 3.8, 0), Vector3(1.6, 7.6, 1.6), Basis(o6, Vector3.UP, t6))
		for s in [-1.0, 1.0]:
			kit.add_instance("col_lantern", c + o6 * 6.3 + t6 * (float(s) * 0.85) + Vector3(0, ylc, 0), Basis(Vector3.UP, -a6), trav,
				func(k2: ArchKit, mm: Material) -> void:
					k2.corinthian_column(mm, Vector3.ZERO, 7.6, 0.34),
					func(k3: ArchKit, mm: Material) -> void:
						k3.column_proxy(mm, Vector3.ZERO, 7.6, 0.34))
		var am2 := a6 + PI / 8.0
		var om2 := Vector3(cos(am2), 0, sin(am2))
		kit.window(trav, dark, c + om2 * 4.6 + Vector3(0, ylc + 1.2, 0), om2, Vector3.UP.cross(om2), 1.4, 4.6, "none", true, 0.2)
	kit.lathe(trav, ArchKit._cat([Vector2(7.0, ylc + 7.6), Vector2(7.0, ylc + 8.6), ArchKit.curve(Vector2(7.0, ylc + 8.6), Vector2(7.5, ylc + 9.4), "cyma", 3),
		Vector2(7.5, ylc + 9.6), Vector2(5.4, ylc + 9.6), Vector2(5.4, ylc + 11.2), Vector2(5.8, ylc + 11.5), Vector2(5.0, ylc + 11.6)]), c, 32)
	kit.lathe(lead, ArchKit._cat([Vector2(5.0, ylc + 11.6), ArchKit.curve(Vector2(5.0, ylc + 11.6), Vector2(1.4, ylc + 14.6), "ovolo", 6),
		ArchKit.curve(Vector2(1.4, ylc + 14.6), Vector2(0.7, ylc + 16.4), "cavetto", 4), Vector2(0.7, ylc + 17.0)]), c, 32)
	var yb := ylc + 17.1
	var ball := func(u: float, v: float) -> Vector3:
		var a7 := u * TAU
		var e := (v - 0.5) * PI
		return c + Vector3(cos(a7) * cos(e) * 1.25, yb + 1.25 + sin(e) * 1.25, sin(a7) * cos(e) * 1.25)
	var ball_in := func(_u: float, _v: float) -> Vector3:
		return c + Vector3(0, yb + 1.25, 0)
	kit.surface(gilt, ball, 20, 12, ball_in)
	kit.box(gilt, c + Vector3(0, yb + 2.5 + 1.66, 0), Vector3(0.35, 3.33, 0.35))
	kit.box(gilt, c + Vector3(0, yb + 2.5 + 2.4, 0), Vector3(2.4, 0.35, 0.35), Basis(Vector3.UP, PI * 0.5))
	print("[SAINT-PIERRE 1626] sommet de la croix à %.1f m" % (yb + 2.5 + 3.33))
	_ev("Coupole de Michel-Ange, della Porta et Fontana (achevée en 1590)", c + Vector3(0, 90, 0), Vector3(62, 90, 62), "documented",
		["vat_dome", "wondermondo", "cesi_dome", "benjie_dims"],
		"Diamètre extérieur 58,90 m, intérieur 41,47 m ; 133,30 m du sol de la rue au sommet de la croix ; tambour à colonnes jumelées ; calotte surhaussée à nervures ; lanternon d'environ 19 m, boule de 2,50 m, croix de 3,33 m. Profil exact, lucarnes et décor de l'attique : approximatifs.")


func _minor_domes() -> void:
	for sz in [-1.0, 1.0]:
		var c := P(CORNER, 0, CORNER * float(sz))
		var y0 := H_ATTIC_TOP
		kit.lathe(trav, ArchKit._cat([Vector2(9.0, y0), Vector2(9.0, y0 + 2.0), Vector2(7.6, y0 + 2.2), Vector2(7.6, y0 + 2.4)]), c, 32)
		kit.lathe(ashlar, PackedVector2Array([Vector2(7.2, y0 + 2.4), Vector2(7.2, y0 + 12.0)]), c, 32)
		var ring: Array = []
		for k in range(8):
			var a := TAU * float(k) / 8.0
			var o := Vector3(cos(a), 0, sin(a))
			var t := Vector3(-sin(a), 0, cos(a))
			for s in [-1.0, 1.0]:
				kit.add_instance("col_minor", c + o * 7.9 + t * (float(s) * 1.0) + Vector3(0, y0 + 2.4, 0), Basis(Vector3.UP, -a), trav,
					func(k2: ArchKit, mm: Material) -> void:
						k2.corinthian_column(mm, Vector3.ZERO, 8.0, 0.36),
					func(k3: ArchKit, mm: Material) -> void:
						k3.column_proxy(mm, Vector3.ZERO, 8.0, 0.36))
			var am := a + PI / 8.0
			var om := Vector3(cos(am), 0, sin(am))
			kit.window(trav, dark, c + om * 7.2 + Vector3(0, y0 + 4.2, 0), om, Vector3.UP.cross(om), 1.6, 3.8, "tri" if k % 2 == 0 else "seg", false, 0.25)
		for k in range(33):
			var a2 := TAU * float(k) / 32.0
			ring.append(c + Vector3(cos(a2), 0, sin(a2)) * 7.3 + Vector3(0, y0 + 10.4, 0))
		ring.pop_back()
		kit.sweep_wall(trav, ArchKit.entablature_profile(1.8, 0.4), ring, true, c + Vector3(0, y0 + 10.4, 0), true)
		var yd := y0 + 12.2
		var shell := func(u: float, v: float) -> Vector3:
			var ph := v * 1.25
			var rr := -1.5 + 9.0 * cos(ph)
			return c + Vector3(cos(u * TAU) * rr, yd + 9.0 * sin(ph), sin(u * TAU) * rr)
		var sin_ := func(_u: float, v: float) -> Vector3:
			return c + Vector3(0, yd + 8.0 * v - 3.0, 0)
		kit.surface(lead, shell, 48, 10, sin_)
		for k in range(8):
			var a3 := TAU * float(k) / 8.0
			var pts: Array = []
			var outs: Array = []
			var ups: Array = []
			for j in range(11):
				var v := float(j) / 10.0
				var p: Vector3 = shell.call(a3 / TAU, v)
				var o3 := (p - (c + Vector3(0, yd - 2.0, 0))).normalized()
				pts.append(p)
				outs.append(o3)
				ups.append(Vector3(-sin(a3), 0, cos(a3)))
			kit.sweep(trav, PackedVector2Array([Vector2(0, -0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3), Vector2(0, 0.3)]), pts, outs, ups, false, true, true)
		var top: Vector3 = shell.call(0.0, 1.0)
		var yl := top.y
		kit.lathe(trav, ArchKit._cat([Vector2(2.3, yl - 0.4), Vector2(2.3, yl + 3.4), Vector2(2.6, yl + 3.6), Vector2(2.6, yl + 4.0),
			ArchKit.curve(Vector2(2.0, yl + 4.0), Vector2(0.4, yl + 6.0), "ovolo", 4), Vector2(0.25, yl + 7.2)]), c, 20)
		kit.box(gilt, c + Vector3(0, yl + 7.8, 0), Vector3(0.18, 1.4, 0.18))
		kit.box(gilt, c + Vector3(0, yl + 8.0, 0), Vector3(0.9, 0.16, 0.16))
	_ev("Coupoles mineures (chapelles Grégorienne et Clémentine)", P(CORNER, 58, 0), Vector3(20, 30, 92), "inferred", ["wondermondo"],
		"Deux petites coupoles visibles de la place, de part et d'autre de la grande (fin du XVIe siècle). Position et dimensions approximatives.")


## Occulteur vertical (culling) le long d'un mur extérieur : cache l'intérieur vu du dehors, et la ville vue du dedans.
func _occluder(a: Vector3, b: Vector3, h0: float, h1: float) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := d.length()
	if length < 3.0:
		return
	d /= length
	var po := PolygonOccluder3D.new()
	po.polygon = PackedVector2Array([Vector2(-length * 0.5, h0), Vector2(length * 0.5, h0), Vector2(length * 0.5, h1), Vector2(-length * 0.5, h1)])
	var occ := OccluderInstance3D.new()
	occ.occluder = po
	occ.transform = Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5))
	w.add_child(occ)


# ================================================================ toits sur les voûtes intérieures

## Les voûtes intérieures (berceaux sous clef à 46 m environ) dépassent la terrasse de l'attique (44,5 m) : toits de plomb
## à deux pans sur les bras et la travée est, demi-cônes sur les absides (comme sur les vues aériennes).
func _roofs() -> void:
	var y0 := H_ATTIC_TOP
	var hw := 15.0
	var rise := 6.0
	for dv in [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 0)]:
		var d: Vector2 = dv
		var l := Vector2(-d.y, d.x)
		var u0 := 29.0
		var u1 := 57.05 if d.x < 0.5 else 56.0
		var Q := func(p: Vector2, y: float) -> Vector3:
			return P(p.x, y, p.y)
		for s in [-1.0, 1.0]:
			var ls := l * float(s)
			var nrm := Vector3(ls.x * rise, hw, ls.y * rise).normalized()
			kit.quad_f(lead, Q.call(d * u0 + ls * hw, y0), Q.call(d * u1 + ls * hw, y0), Q.call(d * u1, y0 + rise), Q.call(d * u0, y0 + rise), nrm)
		kit.tri(lead, Q.call(d * u0 + l * hw, y0), Q.call(d * u0 - l * hw, y0), Q.call(d * u0, y0 + rise), -Vector3(d.x, 0, d.y), -Vector3(d.x, 0, d.y), -Vector3(d.x, 0, d.y))
		if d.x > 0.5:
			continue
		var apex: Vector3 = Q.call(d * u1, y0 + rise)
		for i in range(12):
			var a0 := -PI * 0.5 + PI * float(i) / 12.0
			var a1 := -PI * 0.5 + PI * float(i + 1) / 12.0
			var e0 := d * cos(a0) + l * sin(a0)
			var e1 := d * cos(a1) + l * sin(a1)
			var em := (e0 + e1).normalized()
			var nn := Vector3(em.x * rise, hw, em.y * rise).normalized()
			kit.tri(lead, apex, Q.call(d * u1 + e0 * hw, y0), Q.call(d * u1 + e1 * hw, y0), nn, nn, nn)

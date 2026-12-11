class_name HouseParts
extends RefCounted
## Fenêtres et portes détaillées des maisons du Borgo, construites avec ArchKit puis instanciées.
## Mêmes conventions que les modèles simples de WorldBuilder : origine au centre de la vitre (fenêtre) ou au pied du
## seuil (porte), sur le plan du mur ; le modèle regarde +Z. Les palettes de volets sont celles de WIN_STYLES.

static var _mats: Dictionary = {}


static func _m(col: Color, rough: float = 0.8) -> StandardMaterial3D:
	var key := col.to_html() + str(rough)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


## Volet ouvert, plaqué contre le mur : cadre, persiennes, pentures.
static func _shutter(k: ArchKit, wood: Material, rail: Material, cx: float, cy: float, w: float, h: float) -> void:
	cx += 0.06 * signf(cx)
	k.box(wood, Vector3(cx, cy, 0.03), Vector3(w, h, 0.05))
	for sx in [-1.0, 1.0]:
		k.box(wood, Vector3(cx + float(sx) * (w * 0.5 - 0.03), cy, 0.065), Vector3(0.06, h, 0.025))
	for ey in [-1.0, 1.0]:
		k.box(wood, Vector3(cx, cy + float(ey) * (h * 0.5 - 0.03), 0.065), Vector3(w, 0.06, 0.025))
	var n := int(h / 0.11)
	for i in range(n):
		var y := cy - h * 0.5 + 0.08 + float(i) * (h - 0.16) / float(n - 1)
		k.box(wood, Vector3(cx, y, 0.06), Vector3(w - 0.08, 0.035, 0.02), Basis(Vector3.RIGHT, 0.5))
	for ry in [-0.32, 0.32]:
		k.box(rail, Vector3(cx, cy + ry * h, 0.08), Vector3(w * 0.9, 0.04, 0.012))


## Profondeur des tableaux : l'encadrement de pierre ressort de D, la vitre reste au nu du mur.
const D := 0.13


## Tableaux (faces intérieures de la baie) le long du contour de l'ouverture, de z = 0 à z = D.
static func _reveal(k: ArchKit, m: Material, outline: Array) -> void:
	var n := outline.size()
	var cen := Vector3.ZERO
	for p in outline:
		cen += p
	cen /= float(n)
	for i in range(n - 1):
		var a: Vector3 = outline[i]
		var b: Vector3 = outline[i + 1]
		var mid := (a + b) * 0.5
		var nn := Vector3(cen.x - mid.x, cen.y - mid.y, 0).normalized()
		# le matériau de pierre est décalé de +D dans le kit : on construit donc de −D à 0
		k.quad_f(m, a - Vector3(0, 0, D), b - Vector3(0, 0, D), b, a, nn)


static func _rect_outline(hw: float, y0: float, y1: float) -> Array:
	return [Vector3(-hw, y0, 0), Vector3(-hw, y1, 0), Vector3(hw, y1, 0), Vector3(hw, y0, 0), Vector3(-hw, y0, 0)]


static func _arch_outline(hw: float, y0: float, yc: float, cx: float = 0.0) -> Array:
	var out: Array = [Vector3(cx + hw, y0, 0), Vector3(cx - hw, y0, 0), Vector3(cx - hw, yc, 0)]
	for i in range(1, 10):
		var t := PI - PI * float(i) / 10.0
		out.append(Vector3(cx + cos(t) * hw, yc + sin(t) * hw, 0))
	out.append(Vector3(cx + hw, yc, 0))
	out.append(Vector3(cx + hw, y0, 0))
	return out


static func window(style: Dictionary, shape: String, trav: Material, glass: Material) -> ArrayMesh:
	var k := ArchKit.new()
	var reveal: Material = trav
	k.mat_offset[trav] = Vector3(0, 0, D)
	match shape:
		"arch":
			_reveal(k, reveal, _arch_outline(0.45, -0.72, 0.45))
		"small":
			_reveal(k, reveal, _rect_outline(0.3, -0.4, 0.4))
		"biforate":
			_reveal(k, reveal, _rect_outline(0.78, -0.62, 0.62))
		"ped_tri", "ped_seg":
			_reveal(k, reveal, _rect_outline(0.5, -0.8, 0.8))
		_:
			_reveal(k, reveal, _rect_outline(0.45, -0.75, 0.75))
	var wood := _m(Color(style.get("shutter", "5b3b22")), 0.85)
	var rail := _m(Color(style.get("rail", "402a18")), 0.6)
	var bar := _m(Color("3a3029"), 0.6)
	var shutters: bool = style.get("shutters", true)
	var out := Vector3.BACK
	var fp := ArchKit.frame_profile(0.14, 0.07)
	match shape:
		"arch":
			var path: Array = [Vector3(-0.45, -0.72, 0)]
			for i in range(11):
				var t := PI - PI * float(i) / 10.0
				path.append(Vector3(cos(t) * 0.45, 0.45 + sin(t) * 0.45, 0))
			path.append(Vector3(0.45, -0.72, 0))
			k.sweep_frame(trav, fp, path, out, Vector3(0, 0.2, 0), false, true)
			k.box(trav, Vector3(0, 0.98, 0.06), Vector3(0.2, 0.26, 0.12))                     # clef
			_glass_arch(k, glass, 0.45, -0.72, 0.45)
			k.box(bar, Vector3(0, -0.1, 0.03), Vector3(0.035, 1.6, 0.03))
			k.box(bar, Vector3(0, 0.2, 0.03), Vector3(0.9, 0.035, 0.03))
			if shutters:
				for sx in [-1.0, 1.0]:
					_shutter(k, wood, rail, float(sx) * 0.82, -0.05, 0.46, 1.36)
			_sill(k, trav, -0.78, 1.25)
		"small":
			var path2 := [Vector3(-0.3, -0.4, 0), Vector3(-0.3, 0.4, 0), Vector3(0.3, 0.4, 0), Vector3(0.3, -0.4, 0)]
			k.sweep_frame(trav, ArchKit.frame_profile(0.1, 0.05), path2, out, Vector3.ZERO)
			k.quad_f(glass, Vector3(-0.3, -0.4, 0.015), Vector3(0.3, -0.4, 0.015), Vector3(0.3, 0.4, 0.015), Vector3(-0.3, 0.4, 0.015), out)
			for bx in [-0.15, 0.0, 0.15]:
				k.box(bar, Vector3(bx, 0, 0.05), Vector3(0.025, 0.8, 0.025))              # grille
			k.box(bar, Vector3(0, 0.1, 0.05), Vector3(0.6, 0.025, 0.025))
			_sill(k, trav, -0.45, 0.8)
		"biforate":
			k.sweep_frame(trav, fp, [Vector3(-0.78, -0.62, 0), Vector3(-0.78, 0.62, 0), Vector3(0.78, 0.62, 0), Vector3(0.78, -0.62, 0)], out, Vector3.ZERO)
			for cx in [-0.39, 0.39]:
				var arc: Array = [Vector3(cx - 0.3, -0.62, 0.01)]
				for i in range(9):
					var t2 := PI - PI * float(i) / 8.0
					arc.append(Vector3(cx + cos(t2) * 0.3, 0.2 + sin(t2) * 0.3, 0.01))
				arc.append(Vector3(cx + 0.3, -0.62, 0.01))
				k.sweep_frame(trav, ArchKit.frame_profile(0.06, 0.04), arc, out, Vector3(cx, 0.0, 0), false, true)
				_glass_arch(k, glass, 0.3, -0.62, 0.2, cx)
			k.box(trav, Vector3(0, 0.27, 0.08), Vector3(0.26, 0.6, 0.02))                    # tympan entre les arcs
			k.lathe(trav, ArchKit._cat([Vector2(0.07, 0.0), Vector2(0.06, 0.78), Vector2(0.1, 0.84), Vector2(0.1, 0.9), Vector2(0.0, 0.9)]),
				Vector3(0, -0.62, 0.05), 10)                                                    # colonnette et chapiteau
			_sill(k, trav, -0.68, 1.85)
		"ped_tri", "ped_seg":
			k.sweep_frame(trav, ArchKit.frame_profile(0.16, 0.08), [Vector3(-0.5, -0.8, 0), Vector3(-0.5, 0.8, 0), Vector3(0.5, 0.8, 0), Vector3(0.5, -0.8, 0)], out, Vector3.ZERO)
			k.quad_f(glass, Vector3(-0.5, -0.8, 0.015), Vector3(0.5, -0.8, 0.015), Vector3(0.5, 0.8, 0.015), Vector3(-0.5, 0.8, 0.015), out)
			k.box(bar, Vector3(0, 0, 0.03), Vector3(0.035, 1.6, 0.03))
			k.box(bar, Vector3(0, 0.25, 0.03), Vector3(1.0, 0.035, 0.03))
			k.box(trav, Vector3(0, 1.08, 0.04), Vector3(1.32, 0.22, 0.08))                      # frise
			for sx2 in [-1.0, 1.0]:
				k.box(trav, Vector3(float(sx2) * 0.72, 0.98, 0.1), Vector3(0.12, 0.42, 0.16))  # consoles
			var a := Vector3(-0.82, 1.2, 0)
			var b := Vector3(0.82, 1.2, 0)
			if shape == "ped_tri":
				k.pediment_tri(trav, a, b, 0.36, out, 0.13, 0.13)
			else:
				k.pediment_seg(trav, a, b, 0.28, out, 0.13, 0.13)
			if shutters:
				for sx3 in [-1.0, 1.0]:
					_shutter(k, wood, rail, float(sx3) * 0.86, 0.0, 0.5, 1.6)
			_sill(k, trav, -0.86, 1.45)
		_:
			k.sweep_frame(trav, fp, [Vector3(-0.45, -0.75, 0), Vector3(-0.45, 0.75, 0), Vector3(0.45, 0.75, 0), Vector3(0.45, -0.75, 0)], out, Vector3.ZERO)
			k.quad_f(glass, Vector3(-0.45, -0.75, 0.015), Vector3(0.45, -0.75, 0.015), Vector3(0.45, 0.75, 0.015), Vector3(-0.45, 0.75, 0.015), out)
			k.box(bar, Vector3(0, 0, 0.03), Vector3(0.035, 1.5, 0.03))
			k.box(bar, Vector3(0, 0.2, 0.03), Vector3(0.9, 0.035, 0.03))
			k.box(trav, Vector3(0, 0.98, 0.03), Vector3(1.18, 0.16, 0.06))                       # frise
			k.sweep_wall(trav, ArchKit.cornice_profile(0.14, 0.12), [Vector3(-0.68, 1.06, 0), Vector3(0.68, 1.06, 0)], false, Vector3(0, 1.0, -1.0))
			if shutters:
				for sx4 in [-1.0, 1.0]:
					_shutter(k, wood, rail, float(sx4) * 0.82, 0.0, 0.48, 1.52)
			_sill(k, trav, -0.8, 1.3)
	return k.commit_mesh()


static func _glass_arch(k: ArchKit, glass: Material, r: float, y0: float, yc: float, cx: float = 0.0) -> void:
	k.quad_f(glass, Vector3(cx - r, y0, 0.015), Vector3(cx + r, y0, 0.015), Vector3(cx + r, yc, 0.015), Vector3(cx - r, yc, 0.015), Vector3.BACK)
	for i in range(10):
		var t0 := PI - PI * float(i) / 10.0
		var t1 := PI - PI * float(i + 1) / 10.0
		k.tri(glass, Vector3(cx, yc, 0.015), Vector3(cx + cos(t0) * r, yc + sin(t0) * r, 0.015), Vector3(cx + cos(t1) * r, yc + sin(t1) * r, 0.015),
			Vector3.BACK, Vector3.BACK, Vector3.BACK)


## Appui mouluré sur deux consoles.
static func _sill(k: ArchKit, trav: Material, y: float, w: float) -> void:
	k.sweep_wall(trav, ArchKit._cat([Vector2(0.0, -0.1), Vector2(0.05, -0.08), Vector2(0.09, -0.02), Vector2(0.11, 0.0), Vector2(0.11, 0.06), Vector2(0.0, 0.06)]),
		[Vector3(-w * 0.5, y, 0), Vector3(w * 0.5, y, 0)], false, Vector3(0, y, -1))
	for sx in [-1.0, 1.0]:
		k.box(trav, Vector3(float(sx) * (w * 0.5 - 0.12), y - 0.2, 0.05), Vector3(0.1, 0.26, 0.1))


## Porte : chambranle mouluré, frise et corniche, vantaux à panneaux cloutés, heurtoir, seuil.
static func door(style: Dictionary, trav: Material, palazzo: bool = false) -> ArrayMesh:
	var k := ArchKit.new()
	var wood := _m(Color(style.get("wood", "3b2615")), 0.8)
	var iron := _m(Color(style.get("iron", "22170d")), 0.5)
	var bronze := _m(Color("8a6a30"), 0.4)
	var out := Vector3.BACK
	var w := 1.3 if not palazzo else 1.9
	var h := 2.55 if not palazzo else 3.6
	if palazzo:
		# portail à bossages : claveaux rayonnants autour d'un arc
		var r := w * 0.5
		var yc := h - r
		for sx in [-1.0, 1.0]:
			for i in range(5):
				var ly := float(i) * (yc / 5.0) + yc / 10.0
				k.box(trav, Vector3(float(sx) * (r + 0.28), ly, 0.09), Vector3(0.52 + (0.12 if i % 2 == 0 else 0.0), yc / 5.0 - 0.05, 0.18))
		for i in range(9):
			var t := PI - PI * (float(i) + 0.5) / 9.0
			var cdir := Vector3(cos(t), sin(t), 0)
			var len := 0.55 if i == 4 else 0.45
			k.box(trav, Vector3(0, yc, 0.09) + cdir * (r + len * 0.5), Vector3(0.26, len, 0.18), Basis(Vector3(cdir.y, -cdir.x, 0), cdir, Vector3.BACK))
		k.quad_f(wood, Vector3(-r, 0, 0.02), Vector3(r, 0, 0.02), Vector3(r, yc, 0.02), Vector3(-r, yc, 0.02), out)
		for i2 in range(10):
			var t0 := PI - PI * float(i2) / 10.0
			var t1 := PI - PI * float(i2 + 1) / 10.0
			k.tri(wood, Vector3(0, yc, 0.02), Vector3(cos(t0) * r, yc + sin(t0) * r, 0.02), Vector3(cos(t1) * r, yc + sin(t1) * r, 0.02), out, out, out)
	else:
		k.sweep_frame(trav, ArchKit.frame_profile(0.2, 0.09), [Vector3(-w * 0.5, 0, 0), Vector3(-w * 0.5, h, 0), Vector3(w * 0.5, h, 0), Vector3(w * 0.5, 0, 0)], out, Vector3(0, h * 0.5, 0))
		k.box(trav, Vector3(0, h + 0.34, 0.04), Vector3(w + 0.5, 0.26, 0.08))
		k.sweep_wall(trav, ArchKit.cornice_profile(0.2, 0.16), [Vector3(-w * 0.5 - 0.35, h + 0.47, 0), Vector3(w * 0.5 + 0.35, h + 0.47, 0)], false, Vector3(0, h, -1))
		k.quad_f(wood, Vector3(-w * 0.5, 0, 0.02), Vector3(w * 0.5, 0, 0.02), Vector3(w * 0.5, h, 0.02), Vector3(-w * 0.5, h, 0.02), out)
	# vantaux : panneaux, clous, ferrures
	var hh := h if not palazzo else h - w * 0.5
	for sx in [-1.0, 1.0]:
		var cx := float(sx) * w * 0.25
		for py in [0.28, 0.62]:
			k.box(wood, Vector3(cx, hh * py, 0.05), Vector3(w * 0.36, hh * 0.26, 0.04))
			k.box(wood, Vector3(cx, hh * py, 0.075), Vector3(w * 0.28, hh * 0.2, 0.02))
		for i in range(4):
			k.box(iron, Vector3(cx + (float(i) - 1.5) * w * 0.09, hh * 0.45, 0.065), Vector3(0.04, 0.04, 0.03))
	k.box(iron, Vector3(0, hh * 0.5, 0.05), Vector3(0.04, hh, 0.04))
	k.lathe(bronze, ArchKit._cat([Vector2(0.06, 0.0), ArchKit.curve(Vector2(0.06, 0.0), Vector2(0.06, 0.12), "torus", 4)]), Vector3(w * 0.18, hh * 0.52, 0.09), 8)
	k.box(trav, Vector3(0, 0.07, 0.17), Vector3(w + 0.5, 0.14, 0.34))
	return k.commit_mesh()

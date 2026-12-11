class_name StPeters1626Furniture
extends RefCounted
## Mobilier, tombeaux et statues de l'intérieur de Saint-Pierre au 18 novembre 1626 (rien d'architectural : l'architecture
## est dans st_peters_1626_interior.gd).
##
## Documenté (sources du paquet) :
##  - le saint Pierre de bronze (attribué à Arnolfo di Cambio), placé par Paul V devant le pilier dit aujourd'hui de
##    saint Longin, côté nef (le socle d'albâtre de Marchionni date de 1757) ;
##  - le tombeau de Paul III (Guglielmo della Porta) dans la niche basse du pilier sud-est, jusqu'à son transfert par le
##    Bernin en 1628 ; il a encore ses quatre vertus (Abondance et Paix sont retirées lors de ce transfert) ;
##  - le tombeau de bronze d'Innocent VIII (Pollaiuolo), remonté en 1621 au deuxième pilier du bas-côté sud, côté intérieur,
##    figures interverties (le pape assis en bas, le gisant en haut) ;
##  - la chapelle du Chœur : autel consacré le 22 juillet 1626, deux orgues de Cerricola (1626), et la Pietà de
##    Michel-Ange, posée au-dessus de son autel en 1626 ;
##  - les saints Pierre et Paul de bronze d'Ambrogio Buonvicino dans la Confession de Maderno ;
##  - le sarcophage de Probus, cuve baptismale de la basilique jusqu'en 1694.
## Déduit ou typologique : confessionnaux des pénitenciers jésuites (pénitenciers de la basilique depuis 1569, de plusieurs
## langues), bénitiers, garnitures d'autel (blanc : fête de la Dédicace de la basilique, le 18 novembre), lampe du
## Saint-Sacrement, agenouilloirs, bancs, troncs.

var it: StPeters1626Interior
var k: ArchKit
var dark_wood: StandardMaterial3D
var oak: StandardMaterial3D
var linen: StandardMaterial3D
var damask: StandardMaterial3D
var violet: StandardMaterial3D
var silver: StandardMaterial3D
var africano: StandardMaterial3D
var carrara: StandardMaterial3D
var bronze_st: StandardMaterial3D
var water: StandardMaterial3D
var candle: StandardMaterial3D
var statues: Dictionary = {}        # nom -> [Transform3D, ...] et matériau


func build(interior: StPeters1626Interior) -> void:
	it = interior
	k = it._kit()
	_materials()
	_altar_dressing()
	_confessionals()
	_bronze_peter()
	_paul3()
	_innocent8()
	_choir_chapel()
	_confession_bronzes()
	_font()
	_sacrament_chapel()
	_entrance_fittings()
	for name in statues:
		var e: Array = statues[name]
		Statues.add(it.root, String(name).split("@")[0], e[1], e[0], 45.0)


# ================================================================ outils

func _materials() -> void:
	dark_wood = it.w._mat(Color("553621"), 0.6)
	oak = it.w._mat(Color("7a5532"), 0.68)
	linen = it.w._mat(Color("ece8dc"), 0.9)
	damask = it.w._mat(Color("e7dcc0"), 0.55)
	damask.metallic_specular = 0.6
	violet = it.w._mat(Color("4a2a4e"), 0.95)
	silver = it.w._mat(Color("c9c9c4"), 0.3)
	silver.metallic = 0.85
	africano = it.w._mat(Color("3a3430"), 0.35)
	carrara = it.w._mat(Color("efebe2"), 0.38)
	bronze_st = it.w._mat(Color("4a3a26"), 0.42)
	bronze_st.metallic = 0.7
	water = it.w._mat(Color(0.25, 0.32, 0.3), 0.05)
	water.metallic_specular = 0.9
	candle = it.w._mat(Color("f2ecd8"), 0.6)


func _statue(mesh_name: String, foot: Vector3, facing: Vector3, scale: float, mat: Material, tag: String = "") -> void:
	var key := mesh_name + "@" + tag + str(mat.get_instance_id())
	if not statues.has(key):
		statues[key] = [mat, []]
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis.looking_at(-f, Vector3.UP).scaled(Vector3.ONE * scale)
	(statues[key][1] as Array).append(Transform3D(b, foot))


## Repère d'un meuble adossé : `c` au sol contre le mur, `out` vers la salle.
func _frame(out: Vector3) -> Basis:
	var o := Vector3(out.x, 0, out.z).normalized()
	return Basis(Vector3.UP.cross(o), Vector3.UP, o)


## Point local (a le long du mur, y, o vers la salle) d'un meuble.
func _P(c: Vector3, bs: Basis, a: float, y: float, o: float) -> Vector3:
	return c + bs.x * a + Vector3.UP * y + bs.z * o


func _B(mat: Material, c: Vector3, bs: Basis, a: float, y: float, o: float, sa: float, sy: float, so: float) -> void:
	k.box(mat, _P(c, bs, a, y, o), Vector3(sa, sy, so), bs)


func _col(c: Vector3, bs: Basis, a: float, y: float, o: float, sa: float, sy: float, so: float) -> void:
	it._col_obb(_P(c, bs, a, y, o), Vector3(sa, sy, so), bs)


func _candlestick(pos: Vector3, h: float) -> void:
	var key := "chandelier_%.2f" % h
	k.add_instance(key, pos, Basis(), it.gilt, func(kk: ArchKit, m: Material) -> void:
		var s := h / 0.9
		var prof := PackedVector2Array()
		for p in [Vector2(0.11, 0), Vector2(0.11, 0.04), Vector2(0.035, 0.12), Vector2(0.05, 0.3), Vector2(0.03, 0.55),
				Vector2(0.065, 0.62), Vector2(0.025, 0.66), Vector2(0.06, 0.7), Vector2(0.0, 0.71)]:
			prof.append((p as Vector2) * s)
		kk.lathe(m, ArchKit._cat(prof), Vector3.ZERO, 10))
	k.add_instance("cierge_%.2f" % h, pos + Vector3(0, h * 0.79, 0), Basis(), candle, func(kk: ArchKit, m: Material) -> void:
		kk.lathe(m, PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.022, h * 0.5), Vector2(0.0, h * 0.5)]), Vector3.ZERO, 8))


func _crucifix(pos: Vector3, bs: Basis, h: float) -> void:
	k.box(it.gilt, pos + Vector3(0, 0.04, 0), Vector3(0.22, 0.08, 0.22), bs)
	k.box(it.gilt, pos + Vector3(0, h * 0.5, 0), Vector3(0.04, h, 0.04), bs)
	k.box(it.gilt, pos + Vector3(0, h * 0.75, 0), Vector3(h * 0.42, 0.04, 0.04), bs)
	k.box(it.gilt, pos + Vector3(0, h * 0.6, 0) + bs.z * 0.03, Vector3(0.05, h * 0.35, 0.03), bs)


func _bench(c: Vector3, bs: Basis, length: float) -> void:
	_B(oak, c, bs, 0, 0.45, 0, length, 0.06, 0.38)
	for e in [-1.0, 1.0]:
		_B(oak, c, bs, float(e) * (length * 0.5 - 0.15), 0.21, 0, 0.06, 0.42, 0.34)
	_B(oak, c, bs, 0, 0.12, 0, length - 0.3, 0.05, 0.04)
	_col(c, bs, 0, 0.25, 0, length, 0.5, 0.38)


# ================================================================ garnitures d'autel

## Nappe blanche, devant d'autel de damas blanc et or (la fête de la Dédicace se célèbre en blanc), croix et chandeliers.
func _altar_dressing() -> void:
	for a in it.altars:
		var cen: Vector3 = a["cen"]
		var out: Vector3 = a["out"]
		var wd: float = a["width"]
		var dp: float = a["depth"]
		var top: float = a["top"]
		var foot: float = a.get("foot", 0.2)
		var bs := _frame(out)
		var y0 := cen.y
		k.box(linen, Vector3(cen.x, y0 + top + 0.012, cen.z), Vector3(wd + 0.08, 0.024, dp + 0.04), bs)
		k.box(linen, Vector3(cen.x, y0 + top - 0.12, cen.z) + bs.z * (dp * 0.5 + 0.03), Vector3(wd + 0.08, 0.24, 0.015), bs)
		var fh := top - foot - 0.12
		var fc := Vector3(cen.x, y0 + foot + fh * 0.5 - 0.02, cen.z) + bs.z * (dp * 0.5 + 0.035)
		k.box(damask, fc, Vector3(wd - 0.06, fh, 0.02), bs)
		for e in [-1.0, 1.0]:
			k.box(it.gilt, fc + bs.x * (float(e) * (wd * 0.5 - 0.09)) + bs.z * 0.012, Vector3(0.07, fh, 0.012), bs)
		k.box(it.gilt, fc + Vector3(0, -fh * 0.5 + 0.04, 0) + bs.z * 0.012, Vector3(wd - 0.06, 0.07, 0.012), bs)
		k.box(it.gilt, fc + bs.z * 0.014, Vector3(0.5, 0.5, 0.012), bs.rotated(bs.z, PI * 0.25))
		if a.get("bare", false):
			continue
		var back := Vector3(cen.x, y0 + top + 0.024, cen.z) - bs.z * (dp * 0.5 - 0.18)
		_crucifix(back, bs, 0.75)
		var n := 6 if wd > 3.0 else 4
		for i in range(n):
			var f := (float(i) + 0.5) / float(n) - 0.5
			var x := f * (wd - 0.5)
			if absf(x) < 0.2:
				continue
			_candlestick(back + bs.x * x, 0.55 + 0.12 * (0.5 - absf(f)))
	it._ev("Garnitures des autels", it.V(60, 1, 0), Vector3(2, 2, 2), "typology", ["spb_choir", "lavin_nave"],
		"Nappes, devants d'autel de damas blanc et or (le 18 novembre est la fête de la Dédicace des basiliques Saint-Pierre et Saint-Paul : couleur blanche), croix et chandeliers selon l'usage romain. Dessins génériques, non documentés pour chaque autel.")


# ================================================================ confessionnaux des pénitenciers

const LANGS := ["ITALICA", "HISPANICA", "GALLICA", "GERMANICA", "POLONICA", "FLANDRICA", "ANGLICA", "HVNGARICA",
	"ILLYRICA", "GRAECA", "LVSITANA", "BOHEMICA", "ITALICA"]


func _confessionals() -> void:
	var spots: Array = []
	var u := (StPeters1626Interior.A + StPeters1626Interior.PO) * 0.5
	# bras nord, sud et ouest : sur les deux murs, entre les pilastres près de la croisée ; bras est : côté sud
	for dv in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0)]:
		var d: Vector2 = dv
		var l := Vector2(-d.y, d.x)
		for s in [-1.0, 1.0]:
			var p := d * u + l * float(s) * (StPeters1626Interior.HW - 0.6)
			spots.append([it.V2(p, 0.0), Vector3(-l.x * float(s), 0, -l.y * float(s))])
	spots.append([it.V(u, 0.0, StPeters1626Interior.HW - 0.6), Vector3(0, 0, -1)])
	# bas-côtés : contre le mur extérieur, au droit des piliers de la nef
	for x in [49.0, 70.9, 93.5]:
		for s in [-1.0, 1.0]:
			spots.append([it.V(x, 0.0, float(s) * (StPeters1626Interior.AO - 0.02)), Vector3(0, 0, -float(s))])
	for i in range(spots.size()):
		var sp: Array = spots[i]
		_confessional(sp[0], sp[1], String(LANGS[i % LANGS.size()]), i)
	for x in [70.9, 93.5]:
		for s in [-1.0, 1.0]:
			var c := it.V(x - 3.2, 0.0, float(s) * (StPeters1626Interior.AO - 0.35))
			_bench(c, _frame(Vector3(0, 0, -float(s))), 2.2)
	it._ev("Confessionnaux des pénitenciers", it.V(u, 1.5, -40.0), Vector3(3, 3, 3), "inferred", ["jesuits_pen", "cath_curia", "lae_wand"],
		"Pie V confie en 1569 la pénitencerie de Saint-Pierre aux jésuites ; les pénitenciers sont de plusieurs langues et touchent les pénitents de leur baguette. Modèle de confessionnal fermé selon les Instructions de Charles Borromée (1577) ; nombre, places et inscriptions des langues : déduits.")


## Confessionnal à la manière des Instructions de Borromée : loge du confesseur fermée par une porte basse et un rideau,
## deux ailes ouvertes où les pénitents s'agenouillent devant les grilles, couronnement avec la langue du pénitencier.
func _confessional(c: Vector3, out: Vector3, lang: String, idx: int) -> void:
	var bs := _frame(out)
	it.confessionals.append([c, out])
	var W := 2.7
	var D := 1.0
	_B(dark_wood, c, bs, 0, 0.06, D * 0.5, W, 0.12, D)
	_B(dark_wood, c, bs, 0, 1.4, 0.03, W, 2.6, 0.06)
	for e in [-1.0, 1.0]:
		var ef := float(e)
		# cloisons de la loge, percées d'une grille
		_B(dark_wood, c, bs, ef * 0.52, 1.42, D * 0.5, 0.07, 2.6, D)
		_B(it.iron, c, bs, ef * 0.555, 1.2, 0.58, 0.012, 0.42, 0.34)
		_B(it.gilt, c, bs, ef * 0.558, 1.2, 0.58, 0.008, 0.48, 0.4)
		# accoudoir et agenouilloir du pénitent
		_B(dark_wood, c, bs, ef * 0.66, 1.0, 0.58, 0.22, 0.05, 0.42)
		_B(dark_wood, c, bs, ef * 0.82, 0.21, 0.58, 0.36, 0.18, 0.5)
		# aile : flanc extérieur, ciel, corniche
		_B(dark_wood, c, bs, ef * (W * 0.5 - 0.03), 1.1, 0.42, 0.06, 2.0, 0.84)
		_B(dark_wood, c, bs, ef * (W * 0.5 - 0.42), 2.12, 0.42, 0.86, 0.06, 0.84)
		_B(dark_wood, c, bs, ef * (W * 0.5 - 0.42), 2.2, 0.45, 0.92, 0.1, 0.9)
		_B(oak, c, bs, ef * (W * 0.5 - 0.03), 0.65, 0.83, 0.07, 0.9, 0.03)
		# pilastre de façade
		_B(dark_wood, c, bs, ef * 0.52, 1.42, D + 0.02, 0.14, 2.6, 0.05)
	# siège du confesseur, porte basse à panneaux, rideau violet
	_B(oak, c, bs, 0, 0.5, 0.35, 0.95, 0.07, 0.55)
	_B(oak, c, bs, 0, 0.3, 0.62, 0.95, 0.35, 0.04)
	_B(dark_wood, c, bs, 0, 0.62, D - 0.02, 0.96, 0.95, 0.04)
	for r in [0.38, 0.84]:
		_B(oak, c, bs, 0, r, D + 0.005, 0.7, 0.3, 0.02)
	_B(violet, c, bs, -0.12, 1.78, D - 0.04, 0.72, 1.4, 0.02)
	_B(it.gilt, c, bs, 0, 2.5, D - 0.04, 1.0, 0.03, 0.03)
	# ciel, corniche et couronnement de la loge
	_B(dark_wood, c, bs, 0, 2.75, D * 0.5, 1.12, 0.08, D + 0.04)
	_B(dark_wood, c, bs, 0, 2.86, D * 0.5 + 0.03, 1.3, 0.16, D + 0.12)
	_B(dark_wood, c, bs, 0, 3.12, D - 0.02, 1.0, 0.36, 0.1)
	_B(it.gilt, c, bs, 0, 3.12, D + 0.04, 0.92, 0.26, 0.02)
	k.pediment_seg(dark_wood, _P(c, bs, -0.62, 3.3, D + 0.03), _P(c, bs, 0.62, 3.3, D + 0.03), 0.28, bs.z, 0.12, 0.1)
	var lbl := Label3D.new()
	lbl.text = "PRO LINGVA\n" + lang
	lbl.font_size = 64
	lbl.pixel_size = 0.0019
	lbl.modulate = Color(0.16, 0.08, 0.03)
	lbl.font_size = 72
	lbl.outline_size = 0
	lbl.shaded = true
	lbl.double_sided = false
	lbl.line_spacing = -8.0
	lbl.transform = Transform3D(bs, _P(c, bs, 0, 3.12, D + 0.06))
	it.root.add_child(lbl)
	# baguette du pénitencier, appuyée contre la loge
	if idx % 2 == 0:
		var foot := _P(c, bs, 0.66, 0.12, D + 0.12)
		var tip := _P(c, bs, 0.6, 2.2, D + 0.02)
		var mid := (foot + tip) * 0.5
		var dir := (tip - foot).normalized()
		var xb := dir.cross(bs.z).normalized()
		k.box(oak, mid, Vector3(0.025, (tip - foot).length(), 0.025), Basis(xb, dir, xb.cross(dir)))
	_col(c, bs, 0, 1.4, D * 0.5, W, 2.8, D)


# ================================================================ saint Pierre de bronze

func _bronze_peter() -> void:
	var u := (StPeters1626Interior.A + StPeters1626Interior.PO) * 0.5
	var c := it.V(u, 0.0, -StPeters1626Interior.HW + 0.6)
	var bs := _frame(Vector3(0, 0, 1))
	var ph := 1.3
	_B(it.marble, c, bs, 0, ph * 0.5, 0.7, 1.55, ph, 1.4)
	_B(it.marble, c, bs, 0, 0.08, 0.7, 1.75, 0.16, 1.6)
	_B(it.marble, c, bs, 0, ph - 0.06, 0.7, 1.7, 0.12, 1.55)
	# chaire de marbre
	var s := 1.05
	_B(it.marble, c, bs, 0, ph + 0.27 * s, 0.62, 0.92 * s, 0.54 * s, 0.7 * s)
	_B(it.marble, c, bs, 0, ph + 0.95 * s, 0.24, 0.92 * s, 1.4 * s, 0.12)
	for e in [-1.0, 1.0]:
		_B(it.marble, c, bs, float(e) * 0.47 * s, ph + 0.68 * s, 0.55, 0.1, 0.32, 0.72 * s)
	k.pediment_seg(it.marble, _P(c, bs, -0.5 * s, ph + 1.65 * s, 0.25), _P(c, bs, 0.5 * s, ph + 1.65 * s, 0.25), 0.3, bs.z, 0.1, 0.08)
	_statue("peter_bronze", _P(c, bs, 0, ph, 0.62), Vector3(0, 0, 1), s, bronze_st)
	_col(c, bs, 0, 1.0, 0.7, 1.75, 2.0, 1.6)
	it._ev("Saint Pierre de bronze (Arnolfo di Cambio ?)", _P(c, bs, 0, 2.0, 0.7), Vector3(1.8, 3.4, 1.6), "documented", ["mbt_peter", "spb_peter"],
		"Statue assise, bénissant, les clés en main ; transférée par Paul V de l'oratoire de Saint-Martin au pilier dit aujourd'hui de saint Longin, côté nef. Le socle d'albâtre (1757) n'existe pas encore : socle de marbre déduit. Figure sculptée librement, non copiée.")


# ================================================================ tombeau de Paul III (pilier sud-est)

func _paul3() -> void:
	var a2 := Vector2(StPeters1626Interior.A, StPeters1626Interior.HW)
	var b2 := Vector2(StPeters1626Interior.HW, StPeters1626Interior.A)
	var mid := (a2 + b2) * 0.5
	var n := Vector3(-1, 0, -1).normalized()
	var c := it.V2(mid, 0.0) + n * 0.6
	var bs := _frame(n)
	# soubassement de marbre africain, ressauts latéraux, gradin, piédestal du pape
	_B(africano, c, bs, 0, 0.7, 1.3, 4.2, 1.4, 2.6)
	_B(it.marble, c, bs, 0, 1.44, 1.3, 4.35, 0.08, 2.7)
	for e in [-1.0, 1.0]:
		_B(africano, c, bs, float(e) * 2.6, 0.45, 1.3, 1.0, 0.9, 2.4)
		_B(it.marble, c, bs, float(e) * 2.6, 0.92, 1.3, 1.08, 0.06, 2.5)
	_B(africano, c, bs, 0, 1.95, 1.05, 2.4, 1.0, 1.9)
	_B(it.marble, c, bs, 0, 3.4, 1.0, 1.7, 1.9, 1.5)
	_B(africano, c, bs, 0, 3.4, 1.76, 1.3, 1.5, 0.04)
	_B(it.marble, c, bs, 0, 4.4, 1.0, 1.9, 0.12, 1.7)
	_B(giallo_mask(), c, bs, 0, 1.95, 2.01, 0.55, 0.55, 0.05)
	var lbl := Label3D.new()
	lbl.text = "PAVLO III FARNESIO\nPONT OPT MAX"
	lbl.font_size = 64
	lbl.pixel_size = 0.0028
	lbl.modulate = Color(0.86, 0.72, 0.36)
	lbl.shaded = true
	lbl.double_sided = false
	lbl.transform = Transform3D(bs, _P(c, bs, 0, 3.45, 1.79))
	it.root.add_child(lbl)
	# le pape de bronze, plus grand que nature
	_statue("pope_paul3", _P(c, bs, 0, 4.46, 0.95), n, 1.45, it.bronze)
	# la Justice et la Prudence couchées sur le devant, têtes vers le milieu ; l'Abondance et la Paix sur les côtés
	var vs := 0.92
	_statue("virtue", _P(c, bs, -1.05, 1.48, 2.15), n, vs, carrara)
	_statue("virtue_m", _P(c, bs, 1.05, 1.48, 2.15), n, vs, carrara)
	_statue("virtue", _P(c, bs, -2.65, 0.95, 1.2), -bs.x, vs * 0.95, carrara)
	_statue("virtue_m", _P(c, bs, 2.65, 0.95, 1.2), bs.x, vs * 0.95, carrara)
	_col(c, bs, 0, 2.3, 1.3, 6.2, 4.6, 2.6)
	it._ev("Tombeau de Paul III (Guglielmo della Porta)", _P(c, bs, 0, 3.0, 1.3), Vector3(6.2, 6.5, 2.6), "documented", ["lavin_crossing", "spb_paul3"],
		"Jusqu'au Bernin, le tombeau occupe la niche basse du pilier sud-est ; il est transféré dans l'abside en 1628. Pape de bronze assis, vertus de marbre ; l'Abondance et la Paix, perdues lors des transferts, y sont encore. Disposition des quatre vertus, proportions et figures : déduites et stylisées.")


func giallo_mask() -> Material:
	return it.giallo


# ================================================================ tombeau d'Innocent VIII (bas-côté sud)

func _innocent8() -> void:
	var pr: Array = StPeters1626Interior.PIERS[1]
	var x := (float(pr[0]) + float(pr[1])) * 0.5
	var c := it.V(x, 0.0, StPeters1626Interior.NP)
	var bs := _frame(Vector3(0, 0, 1))
	_B(it.marble, c, bs, 0, 0.7, 0.5, 3.4, 1.4, 1.0)
	_B(it.marble, c, bs, 0, 1.44, 0.52, 3.5, 0.08, 1.04)
	# registre inférieur : niche du pape assis, panneaux des quatre vertus cardinales
	_B(bronze_st, c, bs, 0, 2.75, 0.06, 3.2, 2.6, 0.12)
	_B(it.bronze, c, bs, 0, 2.75, 0.13, 1.6, 2.5, 0.02)
	for e in [-1.0, 1.0]:
		var ef := float(e)
		_B(it.bronze, c, bs, ef * 0.85, 2.75, 0.2, 0.12, 2.6, 0.16)
		_B(it.bronze, c, bs, ef * 1.55, 2.75, 0.2, 0.12, 2.6, 0.16)
		for yy in [2.1, 3.4]:
			_B(it.bronze, c, bs, ef * 1.2, yy, 0.15, 0.56, 1.05, 0.06)
			_B(bronze_st, c, bs, ef * 1.2, yy, 0.19, 0.4, 0.85, 0.03)
			_statue("apostle_book", _P(c, bs, ef * 1.2, yy - 0.42, 0.2), Vector3(0, 0, 1), 0.38, it.bronze, "relief")
	_B(it.bronze, c, bs, 0, 1.65, 0.45, 1.3, 0.3, 0.6)
	_statue("pope_innocent", _P(c, bs, 0, 1.8, 0.4), Vector3(0, 0, 1), 0.95, it.bronze)
	# entablement, sarcophage et gisant
	_B(it.bronze, c, bs, 0, 4.2, 0.28, 3.4, 0.3, 0.56)
	_B(bronze_st, c, bs, 0, 4.7, 0.3, 2.5, 0.7, 0.6)
	_B(it.bronze, c, bs, 0, 5.08, 0.3, 2.6, 0.06, 0.66)
	_statue("pope_gisant", _P(c, bs, -0.84, 5.1, 0.3), Vector3(0, 0, 1), 0.86, it.bronze)
	# lunette des vertus théologales
	var cen := _P(c, bs, 0, 5.6, 0.08)
	var pts := PackedVector3Array()
	for i in range(17):
		var t := PI * float(i) / 16.0
		pts.append(cen + bs.x * (cos(t) * 1.55) + Vector3.UP * (sin(t) * 1.4))
	k.poly(bronze_st, pts, bs.z)
	var fr: Array = []
	for p in pts:
		fr.append(p)
	k.sweep_frame(it.bronze, ArchKit.frame_profile(0.14, 0.1), fr, bs.z, cen, false, true)
	for e in [-0.75, 0.0, 0.75]:
		_statue("apostle_book", cen + bs.x * float(e) + Vector3(0, 0.05 + (0.25 if e == 0.0 else 0.0), 0.0) + bs.z * 0.05, Vector3(0, 0, 1), 0.42, it.bronze, "relief")
	_col(c, bs, 0, 1.6, 0.55, 3.5, 3.2, 1.1)
	it._ev("Tombeau d'Innocent VIII (Antonio et Piero del Pollaiuolo)", _P(c, bs, 0, 3.5, 0.5), Vector3(3.5, 7, 1.2), "documented", ["spb_innocent", "spb_chrono"],
		"Bronze (1498), remonté en 1621 au deuxième pilier du bas-côté sud, côté intérieur, entre les chapelles du Chœur et de la Présentation ; les deux figures sont alors interverties : le pape assis, bénissant et tenant la pointe de la Sainte Lance, en bas ; le gisant en haut. Vertus en relief : figures stylisées ; proportions déduites.")


# ================================================================ chapelle du Chœur : stalles, orgues, Pietà

func _choir_chapel() -> void:
	var b: float = StPeters1626Interior.BAYS[0]
	var hw: float = StPeters1626Interior.CHAP_HW[0]
	var z0 := StPeters1626Interior.AO + 0.8
	# stalles des chanoines sur deux rangs, le long des deux murs
	for e in [-1.0, 1.0]:
		var ef := float(e)
		var c := it.V(b + ef * hw, 0.0, 0.0)
		var bs := _frame(Vector3(-ef, 0, 0))
		var za := z0 + 0.8
		var zb := 36.9
		var L := zb - za
		var zc := (za + zb) * 0.5
		# l'axe `a` du repère est le long du mur ; on y place les stalles par leur coordonnée z
		var sgn: float = (_P(c, bs, 1.0, 0, 0) - c).z
		var ac := sgn * zc
		_B(oak, c, bs, ac, 0.15, 0.45, L, 0.3, 0.9)
		_B(dark_wood, c, bs, ac, 1.55, 0.03, L, 2.8, 0.06)
		_B(dark_wood, c, bs, ac, 3.05, 0.25, L + 0.1, 0.2, 0.55)
		_B(it.gilt, c, bs, ac, 2.93, 0.5, L + 0.1, 0.04, 0.03)
		var n := int(L / 0.68)
		for i in range(n + 1):
			var z := za + L * float(i) / float(n)
			_B(dark_wood, c, bs, sgn * z, 0.75, 0.42, 0.06, 0.9, 0.7)
			_B(dark_wood, c, bs, sgn * z, 1.9, 0.08, 0.09, 2.0, 0.1)
		for i in range(n):
			var z := za + L * (float(i) + 0.5) / float(n)
			_B(oak, c, bs, sgn * z, 0.72, 0.45, L / float(n) - 0.08, 0.05, 0.5)
			_B(oak, c, bs, sgn * z, 1.75, 0.07, L / float(n) - 0.14, 0.9, 0.02)
		# rang bas et pupitre
		_B(dark_wood, c, bs, ac, 0.25, 1.25, L, 0.5, 0.6)
		_B(oak, c, bs, ac, 0.47, 1.22, L, 0.05, 0.5)
		_B(dark_wood, c, bs, ac, 0.5, 1.75, L, 1.0, 0.08)
		_B(oak, c, bs, ac, 1.02, 1.85, L, 0.04, 0.3)
		it._col_obb(_P(c, bs, ac, 1.4, 1.0), Vector3(L, 2.8, 2.0), bs)
		# tribune et buffet d'orgue (Cerricola, 1626)
		var oc := sgn * (z0 + 3.4)
		_B(oak, c, bs, oc, 4.6, 0.55, 3.4, 0.3, 1.1)
		_B(it.gilt, c, bs, oc, 4.75, 1.11, 3.4, 0.12, 0.04)
		for t in [-1.3, -0.45, 0.45, 1.3]:
			_B(oak, c, bs, oc + float(t), 4.25, 0.25, 0.14, 0.5, 0.5)
		_B(dark_wood, c, bs, oc, 6.7, 0.45, 2.9, 3.9, 0.7)
		_B(dark_wood, c, bs, oc, 8.75, 0.5, 3.1, 0.25, 0.85)
		_B(it.gilt, c, bs, oc, 8.63, 0.93, 3.1, 0.05, 0.03)
		k.pediment_seg(dark_wood, _P(c, bs, oc - 1.5, 8.88, 0.85), _P(c, bs, oc + 1.5, 8.88, 0.85), 0.45, bs.z, 0.15, 0.12)
		for tower in [[-1.0, 0.0], [0.0, 0.35], [1.0, 0.0]]:
			var tc: float = oc + float(tower[0]) * 0.95
			var lift: float = tower[1]
			for j in range(7):
				var pz := tc + (float(j) - 3.0) * 0.12
				var ph := 1.6 + lift + 0.5 * (1.0 - absf(float(j) - 3.0) / 3.0) * (1.0 if tower[0] == 0.0 else 0.3)
				var p0 := _P(c, bs, pz, 5.2, 0.86)
				k.add_instance("tuyau_%.2f" % ph, p0, Basis(), it.gilt, func(kk: ArchKit, m: Material) -> void:
					kk.lathe(m, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, 0.18), Vector2(0.05, 0.3), Vector2(0.05, ph), Vector2(0.0, ph)]), Vector3.ZERO, 8))
	# dossal d'étoffe derrière l'autel, gradin et Pietà
	var ab := it.V(b, 0.0, StPeters1626Interior.CH)
	var bs2 := _frame(Vector3(0, 0, -1))
	_B(it.cloth, ab, bs2, 0, 4.5, 0.05, 3.2, 5.6, 0.02)
	_B(it.gilt, ab, bs2, 0, 7.35, 0.07, 3.3, 0.1, 0.04)
	# piédestal posé sur l'arrière de l'autel, la Pietà au-dessus (largeur réelle du groupe : 1,95 m)
	_B(it.marble, ab, bs2, 0, 1.55, 0.6, 2.2, 0.7, 1.1)
	_B(it.marble, ab, bs2, 0, 1.93, 0.6, 2.3, 0.06, 1.16)
	_B(it.marble, ab, bs2, 0, 1.24, 0.6, 2.3, 0.08, 1.16)
	_statue("pieta", _P(ab, bs2, 0, 1.96, 0.58), Vector3(0, 0, -1), 0.98, carrara)
	for e in [-1.0, 1.0]:
		_candlestick(_P(ab, bs2, float(e) * 1.2, 1.2, 1.38), 0.6)
	it._ev("Chapelle du Chœur", it.V(b, 5, (z0 + StPeters1626Interior.CH) * 0.5), Vector3(2.0 * hw, 10, StPeters1626Interior.CH - z0), "documented", ["spb_choir", "mbt_pieta"],
		"Chapelle des chanoines : autel consacré le 22 juillet 1626 ; deux orgues construits par Cerricola en 1626 ; la Pietà de Michel-Ange y est posée au-dessus de l'autel en 1626 (les sources divergent sur la date exacte). Les stalles sculptées commandées par Urbain VIII sont peut-être postérieures : stalles simples déduites. La grille de Borromini (1627-1628) n'est pas encore là. La chapelle elle-même est simplifiée (elle est plus vaste).")


# ================================================================ Confession : saints Pierre et Paul de Buonvicino

func _confession_bronzes() -> void:
	for e in [-1.0, 1.0]:
		var ef := float(e)
		var p := it.V(2.75, -StPeters1626Interior.CONF_D, ef * 2.3)
		k.box(it.marble, p + Vector3(0, 0.25, 0), Vector3(0.7, 0.5, 0.7))
		_statue("peter" if ef < 0.0 else "paul", p + Vector3(0, 0.5, 0), Vector3(1, 0, 0), 1.45 / 1.95, it.bronze)
		it._col_box(2.4, 3.1, ef * 2.3 - 0.35, ef * 2.3 + 0.35, -StPeters1626Interior.CONF_D, 0.5 - StPeters1626Interior.CONF_D + 1.5)
	it._ev("Saints Pierre et Paul (Ambrogio Buonvicino)", it.V(2.75, 0, 0), Vector3(1, 2.5, 5.5), "documented", ["spb_confessio"],
		"Statues de bronze de la Confession de Maderno (Buonvicino meurt en 1622). Place de part et d'autre de la niche des pallium : déduite ; figures génériques.")


# ================================================================ cuve baptismale (sarcophage de Probus)

func _font() -> void:
	var b: float = StPeters1626Interior.BAYS[2]
	var c := it.V(b, 0.0, 33.6)
	var bs := _frame(Vector3(0, 0, -1))
	_B(it.marble, c, bs, 0, 0.08, 0, 3.0, 0.16, 1.8)
	var L := 2.35
	var D := 1.15
	var H := 1.05
	_B(it.marble, c, bs, 0, 0.16 + 0.1, 0, L, 0.2, D)
	for e in [-1.0, 1.0]:
		_B(it.marble, c, bs, 0, 0.16 + H * 0.5, float(e) * (D * 0.5 - 0.06), L, H, 0.12)
		_B(it.marble, c, bs, float(e) * (L * 0.5 - 0.06), 0.16 + H * 0.5, 0, 0.12, H, D - 0.24)
	_B(water, c, bs, 0, 0.16 + H - 0.18, 0, L - 0.24, 0.02, D - 0.24)
	_B(it.marble, c, bs, 0, 0.16 + H + 0.03, 0, L + 0.06, 0.06, D + 0.06)
	_B(it.marble, c, bs, 0, 0.16 + H + 0.03, 0, L - 0.2, 0.07, D - 0.2)
	# face à colonnettes : cinq niches, le Christ et des apôtres
	var front := D * 0.5 + 0.02
	var figs := ["apostle_staff", "apostle_book", "christ", "apostle_book", "apostle_staff"]
	for i in range(6):
		var a := -L * 0.5 + 0.12 + (L - 0.24) * float(i) / 5.0
		_B(it.marble, c, bs, a, 0.16 + H * 0.5, front, 0.06, H - 0.2, 0.05)
	for i in range(5):
		var a := -L * 0.5 + 0.12 + (L - 0.24) * (float(i) + 0.5) / 5.0
		_statue(String(figs[i]), _P(c, bs, a, 0.28, front - 0.04), bs.z, 0.36 if figs[i] != "christ" else 0.31, it.marble, "font")
	_B(it.marble, c, bs, 0, 0.16 + H - 0.06, front, L, 0.08, 0.06)
	_col(c, bs, 0, 0.6, 0, L, 1.2, D)
	it._ev("Cuve baptismale : sarcophage de Probus", _P(c, bs, 0, 1, 0), Vector3(L, 2, D), "inferred", ["spb_baptistery"],
		"Sarcophage de Sextus Petronius Probus (IVe siècle), cuve baptismale depuis Nicolas V et jusqu'en 1694. Sa place dans la chapelle du Baptistère de la basilique neuve en 1626 : déduite. Face à colonnettes et figures : stylisées.")


# ================================================================ chapelle du Saint-Sacrement : lampe et agenouilloirs

func _sacrament_chapel() -> void:
	var b: float = StPeters1626Interior.BAYS[0]
	var top: float = StPeters1626Interior.CHAP_SPR + StPeters1626Interior.CHAP_HW[0] - 0.05
	var lp := it.V(b, 3.3, -36.2)
	k.lathe(silver, ArchKit._cat([Vector2(0.0, -0.18), Vector2(0.08, -0.16), Vector2(0.2, -0.05), Vector2(0.24, 0.05),
		Vector2(0.18, 0.12), Vector2(0.21, 0.16), Vector2(0.0, 0.17)]), lp, 16)
	for i in range(3):
		var a := TAU * float(i) / 3.0
		var p0 := lp + Vector3(cos(a) * 0.2, 0.14, sin(a) * 0.2)
		var p1 := lp + Vector3(0, 1.1, 0)
		var dir := (p1 - p0).normalized()
		var xb := dir.cross(Vector3.FORWARD).normalized()
		k.box(silver, (p0 + p1) * 0.5, Vector3(0.012, (p1 - p0).length(), 0.012), Basis(xb, dir, xb.cross(dir)))
	k.box(silver, it.V(b, (3.3 + 1.1 + top) * 0.5, -36.2), Vector3(0.015, top - 4.4, 0.015))
	k.box(it.glow, lp + Vector3(0, 0.19, 0), Vector3(0.03, 0.05, 0.03))
	var l := OmniLight3D.new()
	l.position = lp + Vector3(0, 0.3, 0)
	l.light_color = Color("ff9a4a")
	l.omni_range = 5.0
	l.light_cull_mask = 2
	it.root.add_child(l)
	it.light.candle_lights.append([l, 0.35])
	# agenouilloirs devant l'autel
	for z in [-34.6, -33.0]:
		var c := it.V(b, 0.0, z)
		var bs := _frame(Vector3(0, 0, 1))
		_B(oak, c, bs, 0, 0.09, 0.15, 3.6, 0.18, 0.32)
		_B(oak, c, bs, 0, 0.9, -0.25, 3.6, 0.06, 0.24)
		_B(dark_wood, c, bs, 0, 0.5, -0.32, 3.6, 0.75, 0.04)
		for e in [-1.0, 1.0]:
			_B(oak, c, bs, float(e) * 1.75, 0.46, -0.2, 0.08, 0.92, 0.3)
		_col(c, bs, 0, 0.5, -0.05, 3.6, 1.0, 0.7)
	it._ev("Lampe du Saint-Sacrement, agenouilloirs", lp, Vector3(4, 3, 4), "typology", ["spb_tour"],
		"Une lampe brûle devant le Saint-Sacrement selon les rubriques ; agenouilloirs de bois. Formes génériques.")


# ================================================================ bénitiers et troncs à l'entrée

func _entrance_fittings() -> void:
	var spots := [it.V(StPeters1626Interior.XE - 2.6, 0.0, -5.4), it.V(StPeters1626Interior.XE - 2.6, 0.0, 5.4), it.V(StPeters1626Interior.XE - 2.6, 0.0, -20.6), it.V(StPeters1626Interior.XE - 2.6, 0.0, 20.6)]
	for p in spots:
		var pp: Vector3 = p
		k.lathe(it.marble, ArchKit._cat([Vector2(0.3, 0.0), Vector2(0.3, 0.1), Vector2(0.2, 0.16), Vector2(0.14, 0.3), Vector2(0.2, 0.55),
			Vector2(0.12, 0.78), Vector2(0.1, 0.84), Vector2(0.2, 0.88), Vector2(0.48, 0.98), Vector2(0.55, 1.08), Vector2(0.5, 1.1),
			Vector2(0.44, 1.02), Vector2(0.0, 0.98)]), pp, 20)
		k.lathe(water, PackedVector2Array([Vector2(0.45, 1.04), Vector2(0.0, 1.04)]), pp, 20)
		it._col_box(pp.x - it.ax - 0.4, pp.x - it.ax + 0.4, pp.z - it.az - 0.4, pp.z - it.az + 0.4, 0.0, 1.1)
	for s in [-1.0, 1.0]:
		var c := it.V(StPeters1626Interior.XE - 0.05, 0.0, float(s) * 4.3)
		var bs := _frame(Vector3(-1, 0, 0))
		_B(dark_wood, c, bs, 0, 0.55, 0.12, 0.12, 1.1, 0.12)
		_B(oak, c, bs, 0, 1.25, 0.2, 0.45, 0.35, 0.32)
		_B(it.iron, c, bs, 0, 1.25, 0.2, 0.47, 0.04, 0.34)
		_B(it.iron, c, bs, 0, 1.43, 0.24, 0.16, 0.01, 0.03)
		_col(c, bs, 0, 0.7, 0.2, 0.5, 1.4, 0.4)
	it._ev("Bénitiers et troncs", it.V(StPeters1626Interior.XE - 2.6, 1, 0), Vector3(1, 2, 42), "typology", ["vs_interior"],
		"Les grands bénitiers aux putti sont de 1722-1725 : ici, bénitiers de marbre sur balustre et troncs pour les aumônes, de formes génériques.")

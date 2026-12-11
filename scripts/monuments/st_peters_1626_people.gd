class_name StPeters1626People
extends RefCounted
## Les gens dans Saint-Pierre, un jour ordinaire de la fin de 1626 (typologie, pas de personnes documentées) :
##  - fidèles à genoux devant les autels et à la balustrade de la Confession ;
##  - chanoines du Chapitre dans les stalles de la chapelle du Chœur (l'office est chanté au Chœur) ;
##  - prêtres disant des messes basses aux autels latéraux, servis par un clerc à genoux ;
##  - pénitents aux confessionnaux, pénitenciers jésuites debout près d'eux ;
##  - pèlerins et visiteurs qui vont et viennent, dont deux devant le saint Pierre de bronze ;
##  - ouvriers de la Fabbrica di San Pietro (le chantier est actif : baldaquin du Bernin en cours) ;
##  - mendiants assis sous le portique.
## Chaque rôle prend le personnage AssetFurnace du même nom (res://characters/<id>/) s'il existe, sinon un figurant
## construit avec des primitives (voir CastRoster).

## Rôle → identifiant du personnage AssetFurnace qui le jouera quand il existera.
const CAST := {
	"operaio": "carpentiere",
	"fedele_m": "popolano",
	"fedele_f": "popolana",
	"canonico": "canonico",
	"prete": "prete",
	"chierico": "chierico",
	"gesuita": "gesuita",
	"pellegrino": "pellegrino",
	"mendicante": "mendicante",
	"visitatore": "gentiluomo",
}

var it: StPeters1626Interior
var rng := RandomNumberGenerator.new()
var count := 0
var real := 0


func build(interior: StPeters1626Interior) -> void:
	it = interior
	rng.seed = 1626
	_altar_worshippers()
	_confession()
	_canons()
	_low_masses()
	_confessions()
	_walkers()
	_workers()
	_beggars()
	_visitors()
	it._ev("Fidèles, clergé, pèlerins et ouvriers", it.V(70, 1.7, 0), Vector3(4, 3.4, 4), "typology", ["jesuits_pen", "spb_choir", "lavin_nave"],
		"Figurants : %d personnes (dont %d personnages modélisés). Rôles et usages de l'époque (office des chanoines au Chœur, messes basses aux autels, pénitenciers jésuites, pèlerins, ouvriers de la Fabbrica) ; nombre, places et costumes déduits." % [count, real])
	print("[SAINT-PIERRE 1626] %d figurants (%d personnages modélisés)" % [count, real])


# ================================================================ fabrication

## Figurant de rôle `role` en `pos`, tourné vers `facing`. `pose` : "stand", "pray", "kneel", "kneel_pray", "bench",
## "floor" ou "" (marche). Un personnage modélisé n'a que des mouvements debout : il remplace les figurants debout ou
## en marche, et les rôles à genoux ou assis gardent les figurants simples.
func _fig(role: String, pos: Vector3, facing: Vector3, pose: String, route: PackedVector3Array = PackedVector3Array(),
		seat_h: float = 0.47) -> BasilicaFigure:
	var f := BasilicaFigure.new()
	var id: String = CAST.get(role, "")
	var standing := pose == "" or pose == "stand" or pose == "pray"
	var model: Node3D
	if id != "" and standing and CastRoster.scene(id) != "":
		model = CastRoster.avatar(id)
		real += 1
	else:
		var cm := CharacterModel.new()
		cm.seat_height = seat_h
		_dress(cm, role)
		if pose != "":
			cm.set_pose(pose)
		model = cm
	var shape := "stand"
	if pose.begins_with("kneel"):
		shape = "kneel"
	elif pose == "floor":
		shape = "floor"
	elif pose == "bench":
		shape = ""
	f.setup(model, facing, shape)
	f.position = pos
	f.route = route
	f.speed = rng.randf_range(0.9, 1.25)
	f.name = "%s_%d" % [role, count]
	it.root.add_child(f)
	count += 1
	return f


func _pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


func _skin() -> Color:
	return _pick([Color("e6c29c"), Color("dcae84"), Color("d4a77c"), Color("c99a72"), Color("e0b48a"), Color("b8865e")])


## Costumes des figurants simples (couleurs d'étoffes courantes : laines teintes, noir à l'espagnole des gens aisés).
func _dress(m: CharacterModel, role: String) -> void:
	var skin := _skin()
	match role:
		"fedele_m", "operaio":
			var t: Color = _pick([Color("5b4630"), Color("3f4a3a"), Color("6a5a40"), Color("4a3a32"), Color("2f3a4a")])
			m.build(t, _pick([Color("3a2e24"), Color("4a3a2a"), Color("2a2a2e")]), Color("2a2420"), skin, false, _pick(["none", "none", "cap"]))
		"fedele_f":
			var d: Color = _pick([Color("3a2a2a"), Color("5a3a2a"), Color("2e3442"), Color("4a4030"), Color("6b2a24"), Color("1e1e22")])
			m.build(d, d, d, skin, false, "none")
			m.add_robe(d)
			m.add_garment("veil", _pick([Color("e8e2d4"), Color("1c1a1c"), Color("d8d0c0")]))
		"canonico":
			m.build(Color("1c1a1e"), Color("1c1a1e"), Color("1c1a1e"), skin, false, "none")
			m.add_robe(Color("1c1a1e"))
			m.add_garment("cotta", Color("efebe2"))
			m.add_garment("mozzetta", Color("2a2026"))
			m.add_garment("biretta", Color("141216"))
		"prete":
			m.build(Color("ece8dc"), Color("ece8dc"), Color("ece8dc"), skin, false, "none")
			m.add_robe(Color("ece8dc"))
			m.add_garment("chasuble", Color("e9dfc4"), Color("c9a227"))
		"chierico":
			m.build(Color("8a1e22"), Color("8a1e22"), Color("8a1e22"), skin, false, "none")
			m.add_robe(Color("8a1e22"))
			m.add_garment("cotta", Color("efebe2"))
		"gesuita":
			m.build(Color("18171a"), Color("18171a"), Color("18171a"), skin, false, "none")
			m.add_robe(Color("18171a"))
			m.add_garment("biretta", Color("101012"))
		"pellegrino":
			var c: Color = _pick([Color("6a5238"), Color("5a4a3a"), Color("4e4436")])
			m.build(c, Color("4a4038"), c, skin, false, "none")
			m.add_garment("pellegrina", c.darkened(0.15), Color("e8e0cc"))
			m.add_garment("pilgrim_hat", Color("3a3026"))
			m.add_garment("staff", Color("6a4a2a"))
		"mendicante":
			var r: Color = _pick([Color("6a6050"), Color("5a5244"), Color("706452")])
			m.build(r, Color("4a4236"), r, skin.darkened(0.08), false, _pick(["hood", "none"]))
		"visitatore":
			if rng.randf() < 0.5:
				m.build(Color("1b1b20"), Color("1b1b20"), Color("111114"), skin, false, "cap")
				m.add_garment("cotta", Color("1b1b20"))
			else:
				m.build(_pick([Color("2f5f4a"), Color("2e4a7a"), Color("7a5a2a"), Color("8c1c2b")]), Color("2a2620"), Color("1b1b22"), skin, false, "cap")
		_:
			m.build(Color("5b4630"), Color("3a2e24"), Color("2a2420"), skin, false, "none")


# ================================================================ placements

## Un à trois fidèles à genoux devant la plupart des autels (pas au maître-autel ni au Chœur).
func _altar_worshippers() -> void:
	for a in it.altars:
		if a.get("bare", false):
			continue
		var n := rng.randi_range(0, 3)
		var cen: Vector3 = a["cen"]
		var out: Vector3 = (a["out"] as Vector3).normalized()
		var side := Vector3.UP.cross(out)
		var o := float(a["depth"]) * 0.5 + 1.35
		for i in range(n):
			var p := Vector3(cen.x, it.V(0, 0, 0).y, cen.z) + out * (o + float(i / 2) * 1.0) + side * (rng.randf_range(-1.1, 1.1))
			_fig("fedele_f" if rng.randf() < 0.55 else "fedele_m", p, -out, "kneel_pray")


## Fidèles à genoux à la balustrade de la Confession, face au tombeau de l'apôtre.
func _confession() -> void:
	for z in [-1.7, -0.55, 0.6, 1.75]:
		_fig("fedele_f" if rng.randf() < 0.5 else "fedele_m", it.V(14.5, 0, z + rng.randf_range(-0.15, 0.15)), Vector3.LEFT, "kneel_pray")
	for s in [-1.0, 1.0]:
		_fig("pellegrino", it.V(6.2, 0, s * 6.4), Vector3(0, 0, -s), "kneel_pray")


## Chanoines assis dans les stalles hautes de la chapelle du Chœur, de part et d'autre.
func _canons() -> void:
	var b: float = StPeters1626Interior.BAYS[0]
	var hw: float = StPeters1626Interior.CHAP_HW[0]
	for e in [-1.0, 1.0]:
		for z in [31.3, 32.7, 34.1, 35.5]:
			if rng.randf() < 0.15:
				continue
			_fig("canonico", it.V(b + e * (hw - 0.45), 0, z), Vector3(-e, 0, 0), "bench", PackedVector3Array(), 0.75)


## Trois messes basses : le prêtre à l'autel (sur le marchepied), le clerc à genoux en retrait.
func _low_masses() -> void:
	var cands: Array = []
	for a in it.altars:
		if not a.get("bare", false) and float(a["depth"]) <= 1.05:
			cands.append(a)
	for k in range(mini(3, cands.size())):
		var a: Dictionary = cands[(k * 5 + 2) % cands.size()]
		var cen: Vector3 = a["cen"]
		var out: Vector3 = (a["out"] as Vector3).normalized()
		var side := Vector3.UP.cross(out)
		var base := Vector3(cen.x, it.V(0, 0, 0).y, cen.z)
		_fig("prete", base + out * 0.75 + Vector3(0, 0.2, 0), -out, "pray")
		_fig("chierico", base + out * 1.95 + side * 0.75, -out, "kneel_pray")


## Pénitents à genoux aux grilles de quatre confessionnaux ; deux pénitenciers jésuites debout devant le leur.
func _confessions() -> void:
	var cf: Array = it.confessionals
	for k in range(cf.size()):
		var c: Vector3 = cf[k][0]
		var bs := Basis(Vector3.UP.cross(cf[k][1]).normalized(), Vector3.UP, (cf[k][1] as Vector3).normalized())
		if k % 3 == 0:
			var sgn := -1.0 if k % 2 == 0 else 1.0
			var p := c + bs.x * (0.86 * sgn) + bs.z * 0.6 + Vector3(0, 0.3, 0)
			_fig("fedele_f" if k % 2 == 0 else "fedele_m", p, -bs.x * sgn, "kneel")
		elif k % 4 == 1:
			_fig("gesuita", c + bs.z * 1.55, bs.z, "stand")


## Pèlerins et visiteurs qui parcourent la nef, les bas-côtés, la croisée et le portique.
func _walkers() -> void:
	var V := func(x: float, z: float) -> Vector3:
		return it.V(x, 0, z)
	var routes := [
		[V.call(112, 3), V.call(80, 2.5), V.call(48, 3), V.call(30, 5), V.call(30, -4), V.call(56, -3), V.call(96, -3)],
		[V.call(100, -6), V.call(36, -6.5), V.call(26, 0), V.call(36, 6.5), V.call(100, 6)],
		[V.call(112, -24), V.call(80, -23.5), V.call(48, -24), V.call(80, -24.5)],
		[V.call(110, 24), V.call(76, 23.6), V.call(48, 24), V.call(76, 24.4)],
		[V.call(16, -8), V.call(16, 8), V.call(8, 14), V.call(-8, 14), V.call(-16, 8), V.call(-16, -8), V.call(-8, -14), V.call(8, -14)],
		[V.call(10, 18), V.call(0, 30), V.call(0, 52), V.call(-4, 30)],
		[V.call(127, -30), V.call(127, 30)],
	]
	var roles := ["pellegrino", "visitatore", "fedele_f", "pellegrino", "visitatore", "fedele_m", "mendicante"]
	for i in range(routes.size()):
		var r := PackedVector3Array(routes[i])
		_fig(roles[i], r[0], Vector3.LEFT, "", r)
	# deuxième passant sur les routes les plus longues
	for i in [0, 4]:
		var r2 := PackedVector3Array(routes[i])
		r2.reverse()
		_fig("pellegrino" if i == 4 else "fedele_f", r2[0], Vector3.LEFT, "", r2)


## Ouvriers de la Fabbrica di San Pietro : l'un traverse la croisée vers le transept nord, deux attendent près des
## piliers, un dernier remonte le bas-côté sud.
func _workers() -> void:
	var V := func(x: float, z: float) -> Vector3:
		return it.V(x, 0, z)
	_fig("operaio", V.call(12, -15), Vector3.LEFT, "", PackedVector3Array([V.call(12, -15), V.call(6, -40), V.call(-6, -40), V.call(-8, -16)]))
	_fig("operaio", V.call(17.5, -6.5), Vector3(-1, 0, 0.3), "stand")
	_fig("operaio", V.call(-17.0, 7.5), Vector3(1, 0, -0.4), "stand")
	_fig("operaio", V.call(50, 24), Vector3.RIGHT, "", PackedVector3Array([V.call(50, 24.6), V.call(106, 24.6)]))


## Mendiants assis au pied des piles, sous le portique, entre les entrées.
func _beggars() -> void:
	for z in [-13.2, 13.2, 24.2]:
		_fig("mendicante", it.V(StPeters1626Interior.XQ - 0.9, 0, z), Vector3.LEFT, "floor")


## Visiteurs debout : devant le saint Pierre de bronze (deux pèlerins), sous la coupole, à l'entrée de la nef.
func _visitors() -> void:
	_fig("pellegrino", it.V(25.4, 0, -7.6), Vector3(0, 0, -1), "stand")
	_fig("fedele_f", it.V(26.6, 0, -7.4), Vector3(-0.2, 0, -1), "pray")
	_fig("visitatore", it.V(18.5, 0, 9.0), Vector3(-1, 0, -0.3), "stand")
	_fig("visitatore", it.V(19.2, 0, 10.0), Vector3(-1, 0, -0.6), "stand")
	_fig("fedele_m", it.V(108.0, 0, 9.5), Vector3.LEFT, "stand")

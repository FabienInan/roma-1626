class_name StPeters1626Interior
extends RefCounted
## Intérieur de la basilique Saint-Pierre au jour de sa consécration par Urbain VIII (18 novembre 1626).
##
## Plan et cotes (voir les sources du paquet : spb_measures, spb_tour, cec_dims, benjie_dims) :
##  - longueur intérieure 186,30 m (de la porte au fond de l'abside), transept 137,85 m, nef et bas-côtés 58 m ;
##  - nef de Maderno : 25,7 m de large (23 m près de la croisée), voûte à 45,5 m sous clef, pilastres de 24,80 m,
##    grandes arcades de 13 × 23 m, bas-côtés de 10,18 m ;
##  - croisée : arcs de 23,70 × 44,80 m, coupole de 41,5 à 42,6 m de diamètre intérieur, 117,57 m du sol à la petite
##    voûte du lanternon ;
##  - portique de Maderno (1608-1612) : 71 × 13 × 20 m ; cinq portes, celle du milieu de Filarete (1619).
## État de 1626 : pas de baldaquin du Bernin (colonnes dévoilées le 29 juin 1627) mais le dais provisoire de Paul V porté
## par quatre anges ; autel de Clément VIII (1594) et Confession de Maderno ; voûtes blanches (stucs dorés en 1780) ; ni
## pavement ni décor des piliers d'Innocent X (années 1640) ; ni Chaire (1666) ni statues des fondateurs dans les niches ;
## reliques de Paul V sur les deux piliers vers l'abside ; tableaux (et non mosaïques) aux autels ; Porte Sainte murée
## depuis la fin du jubilé de 1625.
## Repère : x vers l'est (façade), z vers le sud, origine au maître-autel ; hauteurs mesurées depuis le sol (FY).

const FY := 1.5            # sol de la basilique et du portique (palier de la façade)
# --- plan (mètres, depuis le centre de la croisée)
const A := 21.3            # plans des arcs de la croisée = rayon intérieur de la coupole (41,5-42,6 m)
const HW := 11.85          # demi-ouverture des arcs de la croisée (23,70 m) = demi-largeur des bras de Michel-Ange
const TW := 3.0            # épaisseur des murs des bras au droit des passages
const PO := 30.5           # faces extérieures des quatre piliers de la croisée
const CO := 45.0           # limite des chapelles d'angle ; début de la nef de Maderno
const CC := 37.75          # axe des chapelles d'angle
const APC := 57.05         # centre des absides (transept de 137,85 m)
const HWN := 12.85         # demi-largeur de la nef de Maderno (25,7 m)
const NP := 18.8           # face des piliers de la nef côté bas-côtés
const AO := 29.0           # mur extérieur des bas-côtés (nef et bas-côtés : 58 m)
const AC := 23.9           # axe des bas-côtés
const CH := 39.5           # fond des chapelles latérales
const XE := 117.4          # revers de la façade intérieure (186,30 m depuis le fond de l'abside)
const XP := 120.9          # mur du portique côté basilique
const XQ := 133.9          # mur de façade côté portique (portique de 13 m)
const PZ := 35.5           # demi-longueur du portique (71 m)
const PX := 127.4          # axe du portique
# --- élévations (au-dessus du sol)
const PED := 1.9
const PIL_TOP := 24.8      # sommet des pilastres de la nef (24,80 m)
const ENT_H := 4.6
const SPR := 32.95         # naissance des voûtes et des arcs (arcs de la croisée : 44,80 m sous clef)
const ARC_SPR := 16.5      # naissance des grandes arcades (13 × 23 m)
const ARC_R := 6.5
const SPRP := 22.0         # naissance des voûtes des passages et des chapelles d'angle
const PR := 7.25           # rayon de ces voûtes
const AISLE_R := 5.1       # demi-largeur des bas-côtés (10,18 m)
const PORT_SPR := 13.5     # naissance du berceau du portique (20 m sous clef)
const PORT_R := 6.5
const CHAP_SPR := 11.0
const CONF_D := 1.45       # profondeur de la Confession (réduite : le sol du jeu est à 0)
const DRUM_TOP := 66.5
const WIN_V0 := 53.5       # fenêtres du tambour (les mêmes que dehors, percées de part en part)
const WIN_V1 := 60.1
const DOME_SPR := 74.5
const DOME_R := 34.3       # rayon de la courbe surhaussée de la calotte intérieure
const LANT_R := 4.0
const R_DRUM_OUT := 26.0   # nu extérieur du tambour (st_peters_1626.gd)

const ARCADES := [[30.5, 43.5], [53.1, 66.1], [75.7, 88.7], [98.3, 111.3]]
const PIERS := [[45.0, 53.1], [66.1, 75.7], [88.7, 98.3], [111.3, 117.4]]
const BAYS := [59.6, 82.2, 104.8]
const CHAP_HW := [4.9, 4.5, 4.5]
const WL := 5.6            # demi-largeur des lunettes de la nef
# portes du revers de la façade : [z, largeur, hauteur]. Filarete au milieu ; Porte Sainte au nord (z < 0).
const DOORS := [[0.0, 3.6, 7.4], [-8.4, 3.2, 6.6], [8.4, 3.2, 6.6], [-23.9, 3.2, 6.6], [23.9, 3.2, 6.6]]
# baies de la façade (portique) : [z, largeur, hauteur, dans l'avant-corps]
const FACADE_OPEN := [[0.0, 5.6, 11.0, true], [-9.3, 4.0, 8.6, true], [9.3, 4.0, 8.6, true], [-19.0, 4.0, 8.6, false], [19.0, 4.0, 8.6, false]]
const QUADS := [[1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0]]

var sp: StPeters1626
var w: WorldBuilder
var ax := 0.0
var az := 0.0
var root: Node3D
var body: StaticBody3D
var light: BasilicaLight
var kits: Array[ArchKit] = []
var k: ArchKit
var kg: ArchKit
var floor_tris := PackedVector3Array()

var trav_in: ShaderMaterial
var trav_dk: ShaderMaterial
var stucco: StandardMaterial3D
var rib_mat: StandardMaterial3D
var gilt: Material
var bronze: Material
var bronze_dk: StandardMaterial3D
var marble: Material
var pave: ShaderMaterial
var mosaic_dome: ShaderMaterial
var mosaic_lant: ShaderMaterial
var gold_band: StandardMaterial3D
var glow: StandardMaterial3D
var glass: StandardMaterial3D
var porph: StandardMaterial3D
var verde: StandardMaterial3D
var giallo: StandardMaterial3D
var cloth: StandardMaterial3D
var wood: StandardMaterial3D
var iron: StandardMaterial3D
var canvases: Array = []
var confessionals: Array = []   # [pied au sol contre le mur, direction vers la salle]
var altars: Array = []      # autels (pour les garnitures) : {cen, out, width, depth, top, foot, bare}


func build(ext: StPeters1626) -> void:
	sp = ext
	w = ext.w
	ax = ext.ax
	az = ext.az
	root = Node3D.new()
	root.name = "SaintPierreInterieur"
	w.add_child(root)
	body = StaticBody3D.new()
	root.add_child(body)
	light = BasilicaLight.new()
	root.add_child(light)
	_materials()
	var t0 := Time.get_ticks_msec()
	kg = ArchKit.new(root)
	# croisée, bras, absides, chapelles d'angle, autel
	k = _kit()
	_crossing_low()
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_arm(d, d.x < 0.5)
	for q in QUADS:
		_quadrant(float(q[0]), float(q[1]))
	_altar()
	# pendentifs, tambour, coupole, lanternon
	k = _kit()
	_dome()
	# nef, bas-côtés, chapelles, revers de la façade
	k = _kit()
	_nave()
	_aisles()
	_entrance()
	# portique
	k = _kit()
	_portico()
	_doors()
	# mobilier, tombeaux et statues (st_peters_1626_furniture.gd)
	StPeters1626Furniture.new().build(self)
	# fidèles, clergé, pèlerins, ouvriers (st_peters_1626_people.gd)
	StPeters1626People.new().build(self)
	_floor_collision()
	_lights_and_probes()
	_zones_and_sources()
	var tris := 0
	for kk in kits:
		kk.flush(true)
		tris += kk.tris
	kg.flush(false)
	_set_layers(root)
	print("[SAINT-PIERRE 1626] intérieur : %d triangles environ, %d ms" % [tris, Time.get_ticks_msec() - t0])


# ================================================================ outils

func _kit() -> ArchKit:
	var kk := ArchKit.new(root)
	kits.append(kk)
	return kk


func V(dx: float, rel: float, dz: float) -> Vector3:
	return Vector3(ax + dx, FY + rel, az + dz)


func V2(p: Vector2, rel: float) -> Vector3:
	return Vector3(ax + p.x, FY + rel, az + p.y)


func _materials() -> void:
	trav_in = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.95, 0.91, 0.82), "weathering": 0.0, "pit_amount": 0.3, "roughness_base": 0.7})
	trav_dk = w._sh("res://shaders/travertine.gdshader", {"tint": Color(0.62, 0.58, 0.51), "weathering": 0.0, "pit_amount": 0.3, "roughness_base": 0.8})
	stucco = w._mat(Color("ece5d6"), 0.95)
	stucco.metallic_specular = 0.2
	rib_mat = w._mat(Color("e6dbbd"), 0.8)
	rib_mat.metallic_specular = 0.25
	gilt = w.mats["gold"]
	bronze = w.mats["bronze"]
	bronze_dk = w._mat(Color("4f3a1c"), 0.45)
	bronze_dk.metallic = 0.6
	marble = w.mats["marble"]
	pave = w._sh("res://shaders/pavement.gdshader", {"center": V(0, 0, 0), "crossing": A})
	mosaic_dome = w._sh("res://shaders/mosaic.gdshader", {"center": V(0, DOME_SPR, 0), "mode": 0,
		"h0": FY + DOME_SPR, "h1": FY + DOME_SPR + DOME_R * sin(_phi_top())})
	mosaic_lant = w._sh("res://shaders/mosaic.gdshader", {"center": V(0, 110.0, 0), "mode": 2, "radius": LANT_R})
	gold_band = w._mat(Color("c7a04a"), 0.5)
	gold_band.metallic = 0.4
	glow = w._mat(Color("dcdccf"), 0.4)
	glow.emission_enabled = true
	glow.emission = Color("fff1dc")
	glow.emission_energy_multiplier = 2.0
	light.glow_mats.append([glow, 2.2])
	glass = w._mat(Color(0.86, 0.9, 0.84, 0.16), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	porph = w._mat(Color("6b2626"), 0.3)
	verde = w._mat(Color("2c4a3c"), 0.3)
	giallo = w._mat(Color("c7a35a"), 0.35)
	cloth = w._mat(Color("8a1f22"), 0.9)
	wood = w._mat(Color("4d3420"), 0.8)
	iron = w._mat(Color("2a2622"), 0.55)
	iron.metallic = 0.5
	for c in ["3d2a1d", "2f2a2a", "3a3322"]:
		canvases.append(w._mat(Color(c), 0.75))


func _phi_top() -> float:
	return acos((LANT_R - (A - DOME_R)) / DOME_R)


func _ev(name: String, center: Vector3, size: Vector3, level: String, sources: Array, note: String) -> void:
	w.add_evidence(name, level, sources, center, size, note, "monument")


## Projection plane d'un mur : origine o2 (plan, au sol), direction t2 ; u le long du mur, v vers le haut.
func _lmap(o2: Vector2, t2: Vector2) -> Callable:
	return func(u: float, v: float) -> Vector3:
		return V(o2.x + t2.x * u, v, o2.y + t2.y * u)


func _cn(n: Vector3) -> Callable:
	return func(_u: float, _v: float) -> Vector3:
		return n


func _flat(h: float) -> Callable:
	return func(_u: float) -> float:
		return h


## Sommet en plein cintre (tympan sous une voûte) : base + demi-cercle de rayon r centré en uc.
func _semi(uc: float, r: float, base: float) -> Callable:
	return func(u: float) -> float:
		return base + sqrt(maxf(r * r - (u - uc) * (u - uc), 0.0))


func _hole(u0: float, u1: float, v0: float, v1: float, arch: bool) -> Dictionary:
	return {"u0": u0, "u1": u1, "v0": v0, "v1": v1, "arch": arch}


## Pilastre corinthien cannelé (instancié) : pied `pos` sur le nu du mur, `out` vers la salle.
func _pil(pos: Vector3, out: Vector3, wd: float, h: float, p: float) -> void:
	var key := "pil_%.2f_%.2f_%.2f" % [wd, h, p]
	k.add_instance(key, pos, Basis(Vector3.UP.cross(out), Vector3.UP, out), trav_in,
		func(kk: ArchKit, m: Material) -> void:
			kk.corinthian_pilaster(m, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, wd, h, p))


## Moulure balayée le long d'un tracé de murs intérieurs : pour chaque segment, `ref(milieu)` donne un point de la salle
## (la moulure saille vers lui). Coins en onglet.
func _sweep_in(mat: Material, profile: PackedVector2Array, path: Array, ref: Callable, closed: bool = false, smooth: bool = false) -> void:
	var n := path.size()
	var segs := n if closed else n - 1
	var seg_out: Array = []
	for i in range(segs):
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % n]
		var dd := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var o := Vector3(dd.z, 0, -dd.x)
		var mid := (a + b) * 0.5
		var r: Vector3 = ref.call(mid)
		if o.dot(Vector3(r.x - mid.x, 0, r.z - mid.z)) < 0.0:
			o = -o
		seg_out.append(o)
	var outs: Array = []
	var ups: Array = []
	for i in range(n):
		var o0: Vector3
		var o1: Vector3
		if closed:
			o0 = seg_out[(i - 1 + segs) % segs]
			o1 = seg_out[i % segs]
		else:
			o0 = seg_out[maxi(i - 1, 0)]
			o1 = seg_out[mini(i, segs - 1)]
		var kk := 1.0 + o0.dot(o1)
		outs.append((o0 + o1) / kk if kk > 0.05 else o1)
		ups.append(Vector3.UP)
	k.sweep(mat, profile, path, outs, ups, closed, smooth)


## Entablement de l'ordre intérieur, avancé au nu des pilastres (0,45 m), avec sous-face et dessus fermés.
func _ent_profile() -> PackedVector2Array:
	var e := ArchKit.entablature_profile(ENT_H, 0.36)
	var out := PackedVector2Array([Vector2(0, 0)])
	for p in e:
		out.append(p + Vector2(0.45, 0))
	out.append(Vector2(0, ENT_H))
	return out


## Socle, entablement et corniche de naissance le long d'un mur droit (u de u0 à u1), `ref` : point de la salle.
func _orders(map: Callable, u0: float, u1: float, ref: Callable, base_gaps: Array = [], spring: float = SPR) -> void:
	var cuts: Array = [u0]
	for g in base_gaps:
		cuts.append(float(g[0]))
		cuts.append(float(g[1]))
	cuts.append(u1)
	for i in range(0, cuts.size() - 1, 2):
		if float(cuts[i + 1]) - float(cuts[i]) > 0.3:
			_sweep_in(trav_in, ArchKit.base_profile(PED, 0.6), [map.call(cuts[i], 0.0), map.call(cuts[i + 1], 0.0)], ref)
	_sweep_in(trav_in, _ent_profile(), [map.call(u0, PIL_TOP), map.call(u1, PIL_TOP)], ref)
	_sweep_in(trav_in, ArchKit.cornice_profile(0.9, 0.55), [map.call(u0, spring - 0.9), map.call(u1, spring - 0.9)], ref)


## Profil intérieur pour `lathe` : profil (saillie u, hauteur v) donné de bas en haut, posé au rayon r0 à la hauteur y0 et
## saillant vers l'axe.
func _lathe_in(mat: Material, prof: PackedVector2Array, r0: float, y0: float, c: Vector3, a0: float = 0.0, a1: float = TAU, segs: int = 64) -> void:
	var out := PackedVector2Array()
	for i in range(prof.size() - 1, -1, -1):
		out.append(Vector2(r0 - prof[i].x, y0 + prof[i].y))
	k.lathe(mat, out, c, segs, a0, a1)


## Archivolte moulurée autour d'une baie cintrée de `pwall`.
func _archivolt(map: Callable, h: Dictionary, out: Vector3) -> void:
	var r := (float(h["u1"]) - float(h["u0"])) * 0.5
	var uc := (float(h["u1"]) + float(h["u0"])) * 0.5
	var v1: float = h["v1"]
	var pts: Array = []
	for i in range(17):
		var a := PI * float(i) / 16.0
		pts.append(map.call(uc - cos(a) * (r + 0.02), v1 + sin(a) * (r + 0.02)) + out * 0.005)
	k.sweep_frame(trav_in, ArchKit.frame_profile(minf(0.9, r * 0.14), 0.25), pts, out, map.call(uc, v1), false, true)
	# impostes
	for e in [[float(h["u0"]), -1.0], [float(h["u1"]), 1.0]]:
		var p: Vector3 = map.call(float(e[0]) + float(e[1]) * 0.3, v1 - 0.35)
		var along: Vector3 = (map.call(1.0, 0.0) - map.call(0.0, 0.0)).normalized()
		k.box(trav_in, p + out * 0.12, Vector3(0.9, 0.7, 0.24), Basis(along, Vector3.UP, out))


## Fenêtre d'un mur plan : embrasure, appui, vitre lumineuse au fond (lumière du jour).
func _flat_window(map: Callable, h: Dictionary, into: Vector3, dep: float) -> void:
	k.reveal(trav_in, map, h, into, dep, true)
	var d := into.normalized() * dep
	var pts := PackedVector3Array()
	pts.append(map.call(h["u0"], h["v0"]) + d)
	pts.append(map.call(h["u1"], h["v0"]) + d)
	var u0: float = h["u0"]
	var u1: float = h["u1"]
	pts.append(map.call(u1, h["v1"]) + d)
	if h.get("arch", false):
		var r := (u1 - u0) * 0.5
		for i in range(1, 16):
			var a := PI * float(i) / 16.0
			pts.append(map.call((u0 + u1) * 0.5 + cos(a) * r, float(h["v1"]) + sin(a) * r) + d)
	pts.append(map.call(u0, h["v1"]) + d)
	k.poly(glow, pts, -into.normalized())


## Fenêtre d'un mur cylindrique (u = abscisse curviligne) : embrasure radiale et vitre lumineuse.
func _cyl_window(cmap: Callable, cn: Callable, h: Dictionary, dep: float) -> void:
	var u0: float = h["u0"]
	var u1: float = h["u1"]
	var v0: float = h["v0"]
	var v1: float = h["v1"]
	var into := func(u: float) -> Vector3:
		return -(cn.call(u, 0.0) as Vector3) * dep
	for e in [[u0, 1.0], [u1, -1.0]]:
		var uu: float = e[0]
		var a: Vector3 = cmap.call(uu, v0)
		var b: Vector3 = cmap.call(uu, v1)
		var tg: Vector3 = ((cmap.call(uu + 0.01, v0) as Vector3) - a).normalized() * float(e[1])
		var dd: Vector3 = into.call(uu)
		k.quad_f(trav_in, a, b, b + dd, a + dd, tg)
	k.quad_f(trav_in, cmap.call(u0, v0), cmap.call(u1, v0), (cmap.call(u1, v0) as Vector3) + into.call(u1),
		(cmap.call(u0, v0) as Vector3) + into.call(u0), Vector3.UP)
	var r := (u1 - u0) * 0.5
	var uc := (u0 + u1) * 0.5
	var cen: Vector3 = cmap.call(uc, v1)
	var pane := PackedVector3Array()
	pane.append((cmap.call(u0, v0) as Vector3) + into.call(u0))
	pane.append((cmap.call(u1, v0) as Vector3) + into.call(u1))
	for i in range(16):
		var a0 := PI * float(i) / 16.0
		var a1 := PI * float(i + 1) / 16.0
		var ua := uc + cos(a0) * r
		var ub := uc + cos(a1) * r
		var q0: Vector3 = cmap.call(ua, v1 + sin(a0) * r)
		var q1: Vector3 = cmap.call(ub, v1 + sin(a1) * r)
		k.quad(trav_in, q0, q1, q1 + into.call(ub), q0 + into.call(ua), (cen - q0).normalized(), (cen - q1).normalized(),
			(cen - q1).normalized(), (cen - q0).normalized())
		pane.append(q0 + into.call(ua))
	pane.append((cmap.call(u0, v1) as Vector3) + into.call(u0))
	k.poly(glow, pane, cn.call(uc, v0))


## Ouverture de mur cylindrique traversante (tambour, lanternon) : tableaux, appui et linteau entre le rayon intérieur
## `r_in` et le rayon extérieur `r_out`, baie centrée à l'angle `am`, demi-largeur `hw`, de v0 à v1.
func _cyl_reveal(c: Vector3, r_in: float, r_out: float, am: float, hw: float, v0: float, v1: float) -> void:
	var di := hw / r_in
	var do := hw / r_out
	var P := func(a: float, r: float, v: float) -> Vector3:
		return c + Vector3(cos(a) * r, v, sin(a) * r)
	var t := Vector3(-sin(am), 0, cos(am))
	for ee in [-1.0, 1.0]:
		var e: float = ee
		var ai := am + e * di
		var ao := am + e * do
		k.quad_f(trav_in, P.call(ai, r_in, v0), P.call(ai, r_in, v1), P.call(ao, r_out, v1), P.call(ao, r_out, v0), -t * e)
	k.quad_f(trav_in, P.call(am - di, r_in, v0), P.call(am + di, r_in, v0), P.call(am + do, r_out, v0), P.call(am - do, r_out, v0), Vector3.UP)
	k.quad_f(trav_in, P.call(am - di, r_in, v1), P.call(am + di, r_in, v1), P.call(am + do, r_out, v1), P.call(am - do, r_out, v1), Vector3.DOWN)


## Voûte d'arêtes en voile (calotte sphérique sur plan rectangulaire a × b) percée d'un anneau de rayon `rcut`, surmontée
## d'un tambour, d'une calotte et d'un petit lanternon lumineux. `c2` : centre (plan), `spr` : naissance des arcs.
func _sail(c2: Vector2, a: float, b: float, spr: float, rcut: float, drum_top: float, drum_windows: int = 0) -> float:
	var Rs := sqrt(a * a + b * b)
	var cen := V2(c2, spr)
	var psis: Array = []
	for i in range(64):
		psis.append(TAU * float(i) / 64.0)
	var pc := atan2(b, a)
	for x in [pc, PI - pc, PI + pc, TAU - pc]:
		psis.append(x)
	psis.sort()
	psis.append(TAU)
	var ps: Array = []
	for p in psis:
		if ps.is_empty() or float(p) - float(ps[ps.size() - 1]) > 1e-4:
			ps.append(p)
	var rr := func(psi: float) -> float:
		var cx := absf(cos(psi))
		var sx := absf(sin(psi))
		return minf(a / cx if cx > 1e-5 else 1e9, b / sx if sx > 1e-5 else 1e9)
	var pt := func(psi: float, rho: float) -> Vector3:
		return cen + Vector3(cos(psi) * rho, sqrt(maxf(Rs * Rs - rho * rho, 0.0)), sin(psi) * rho)
	var nv := 7
	for i in range(ps.size() - 1):
		var p0: float = ps[i]
		var p1: float = ps[i + 1]
		var m0: float = rr.call(p0)
		var m1: float = rr.call(p1)
		for j in range(nv):
			var t0 := float(j) / float(nv)
			var t1 := float(j + 1) / float(nv)
			var q0: Vector3 = pt.call(p0, lerpf(rcut, m0, t0))
			var q1: Vector3 = pt.call(p1, lerpf(rcut, m1, t0))
			var q2: Vector3 = pt.call(p1, lerpf(rcut, m1, t1))
			var q3: Vector3 = pt.call(p0, lerpf(rcut, m0, t1))
			k.quad(stucco, q0, q1, q2, q3, (cen - q0).normalized(), (cen - q1).normalized(), (cen - q2).normalized(), (cen - q3).normalized())
	var ring := spr + sqrt(Rs * Rs - rcut * rcut)
	var c0 := V2(c2, 0.0)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.6, 0.35), rcut, ring, c0, 0.0, TAU, 32)
	k.lathe(stucco, PackedVector2Array([Vector2(rcut, drum_top), Vector2(rcut, ring + 0.6)]), c0, 32)
	for i in range(drum_windows):
		var am := TAU * (float(i) + 0.5) / float(drum_windows)
		var o := Vector3(cos(am), 0, sin(am))
		var t := Vector3(-sin(am), 0, cos(am))
		var yb := lerpf(ring + 1.2, drum_top - 1.0, 0.2)
		var yt := drum_top - 1.0
		var ins := rcut - 0.03
		k.quad_f(glow, c0 + o * ins + t * 0.7 + Vector3(0, yb, 0), c0 + o * ins - t * 0.7 + Vector3(0, yb, 0),
			c0 + o * ins - t * 0.7 + Vector3(0, yt, 0), c0 + o * ins + t * 0.7 + Vector3(0, yt, 0), -o)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.5, 0.3), rcut, drum_top, c0, 0.0, TAU, 32)
	# calotte hémisphérique, oculus de 0,9 m et lanternon
	var yd := drum_top + 0.5
	var ro := 0.9
	var ft := acos(ro / rcut)
	var prof := PackedVector2Array()
	for i in range(13, -1, -1):
		var f := ft * float(i) / 13.0
		prof.append(Vector2(rcut * cos(f), yd + rcut * sin(f)))
	k.lathe(stucco, prof, c0, 32)
	var yo := yd + rcut * sin(ft)
	k.lathe(stucco, PackedVector2Array([Vector2(ro, yo + 1.6), Vector2(ro, yo)]), c0, 12)
	var cap := PackedVector3Array()
	for i in range(12):
		var a2 := TAU * float(i) / 12.0
		cap.append(c0 + Vector3(cos(a2) * ro, yo + 1.6, sin(a2) * ro))
	k.poly(glow, cap, Vector3.DOWN)
	return yo + 1.6


## Nervures (cassettes) d'un berceau : arcs doubleaux tous les ~3,2 m et lisses longitudinales, interrompus par les lunettes.
func _coffers(o: Vector3, axis: Vector3, lat: Vector3, r: float, u0: float, u1: float, lunettes: Array = [], mat: Material = null) -> void:
	var m := mat if mat != null else stucco
	var prof := PackedVector2Array([Vector2(0, -0.17), Vector2(0.24, -0.17), Vector2(0.24, 0.17), Vector2(0, 0.17)])
	var pt := func(u: float, th: float) -> Vector3:
		return o + axis * u + lat * (cos(th) * (r - 0.01)) + Vector3.UP * (sin(th) * (r - 0.01))
	var nin := func(th: float) -> Vector3:
		return -(lat * cos(th) + Vector3.UP * sin(th))
	var nt := maxi(2, int(round((u1 - u0) / 3.2)))
	for i in range(nt + 1):
		var u := lerpf(u0 + 0.2, u1 - 0.2, float(i) / float(nt))
		var tmin := [0.0, 0.0]          # côté +lat, côté -lat
		for l in lunettes:
			var du := absf(u - float(l["u"]))
			var wl: float = l["w"]
			if du < wl + 0.2:
				var hh := sqrt(maxf(wl * wl - du * du, 0.0)) + 0.25
				var idx := 0 if float(l["side"]) > 0.0 else 1
				tmin[idx] = maxf(tmin[idx], asin(minf(hh / r, 1.0)))
		var pts: Array = []
		var outs: Array = []
		var ups: Array = []
		var th0: float = tmin[0]
		var th1: float = PI - float(tmin[1])
		for j in range(17):
			var th := lerpf(th0, th1, float(j) / 16.0)
			pts.append(pt.call(u, th))
			outs.append(nin.call(th))
			ups.append(axis)
		k.sweep(m, prof, pts, outs, ups, false, true, true)
	for j in range(1, 9):
		var th := PI * float(j) / 9.0
		var hh := r * sin(th)
		var side := 1.0 if th < PI * 0.5 else -1.0
		var spans: Array = []
		var sa := u0
		var lst: Array = []
		for l in lunettes:
			if float(l["side"]) == side and hh < float(l["w"]) + 0.25:
				lst.append(l)
		lst.sort_custom(func(p, q): return float(p["u"]) < float(q["u"]))
		for l in lst:
			var e := sqrt(maxf(pow(float(l["w"]) + 0.25, 2.0) - hh * hh, 0.0))
			spans.append([sa, float(l["u"]) - e])
			sa = float(l["u"]) + e
		spans.append([sa, u1])
		var tg: Vector3 = -lat * sin(th) + Vector3.UP * cos(th)
		for s in spans:
			if float(s[1]) - float(s[0]) > 0.6:
				k.sweep(m, prof, [pt.call(s[0], th), pt.call(s[1], th)], [nin.call(th), nin.call(th)], [tg, tg], false, false, true)


## Bande (arc doubleau) en travers d'un berceau à l'abscisse u, de largeur wd et saillie p.
func _band(o: Vector3, axis: Vector3, lat: Vector3, r: float, u: float, wd: float, p: float, mat: Material = null) -> void:
	var prof := PackedVector2Array([Vector2(0, -wd * 0.5), Vector2(p, -wd * 0.45), Vector2(p, wd * 0.45), Vector2(0, wd * 0.5)])
	var pts: Array = []
	var outs: Array = []
	var ups: Array = []
	for j in range(25):
		var th := PI * float(j) / 24.0
		pts.append(o + axis * u + lat * (cos(th) * (r - 0.01)) + Vector3.UP * (sin(th) * (r - 0.01)))
		outs.append(-(lat * cos(th) + Vector3.UP * sin(th)))
		ups.append(axis)
	k.sweep(mat if mat != null else rib_mat, prof, pts, outs, ups, false, true, true)


## Autel adossé avec édicule (deux colonnes, entablement, fronton cintré) et tableau d'autel : `base` au pied du mur.
func _aedicule(base: Vector3, out: Vector3, width: float, canvas: Material, col_mat: Material = null) -> void:
	var along := Vector3.UP.cross(out)
	var bs := Basis(along, Vector3.UP, out)
	var cm := col_mat if col_mat != null else giallo
	k.box(marble, base + out * 1.05 + Vector3(0, 0.1, 0), Vector3(width * 0.8, 0.2, 2.1), bs)
	k.box(marble, base + out * 0.75 + Vector3(0, 0.7, 0), Vector3(width * 0.55, 1.0, 1.0), bs)
	k.box(porph, base + out * 1.26 + Vector3(0, 0.7, 0), Vector3(width * 0.4, 0.65, 0.02), bs)
	var ch := 6.0
	var cr := 0.3
	for e in [-1.0, 1.0]:
		var pc := base + along * (float(e) * width * 0.5) + out * 0.55
		k.box(trav_in, pc + Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.9), bs)
		k.add_instance("col_alt", pc + Vector3(0, 1.2, 0), Basis(), cm, func(kk: ArchKit, m: Material) -> void:
			kk.corinthian_column(m, Vector3.ZERO, ch, cr))
	var top := 1.2 + ch
	k.box(trav_in, base + out * 0.5 + Vector3(0, top + 0.45, 0), Vector3(width + 1.2, 0.9, 1.0), bs)
	k.pediment_seg(trav_in, base - along * (width * 0.5 + 0.6) + out * 1.0 + Vector3(0, top + 0.9, 0),
		base + along * (width * 0.5 + 0.6) + out * 1.0 + Vector3(0, top + 0.9, 0), 1.0, out, 0.35, 0.3)
	altars.append({"cen": base + out * 0.75, "out": out, "width": width * 0.55, "depth": 1.0, "top": 1.2, "foot": 0.2,
		"bare": canvas == null})
	# tableau d'autel dans son cadre doré (aucun pour la chapelle du Chœur : la Pietà est sur l'autel)
	if canvas != null:
		var pw := width * 0.62
		var ph := top - 2.0
		var pc2 := base + out * 0.06 + Vector3(0, 1.6 + ph * 0.5, 0)
		k.box(canvas, pc2, Vector3(pw, ph, 0.05), bs)
		for e in [-1.0, 1.0]:
			k.box(gilt, pc2 + along * (float(e) * (pw * 0.5 + 0.08)) + out * 0.03, Vector3(0.16, ph + 0.32, 0.1), bs)
			k.box(gilt, pc2 + Vector3(0, float(e) * (ph * 0.5 + 0.08), 0) + out * 0.03, Vector3(pw + 0.32, 0.16, 0.1), bs)
	_col_obb(base + out * 1.05 + Vector3(0, 0.6, 0), Vector3(width * 0.8, 1.2, 2.1), bs)


# ================================================================ collisions et sols

func _col_shape(sh: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.transform = xf
	body.add_child(cs)


## Boîte alignée sur les axes (coordonnées du plan, hauteurs au-dessus du sol). Posée en l'air : enveloppe convexe.
func _col_box(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var a := minf(x0, x1)
	var b := maxf(x0, x1)
	var c := minf(z0, z1)
	var d := maxf(z0, z1)
	if y0 <= 0.6:
		var sh := BoxShape3D.new()
		sh.size = Vector3(b - a, y1 - y0, d - c)
		_col_shape(sh, Transform3D(Basis(), V((a + b) * 0.5, (y0 + y1) * 0.5, (c + d) * 0.5)))
	else:
		_col_conv([Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, d)], y0, y1)


func _col_conv(poly: Array, y0: float, y1: float) -> void:
	var pts := PackedVector3Array()
	for p in poly:
		var q: Vector2 = p
		pts.append(V(q.x, y0, q.y))
		pts.append(V(q.x, y1, q.y))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	_col_shape(sh, Transform3D())


func _col_obb(c: Vector3, size: Vector3, bs: Basis) -> void:
	var sh := BoxShape3D.new()
	sh.size = size
	_col_shape(sh, Transform3D(bs.orthonormalized(), c))


## Rectangle dans le repère d'un bras (u le long de d, v le long de ls) : boîte alignée.
func _col_q(d: Vector2, ls: Vector2, u0: float, u1: float, v0: float, v1: float, y0: float, y1: float) -> void:
	var pts := [d * u0 + ls * v0, d * u1 + ls * v0, d * u1 + ls * v1, d * u0 + ls * v1]
	var mn: Vector2 = pts[0]
	var mx: Vector2 = pts[0]
	for p in pts:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	_col_box(mn.x, mx.x, mn.y, mx.y, y0, y1)


func _floor_poly(poly: PackedVector2Array, rel: float = 0.0, mat: Material = null) -> void:
	var pts := PackedVector3Array()
	for p in poly:
		pts.append(V(p.x, rel, p.y))
	k.poly(mat if mat != null else pave, pts, Vector3.UP)
	var idx := Geometry2D.triangulate_polygon(poly)
	for i in range(idx.size()):
		floor_tris.append(pts[idx[i]])


func _floor_rect(x0: float, x1: float, z0: float, z1: float, rel: float = 0.0) -> void:
	var a := minf(x0, x1)
	var b := maxf(x0, x1)
	var c := minf(z0, z1)
	var d := maxf(z0, z1)
	_floor_poly(PackedVector2Array([Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, d)]), rel)


func _floor_collision() -> void:
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(floor_tris)
	sh.backface_collision = true
	_col_shape(sh, Transform3D())


func _set_layers(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = 2
		_set_layers(c)


# ================================================================ croisée (bas) : piliers à pans coupés

func _crossing_low() -> void:
	var Rs := sqrt(A * A + HW * HW)
	var center_ref := func(_m: Vector3) -> Vector3:
		return V(0, 0, 0)
	_floor_crossing()
	var names := {"-1,-1": ["Pilier de saint André (nord-ouest)", "Le chef de saint André, transféré ici par Paul V en 1606, avec son autel et son tableau."],
		"-1,1": ["Pilier de la Véronique et de la Lance (sud-ouest)", "La Sainte Face et la Lance de Longin, transférées ici par Paul V en 1606, avec leur autel et leur tableau."]}
	for q in QUADS:
		var sx: float = q[0]
		var sz: float = q[1]
		var a2 := Vector2(sx * A, sz * HW)
		var b2 := Vector2(sx * HW, sz * A)
		var t2 := (b2 - a2).normalized()
		var L := (b2 - a2).length()
		var n3 := Vector3(-sx, 0, -sz).normalized()
		var map := _lmap(a2, t2)
		var top := func(u: float) -> float:
			var pp := a2 + t2 * u
			return SPR + sqrt(maxf(Rs * Rs - pp.length_squared(), 0.0))
		k.pwall(trav_in, map, _cn(n3), 0.0, L, 0.0, top, [], 0.6)
		_orders(map, 0.0, L, center_ref)
		var along := Vector3.UP.cross(n3)
		var key := "%d,%d" % [int(sx), int(sz)]
		if names.has(key):
			_aedicule(map.call(L * 0.5, 0.0), n3, 4.6, canvases[0 if sz > 0 else 1], verde)
			_ev(names[key][0], map.call(L * 0.5, 5.0), Vector3(6, 10, 6), "documented", ["lavin_crossing"],
				String(names[key][1]) + " Dessin de l'autel et du tableau : déduit. Les grandes niches et les loggias du Bernin datent de 1628-1640.")
		else:
			# niche (les grandes niches à statues du Bernin n'existent pas encore)
			k.window(trav_in, trav_dk, map.call(L * 0.5, 3.0), n3, along, 3.4, 9.0, "seg", true, 0.4)
		# collision du pilier (pentagone)
		_col_conv([Vector2(sx * A, sz * HW), Vector2(sx * PO, sz * HW), Vector2(sx * PO, sz * PO), Vector2(sx * HW, sz * PO), Vector2(sx * HW, sz * A)], 0.0, SPR + 14.0)
	_ev("Piliers de la croisée (Bramante, Michel-Ange)", V(0, 16, 0), Vector3(62, 32, 62), "inferred", ["spb_tour", "spb_measures"],
		"Quatre piliers à pans coupés portant des arcs de 23,70 × 44,80 m. Plan des piliers (environ 19 m de côté) déduit des arcs et du diamètre de la coupole ; pans coupés sans les niches du Bernin (1628-1640).")


## Sol de la croisée (marqueterie de marbres), évidé de la fosse de la Confession.
func _floor_crossing() -> void:
	var pit := _pit_outline()
	for half in [[-A, 0.0], [0.0, A]]:
		var z0: float = half[0]
		var z1: float = half[1]
		var rect := PackedVector2Array([Vector2(-A, z0), Vector2(A, z0), Vector2(A, z1), Vector2(-A, z1)])
		var res := Geometry2D.clip_polygons(rect, pit)
		for poly in res:
			if not Geometry2D.is_polygon_clockwise(poly) or res.size() == 1:
				_floor_poly(poly)


func _pit_outline() -> PackedVector2Array:
	var pit := PackedVector2Array([Vector2(2.2, 5.4), Vector2(2.2, -5.4), Vector2(8.5, -5.4)])
	for i in range(1, 16):
		var a := -PI * 0.5 + PI * float(i) / 16.0
		pit.append(Vector2(8.5 + cos(a) * 5.4, sin(a) * 5.4))
	pit.append(Vector2(8.5, 5.4))
	return pit


# ================================================================ bras de la croix (nord, sud, ouest) et travée de Michel-Ange (est)

func _arm(d: Vector2, apse: bool) -> void:
	var l := Vector2(-d.y, d.x)
	var d3 := Vector3(d.x, 0, d.y)
	var l3 := Vector3(l.x, 0, l.y)
	var end_u := APC if apse else CO
	var op0 := PO
	var op1 := PO + 13.0
	var axis_ref := func(m: Vector3) -> Vector3:
		var dd := Vector2(m.x - ax, m.z - az)
		return V2(d * dd.dot(d), 0.0)
	for s in [-1.0, 1.0]:
		var ls := l * float(s)
		var ls3 := l3 * float(s)
		var n3 := -ls3
		var map := _lmap(ls * HW, d)
		var hole := _hole(op0, op1, 0.0, ARC_SPR, true)
		k.pwall(trav_in, map, _cn(n3), A, end_u, 0.0, _flat(SPR), [hole])
		k.reveal(trav_in, map, hole, ls3, TW)
		_archivolt(map, hole, n3)
		var mapb := _lmap(ls * (HW + TW), d)
		k.pwall(trav_in, mapb, _cn(ls3), PO, CO, 0.0, _semi(CC, PR, SPRP), [hole], 0.5)
		_archivolt(mapb, hole, ls3)
		var pils: Array = [A + 1.6, PO - 1.6]
		if apse:
			pils.append_array([op1 + 1.4, APC - 1.45])
		for u in pils:
			_pil(map.call(u, PED), n3, 2.6, PIL_TOP - PED, 0.45)
		_orders(map, A, end_u, axis_ref, [[op0, op1]])
		if apse:
			_aedicule(map.call((op1 + APC) * 0.5, 0.0), n3, 4.2, canvases[1 + int(s > 0.0)])
		# sols des passages vers les chapelles d'angle
		var f0 := ls * HW + d * op0
		var f1 := ls * (HW + TW) + d * op1
		_floor_rect(f0.x, f1.x, f0.y, f1.y)
		# collisions : linteau de l'arcade, mur plein au-delà
		_col_q(d, ls, op0, op1, HW, HW + TW, 23.0, SPR + 8.0)
		_col_q(d, ls, op1, CO, HW, HW + TW, 0.0, SPR + 8.0)
		if apse:
			_col_q(d, ls, CO, APC, HW, HW + 8.0, 0.0, SPR + 8.0)
	# voûte en berceau à caissons ; arc doubleau de la croisée
	var o := V(0, SPR, 0)
	k.barrel(stucco, o, d3, l3, HW, A, end_u)
	_coffers(o, d3, l3, HW, A + 2.6, end_u)
	_band(o, d3, l3, HW, A + 1.3, 2.6, 0.35)
	# sol du bras
	var c0 := d * A + l * (-HW)
	var c1 := d * end_u + l * HW
	_floor_rect(c0.x, c1.x, c0.y, c1.y)
	if apse:
		_apse(d, l)
	var names := {"1,0": "Bras est (travée de Michel-Ange)", "-1,0": "Tribune (bras ouest et abside)", "0,-1": "Transept nord", "0,1": "Transept sud"}
	var key := "%d,%d" % [int(d.x), int(d.y)]
	var mid := d * (A + end_u) * 0.5
	_ev(String(names.get(key, "Bras")), V2(mid, 20.0), Vector3(absf(d.x) * (end_u - A) + absf(l.x) * 2.0 * HW + 1, 46, absf(d.y) * (end_u - A) + absf(l.y) * 2.0 * HW + 1),
		"inferred", ["spb_measures", "spb_tour", "benjie_dims"],
		"Largeur 23,70-24 m, transept de 137,85 m, voûte en berceau à caissons sous clef à 44,80 m ; ordre de pilastres corinthiens de 24,80 m. Rythme des pilastres, autels latéraux et tableaux : déduits.")


func _apse(d: Vector2, l: Vector2) -> void:
	var C2 := d * APC
	var cmap := func(u: float, v: float) -> Vector3:
		var ph := u / HW
		var dir := d * cos(ph) + l * sin(ph)
		return V2(C2 + dir * HW, v)
	var cn := func(u: float, _v: float) -> Vector3:
		var ph := u / HW
		var dir := d * cos(ph) + l * sin(ph)
		return Vector3(-dir.x, 0, -dir.y)
	var holes: Array = []
	for ph in [-PI * 0.25, 0.0, PI * 0.25]:
		var uc := float(ph) * HW
		holes.append(_hole(uc - 1.5, uc + 1.5, 7.0, 12.5, true))
		holes.append(_hole(uc - 1.3, uc + 1.3, 17.0, 20.5, true))
	k.pwall(trav_in, cmap, cn, -HW * PI * 0.5, HW * PI * 0.5, 0.0, _flat(SPR), holes, 0.8)
	for h in holes:
		_cyl_window(cmap, cn, h, 0.8)
		var uc2 := (float(h["u0"]) + float(h["u1"])) * 0.5
		var out: Vector3 = cn.call(uc2, 0.0)
		k.window(trav_in, trav_dk, cmap.call(uc2, h["v0"]), out, Vector3.UP.cross(out), float(h["u1"]) - float(h["u0"]),
			float(h["v1"]) - float(h["v0"]) + (float(h["u1"]) - float(h["u0"])) * 0.5, "none", true, 0.3, false)
	for ph in [-3.0 * PI / 8.0, -PI / 8.0, PI / 8.0, 3.0 * PI / 8.0]:
		var u := float(ph) * HW
		_pil(cmap.call(u, PED), cn.call(u, 0.0), 2.2, PIL_TOP - PED, 0.4)
	# moulures de l'abside (tours partiels autour du centre de l'abside)
	var a_mid := atan2(d.y, d.x)
	var c0 := V2(C2, 0.0)
	var a0 := a_mid - PI * 0.5
	var a1 := a_mid + PI * 0.5
	_lathe_in(trav_in, ArchKit.base_profile(PED, 0.6), HW, 0.0, c0, a0, a1, 24)
	_lathe_in(trav_in, _ent_profile(), HW, PIL_TOP, c0, a0, a1, 24)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.9, 0.55), HW, SPR - 0.9, c0, a0, a1, 24)
	# cul-de-four à nervures et anneaux
	var Cs := V2(C2, SPR)
	var f := func(u: float, v: float) -> Vector3:
		var ph := lerpf(-PI * 0.5, PI * 0.5, u)
		var th := v * PI * 0.5
		var dir := d * cos(ph) + l * sin(ph)
		return Cs + Vector3(dir.x, 0, dir.y) * (HW * cos(th)) + Vector3.UP * (HW * sin(th))
	var ins := func(u: float, v: float) -> Vector3:
		return Cs + ((f.call(u, v) as Vector3) - Cs) * 2.0
	k.surface(stucco, f, 24, 10, ins)
	var prof := PackedVector2Array([Vector2(0, -0.6), Vector2(0.3, -0.5), Vector2(0.3, 0.5), Vector2(0, 0.6)])
	for ph in [-3.0 * PI / 8.0, -PI / 8.0, PI / 8.0, 3.0 * PI / 8.0]:
		var dir := d * cos(ph) + l * sin(ph)
		var dir3 := Vector3(dir.x, 0, dir.y)
		var tg := Vector3(-sin(ph) * d.x + cos(ph) * l.x, 0, -sin(ph) * d.y + cos(ph) * l.y)
		var pts: Array = []
		var outs: Array = []
		var ups: Array = []
		for j in range(13):
			var th := (PI * 0.5 - 0.05) * float(j) / 12.0
			pts.append(Cs + dir3 * ((HW - 0.01) * cos(th)) + Vector3.UP * ((HW - 0.01) * sin(th)))
			outs.append(-(dir3 * cos(th) + Vector3.UP * sin(th)))
			ups.append(tg)
		k.sweep(rib_mat, prof, pts, outs, ups, false, true, true)
	for th in [0.55, 1.05]:
		var rr := HW * cos(th) - 0.01
		var yy := SPR + HW * sin(th)
		k.lathe(rib_mat, PackedVector2Array([Vector2(rr, yy + 0.3), Vector2(rr - 0.25, yy + 0.25), Vector2(rr - 0.25, yy - 0.25), Vector2(rr, yy - 0.3)]), c0, 24, a0, a1)
	# autel de l'abside (simple table : la Chaire du Bernin n'existe pas encore)
	var ab := V2(C2 + d * (HW - 2.4), 0.0)
	var bs := Basis(Vector3(l.x, 0, l.y), Vector3.UP, Vector3(-d.x, 0, -d.y))
	k.box(marble, ab + Vector3(0, 0.15, 0), Vector3(5.0, 0.3, 3.0), bs)
	k.box(marble, ab + Vector3(0, 0.8, 0), Vector3(3.4, 1.0, 1.2), bs)
	altars.append({"cen": ab, "out": Vector3(-d.x, 0, -d.y), "width": 3.4, "depth": 1.2, "top": 1.3, "foot": 0.3})
	_col_obb(ab + Vector3(0, 0.6, 0), Vector3(3.4, 1.2, 1.4), bs)
	# sol (demi-disque) et collisions (couronne de boîtes)
	var poly := PackedVector2Array()
	for i in range(25):
		var ph2 := -PI * 0.5 + PI * float(i) / 24.0
		poly.append(C2 + (d * cos(ph2) + l * sin(ph2)) * HW)
	_floor_poly(poly)
	for i in range(12):
		var p0 := -PI * 0.5 + PI * float(i) / 12.0
		var p1 := -PI * 0.5 + PI * float(i + 1) / 12.0
		var e0 := d * cos(p0) + l * sin(p0)
		var e1 := d * cos(p1) + l * sin(p1)
		_col_conv([C2 + e0 * HW, C2 + e1 * HW, C2 + e1 * (HW + 2.5), C2 + e0 * (HW + 2.5)], 0.0, SPR + 8.0)


# ================================================================ passages et chapelles d'angle (autour des piliers)

func _quadrant(sx: float, sz: float) -> void:
	var east := sx > 0.0
	var q0 := HW + TW
	var names := {"1,-1": ["Chapelle Grégorienne", "Achevée sous Grégoire XIII (1583) ; autel de la Madonna del Soccorso."],
		"1,1": ["Chapelle Clémentine", "Décorée sous Clément VIII (achevée en 1601) ; autel de saint Grégoire le Grand (tableau)."],
		"-1,-1": ["Chapelle Saint-Michel", "Chapelle d'angle nord-ouest de Michel-Ange."],
		"-1,1": ["Chapelle de la Madonna della Colonna", "L'image de la Vierge de la colonne y est placée en 1607."]}
	# faces extérieures du pilier
	var mA := func(u: float, v: float) -> Vector3:
		return V(sx * PO, v, sz * u)
	k.pwall(trav_in, mA, _cn(Vector3(sx, 0, 0)), q0, PO, 0.0, _flat(SPRP), [])
	var mB := func(u: float, v: float) -> Vector3:
		return V(sx * u, v, sz * PO)
	k.pwall(trav_in, mB, _cn(Vector3(0, 0, sz)), q0, PO, 0.0, _flat(SPRP), [])
	# passage le long du bras est/ouest : mur du fond (p = CO)
	var mC := func(u: float, v: float) -> Vector3:
		return V(sx * CO, v, sz * u)
	var nC := Vector3(-sx, 0, 0)
	if east:
		var hA := _hole(NP, AO, 0.0, ARC_SPR, true)
		k.pwall(trav_in, mC, _cn(nC), q0, PO, 0.0, _flat(SPRP), [hA])
		_archivolt(mC, hA, nC)
		_col_box(sx * CO, sx * (CO + 2.0), sz * AO, sz * (CO + 2.0), 0.0, 34.0)
		_col_box(sx * CO, sx * (CO + 2.0), sz * NP, sz * AO, ARC_SPR + AISLE_R, 34.0)
	else:
		var hw := _hole(22.7 - 1.2, 22.7 + 1.2, 12.0, 16.0, true)
		k.pwall(trav_in, mC, _cn(nC), q0, PO, 0.0, _flat(SPRP), [hw])
		_flat_window(mC, hw, -nC, 0.7)
		_col_box(sx * CO, sx * (CO + 2.0), sz * q0, sz * (CO + 2.0), 0.0, 34.0)
	# passage le long du transept : mur du fond (q = CO)
	var mD := func(u: float, v: float) -> Vector3:
		return V(sx * u, v, sz * CO)
	var nD := Vector3(0, 0, -sz)
	var hD := _hole(22.7 - 1.2, 22.7 + 1.2, 12.0, 16.0, true)
	k.pwall(trav_in, mD, _cn(nD), q0, PO, 0.0, _flat(SPRP), [hD])
	_flat_window(mD, hD, -nD, 0.7)
	_col_box(sx * q0, sx * CO, sz * CO, sz * (CO + 2.0), 0.0, 34.0)
	# chapelle d'angle : deux murs du fond sous les arcs de la voile
	var mE := func(u: float, v: float) -> Vector3:
		return V(sx * CO, v, sz * u)
	k.pwall(trav_in, mE, _cn(nC), PO, CO, 0.0, _semi(CC, PR, SPRP), [], 0.5)
	var mF := func(u: float, v: float) -> Vector3:
		return V(sx * u, v, sz * CO)
	var hF := _hole(CC - 1.3, CC + 1.3, SPRP + 0.6, SPRP + 3.0, true)
	k.pwall(trav_in, mF, _cn(nD), PO, CO, 0.0, _semi(CC, PR, SPRP), [hF], 0.5)
	_flat_window(mF, hF, -nD, 0.7)
	var key := "%d,%d" % [int(sx), int(sz)]
	_aedicule(mE.call(CC, 0.0), nC, 4.6, canvases[(int(sx) + 2 * int(sz) + 4) % 3])
	# corniches à la naissance des voûtes
	var cref := func(_m: Vector3) -> Vector3:
		return V(sx * CC, 0, sz * CC)
	var prf := ArchKit.cornice_profile(0.7, 0.4)
	_sweep_in(trav_in, prf, [mA.call(q0, SPRP - 0.7), mA.call(PO, SPRP - 0.7), mB.call(q0, SPRP - 0.7)], cref)
	_sweep_in(trav_in, prf, [mD.call(q0, SPRP - 0.7), mD.call(CO, SPRP - 0.7), mC.call(q0, SPRP - 0.7)], cref)
	# voûtes : deux berceaux et la voile de la chapelle d'angle avec son tambour
	k.barrel(stucco, V(sx * CC, SPRP, 0), Vector3(0, 0, 1), Vector3(1, 0, 0), PR, minf(sz * q0, sz * PO), maxf(sz * q0, sz * PO))
	k.barrel(stucco, V(0, SPRP, sz * CC), Vector3(1, 0, 0), Vector3(0, 0, 1), PR, minf(sx * q0, sx * PO), maxf(sx * q0, sx * PO))
	# les coupoles est montent dans les tambours des petites coupoles extérieures ; à l'ouest, sous la terrasse
	_sail(Vector2(sx * CC, sz * CC), PR, PR, SPRP, 6.3, 42.5 if east else 32.6, 8 if east else 0)
	# sols
	_floor_rect(sx * PO, sx * CO, sz * q0, sz * PO)
	_floor_rect(sx * q0, sx * PO, sz * PO, sz * CO)
	_floor_rect(sx * PO, sx * CO, sz * PO, sz * CO)
	_col_box(sx * CO, sx * (CO + 2.0), sz * PO, sz * (CO + 2.0), 0.0, 34.0)
	_omni(V(sx * CC, 18.0, sz * CC), 17.0, 0.35)
	var nm: Array = names[key]
	_ev(String(nm[0]), V(sx * CC, 25, sz * CC), Vector3(15, 50, 15), "inferred", ["spb_tour", "ral_story"],
		String(nm[1]) + " Coupole sur voile et tambour, passages voûtés autour du pilier de la croisée : disposition de Michel-Ange ; dimensions déduites.")


# ================================================================ Confession, maître-autel et dais de Paul V

func _altar() -> void:
	# fosse de la Confession (Maderno, 1615-1617)
	var pit := _pit_outline()
	_floor_poly(pit, -CONF_D)
	var n := pit.size()
	var pc := Vector2(6.5, 0.0)
	for i in range(n):
		var a: Vector2 = pit[i]
		var b: Vector2 = pit[(i + 1) % n]
		var mid := (a + b) * 0.5
		var nn := Vector2(-(b - a).y, (b - a).x).normalized()
		if nn.dot(pc - mid) < 0.0:
			nn = -nn
		k.quad_f(marble, V2(a, -CONF_D), V2(b, -CONF_D), V2(b, 0.0), V2(a, 0.0), Vector3(nn.x, 0, nn.y))
		var dd := (b - a)
		var lng := dd.length()
		var cen := (a + b) * 0.5 - nn * 0.2
		var bs := Basis(Vector3(dd.x, 0, dd.y) / lng, Vector3.UP, Vector3(nn.x, 0, nn.y))
		var in_gap := absf(mid.y) > 3.6 and mid.x > 8.3
		_col_obb(V2(cen, (-CONF_D + (0.0 if in_gap else 1.1)) * 0.5), Vector3(lng + 0.1, CONF_D + (0.0 if in_gap else 1.1), 0.4), bs)
	# balustrade de marbre (ouverte au droit des deux escaliers)
	var bal: Array = [[Vector2(2.3, -5.4), Vector2(8.4, -5.4)], [Vector2(2.3, 5.4), Vector2(8.4, 5.4)]]
	var a_gap := asin(3.8 / 5.4)
	var arc: Array = []
	for i in range(9):
		var a := -a_gap + 2.0 * a_gap * float(i) / 8.0
		arc.append(Vector2(8.5 + cos(a) * 5.4, sin(a) * 5.4))
	for i in range(8):
		bal.append([arc[i], arc[i + 1]])
	for sgm in bal:
		k.balustrade(marble, V2(sgm[0], 0.0), V2(sgm[1], 0.0), 1.05, 3.0)
	# escaliers : paliers sur la courbe, sept marches vers l'ouest le long des murs
	for ss in [-1.0, 1.0]:
		var s: float = ss
		var land := PackedVector2Array([Vector2(8.4, 3.8 * s)])
		var aa := asin(3.8 / 5.4)
		for i in range(9):
			var a := lerpf(aa, PI * 0.5, float(i) / 8.0)
			land.append(Vector2(8.5 + cos(a) * 5.4, sin(a) * 5.4 * s))
		land.append(Vector2(8.4, 5.4 * s))
		if s < 0.0:
			land.reverse()
		_floor_poly(land, 0.0, marble)
		k.quad_f(marble, V(8.4, -CONF_D, 3.8 * s), V(8.4, -CONF_D, 5.4 * s), V(8.4, 0.0, 5.4 * s), V(8.4, 0.0, 3.8 * s), Vector3.LEFT)
		var z0 := 3.8 * s
		var z1 := 5.4 * s
		for i in range(7):
			var xa := 8.4 - float(i + 1) * 4.0 / 7.0
			var xb := 8.4 - float(i) * 4.0 / 7.0
			var top := -CONF_D * float(i + 1) / 8.0
			k.box(marble, V((xa + xb) * 0.5, (top - CONF_D) * 0.5, (z0 + z1) * 0.5), Vector3(xb - xa, top + CONF_D, 1.6))
		var r0 := V(8.4, 0.0, z0)
		var r1 := V(8.4, 0.0, z1)
		var r2 := V(4.4, -CONF_D, z1)
		var r3 := V(4.4, -CONF_D, z0)
		floor_tris.append_array(PackedVector3Array([r0, r1, r2, r0, r2, r3]))
	# niche des pallium sous l'autel (mosaïque du Christ, grille dorée)
	var nb := V(2.2, -CONF_D + 0.15, 0.0)
	k.box(trav_dk, nb + Vector3(-0.35, 0.75, 0), Vector3(0.1, 1.5, 1.6))
	k.box(gilt, nb + Vector3(0.05, 0.75, 0), Vector3(0.06, 1.6, 1.7))
	k.box(iron, nb + Vector3(0.1, 0.75, 0), Vector3(0.04, 1.5, 1.5))
	# degrés (sept marches) et autel de Clément VIII (1594)
	for i in range(7):
		var e := float(6 - i) * 0.32
		var hh := float(i + 1) * 0.2
		k.box(marble, V((-2.6 - e + 2.2) * 0.5, hh * 0.5, 0.0), Vector3(4.8 + e, hh, 6.0 + 2.0 * e))
	var hpl := 1.4
	k.box(marble, V(0.0, hpl + 0.55, 0.0), Vector3(2.2, 1.1, 4.0))
	k.box(porph, V(1.11, hpl + 0.55, 0.0), Vector3(0.02, 0.75, 3.2))
	k.box(marble, V(0.0, hpl + 1.15, 0.0), Vector3(2.4, 0.1, 4.2))
	altars.append({"cen": V(0.0, hpl, 0.0), "out": Vector3.RIGHT, "width": 4.2, "depth": 2.4, "top": 1.2, "foot": 0.0, "bare": true})
	var pts := PackedVector3Array([V(-4.52, 0, -4.92), V(2.2, 0, -4.92), V(2.2, 0, 4.92), V(-4.52, 0, 4.92),
		V(-2.6, hpl, -3.0), V(2.2, hpl, -3.0), V(2.2, hpl, 3.0), V(-2.6, hpl, 3.0)])
	var cvx := ConvexPolygonShape3D.new()
	cvx.points = pts
	_col_shape(cvx, Transform3D())
	_col_box(-1.1, 1.1, -2.0, 2.0, 0.0, hpl + 1.2)
	# croix et six chandeliers
	for i in range(6):
		var z := -1.75 + float(i) * 0.7 + (0.35 if i >= 3 else -0.35) * 0.0
		if absf(z) < 0.3:
			continue
		var c := V(0.55, hpl + 1.2, z)
		k.lathe(gilt, ArchKit._cat([Vector2(0.16, 0), Vector2(0.16, 0.06), Vector2(0.05, 0.18), Vector2(0.07, 0.5), Vector2(0.04, 0.85),
			Vector2(0.09, 0.95), Vector2(0.03, 1.0), Vector2(0.03, 1.35), Vector2(0.0, 1.38)]), c, 10)
	var cc := V(0.55, hpl + 1.2, 0.0)
	k.box(gilt, cc + Vector3(0, 0.05, 0), Vector3(0.3, 0.1, 0.3))
	k.box(gilt, cc + Vector3(0, 0.9, 0), Vector3(0.06, 1.7, 0.06))
	k.box(gilt, cc + Vector3(0, 1.3, 0), Vector3(0.06, 0.06, 0.6))
	var cl := OmniLight3D.new()
	cl.position = V(0.4, hpl + 2.7, 0.0)
	cl.light_color = Color("ffb35c")
	cl.omni_range = 9.0
	cl.light_cull_mask = 2
	root.add_child(cl)
	light.candle_lights.append([cl, 0.9])
	# dais provisoire de Paul V : quatre anges de bronze doré portant un baldaquin d'étoffe sur des hampes
	var corners := [Vector2(-2.3, -2.7), Vector2(-2.3, 2.7), Vector2(1.9, -2.7), Vector2(1.9, 2.7)]
	var xfs: Array = []
	for c2 in corners:
		var cv: Vector2 = c2
		k.box(marble, V(cv.x, hpl + 0.3, cv.y), Vector3(0.9, 0.6, 0.9))
		_col_box(cv.x - 0.45, cv.x + 0.45, cv.y - 0.45, cv.y + 0.45, 0.0, hpl + 0.6)
		var facing := Vector3(cv.x + 0.2, 0, cv.y).normalized()
		xfs.append(Statues.xform(V(cv.x, hpl + 0.6, cv.y), facing, 3.0, 0.0))
		var sx := V(cv.x * 1.1 + 0.02, 0, cv.y * 1.1)
		k.box(gilt, Vector3(sx.x, FY + (hpl + 2.6 + 9.0) * 0.5, sx.z), Vector3(0.08, 9.0 - hpl - 2.6, 0.08))
	Statues.add(root, "angel", xfs, gilt, 70.0)
	var cy := 9.0
	k.box(cloth, V(-0.2, cy + 1.05, 0.0), Vector3(5.4, 0.12, 6.6))
	for e in [-1.0, 1.0]:
		k.box(cloth, V(-0.2, cy + 0.6, e * 3.3), Vector3(5.4, 0.9, 0.06))
		k.box(cloth, V(-0.2 + e * 2.7, cy + 0.6, 0.0), Vector3(0.06, 0.9, 6.6))
		k.box(gilt, V(-0.2, cy + 0.12, e * 3.32), Vector3(5.45, 0.14, 0.06))
		k.box(gilt, V(-0.2 + e * 2.72, cy + 0.12, 0.0), Vector3(0.06, 0.14, 6.65))
	k.box(gilt, V(-0.2, cy + 1.2, 0.0), Vector3(0.6, 0.2, 0.6))
	_ev("Confession de Maderno (1615-1617)", V(8, -0.5, 0), Vector3(13, 3, 11), "inferred", ["spb_altar", "lavin_nave"],
		"Fosse en fer à cheval devant l'autel, balustrade de marbre, deux escaliers, niche des pallium sous l'autel. Profondeur réduite à 1,45 m (le terrain du jeu est à 0) ; plan exact des escaliers : déduit.")
	_ev("Autel de Clément VIII (1594) et dais provisoire de Paul V", V(-0.2, 5, 0), Vector3(7, 10, 10), "documented", ["spb_altar", "lavin_nave"],
		"Autel consacré en 1594 sur sept degrés ; au-dessus, le dais processionnel porté par quatre anges placé par Paul V. Le baldaquin du Bernin n'est pas encore là : ses colonnes de bronze sont dévoilées le 29 juin 1627. Forme des anges et de l'étoffe : stylisée.")


# ================================================================ pendentifs, tambour, coupole, lanternon

func _dome() -> void:
	var Rs := sqrt(A * A + HW * HW)
	var C := V(0, SPR, 0)
	var c0 := V(0, 0, 0)
	# pendentifs (portions de la sphère qui passe par les quatre arcs)
	var tondo_names := ["saint Matthieu", "saint Marc", "saint Luc", "saint Jean"]
	var ti := 0
	for q in QUADS:
		var sx: float = q[0]
		var sz: float = q[1]
		var f := func(u: float, v: float) -> Vector3:
			var th := u * PI * 0.5
			var cs := cos(th)
			var sn := sin(th)
			var rmax := minf(A / cs if cs > 1e-4 else 1e9, minf(A / sn if sn > 1e-4 else 1e9, (A + HW) / (cs + sn)))
			rmax = minf(rmax, Rs - 0.001)
			var rho := lerpf(A, rmax, v)
			return C + Vector3(sx * rho * cs, sqrt(maxf(Rs * Rs - rho * rho, 0.0)), sz * rho * sn)
		var ins := func(u: float, v: float) -> Vector3:
			return C + ((f.call(u, v) as Vector3) - C) * 1.6
		k.surface(stucco, f, 28, 8, ins)
		# tondo d'un Évangéliste (mosaïque)
		var dirc := Vector3(sx * 0.7071, 0, sz * 0.7071)
		var rho_c := 22.45
		var tc := C + dirc * rho_c + Vector3.UP * sqrt(Rs * Rs - rho_c * rho_c)
		var nrm := (tc - C).normalized()
		var e1 := Vector3.UP.cross(nrm).normalized()
		var e2 := nrm.cross(e1).normalized()
		var tm := w._sh("res://shaders/mosaic.gdshader", {"center": tc, "mode": 1, "radius": 2.1, "axis_u": e1, "axis_v": e2})
		var ang := 2.1 / Rs
		var tf := func(u: float, v: float) -> Vector3:
			var al := v * ang
			var ps := u * TAU
			var dv := nrm * cos(al) + (e1 * cos(ps) + e2 * sin(ps)) * sin(al)
			return C + dv * (Rs - 0.05)
		var tin := func(u: float, v: float) -> Vector3:
			return C + ((tf.call(u, v) as Vector3) - C) * 1.5
		k.surface(tm, tf, 24, 4, tin)
		_ev("Pendentif : tondo de " + String(tondo_names[ti]), tc, Vector3(4.5, 4.5, 4.5), "inferred", ["spb_tour"],
			"Évangélistes en mosaïque dans les pendentifs (vers 1600). Figures stylisées, non copiées ; diamètre réduit à la place disponible.")
		ti += 1
	# anneau de la coupole : corniche, frise à inscription, corniche
	_lathe_in(trav_in, ArchKit.cornice_profile(2.4, 1.0), A, 44.8, c0)
	k.lathe(gold_band, PackedVector2Array([Vector2(A, 49.7), Vector2(A, 47.2)]), c0, 96)
	_ring_text("TV ES PETRVS ET SVPER HANC PETRAM AEDIFICABO ECCLESIAM MEAM ET TIBI DABO CLAVES REGNI CAELORVM", A - 0.03, 48.45, 1.7, Color(0.07, 0.11, 0.33), PI * 0.5)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.9, 0.6), A, 49.7, c0)
	_lathe_in(trav_in, ArchKit.base_profile(1.4, 0.35), A, 50.6, c0)
	# tambour percé de seize fenêtres (de part en part : la lumière du jour entre)
	var dmap := func(u: float, v: float) -> Vector3:
		return V(cos(u / A) * A, v, sin(u / A) * A)
	var dn := func(u: float, _v: float) -> Vector3:
		return Vector3(-cos(u / A), 0, -sin(u / A))
	var holes: Array = []
	for i in range(16):
		var am := TAU * float(i) / 16.0 + PI / 16.0
		holes.append(_hole(am * A - 1.5, am * A + 1.5, WIN_V0, WIN_V1, false))
	k.pwall(trav_in, dmap, dn, 0.0, TAU * A, 50.6, _flat(DRUM_TOP), holes, 1.2)
	for i in range(16):
		var am := TAU * float(i) / 16.0 + PI / 16.0
		_cyl_reveal(c0, A, R_DRUM_OUT, am, 1.5, WIN_V0, WIN_V1)
		var o := Vector3(cos(am), 0, sin(am))
		var t := Vector3(-sin(am), 0, cos(am))
		var rg := 24.0
		var hg := 1.5 * rg / A
		kg.quad_f(glass, c0 + o * rg - t * hg + Vector3(0, WIN_V0, 0), c0 + o * rg + t * hg + Vector3(0, WIN_V0, 0),
			c0 + o * rg + t * hg + Vector3(0, WIN_V1, 0), c0 + o * rg - t * hg + Vector3(0, WIN_V1, 0), -o)
		k.window(trav_in, trav_dk, c0 + o * A + Vector3(0, WIN_V0, 0), -o, Vector3.UP.cross(-o), 3.0, WIN_V1 - WIN_V0, "tri" if i % 2 == 0 else "seg", false, 0.32, false)
		var a := TAU * float(i) / 16.0
		for e in [-1.0, 1.0]:
			var ang := a + float(e) * 1.15 / A
			var oo := Vector3(cos(ang), 0, sin(ang))
			_pil(c0 + oo * A + Vector3(0, 52.0, 0), -oo, 1.2, DRUM_TOP - 52.0, 0.28)
	_lathe_in(trav_in, ArchKit.entablature_profile(3.1, 0.3), A, DRUM_TOP, c0)
	k.lathe(trav_in, PackedVector2Array([Vector2(A, DOME_SPR - 0.8), Vector2(A, DRUM_TOP + 3.1)]), c0, 96)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.8, 0.5), A, DOME_SPR - 0.8, c0)
	# calotte : fuseaux de mosaïque entre seize nervures
	var rc := A - DOME_R
	var ftop := _phi_top()
	var shell := func(u: float, v: float) -> Vector3:
		var ph := v * ftop
		var rr := rc + DOME_R * cos(ph)
		var a := u * TAU
		return V(cos(a) * rr, DOME_SPR + DOME_R * sin(ph), sin(a) * rr)
	var outside := func(u: float, v: float) -> Vector3:
		var p: Vector3 = shell.call(u, v)
		var a := u * TAU
		return p + Vector3(cos(a), 0.6, sin(a)) * 6.0
	k.surface(mosaic_dome, shell, 96, 24, outside)
	var prof := PackedVector2Array([Vector2(0, -0.95), Vector2(0.32, -0.8), Vector2(0.32, 0.8), Vector2(0, 0.95)])
	for i in range(16):
		var a := TAU * float(i) / 16.0
		var rad := Vector3(cos(a), 0, sin(a))
		var tg := Vector3(-sin(a), 0, cos(a))
		var pts: Array = []
		var outs: Array = []
		var ups: Array = []
		for j in range(21):
			var ph := ftop * float(j) / 20.0
			var rr := rc + (DOME_R - 0.02) * cos(ph)
			pts.append(c0 + rad * rr + Vector3(0, DOME_SPR + (DOME_R - 0.02) * sin(ph), 0))
			outs.append(-(rad * cos(ph) + Vector3.UP * sin(ph)))
			ups.append(tg)
		k.sweep(rib_mat, prof, pts, outs, ups, false, true, true)
	# oculus et lanternon (huit fenêtres lumineuses, coupolette : Dieu le Père)
	var yt := DOME_SPR + DOME_R * sin(ftop)
	k.lathe(gilt, PackedVector2Array([Vector2(LANT_R + 1.0, yt - 0.35), Vector2(LANT_R, yt - 0.1), Vector2(LANT_R, yt + 0.1)]), c0, 48)
	k.lathe(gold_band, PackedVector2Array([Vector2(LANT_R, yt + 1.35), Vector2(LANT_R, yt + 0.1)]), c0, 48)
	_ring_text("S PETRI GLORIAE SIXTVS PP V A MDXC PONTIF V", LANT_R - 0.03, yt + 0.72, 0.62, Color(0.07, 0.11, 0.33), PI * 0.5)
	var lmap := func(u: float, v: float) -> Vector3:
		return V(cos(u / LANT_R) * LANT_R, v, sin(u / LANT_R) * LANT_R)
	var ln := func(u: float, _v: float) -> Vector3:
		return Vector3(-cos(u / LANT_R), 0, -sin(u / LANT_R))
	var lh: Array = []
	for i in range(8):
		var am := TAU * (float(i) + 0.5) / 8.0
		lh.append(_hole(am * LANT_R - 0.65, am * LANT_R + 0.65, yt + 1.8, yt + 7.4, false))
	k.pwall(trav_in, lmap, ln, 0.0, TAU * LANT_R, yt + 1.35, _flat(yt + 9.0), lh, 0.5)
	for i in range(8):
		var am := TAU * (float(i) + 0.5) / 8.0
		_cyl_reveal(c0, LANT_R, LANT_R + 0.35, am, 0.65, yt + 1.8, yt + 7.4)
		var o := Vector3(cos(am), 0, sin(am))
		var t := Vector3(-sin(am), 0, cos(am))
		var rg := LANT_R + 0.35
		k.quad_f(glow, c0 + o * rg - t * 0.72 + Vector3(0, yt + 1.8, 0), c0 + o * rg + t * 0.72 + Vector3(0, yt + 1.8, 0),
			c0 + o * rg + t * 0.72 + Vector3(0, yt + 7.4, 0), c0 + o * rg - t * 0.72 + Vector3(0, yt + 7.4, 0), -o)
	_lathe_in(trav_in, ArchKit.cornice_profile(0.6, 0.35), LANT_R, yt + 9.0, c0, 0.0, TAU, 32)
	var lp := PackedVector2Array()
	for i in range(12, -1, -1):
		var f2 := PI * 0.5 * float(i) / 12.0
		lp.append(Vector2(LANT_R * cos(f2), yt + 9.6 + LANT_R * sin(f2)))
	mosaic_lant.set_shader_parameter("center", V(0, yt + 9.6, 0))
	k.lathe(mosaic_lant, lp, c0, 32)
	_omni(V(0, 30.0, 0), 40.0, 1.1)
	_omni(V(0, 86.0, 0), 40.0, 0.7)
	_ev("Tambour et calotte (intérieur)", V(0, 80, 0), Vector3(44, 70, 44), "inferred", ["spb_measures", "spb_tour", "vat_dome"],
		"Diamètre intérieur 41,5-42,6 m ; seize fenêtres entre des pilastres jumelés (percées : la lumière du jour entre) ; seize nervures et fuseaux de mosaïque (1603-1612) en six registres ; inscription « TV ES PETRVS... » dans la frise ; petite voûte du lanternon à 117,6 m. Courbe de la calotte et figures des mosaïques : déduites et stylisées.")


## Inscription sur un anneau (lettres posées une à une, tournées vers l'axe).
func _ring_text(text: String, r: float, y: float, h: float, col: Color, start: float) -> void:
	var n := text.length()
	for i in range(n):
		var ch := text.substr(i, 1)
		if ch == " ":
			continue
		var a := start + TAU * (float(i) + 0.5) / float(n)
		var o := Vector3(cos(a), 0, sin(a))
		var lbl := Label3D.new()
		lbl.text = ch
		lbl.font_size = 96
		lbl.pixel_size = h / 96.0
		lbl.modulate = col
		lbl.outline_size = 0
		lbl.shaded = true
		lbl.double_sided = false
		var z := -o
		var x := Vector3.UP.cross(z)
		lbl.transform = Transform3D(Basis(x, Vector3.UP, z), V(o.x * r, y, o.z * r))
		root.add_child(lbl)


# ================================================================ nef de Maderno

func _nave() -> void:
	var axis_ref := func(m: Vector3) -> Vector3:
		return Vector3(m.x, m.y, az)
	var lun: Array = []
	for b in BAYS:
		lun.append({"u": b, "w": WL, "side": 1.0})
		lun.append({"u": b, "w": WL, "side": -1.0})
	for s in [-1.0, 1.0]:
		var sf := float(s)
		var n3 := Vector3(0, 0, -sf)
		var map := func(u: float, v: float) -> Vector3:
			return V(u, v, sf * HWN)
		var holes: Array = []
		for i in range(1, 4):
			holes.append(_hole(ARCADES[i][0], ARCADES[i][1], 0.0, ARC_SPR, true))
		k.pwall(trav_in, map, _cn(n3), CO, XE, 0.0, _flat(SPR), holes)
		var mapb := func(u: float, v: float) -> Vector3:
			return V(u, v, sf * NP)
		k.pwall(trav_in, mapb, _cn(-n3), CO, XE, 0.0, _flat(ARC_SPR), holes)
		for h in holes:
			k.reveal(trav_in, map, h, -n3, NP - HWN)
			_archivolt(map, h, n3)
			_archivolt(mapb, h, -n3)
			_col_box(float(h["u0"]), float(h["u1"]), sf * HWN, sf * NP, ARC_SPR + ARC_R, SPR + 8.0)
		for pr in PIERS:
			var p0: float = pr[0]
			var p1: float = pr[1]
			_col_box(p0, p1, sf * HWN, sf * NP, 0.0, SPR + 8.0)
			var c := (p0 + p1) * 0.5
			var along := Vector3.UP.cross(n3)
			if p1 - p0 > 7.0:
				for e in [-1.0, 1.0]:
					_pil(map.call(c + float(e) * 2.6, PED), n3, 2.6, PIL_TOP - PED, 0.45)
				# niches superposées entre les pilastres (vides en 1626 : statues des fondateurs au XVIIIe siècle)
				k.window(trav_in, trav_dk, map.call(c, 3.6), n3, along, 1.6, 4.4, "tri", true, 0.24)
				k.window(trav_in, trav_dk, map.call(c, 13.2), n3, along, 1.5, 3.6, "seg", true, 0.22)
			else:
				_pil(map.call(c, PED), n3, 2.6, PIL_TOP - PED, 0.45)
		var gaps: Array = []
		for h in holes:
			gaps.append([h["u0"], h["u1"]])
		_orders(map, CO, XE, axis_ref, gaps)
		# tympans des lunettes et leurs fenêtres
		for b in BAYS:
			var bf := float(b)
			var hw := _hole(bf - 1.8, bf + 1.8, SPR + 0.6, SPR + 3.2, true)
			k.pwall(trav_in, map, _cn(n3), bf - WL, bf + WL, SPR, _semi(bf, WL, SPR), [hw], 0.4)
			_flat_window(map, hw, -n3, 0.9)
		# ressaut entre la travée de Michel-Ange (23,70 m) et la nef de Maderno (25,7 m)
		k.quad_f(trav_in, V(CO, 0, sf * HW), V(CO, 0, sf * HWN), V(CO, SPR, sf * HWN), V(CO, SPR, sf * HW), Vector3.LEFT)
	for j in range(24):
		var t0 := PI * float(j) / 24.0
		var t1 := PI * float(j + 1) / 24.0
		k.quad_f(stucco, V(CO, SPR + sin(t0) * HW, cos(t0) * HW), V(CO, SPR + sin(t1) * HW, cos(t1) * HW),
			V(CO, SPR + sin(t1) * HWN, cos(t1) * HWN), V(CO, SPR + sin(t0) * HWN, cos(t0) * HWN), Vector3.LEFT)
	# voûte à lunettes, cassettes et arcs doubleaux au droit des piliers
	var o := V(0, SPR, 0)
	k.barrel(stucco, o, Vector3.RIGHT, Vector3.BACK, HWN, CO, XE, lun, 32)
	_coffers(o, Vector3.RIGHT, Vector3.BACK, HWN, CO + 2.0, XE, lun)
	for pr in PIERS:
		_band(o, Vector3.RIGHT, Vector3.BACK, HWN, (float(pr[0]) + float(pr[1])) * 0.5, 4.2, 0.35)
	_floor_rect(CO, XE, -HWN, HWN)
	for i in range(1, 4):
		for s in [-1.0, 1.0]:
			_floor_rect(ARCADES[i][0], ARCADES[i][1], float(s) * HWN, float(s) * NP)
	for b in BAYS:
		_omni(V(b, 26.0, 0), 26.0, 0.55)
	_omni(V(33.0, 22.0, 0), 20.0, 0.4)
	_ev("Nef de Maderno (1607-1615)", V((CO + XE) * 0.5, 23, 0), Vector3(XE - CO, 46, 2.0 * HWN), "documented", ["spb_measures", "spb_tour", "vs_interior", "ral_story"],
		"Trois travées ; 25,7 m de large, voûte à 45,5 m sous clef, pilastres de 24,80 m, arcades de 13 × 23 m. En 1626 : voûte blanche (stucs dorés en 1780), piliers sans les médaillons et putti d'Innocent X (1647-1649), niches vides. Forme des lunettes et dessin des cassettes : déduits.")


# ================================================================ bas-côtés et chapelles latérales

func _aisles() -> void:
	var chap_names := {-1.0: ["Chapelle du Saint-Sacrement", "Chapelle Saint-Sébastien", "Chapelle de la Pietà"],
		1.0: ["Chapelle du Chœur", "Chapelle de la Présentation", "Baptistère"]}
	for s in [-1.0, 1.0]:
		var sf := float(s)
		var zc := sf * AC
		var n3 := Vector3(0, 0, -sf)
		var map := func(u: float, v: float) -> Vector3:
			return V(u, v, sf * AO)
		var top := func(u: float) -> float:
			for b in BAYS:
				var du := u - float(b)
				if absf(du) < ARC_R:
					return ARC_SPR + sqrt(ARC_R * ARC_R - du * du)
			return ARC_SPR
		var holes: Array = []
		for i in range(3):
			var b := float(BAYS[i])
			var hw: float = CHAP_HW[i]
			holes.append(_hole(b - hw, b + hw, 0.0, CHAP_SPR, true))
		k.pwall(trav_in, map, _cn(n3), CO, XE, 0.0, top, holes, 0.5)
		for h in holes:
			k.reveal(trav_in, map, h, -n3, 0.8)
			_archivolt(map, h, n3)
		var cref := func(m: Vector3) -> Vector3:
			return Vector3(m.x, m.y, az + zc)
		_sweep_in(trav_in, ArchKit.cornice_profile(0.5, 0.35), [map.call(CO, ARC_SPR - 0.5), map.call(XE, ARC_SPR - 0.5)], cref)
		for pr in PIERS:
			var mb := func(u: float, v: float) -> Vector3:
				return V(u, v, sf * NP)
			_sweep_in(trav_in, ArchKit.cornice_profile(0.5, 0.35), [mb.call(pr[0], ARC_SPR - 0.5), mb.call(pr[1], ARC_SPR - 0.5)], cref)
			k.barrel(stucco, V(0, ARC_SPR, zc), Vector3.RIGHT, Vector3.BACK, AISLE_R, pr[0], pr[1])
		for i in range(3):
			var b := float(BAYS[i])
			_sail(Vector2(b, zc), ARC_R, AISLE_R, ARC_SPR, 4.4, 25.5)
			_omni(V(b, 14.0, zc), 12.0, 0.25)
			_chapel(b, sf, CHAP_HW[i], i, String(chap_names[sf][i]))
		_floor_rect(CO, XE, sf * NP, sf * AO)
		# massifs entre les chapelles (jusqu'au mur extérieur)
		var xs: Array = [CO]
		for i in range(3):
			xs.append(float(BAYS[i]) - float(CHAP_HW[i]))
			xs.append(float(BAYS[i]) + float(CHAP_HW[i]))
		xs.append(XE)
		for i in range(0, xs.size(), 2):
			_col_box(xs[i], xs[i + 1], sf * AO, sf * 41.5, 0.0, 34.0)
		_ev("Bas-côté " + ("nord" if sf < 0.0 else "sud"), V((CO + XE) * 0.5, 12, zc), Vector3(XE - CO, 24, 2.0 * AISLE_R), "inferred",
			["spb_tour", "spb_measures"], "10,18 m de large, arcs de 22,90 m ; petites coupoles sur pendentifs et lanternons au droit des arcades. Coupoles rondes ici (elles sont ovales) ; hauteurs déduites.")


func _chapel(b: float, s: float, hw: float, idx: int, name: String) -> void:
	var z0 := s * (AO + 0.8)
	var z1 := s * CH
	var zlo := minf(z0, z1)
	var zhi := maxf(z0, z1)
	for e in [-1.0, 1.0]:
		var ef := float(e)
		var map := func(u: float, v: float) -> Vector3:
			return V(b + ef * hw, v, u)
		k.pwall(trav_in, map, _cn(Vector3(-ef, 0, 0)), zlo, zhi, 0.0, _flat(CHAP_SPR), [])
		var cref := func(_m: Vector3) -> Vector3:
			return V(b, 0, (z0 + z1) * 0.5)
		_sweep_in(trav_in, ArchKit.cornice_profile(0.5, 0.3), [map.call(zlo, CHAP_SPR - 0.5), map.call(zhi, CHAP_SPR - 0.5)], cref)
	var mapk := func(u: float, v: float) -> Vector3:
		return V(u, v, z1)
	var win := _hole(b - 1.0, b + 1.0, CHAP_SPR + 0.4, CHAP_SPR + 1.4, true)
	k.pwall(trav_in, mapk, _cn(Vector3(0, 0, -s)), b - hw, b + hw, 0.0, _semi(b, hw, CHAP_SPR), [win], 0.4)
	_flat_window(mapk, win, Vector3(0, 0, s), 0.6)
	k.barrel(stucco, V(b, CHAP_SPR, 0), Vector3.BACK, Vector3.RIGHT, hw, zlo, zhi)
	_aedicule(V(b, 0, z1), Vector3(0, 0, -s), minf(4.4, hw * 0.95), null if name == "Chapelle du Chœur" else canvases[idx % 3])
	_floor_rect(b - hw, b + hw, s * AO, z1)
	_col_box(b - hw, b + hw, z1, s * 41.5, 0.0, 30.0)
	_ev(name, V(b, 8, (z0 + z1) * 0.5), Vector3(2.0 * hw, 16, CH - AO), "inferred", ["spb_tour"],
		"Chapelle latérale de Maderno ; en 1626, autel à tableau peint (les mosaïques datent du XVIIIe siècle). Nom actuel ; dédicace et tableau de 1626 non vérifiés ; dimensions déduites.")


# ================================================================ revers de la façade intérieure et portes

func _entrance() -> void:
	var nmap := func(u: float, v: float) -> Vector3:
		return V(XE, v, u)
	var holes_n: Array = []
	var holes_a: Array = []
	for d in DOORS:
		var h := _hole(float(d[0]) - float(d[1]) * 0.5, float(d[0]) + float(d[1]) * 0.5, 0.0, float(d[2]), false)
		if absf(float(d[0])) < HWN:
			holes_n.append(h)
		else:
			holes_a.append(h)
	k.pwall(trav_in, nmap, _cn(Vector3.LEFT), -HWN, HWN, 0.0, _semi(0.0, HWN, SPR), holes_n, 0.5)
	for s in [-1.0, 1.0]:
		var sf := float(s)
		var hs: Array = []
		for h in holes_a:
			if signf(float(h["u0"])) == sf:
				hs.append(h)
		k.pwall(trav_in, nmap, _cn(Vector3.LEFT), minf(sf * NP, sf * AO), maxf(sf * NP, sf * AO), 0.0, _semi(sf * AC, AISLE_R, ARC_SPR), hs, 0.4)
	var pmap := func(u: float, v: float) -> Vector3:
		return V(XP, v, u)
	var all: Array = holes_n + holes_a
	k.pwall(trav_in, pmap, _cn(Vector3.RIGHT), -PZ, PZ, 0.0, _flat(PORT_SPR), all)
	for h in all:
		k.reveal(trav_in, nmap, h, Vector3.RIGHT, XP - XE)
		var zc := (float(h["u0"]) + float(h["u1"])) * 0.5
		var wd := float(h["u1"]) - float(h["u0"])
		var hh: float = h["v1"]
		k.window(trav_in, trav_dk, V(XE, 0, zc), Vector3.LEFT, Vector3.UP.cross(Vector3.LEFT), wd, hh, "seg" if absf(zc) < 1.0 else "tri", false, 0.5, false)
		k.window(trav_in, trav_dk, V(XP, 0, zc), Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT), wd, hh, "tri" if absf(zc) < 1.0 else "seg", false, 0.55, false)
		_floor_rect(XE, XP, float(h["u0"]), float(h["u1"]))
		_col_box(XE, XP, float(h["u0"]), float(h["u1"]), hh, 34.0)
	# trumeaux entre les portes (collisions)
	var zs: Array = [-PZ - 2.0]
	var sorted_h := all.duplicate()
	sorted_h.sort_custom(func(p, q): return float(p["u0"]) < float(q["u0"]))
	for h in sorted_h:
		zs.append(h["u0"])
		zs.append(h["u1"])
	zs.append(PZ + 2.0)
	for i in range(0, zs.size(), 2):
		_col_box(XE, XP, zs[i], zs[i + 1], 0.0, 34.0)
	# la Navicella de Giotto, au revers de la façade (première place de la mosaïque dans la nouvelle basilique)
	var nv := w._sh("res://shaders/mosaic.gdshader", {"center": V(XE - 0.06, 15.6, 0), "mode": 3, "radius": 6.7, "height": 4.6,
		"axis_u": Vector3(0, 0, -1), "axis_v": Vector3.UP})
	k.quad_f(nv, V(XE - 0.06, 11.0, 6.7), V(XE - 0.06, 11.0, -6.7), V(XE - 0.06, 20.2, -6.7), V(XE - 0.06, 20.2, 6.7), Vector3.LEFT)
	k.sweep_frame(gilt, ArchKit.frame_profile(0.35, 0.18), [V(XE, 11.0, 6.7), V(XE, 20.2, 6.7), V(XE, 20.2, -6.7), V(XE, 11.0, -6.7)],
		Vector3.LEFT, V(XE, 15.6, 0), true)
	_ev("La Navicella (Giotto)", V(XE - 0.5, 15.6, 0), Vector3(1, 9.2, 13.4), "inferred", ["romanchurches_sp"],
		"Mosaïque de la vieille basilique, d'abord placée au revers de la façade dans la nef neuve (date et place exactes : déduites ; elle passe ensuite au portique). Image stylisée.")


func _doors() -> void:
	# porte de Filarete : vantaux de bronze qui s'ouvrent vers la nef à l'approche
	var door := BasilicaDoor.new()
	door.name = "PorteFilarete"
	root.add_child(door)
	door.transform = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), V(XE + 0.35, 0, 0))
	door.setup(3.6, 7.4, 0.22, bronze, bronze_dk, 2)
	_ev("Porte de Filarete (1433-1445, posée en 1619)", V(XE + 0.4, 3.7, 0), Vector3(1, 7.4, 3.6), "documented", ["brit_filarete", "time_doors"],
		"Porte de bronze de la vieille basilique, agrandie sous Paul V pour le portail central (1619). S'ouvre quand on approche. Reliefs simplifiés.")
	# portes de chêne (fermées) et Porte Sainte murée
	for d in DOORS:
		var z: float = d[0]
		var wd: float = d[1]
		var hh: float = d[2]
		if absf(z) < 1.0:
			continue
		if z < -20.0:
			for x in [XP - 0.3, XE + 0.3]:
				k.box(w.mats["brick"], V(x, hh * 0.5, z), Vector3(0.5, hh, wd))
			k.box(gilt, V(XP - 0.03, hh * 0.55, z), Vector3(0.08, 2.2, 0.18))
			k.box(gilt, V(XP - 0.03, hh * 0.55 + 0.4, z), Vector3(0.08, 0.18, 1.3))
			_col_box(XE, XP, z - wd * 0.5, z + wd * 0.5, 0.0, hh)
			_ev("Porte Sainte (murée)", V(XP, hh * 0.5, z), Vector3(1, hh, wd), "documented", ["spb_tour"],
				"Murée à la fin du jubilé de 1625 jusqu'au jubilé suivant ; le mur de briques porte une croix.")
			continue
		var xm := (XE + XP) * 0.5
		k.box(wood, V(xm, hh * 0.5, z), Vector3(0.2, hh, wd))
		for face in [-1.0, 1.0]:
			for row in range(4):
				for col in [-1.0, 1.0]:
					k.box(wood, V(xm + float(face) * 0.12, hh * (0.14 + 0.23 * float(row)), z + float(col) * wd * 0.24), Vector3(0.05, hh * 0.18, wd * 0.36))
		_col_box(xm - 0.15, xm + 0.15, z - wd * 0.5, z + wd * 0.5, 0.0, hh)


# ================================================================ portique de Maderno (1608-1612)

func _portico() -> void:
	var emap := func(u: float, v: float) -> Vector3:
		return V(XQ, v, u)
	var holes: Array = []
	for f in FACADE_OPEN:
		holes.append(_hole(float(f[0]) - float(f[1]) * 0.5, float(f[0]) + float(f[1]) * 0.5, 0.0, float(f[2]), false))
	k.pwall(trav_in, emap, _cn(Vector3.LEFT), -PZ, PZ, 0.0, _flat(PORT_SPR), holes)
	for i in range(FACADE_OPEN.size()):
		var f: Array = FACADE_OPEN[i]
		var h: Dictionary = holes[i]
		var front: float = StPeters1626.XF + (2.2 if bool(f[3]) else 0.0)
		k.reveal(trav_in, emap, h, Vector3.RIGHT, front - XQ)
		k.window(trav_in, trav_dk, V(XQ, 0, f[0]), Vector3.LEFT, Vector3.UP.cross(Vector3.LEFT), f[1], f[2], "none", false, 0.45, false)
		_floor_rect(XQ, StPeters1626.XF, float(h["u0"]), float(h["u1"]))
		_col_box(XQ, front, float(h["u0"]), float(h["u1"]), float(f[2]), 45.0)
	# piles de la façade entre les baies (collisions) ; avant-corps
	var zs: Array = [-57.35]
	var hs := holes.duplicate()
	hs.sort_custom(func(p, q): return float(p["u0"]) < float(q["u0"]))
	for h in hs:
		zs.append(h["u0"])
		zs.append(h["u1"])
	zs.append(57.35)
	for i in range(0, zs.size(), 2):
		_col_box(XQ, StPeters1626.XF, zs[i], zs[i + 1], 0.0, 45.0)
		var za := maxf(float(zs[i]), -15.5)
		var zb := minf(float(zs[i + 1]), 15.5)
		if zb - za > 0.1:
			_col_box(StPeters1626.XF, StPeters1626.XF + 2.2, za, zb, 0.0, 43.0)
	# extrémités du portique et massifs latéraux
	for e in [-1.0, 1.0]:
		var ef := float(e)
		var map := func(u: float, v: float) -> Vector3:
			return V(u, v, ef * PZ)
		k.pwall(trav_in, map, _cn(Vector3(0, 0, -ef)), XP, XQ, 0.0, _semi(PX, PORT_R, PORT_SPR), [], 0.4)
		k.window(trav_in, trav_dk, V(PX, 1.0, ef * PZ), Vector3(0, 0, -ef), Vector3.UP.cross(Vector3(0, 0, -ef)), 3.6, 7.5, "tri", true, 0.4)
		_col_box(XE, XQ, ef * PZ, ef * 57.35, 0.0, 45.0)
	# berceau à cassettes, corniches, pilastres
	var o := V(PX, PORT_SPR, 0)
	k.barrel(stucco, o, Vector3.BACK, Vector3.RIGHT, PORT_R, -PZ, PZ)
	_coffers(o, Vector3.BACK, Vector3.RIGHT, PORT_R, -PZ + 0.5, PZ - 0.5)
	var cref := func(m: Vector3) -> Vector3:
		return Vector3(ax + PX, m.y, m.z)
	for x in [XP, XQ]:
		_sweep_in(trav_in, ArchKit.cornice_profile(1.0, 0.6), [V(x, PORT_SPR - 1.0, -PZ), V(x, PORT_SPR - 1.0, PZ)], cref)
		var out := Vector3.RIGHT if x == XP else Vector3.LEFT
		var zp := [4.3, 14.0, 18.5, 29.0, 33.5] if x == XP else [5.05, 14.15, 24.0, 29.0, 33.5]
		for z in zp:
			for e in [-1.0, 1.0]:
				_pil(V(x, 0.0, float(z) * float(e)), out, 1.4, PORT_SPR - 1.0, 0.3)
	_floor_rect(XP, XQ, -PZ, PZ)
	_omni(V(PX, 12.0, -18.0), 22.0, 0.45)
	_omni(V(PX, 12.0, 18.0), 22.0, 0.45)
	_ev("Portique de Maderno (1608-1612)", V(PX, 10, 0), Vector3(XQ - XP, 20, 2.0 * PZ), "documented", ["spb_tour", "romeartlover_vasi"],
		"71 × 13 × 20 m ; berceau à stucs (armes de Paul V, vie de saint Pierre) rendus ici par des cassettes ; cinq baies vers la place et cinq portes vers la basilique. Le pavement de marbres précieux (Clément X) et la statue de Constantin (1670) n'existent pas encore.")


# ================================================================ lumière, sondes, zones

func _omni(pos: Vector3, rng: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.light_energy = energy
	l.light_specular = 0.25
	l.light_cull_mask = 2
	l.shadow_enabled = false
	root.add_child(l)
	light.day_lights.append([l, energy])


func _probe(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var p := ReflectionProbe.new()
	var a := minf(x0, x1)
	var b := maxf(x0, x1)
	var c := minf(z0, z1)
	var d := maxf(z0, z1)
	p.position = V((a + b) * 0.5, (y0 + y1) * 0.5, (c + d) * 0.5)
	p.size = Vector3(b - a, y1 - y0, d - c)
	p.interior = true
	p.box_projection = true
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = Color(0.93, 0.85, 0.72)
	p.ambient_color_energy = 0.5
	p.blend_distance = 1.5
	root.add_child(p)
	light.probes.append(p)


func _lights_and_probes() -> void:
	var yt := 42.7
	_probe(PO, XP, -40.0, 40.0, -2.0, yt)
	_probe(XP, StPeters1626.XF - 0.3, -PZ - 0.5, PZ + 0.5, -2.0, 21.0)
	_probe(-PO, PO, -PO, PO, -2.0, yt)
	_probe(-12.4, 12.4, -69.0, -PO, -2.0, yt)
	_probe(-12.4, 12.4, PO, 69.0, -2.0, yt)
	_probe(-69.0, -PO, -12.4, 12.4, -2.0, yt)
	for q in QUADS:
		var sx: float = q[0]
		var sz: float = q[1]
		_probe(sx * PO, sx * CO, sz * HW, sz * CO, -2.0, yt)
		_probe(sx * HW, sx * PO, sz * PO, sz * CO, -2.0, yt)
	for d in [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_omni(V2(d * 52.0, 22.0), 24.0, 0.6)


func _zones_and_sources() -> void:
	var pack := sp.pack
	var zl: Array = pack.data.get("zones", [])
	var ins := [
		{"name": "Saint-Pierre — portique", "rect": [ax + XP, az - PZ, XQ - XP + 13.0, 2.0 * PZ]},
		{"name": "Saint-Pierre — croisée et Confession", "rect": [ax - A, az - A, 2.0 * A, 2.0 * A]},
		{"name": "Saint-Pierre — nef de Maderno", "rect": [ax + A, az - HWN, XP - A, 2.0 * HWN]},
		{"name": "Saint-Pierre — bas-côté nord", "rect": [ax + CO, az - CH, XP - CO, CH - HWN]},
		{"name": "Saint-Pierre — bas-côté sud", "rect": [ax + CO, az + HWN, XP - CO, CH - HWN]},
		{"name": "Saint-Pierre — transept nord", "rect": [ax - HW, az - 69.0, 2.0 * HW, 69.0 - A]},
		{"name": "Saint-Pierre — transept sud", "rect": [ax - HW, az + A, 2.0 * HW, 69.0 - A]},
		{"name": "Saint-Pierre — tribune", "rect": [ax - 69.0, az - HW, 69.0 - A, 2.0 * HW]},
		{"name": "Saint-Pierre — chapelles de Michel-Ange", "rect": [ax - CO, az - CO, 2.0 * CO, 2.0 * CO]},
	]
	for i in range(ins.size()):
		zl.insert(i, ins[i])
	pack.data["zones"] = zl
	# point de jeu : parvis devant la porte centrale (touche F6)
	var door_pt := V(StPeters1626.XF + 8.0, 0.3, 0.0)
	var pts: Dictionary = pack.data.get("points", {})
	pts["st_peters_door"] = [door_pt.x, door_pt.y, door_pt.z]
	pack.data["points"] = pts

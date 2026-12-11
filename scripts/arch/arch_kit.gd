class_name ArchKit
extends RefCounted
## Boîte à outils de géométrie architecturale.
##
## Toutes les pièces sont de vrais maillages : moulures balayées le long d'un tracé (profils en doucine, quart-de-rond,
## filets...), surfaces de révolution (bases, fûts galbés et cannelés, balustres, coupoles), surfaces paramétriques
## (feuilles d'acanthe, coques de coupole), frontons, encadrements, balustrades.
## La géométrie est regroupée par matériau dans quelques maillages ; les pièces répétées (colonnes, balustres, statues)
## sont construites une fois puis instanciées (MultiMesh).
##
## Conventions des profils : Vector2(u, v) ; u = saillie vers l'extérieur (hors du mur), v = hauteur (ou direction
## « montante » de la moulure). Les profils sont donnés de bas en haut.

var parent: Node3D
var _b: Dictionary = {}
var _bd: Dictionary = {}          # lot « détail » : visible jusqu'à detail_range
var _bf: Dictionary = {}          # lot « lointain » : remplaçants simples au-delà de detail_range
var _inst: Dictionary = {}
var tris := 0
## Niveaux de détail : si > 0, les fenêtres, balustres, archivoltes et pièces répétées ne sont affichés que jusqu'à
## cette distance ; au-delà, des remplaçants simples (baies sombres, colonnes lisses) prennent le relais.
var detail_range := 0.0
var _in_detail := 0
var _far_mode := false
## Décalage appliqué à toute la géométrie d'un matériau donné (ex. encadrements de fenêtre en saillie).
var mat_offset: Dictionary = {}


func _init(p: Node3D = null) -> void:
	parent = p


# ================================================================ bas niveau

func st(mat: Material) -> SurfaceTool:
	var d := _b
	if _far_mode:
		d = _bf
	elif _in_detail > 0 and detail_range > 0.0:
		d = _bd
	if not d.has(mat):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		d[mat] = s
	return d[mat]


## Exécute `f` en écrivant dans le lot « détail ».
func in_detail(f: Callable) -> void:
	_in_detail += 1
	f.call()
	_in_detail -= 1


## Exécute `f` en écrivant dans le lot « lointain » (seulement si les niveaux de détail sont actifs).
func in_far(f: Callable) -> void:
	if detail_range <= 0.0:
		return
	_far_mode = true
	f.call()
	_far_mode = false


## Triangle avec normales par sommet ; l'ordre est corrigé d'après la normale moyenne (Godot : face avant = horaire).
func tri(mat: Material, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if not mat_offset.is_empty() and mat_offset.has(mat):
		var off: Vector3 = mat_offset[mat]
		a += off
		b += off
		c += off
	var s := st(mat)
	tris += 1
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		s.set_normal(na); s.add_vertex(a)
		s.set_normal(nc); s.add_vertex(c)
		s.set_normal(nb); s.add_vertex(b)
	else:
		s.set_normal(na); s.add_vertex(a)
		s.set_normal(nb); s.add_vertex(b)
		s.set_normal(nc); s.add_vertex(c)


func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	tri(mat, a, b, c, na, nb, nc)
	tri(mat, a, c, d, na, nc, nd)


func quad_f(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	quad(mat, a, b, c, d, n, n, n, n)


## Polygone plan (convexe ou non) : triangulé.
func poly(mat: Material, pts: PackedVector3Array, n: Vector3) -> void:
	if pts.size() < 3:
		return
	var t1 := (pts[1] - pts[0]).normalized()
	var t2 := n.cross(t1).normalized()
	var p2 := PackedVector2Array()
	for p in pts:
		p2.append(Vector2((p - pts[0]).dot(t1), (p - pts[0]).dot(t2)))
	var idx := Geometry2D.triangulate_polygon(p2)
	for i in range(0, idx.size(), 3):
		tri(mat, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], n, n, n)


## Boîte orientée : centre, axes unitaires (x, y, z) et demi-tailles.
func box(mat: Material, c: Vector3, size: Vector3, basis: Basis = Basis()) -> void:
	var ex := basis.x.normalized() * size.x * 0.5
	var ey := basis.y.normalized() * size.y * 0.5
	var ez := basis.z.normalized() * size.z * 0.5
	for f in [[ex, ey, ez], [-ex, ey, -ez], [ez, ey, -ex], [-ez, ey, ex], [ey, -ez, ex], [-ey, ez, ex]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cc: Vector3 = c + n
		quad_f(mat, cc - u - v, cc + u - v, cc + u + v, cc - u + v, n.normalized())


## Prisme triangulaire (fronton plein, couvre-joint) : triangle (a, b, apex) extrudé selon `depth_dir`.
func prism(mat: Material, a: Vector3, b: Vector3, apex: Vector3, depth_dir: Vector3) -> void:
	var n := (b - a).cross(apex - a).normalized()
	if n.dot(depth_dir) > 0.0:
		n = -n
	tri(mat, a, b, apex, n, n, n)
	tri(mat, a + depth_dir, b + depth_dir, apex + depth_dir, -n, -n, -n)
	for e in [[a, b], [b, apex], [apex, a]]:
		var p0: Vector3 = e[0]
		var p1: Vector3 = e[1]
		var mid := (p0 + p1) * 0.5 + depth_dir * 0.5
		var cen := (a + b + apex) / 3.0 + depth_dir * 0.5
		var en := (p1 - p0).cross(depth_dir).normalized()
		if en.dot(mid - cen) < 0.0:
			en = -en
		quad_f(mat, p0, p1, p1 + depth_dir, p0 + depth_dir, en)


# ================================================================ balayage de profils

## Balayage général : chaque point du tracé a sa propre direction « dehors » (outs, déjà corrigée en onglet) et
## « montante » (ups). Facettes plates le long du profil (arêtes vives des moulures), lissées le long du tracé si
## `smooth_path` (courbes).
func sweep(mat: Material, profile: PackedVector2Array, pts: Array, outs: Array, ups: Array, closed: bool = false,
		smooth_path: bool = false, caps: bool = true) -> void:
	var n := pts.size()
	if n < 2 or profile.size() < 2:
		return
	var rows: Array = []
	for i in range(n):
		var row := PackedVector3Array()
		var p: Vector3 = pts[i]
		var o: Vector3 = outs[i]
		var u: Vector3 = ups[i]
		for pr in profile:
			row.append(p + o * pr.x + u * pr.y)
		rows.append(row)
	var segs := n if closed else n - 1
	for i in range(segs):
		var j := (i + 1) % n
		var ra: PackedVector3Array = rows[i]
		var rb: PackedVector3Array = rows[j]
		var oi: Vector3 = (outs[i] as Vector3).normalized()
		var oj: Vector3 = (outs[j] as Vector3).normalized()
		var ui: Vector3 = (ups[i] as Vector3).normalized()
		var uj: Vector3 = (ups[j] as Vector3).normalized()
		var oseg := (oi + oj).normalized()
		var useg := (ui + uj).normalized()
		for k in range(profile.size() - 1):
			var d := profile[k + 1] - profile[k]
			if d.length_squared() < 1e-10:
				continue
			var nl := Vector2(d.y, -d.x).normalized()
			var na: Vector3
			var nb: Vector3
			if smooth_path:
				na = (oi * nl.x + ui * nl.y).normalized()
				nb = (oj * nl.x + uj * nl.y).normalized()
			else:
				na = (oseg * nl.x + useg * nl.y).normalized()
				nb = na
			quad(mat, ra[k], rb[k], rb[k + 1], ra[k + 1], na, nb, nb, na)
	if caps and not closed:
		for e in [0, n - 1]:
			var row: PackedVector3Array = rows[e]
			var tdir: Vector3 = (pts[1] - pts[0]) if e == 0 else (pts[n - 1] - pts[n - 2])
			var cap := PackedVector3Array(row)
			var p0: Vector3 = pts[e]
			var u0: Vector3 = ups[e]
			cap.append(p0 + u0 * profile[profile.size() - 1].y)
			cap.append(p0 + u0 * profile[0].y)
			poly(mat, cap, -tdir.normalized() if e == 0 else tdir.normalized())


## Moulure horizontale le long d'un mur (tracé dans le plan horizontal, `out` vers l'extérieur).
## Les coins sont traités en onglet. `out_ref` : point intérieur (pour orienter « dehors ») ou direction pour un tracé ouvert.
func sweep_wall(mat: Material, profile: PackedVector2Array, path: Array, closed: bool, inside_point: Vector3,
		smooth: bool = false) -> void:
	var n := path.size()
	var seg_out: Array
	if closed:
		seg_out = outward_normals(path, true)
	else:
		seg_out = []
		for i in range(n - 1):
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
			var o := Vector3(d.z, 0, -d.x)
			var mid := (a + b) * 0.5
			if o.dot(Vector3(mid.x - inside_point.x, 0, mid.z - inside_point.z)) < 0.0:
				o = -o
			seg_out.append(o)
	var segs := n if closed else n - 1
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
		var m := o0 + o1
		var k := 1.0 + o0.dot(o1)
		outs.append(m / k if k > 0.05 else o1)
		ups.append(Vector3.UP)
	sweep(mat, profile, path, outs, ups, closed, smooth)


## Normales extérieures des côtés d'un contour fermé (plan horizontal), d'après le sens de parcours :
## toutes les normales sont tournées du même côté, puis le côté est choisi par l'aire signée.
static func outward_normals(path: Array, closed: bool) -> Array:
	var n := path.size()
	var segs := n if closed else n - 1
	var area := 0.0
	for i in range(n):
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % n]
		area += a.x * b.z - b.x * a.z
	var sgn := 1.0 if area > 0.0 else -1.0
	var out: Array = []
	for i in range(segs):
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % n]
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		out.append(Vector3(d.z, 0, -d.x) * sgn)
	return out


## Moulure dans un plan vertical (encadrement de baie, archivolte) : tracé 3D dans le plan du mur,
## `wall_out` = normale du mur, la direction « montante » du profil s'écarte du centre `center`.
func sweep_frame(mat: Material, profile: PackedVector2Array, path: Array, wall_out: Vector3, center: Vector3,
		closed: bool = false, smooth: bool = false) -> void:
	var n := path.size()
	var segs := n if closed else n - 1
	var seg_v: Array = []
	for i in range(segs):
		var a: Vector3 = path[i]
		var b: Vector3 = path[(i + 1) % n]
		var d := (b - a).normalized()
		var v := wall_out.cross(d).normalized()
		if v.dot((a + b) * 0.5 - center) < 0.0:
			v = -v
		seg_v.append(v)
	var outs: Array = []
	var ups: Array = []
	for i in range(n):
		var v0: Vector3
		var v1: Vector3
		if closed:
			v0 = seg_v[(i - 1 + segs) % segs]
			v1 = seg_v[i % segs]
		else:
			v0 = seg_v[maxi(i - 1, 0)]
			v1 = seg_v[mini(i, segs - 1)]
		var k := 1.0 + v0.dot(v1)
		ups.append((v0 + v1) / k if k > 0.05 else v1)
		outs.append(wall_out)
	sweep(mat, profile, path, outs, ups, closed, smooth)


# ================================================================ révolution et surfaces paramétriques

## Surface de révolution autour de l'axe vertical passant par `c`. profil = Vector2(rayon, hauteur), de bas en haut.
func lathe(mat: Material, profile: PackedVector2Array, c: Vector3, segs: int = 24, a0: float = 0.0, a1: float = TAU) -> void:
	for s in range(segs):
		var t0 := a0 + (a1 - a0) * float(s) / float(segs)
		var t1 := a0 + (a1 - a0) * float(s + 1) / float(segs)
		var r0 := Vector3(cos(t0), 0, sin(t0))
		var r1 := Vector3(cos(t1), 0, sin(t1))
		for k in range(profile.size() - 1):
			var p := profile[k]
			var q := profile[k + 1]
			var d := q - p
			if d.length_squared() < 1e-10:
				continue
			var nl := Vector2(d.y, -d.x).normalized()
			var n0 := (r0 * nl.x + Vector3.UP * nl.y).normalized()
			var n1 := (r1 * nl.x + Vector3.UP * nl.y).normalized()
			quad(mat, c + r0 * p.x + Vector3.UP * p.y, c + r1 * p.x + Vector3.UP * p.y,
				c + r1 * q.x + Vector3.UP * q.y, c + r0 * q.x + Vector3.UP * q.y, n0, n1, n1, n0)


## Surface paramétrique f(u, v) -> point, u et v dans [0, 1]. Normales numériques, orientées vers `out_ref(u, v)`
## (un point « intérieur ») : la normale s'en éloigne.
func surface(mat: Material, f: Callable, nu: int, nv: int, inside: Callable) -> void:
	var grid: Array = []
	var norms: Array = []
	for i in range(nu + 1):
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for j in range(nv + 1):
			var u := float(i) / float(nu)
			var v := float(j) / float(nv)
			var p: Vector3 = f.call(u, v)
			var e := 0.002
			var pu: Vector3 = f.call(clampf(u + e, 0, 1), v) - f.call(clampf(u - e, 0, 1), v)
			var pv: Vector3 = f.call(u, clampf(v + e, 0, 1)) - f.call(u, clampf(v - e, 0, 1))
			var nn := pu.cross(pv).normalized()
			var ins: Vector3 = inside.call(u, v)
			if nn.dot(p - ins) < 0.0:
				nn = -nn
			row.append(p)
			nrow.append(nn)
		grid.append(row)
		norms.append(nrow)
	for i in range(nu):
		var ra: PackedVector3Array = grid[i]
		var rb: PackedVector3Array = grid[i + 1]
		var na: PackedVector3Array = norms[i]
		var nb: PackedVector3Array = norms[i + 1]
		for j in range(nv):
			quad(mat, ra[j], rb[j], rb[j + 1], ra[j + 1], na[j], nb[j], nb[j + 1], na[j + 1])


# ================================================================ profils types (mis à l'échelle)

static func scale_profile(pr: PackedVector2Array, su: float, sv: float, du: float = 0.0, dv: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pr:
		out.append(Vector2(p.x * su + du, p.y * sv + dv))
	return out


## Courbe (quart-de-rond, doucine) échantillonnée entre deux points du profil.
static func curve(a: Vector2, b: Vector2, kind: String, n: int = 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var s: float
		match kind:
			"ovolo":    # quart-de-rond convexe
				s = sin(t * PI * 0.5)
				out.append(Vector2(a.x + (b.x - a.x) * s, a.y + (b.y - a.y) * (1.0 - cos(t * PI * 0.5))))
				continue
			"cavetto":  # gorge concave
				out.append(Vector2(a.x + (b.x - a.x) * (1.0 - cos(t * PI * 0.5)), a.y + (b.y - a.y) * sin(t * PI * 0.5)))
				continue
			"cyma":     # doucine (S)
				s = 0.5 - 0.5 * cos(t * PI)
				out.append(Vector2(a.x + (b.x - a.x) * s, a.y + (b.y - a.y) * t))
				continue
			"torus":    # tore : demi-cercle vers l'extérieur
				var cx := (a.x + b.x) * 0.5
				var r := absf(b.y - a.y) * 0.5
				out.append(Vector2(cx + r * sin(t * PI), a.y + (b.y - a.y) * (0.5 - 0.5 * cos(t * PI))))
				continue
			_:
				s = t
		out.append(a.lerp(b, s))
	return out


static func _cat(parts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in parts:
		if p is Vector2:
			out.append(p)
		else:
			for q in (p as PackedVector2Array):
				out.append(q)
	return out


## Entablement corinthien de hauteur totale h (architrave à trois fasces, frise, corniche à denticules et larmier).
static func entablature_profile(h: float, corona_out: float = 0.42) -> PackedVector2Array:
	var s := h
	# La première fascia de l'architrave et la frise sont avancées de 0,6 % de la hauteur (environ 3 cm) : posées exactement dans
	# le plan du mur derrière elles, elles se disputaient chaque pixel avec lui (z-fighting : la frise scintillait entre le blanc
	# du travertin et le gris de l'appareil). La frise reste alignée sur la première fascia, comme dans l'ordre classique.
	var e := 0.006 * s
	return _cat([
		Vector2(e, 0.0), Vector2(e, 0.08 * s), Vector2(0.012 * s, 0.08 * s), Vector2(0.012 * s, 0.165 * s),
		Vector2(0.024 * s, 0.165 * s), Vector2(0.024 * s, 0.245 * s),
		curve(Vector2(0.024 * s, 0.245 * s), Vector2(0.06 * s, 0.29 * s), "cyma", 4),
		Vector2(0.06 * s, 0.30 * s), Vector2(e, 0.30 * s),                                         # filet, retour sur la frise
		Vector2(e, 0.57 * s),
		curve(Vector2(e, 0.57 * s), Vector2(0.05 * s, 0.62 * s), "ovolo", 4),                      # bandeau
		Vector2(0.05 * s, 0.63 * s), Vector2(0.08 * s, 0.63 * s), Vector2(0.08 * s, 0.70 * s),    # bande des denticules
		curve(Vector2(0.08 * s, 0.70 * s), Vector2(0.13 * s, 0.75 * s), "ovolo", 4),
		Vector2(0.15 * s, 0.76 * s), Vector2(corona_out * s, 0.80 * s),                            # sous-face (modillons)
		Vector2(corona_out * s, 0.90 * s),                                                         # larmier
		Vector2(corona_out * s + 0.012 * s, 0.90 * s),
		curve(Vector2(corona_out * s + 0.012 * s, 0.905 * s), Vector2(corona_out * s + 0.07 * s, 0.985 * s), "cyma", 5),
		Vector2(corona_out * s + 0.07 * s, 1.0 * s), Vector2(0.0, 1.0 * s)])


## Corniche simple (attique, couronnement) de hauteur h.
static func cornice_profile(h: float, proj: float) -> PackedVector2Array:
	return _cat([Vector2(0, 0), curve(Vector2(0, 0), Vector2(proj * 0.2, 0.2 * h), "ovolo", 3),
		Vector2(proj * 0.25, 0.25 * h), Vector2(proj * 0.25, 0.32 * h),
		curve(Vector2(proj * 0.25, 0.32 * h), Vector2(proj * 0.9, 0.55 * h), "cavetto", 4),
		Vector2(proj * 0.9, 0.75 * h), curve(Vector2(proj * 0.9, 0.78 * h), Vector2(proj, 0.97 * h), "cyma", 4),
		Vector2(proj, h), Vector2(0, h)])


## Socle mouluré (plinthe, base de mur) de hauteur h.
static func base_profile(h: float, proj: float) -> PackedVector2Array:
	return _cat([Vector2(proj, 0), Vector2(proj, 0.55 * h), curve(Vector2(proj, 0.55 * h), Vector2(proj * 0.55, 0.8 * h), "cyma", 4),
		Vector2(proj * 0.4, 0.82 * h), curve(Vector2(proj * 0.4, 0.85 * h), Vector2(proj * 0.15, h), "ovolo", 3),
		Vector2(0, h)])


## Encadrement de baie (chambranle) de largeur w et saillie p.
static func frame_profile(w: float, p: float) -> PackedVector2Array:
	return _cat([Vector2(0, 0), Vector2(p * 0.5, 0), Vector2(p * 0.5, 0.35 * w), Vector2(p * 0.7, 0.4 * w),
		Vector2(p * 0.7, 0.75 * w), curve(Vector2(p * 0.7, 0.75 * w), Vector2(p, 0.95 * w), "cyma", 3), Vector2(p, w), Vector2(0, w)])


# ================================================================ pièces tournées (maillages à instancier)

## Fût galbé et cannelé : rayon r0 en bas, r1 en haut (galbe à partir du tiers), `flutes` cannelures.
func fluted_shaft(mat: Material, base: Vector3, h: float, r0: float, r1: float, flutes: int = 24, ny: int = 8) -> void:
	var per := 6
	var na := flutes * per
	var depth := 0.06
	var radius := func(y: float) -> float:
		var t := y / h
		return r0 if t < 0.33 else lerpf(r0, r1, pow((t - 0.33) / 0.67, 1.4))
	var f := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ph := fposmod(u * float(flutes), 1.0)
		var g := 0.0
		if ph > 0.16 and ph < 0.84:
			g = sin((ph - 0.16) / 0.68 * PI)
		# les cannelures s'arrêtent avant les extrémités (rudentures absentes)
		var y := v * h
		var fade := smoothstep(0.0, 0.05, v) * smoothstep(1.0, 0.95, v)
		var r: float = radius.call(y) * (1.0 - depth * g * fade)
		return base + Vector3(cos(a) * r, y, sin(a) * r)
	var ins := func(_u: float, v: float) -> Vector3:
		return base + Vector3(0, v * h, 0)
	surface(mat, f, na, ny, ins)


## Base attique (plinthe carrée + tore, scotie, tore).
func attic_base(mat: Material, c: Vector3, r: float) -> void:
	var h := r * 1.0
	box(mat, c + Vector3(0, h * 0.18, 0), Vector3(r * 2.7, h * 0.36, r * 2.7))
	var pr := _cat([Vector2(r * 1.3, h * 0.36), curve(Vector2(r * 1.3, h * 0.36), Vector2(r * 1.3, h * 0.6), "torus", 6),
		Vector2(r * 1.12, h * 0.62), curve(Vector2(r * 1.12, h * 0.62), Vector2(r * 1.05, h * 0.78), "cavetto", 4),
		curve(Vector2(r * 1.12, h * 0.8), Vector2(r * 1.12, h * 0.95), "torus", 5), Vector2(r, h)])
	lathe(mat, pr, c, 28)


## Chapiteau corinthien de hauteur ~1,17 diamètre : corbeille, deux rangs de huit feuilles d'acanthe, caulicoles et
## volutes d'angle, abaque à côtés concaves.
func corinthian_capital(mat: Material, c: Vector3, r: float) -> void:
	var h := r * 2.33
	var bell_top := r * 1.18
	# corbeille
	lathe(mat, _cat([Vector2(r * 1.0, 0), Vector2(r * 1.02, h * 0.1), Vector2(r * 1.06, h * 0.5), Vector2(bell_top, h * 0.86),
		Vector2(bell_top * 1.06, h * 0.86), Vector2(bell_top * 1.06, h * 0.9), Vector2(0.0, h * 0.9)]), c, 24)
	# feuilles d'acanthe (deux rangs alternés)
	for row in range(2):
		var y0 := 0.0 if row == 0 else h * 0.2
		var lh := h * (0.42 if row == 0 else 0.42)
		for k in range(8):
			var ac := TAU * (float(k) + (0.5 if row == 1 else 0.0)) / 8.0
			_acanthus(mat, c, ac, r * (1.02 + 0.03 * row), y0, lh, TAU / 8.0 * 0.46, r * 0.35)
	# caulicoles et volutes aux angles (sous l'abaque)
	for k in range(4):
		var ac := TAU * (float(k) + 0.5) / 4.0
		var dir := Vector3(cos(ac), 0, sin(ac))
		var side := Vector3(-dir.z, 0, dir.x)
		var vc := c + dir * r * 1.3 + Vector3(0, h * 0.78, 0)
		var vr := r * 0.16
		var f := func(u: float, v: float) -> Vector3:
			var t := u * TAU * 1.15
			var rr := vr * (1.0 - 0.55 * u)
			var p := Vector3(0, sin(t) * rr, cos(t) * rr)
			return vc + dir * p.z + Vector3(0, p.y, 0) + side * ((v - 0.5) * r * 0.42)
		var ins := func(_u: float, v: float) -> Vector3:
			return vc + side * ((v - 0.5) * r * 0.42)
		surface(mat, f, 14, 2, ins)
		# tige montante vers la volute
		var g := func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var p := c + dir * lerpf(r * 1.05, r * 1.25, u) + Vector3(0, lerpf(h * 0.45, h * 0.74, u), 0)
			return p + side * cos(a) * r * 0.05 + Vector3(0, sin(a) * r * 0.05, 0)
		var gi := func(u: float, _v: float) -> Vector3:
			return c + dir * lerpf(r * 1.05, r * 1.25, u) + Vector3(0, lerpf(h * 0.45, h * 0.74, u), 0)
		surface(mat, g, 3, 6, gi)
	# abaque à côtés concaves, angles abattus, fleuron au milieu de chaque face
	var a_half := r * 1.42
	var pts := PackedVector3Array()
	var ab_y := h * 0.9
	for k in range(4):
		var ang := TAU * float(k) / 4.0
		var dx := Vector3(cos(ang), 0, sin(ang))
		var dz := Vector3(-sin(ang), 0, cos(ang))
		for i in range(7):
			var t := -1.0 + 2.0 * float(i) / 6.0
			var bulge := (1.0 - t * t) * r * 0.16
			pts.append(dx * (a_half - bulge) + dz * (t * a_half * 0.86))
	var top_pts := PackedVector3Array()
	var bot_pts := PackedVector3Array()
	for p in pts:
		bot_pts.append(c + p + Vector3(0, ab_y, 0))
		top_pts.append(c + p + Vector3(0, h, 0))
	for i in range(pts.size()):
		var j := (i + 1) % pts.size()
		var nn := ((pts[i] + pts[j]) * 0.5).normalized()
		quad_f(mat, bot_pts[i], bot_pts[j], top_pts[j], top_pts[i], nn)
	poly(mat, top_pts, Vector3.UP)
	for k in range(4):
		var ang2 := TAU * float(k) / 4.0
		var d2 := Vector3(cos(ang2), 0, sin(ang2))
		box(mat, c + d2 * (a_half - r * 0.12) + Vector3(0, h * 0.95, 0), Vector3(r * 0.22, r * 0.22, r * 0.22), Basis(Vector3.UP, -ang2))


## Feuille d'acanthe : surface courbée autour de la corbeille, pointe recourbée vers l'extérieur, bords lobés.
func _acanthus(mat: Material, c: Vector3, ang: float, r: float, y0: float, lh: float, half_w: float, curl: float) -> void:
	var f := func(u: float, v: float) -> Vector3:
		# u : largeur (-1..1), v : hauteur (0..1)
		var w := (u * 2.0 - 1.0)
		var lobes := 1.0 + 0.12 * sin(v * 18.0)
		var width := half_w * (1.0 - 0.75 * pow(v, 2.2)) * lobes
		var a := ang + w * width
		var out := r + curl * pow(v, 2.6) + r * 0.06 * (1.0 - w * w) - curl * 0.35 * pow(v, 6.0)
		var y := y0 + lh * (v - 0.25 * pow(v, 4.0))
		return c + Vector3(cos(a) * out, y, sin(a) * out)
	var ins := func(_u: float, v: float) -> Vector3:
		return c + Vector3(0, y0 + lh * v, 0)
	surface(mat, f, 6, 7, ins)


## Colonne corinthienne complète (base attique, fût cannelé galbé, chapiteau). Hauteur totale h, rayon inférieur r.
func corinthian_column(mat: Material, base: Vector3, h: float, r: float, fluted: bool = true) -> void:
	var hb := r
	var hc := r * 2.33
	attic_base(mat, base, r)
	var hs := h - hb - hc
	if fluted:
		fluted_shaft(mat, base + Vector3(0, hb, 0), hs, r, r * 0.86, 24, 10)
	else:
		lathe(mat, PackedVector2Array([Vector2(r, 0), Vector2(r, hs * 0.33), Vector2(r * 0.93, hs * 0.7), Vector2(r * 0.86, hs)]), base + Vector3(0, hb, 0), 24)
	# astragale
	lathe(mat, _cat([Vector2(r * 0.86, 0), curve(Vector2(r * 0.86, 0), Vector2(r * 0.86, r * 0.14), "torus", 4), Vector2(r * 0.86, r * 0.16)]),
		base + Vector3(0, hb + hs - r * 0.16, 0), 24)
	corinthian_capital(mat, base + Vector3(0, hb + hs, 0), r * 0.86)


## Pilastre corinthien plaqué contre un mur : `c` = pied du pilastre sur le nu du mur, `out` = normale du mur,
## `along` = direction du mur. Largeur w, saillie p, hauteur h (base, fût cannelé, chapiteau en relief).
func corinthian_pilaster(mat: Material, c: Vector3, out: Vector3, along: Vector3, w: float, h: float, p: float, fluted: bool = true) -> void:
	var hb := w * 0.5
	var hc := w * 1.17
	var hs := h - hb - hc
	var basis := Basis(along, Vector3.UP, out)
	# fût
	box(mat, c + out * p * 0.5 + Vector3(0, hb + hs * 0.5, 0), Vector3(w * 0.9, hs, p), basis)
	if fluted:
		var nfl := 7
		for i in range(nfl):
			var t := (float(i) + 0.5) / float(nfl) - 0.5
			box(mat, c + out * (p + 0.01) + along * (t * w * 0.78) + Vector3(0, hb + hs * 0.5, 0),
				Vector3(w * 0.045, hs * 0.92, w * 0.02), basis)
	# base moulurée sur trois côtés
	var bp := scale_profile(base_profile(hb, w * 0.08), 1.0, 1.0)
	var e := w * 0.45
	var path := [c - along * e + Vector3(0, 0, 0) - out * 0.001, c - along * e + out * p, c + along * e + out * p, c + along * e - out * 0.001]
	_pilaster_ring(mat, bp, path, c + out * p * 0.5)
	# chapiteau : corbeille en relief, deux rangs de feuilles, volutes, abaque
	var cy := hb + hs
	var cap_path := [c - along * e + Vector3(0, cy, 0), c - along * e + out * p + Vector3(0, cy, 0),
		c + along * e + out * p + Vector3(0, cy, 0), c + along * e + Vector3(0, cy, 0)]
	_pilaster_ring(mat, _cat([Vector2(0, 0), Vector2(w * 0.02, hc * 0.1), Vector2(w * 0.06, hc * 0.85), Vector2(w * 0.1, hc * 0.86),
		Vector2(w * 0.1, hc), Vector2(0, hc)]), cap_path, c + out * p * 0.5 + Vector3(0, cy, 0))
	for row in range(2):
		for i in range(3 - row):
			var t := (float(i) - (1.0 - row * 0.5)) * 0.33 + (0.0 if row == 0 else 0.0)
			var lc := c + out * (p + 0.01) + along * (t * w) + Vector3(0, cy + hc * (0.05 + 0.22 * row), 0)
			_flat_leaf(mat, lc, out, along, w * 0.3, hc * 0.45, w * 0.12)
	for sx in [-1.0, 1.0]:
		var vc := c + out * (p + w * 0.06) + along * (float(sx) * w * 0.42) + Vector3(0, cy + hc * 0.78, 0)
		var vr := w * 0.08
		var f := func(u: float, v: float) -> Vector3:
			var a := u * TAU * 1.1
			return vc + along * (float(sx) * cos(a) * vr * (1.0 - 0.5 * u)) + Vector3(0, sin(a) * vr * (1.0 - 0.5 * u), 0) - out * (v * w * 0.12)
		var ins := func(_u: float, v: float) -> Vector3:
			return vc - out * (v * w * 0.12)
		surface(mat, f, 10, 1, ins)
	box(mat, c + out * (p * 0.5 + w * 0.06) + Vector3(0, cy + hc * 0.95, 0), Vector3(w * 1.1, hc * 0.1, p + w * 0.12), basis)


func _pilaster_ring(mat: Material, profile: PackedVector2Array, path: Array, center: Vector3) -> void:
	var outs: Array = []
	var ups: Array = []
	var n := path.size()
	for i in range(n):
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, n - 1)]
		var d := (b - a)
		d.y = 0
		d = d.normalized()
		var o := Vector3(d.z, 0, -d.x)
		var cc := center
		cc.y = (path[i] as Vector3).y
		if o.dot((path[i] as Vector3) - cc) < 0.0:
			o = -o
		if i > 0 and i < n - 1:
			# coin : onglet à 45°
			var d0 := ((path[i] as Vector3) - (path[i - 1] as Vector3))
			d0.y = 0
			d0 = d0.normalized()
			var d1 := ((path[i + 1] as Vector3) - (path[i] as Vector3))
			d1.y = 0
			d1 = d1.normalized()
			var o0 := Vector3(d0.z, 0, -d0.x)
			var o1 := Vector3(d1.z, 0, -d1.x)
			if o0.dot((path[i] as Vector3) - cc) < 0.0:
				o0 = -o0
			if o1.dot((path[i] as Vector3) - cc) < 0.0:
				o1 = -o1
			o = (o0 + o1) / (1.0 + o0.dot(o1))
		outs.append(o)
		ups.append(Vector3.UP)
	sweep(mat, profile, path, outs, ups, false, false, false)


## Feuille en relief sur une surface plane (chapiteau de pilastre).
func _flat_leaf(mat: Material, c: Vector3, out: Vector3, along: Vector3, w: float, h: float, curl: float) -> void:
	var f := func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * w * 0.5 * (1.0 - 0.7 * pow(v, 2.0)) * (1.0 + 0.12 * sin(v * 16.0))
		return c + along * x + Vector3(0, v * h, 0) + out * (curl * pow(v, 2.5) + curl * 0.25 * (1.0 - pow(u * 2.0 - 1.0, 2.0)))
	var ins := func(_u: float, v: float) -> Vector3:
		return c + Vector3(0, v * h, 0) - out
	surface(mat, f, 4, 5, ins)


## Balustre tourné (hauteur h).
func baluster(mat: Material, c: Vector3, h: float) -> void:
	var r := h * 0.16
	lathe(mat, _cat([Vector2(r * 1.15, 0), Vector2(r * 1.15, h * 0.08), Vector2(r * 0.9, h * 0.1),
		curve(Vector2(r * 0.9, h * 0.12), Vector2(r * 1.1, h * 0.4), "ovolo", 4),
		curve(Vector2(r * 1.1, h * 0.4), Vector2(r * 0.45, h * 0.66), "cavetto", 4), Vector2(r * 0.45, h * 0.7),
		Vector2(r * 0.75, h * 0.74), Vector2(r * 0.55, h * 0.8), Vector2(r * 0.55, h * 0.88), Vector2(r * 1.05, h * 0.9),
		Vector2(r * 1.05, h), Vector2(0, h)]), c, 12)


## Statue drapée (silhouette de saint) de hauteur h, tournée vers `facing`. Simplifiée mais lisible à distance.
func statue(mat: Material, c: Vector3, h: float, facing: Vector3, with_cross: bool = false) -> void:
	var r := h * 0.12
	# robe et manteau
	lathe(mat, _cat([Vector2(r * 1.25, 0), Vector2(r * 1.3, h * 0.06), Vector2(r * 1.15, h * 0.3), Vector2(r * 0.95, h * 0.55),
		Vector2(r * 1.05, h * 0.72), Vector2(r * 1.2, h * 0.79), Vector2(r * 0.55, h * 0.84), Vector2(r * 0.4, h * 0.86)]), c, 14)
	# tête
	var hc := c + Vector3(0, h * 0.91, 0)
	var head := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var e := (v - 0.5) * PI
		return hc + Vector3(cos(a) * cos(e) * r * 0.62, sin(e) * r * 0.78, sin(a) * cos(e) * r * 0.62)
	var hin := func(_u: float, _v: float) -> Vector3:
		return hc
	surface(mat, head, 10, 6, hin)
	# bras levé (geste de bénédiction) et pli du manteau
	var side := Vector3(-facing.z, 0, facing.x).normalized()
	var sh := c + Vector3(0, h * 0.78, 0) + side * r * 1.0
	var hand := sh + facing * r * 0.9 + Vector3(0, h * 0.06, 0) + side * r * 0.4
	var arm := func(u: float, v: float) -> Vector3:
		var a := v * TAU
		var p := sh.lerp(hand, u)
		var ax2 := (hand - sh).normalized()
		var b1 := ax2.cross(Vector3.UP).normalized()
		var b2 := ax2.cross(b1).normalized()
		return p + (b1 * cos(a) + b2 * sin(a)) * r * 0.28
	var ain := func(u: float, _v: float) -> Vector3:
		return sh.lerp(hand, u)
	surface(mat, arm, 4, 8, ain)
	box(mat, c + Vector3(0, h * 0.45, 0) + facing * r * 1.05, Vector3(r * 0.9, h * 0.5, r * 0.3), Basis(side, Vector3.UP, facing))
	if with_cross:
		var cc := c - side * r * 1.2 + facing * r * 0.5
		box(mat, cc + Vector3(0, h * 0.55, 0), Vector3(r * 0.12, h * 1.05, r * 0.12))
		box(mat, cc + Vector3(0, h * 0.92, 0), Vector3(r * 0.12, r * 0.12, r * 0.9), Basis(side, Vector3.UP, facing))


# ================================================================ assemblages

## Fronton triangulaire posé sur `a`—`b` (extrémités sur le nu du mur, `out` vers l'extérieur), hauteur hp.
## Corniche horizontale + corniches rampantes moulurées + tympan en retrait.
func pediment_tri(mat: Material, a: Vector3, b: Vector3, hp: float, out: Vector3, ch: float, proj: float) -> void:
	var apex := (a + b) * 0.5 + Vector3(0, hp, 0)
	var cp := cornice_profile(ch, proj)
	sweep_wall(mat, cp, [a, b], false, (a + b) * 0.5 - out)
	# corniches rampantes : profil balayé le long des deux pentes (la direction « montante » reste verticale)
	for e in [[a, apex], [apex, b]]:
		var p0: Vector3 = e[0] + Vector3(0, ch * 0.8, 0)
		var p1: Vector3 = e[1] + Vector3(0, ch * 0.8, 0)
		sweep(mat, cp, [p0, p1], [out, out], [Vector3.UP, Vector3.UP], false, false, true)
	# tympan
	var t0 := a + Vector3(0, ch, 0) + out * 0.02
	var t1 := b + Vector3(0, ch, 0) + out * 0.02
	var t2 := apex + Vector3(0, ch * 0.4, 0) + out * 0.02
	tri(mat, t0, t1, t2, out, out, out)


## Fronton cintré (segmentaire).
func pediment_seg(mat: Material, a: Vector3, b: Vector3, hp: float, out: Vector3, ch: float, proj: float) -> void:
	var cp := cornice_profile(ch, proj)
	sweep_wall(mat, cp, [a, b], false, (a + b) * 0.5 - out)
	var mid := (a + b) * 0.5
	var half := (b - a).length() * 0.5
	var R := (half * half + hp * hp) / (2.0 * hp)
	var cen := mid + Vector3(0, hp - R, 0)
	var dir := (b - a).normalized()
	var ang := asin(clampf(half / R, -1.0, 1.0))
	var pts: Array = []
	var outs: Array = []
	var ups: Array = []
	var n := 12
	for i in range(n + 1):
		var t := -ang + 2.0 * ang * float(i) / float(n)
		var p := cen + dir * (sin(t) * R) + Vector3(0, cos(t) * R, 0) + Vector3(0, ch * 0.8, 0)
		pts.append(p)
		outs.append(out)
		ups.append((dir * sin(t) + Vector3(0, cos(t), 0)).normalized())
	sweep(mat, cp, pts, outs, ups, false, true, true)
	var fan := PackedVector3Array()
	fan.append(a + Vector3(0, ch, 0) + out * 0.02)
	for i in range(n + 1):
		var t2 := -ang + 2.0 * ang * float(i) / float(n)
		fan.append(cen + dir * (sin(t2) * R * 0.99) + Vector3(0, cos(t2) * R * 0.99 + ch * 0.6, 0) + out * 0.02)
	fan.append(b + Vector3(0, ch, 0) + out * 0.02)
	poly(mat, fan, out)


## Baie encadrée (édicule) sur un mur : `c` = milieu du bas de la baie sur le nu du mur. Remplissage sombre en retrait,
## chambranle mouluré, appui, frise et fronton (triangulaire, cintré ou aucun). Retourne le haut de l'ensemble.
func window(mat: Material, dark: Material, c: Vector3, out: Vector3, along: Vector3, w: float, h: float,
		ped: String = "tri", arched: bool = false, frame_w: float = -1.0, fill: bool = true) -> float:
	var fw := frame_w if frame_w > 0.0 else w * 0.14
	var basis := Basis(along, Vector3.UP, out)
	# fill = false : baie réellement ouverte (portail, fenêtre percée) ; seul l'encadrement est construit.
	if fill:
		in_far(func() -> void:
			var hh := h if not arched else h - w * 0.15
			quad_f(dark, c - along * (w * 0.5 + fw * 0.6) + out * 0.04, c + along * (w * 0.5 + fw * 0.6) + out * 0.04,
				c + along * (w * 0.5 + fw * 0.6) + Vector3(0, hh, 0) + out * 0.04, c - along * (w * 0.5 + fw * 0.6) + Vector3(0, hh, 0) + out * 0.04, out))
	_in_detail += 1
	# vide de la baie
	if fill:
		box(dark, c + Vector3(0, h * 0.5, 0) - out * 0.12, Vector3(w, h, 0.3), basis)
	# chambranle
	var path: Array = []
	var cen := c + Vector3(0, h * 0.5, 0)
	if arched:
		path.append(c - along * w * 0.5)
		var rr := w * 0.5
		var yc := h - rr
		for i in range(13):
			var t := PI - PI * float(i) / 12.0
			path.append(c + along * (cos(t) * rr) + Vector3(0, yc + sin(t) * rr, 0))
		path.append(c + along * w * 0.5)
		cen = c + Vector3(0, yc, 0)
	else:
		path = [c - along * w * 0.5, c - along * w * 0.5 + Vector3(0, h, 0), c + along * w * 0.5 + Vector3(0, h, 0), c + along * w * 0.5]
	sweep_frame(mat, frame_profile(fw, fw * 0.45), path, out, cen, false, arched)
	# appui
	box(mat, c - Vector3(0, fw * 0.25, 0) + out * fw * 0.3, Vector3(w + fw * 2.6, fw * 0.5, fw * 0.9), basis)
	for sx in [-1.0, 1.0]:
		box(mat, c + along * (float(sx) * (w * 0.5 + fw * 0.9)) - Vector3(0, fw * 0.8, 0) + out * fw * 0.2, Vector3(fw * 0.5, fw * 1.0, fw * 0.5), basis)
	var top := h + fw
	if ped != "none":
		# frise et consoles
		var fy := h + fw
		box(mat, c + Vector3(0, fy + fw * 0.4, 0) + out * fw * 0.15, Vector3(w + fw * 2.0, fw * 0.8, fw * 0.3), basis)
		for sx2 in [-1.0, 1.0]:
			box(mat, c + along * (float(sx2) * (w * 0.5 + fw * 1.1)) + Vector3(0, fy + fw * 0.1 - fw * 0.6, 0) + out * fw * 0.4,
				Vector3(fw * 0.5, fw * 1.8, fw * 0.8), basis)
		var pa := c - along * (w * 0.5 + fw * 1.6) + Vector3(0, fy + fw * 0.8, 0)
		var pb := c + along * (w * 0.5 + fw * 1.6) + Vector3(0, fy + fw * 0.8, 0)
		var hp := (w + fw * 3.2) * (0.22 if ped == "tri" else 0.16)
		if ped == "tri":
			pediment_tri(mat, pa, pb, hp, out, fw * 0.9, fw * 0.9)
		else:
			pediment_seg(mat, pa, pb, hp, out, fw * 0.9, fw * 0.9)
		top = fy + fw * 1.7 + hp
	_in_detail -= 1
	return top


## Balustrade droite de `a` à `b` (au sol du niveau), hauteur h, avec piédestaux tous les `pier_every` mètres.
## Les balustres sont instanciés.
func balustrade(mat: Material, a: Vector3, b: Vector3, h: float, pier_every: float = 6.0) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var out := Vector3(dir.z, 0, -dir.x)
	var basis := Basis(dir, Vector3.UP, out)
	box(mat, (a + b) * 0.5 + Vector3(0, h * 0.06, 0), Vector3(length, h * 0.12, h * 0.42), basis)
	var rail_p := _cat([Vector2(-h * 0.2, 0), Vector2(h * 0.2, 0), Vector2(h * 0.2, h * 0.06),
		curve(Vector2(h * 0.24, h * 0.07), Vector2(h * 0.24, h * 0.14), "torus", 3), Vector2(-h * 0.24, h * 0.14),
		curve(Vector2(-h * 0.24, h * 0.14), Vector2(-h * 0.24, h * 0.07), "torus", 3), Vector2(-h * 0.2, h * 0.06)])
	var top_c := (a + b) * 0.5 + Vector3(0, h * 0.86, 0)
	box(mat, top_c + Vector3(0, h * 0.07, 0), Vector3(length, h * 0.14, h * 0.48), basis)
	var nb := int(length / (h * 0.42))
	var npier := maxi(1, int(length / pier_every))
	for i in range(nb):
		var t := (float(i) + 0.5) / float(nb)
		var near_pier := false
		for k in range(npier + 1):
			if absf(t * length - float(k) * length / float(npier)) < h * 0.35:
				near_pier = true
		if near_pier:
			continue
		add_instance("baluster_%.2f" % h, a + d * t + Vector3(0, h * 0.12, 0), Basis(), mat, func(k: ArchKit, m: Material) -> void:
			k.baluster(m, Vector3.ZERO, h * 0.74))
	for k in range(npier + 1):
		var pc := a + d * (float(k) / float(npier))
		box(mat, pc + Vector3(0, h * 0.5, 0), Vector3(h * 0.42, h, h * 0.5), basis)
		box(mat, pc + Vector3(0, h * 0.97, 0), Vector3(h * 0.55, h * 0.08, h * 0.62), basis)


# ================================================================ instances

## Ajoute une instance d'une pièce répétée. `builder` construit la pièce (en coordonnées locales) la première fois.
func add_instance(key: String, pos: Vector3, basis: Basis, mat: Material, builder: Callable,
		far_builder: Callable = Callable(), range_end: float = -1.0) -> void:
	if not _inst.has(key):
		var m := _build_mesh(builder, mat)
		var e := {"mesh": m[0], "xf": [], "tris": m[1], "range": range_end if range_end >= 0.0 else detail_range}
		if far_builder.is_valid() and float(e["range"]) > 0.0:
			var fm := _build_mesh(far_builder, mat)
			e["far"] = fm[0]
			e["far_tris"] = fm[1]
		_inst[key] = e
	(_inst[key]["xf"] as Array).append(Transform3D(basis, pos))


func _build_mesh(builder: Callable, mat: Material) -> Array:
	var k := ArchKit.new()
	builder.call(k, mat)
	return [k.commit_mesh(), k.tris]


## Regroupe toute la géométrie de ce kit dans un seul ArrayMesh (une surface par matériau), sans créer de nœud.
func commit_mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	for d in [_b, _bd]:
		for mm in d:
			var s: SurfaceTool = d[mm]
			s.index()
			s.commit(m)
			m.surface_set_material(m.get_surface_count() - 1, mm)
	return m


## Crée les nœuds : un MeshInstance3D par matériau (et par niveau de détail), un MultiMeshInstance3D par pièce répétée.
## `range_end` > 0 limite la portée de toute la géométrie principale (bâtiments ordinaires).
func flush(cast_shadows: bool = true, range_end: float = 0.0) -> void:
	for pair in [[_b, 0.0, range_end], [_bd, 0.0, detail_range], [_bf, detail_range, 0.0]]:
		var d: Dictionary = pair[0]
		for mat in d:
			var s: SurfaceTool = d[mat]
			s.index()
			var mi := MeshInstance3D.new()
			mi.mesh = s.commit()
			mi.material_override = mat
			mi.add_to_group("perf_archkit")
			if not cast_shadows or d == _bf:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_set_range(mi, float(pair[1]), float(pair[2]))
			parent.add_child(mi)
		d.clear()
	for key in _inst:
		var e: Dictionary = _inst[key]
		var lst: Array = e["xf"]
		var rng_end: float = e["range"]
		_add_mmi(e["mesh"], lst, 0.0, rng_end, cast_shadows)
		tris += int(e["tris"]) * lst.size()
		if e.has("far"):
			_add_mmi(e["far"], lst, rng_end, 0.0, false)
	_inst.clear()


func _set_range(gi: GeometryInstance3D, begin: float, end: float) -> void:
	if begin > 0.0:
		gi.visibility_range_begin = begin
		gi.visibility_range_begin_margin = 8.0
	if end > 0.0:
		gi.visibility_range_end = end
		gi.visibility_range_end_margin = 8.0


func _add_mmi(mesh: Mesh, lst: Array, begin: float, end: float, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = lst.size()
	for i in range(lst.size()):
		mm.set_instance_transform(i, lst[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.add_to_group("perf_archkit")
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set_range(mmi, begin, end)
	parent.add_child(mmi)


## Remplaçant lointain d'une colonne : fût lisse à 10 pans, base et chapiteau en blocs.
func column_proxy(mat: Material, base: Vector3, h: float, r: float) -> void:
	box(mat, base + Vector3(0, r * 0.5, 0), Vector3(r * 2.6, r, r * 2.6))
	lathe(mat, PackedVector2Array([Vector2(r, r), Vector2(r * 0.88, h - r * 2.3)]), base, 10)
	box(mat, base + Vector3(0, h - r * 1.15, 0), Vector3(r * 2.5, r * 2.3, r * 2.5))


## Remplaçant lointain d'un pilastre (mêmes conventions que corinthian_pilaster).
func pilaster_proxy(mat: Material, c: Vector3, out: Vector3, along: Vector3, w: float, h: float, p: float) -> void:
	var basis := Basis(along, Vector3.UP, out)
	box(mat, c + out * p * 0.5 + Vector3(0, h * 0.5, 0), Vector3(w, h, p), basis)
	box(mat, c + out * (p * 0.5 + w * 0.06) + Vector3(0, h - w * 0.3, 0), Vector3(w * 1.15, w * 0.6, p + w * 0.12), basis)


# ================================================================ toits et arcades

## Toit en croupe sur un rectangle (x0..x1, z0..z1) à la hauteur y, faîtage de hauteur `rise`.
func hip_roof(mat: Material, x0: float, x1: float, z0: float, z1: float, y: float, rise: float, overhang: float = 0.6) -> void:
	x0 -= overhang
	x1 += overhang
	z0 -= overhang
	z1 += overhang
	var w := x1 - x0
	var d := z1 - z0
	var inset := minf(w, d) * 0.5
	var r0: Vector3
	var r1: Vector3
	if w >= d:
		r0 = Vector3(x0 + inset, y + rise, (z0 + z1) * 0.5)
		r1 = Vector3(x1 - inset, y + rise, (z0 + z1) * 0.5)
	else:
		r0 = Vector3((x0 + x1) * 0.5, y + rise, z0 + inset)
		r1 = Vector3((x0 + x1) * 0.5, y + rise, z1 - inset)
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var c := Vector3(x1, y, z1)
	var e := Vector3(x0, y, z1)
	if w >= d:
		_pan(mat, a, b, r1, r0)
		_pan(mat, c, e, r0, r1)
		_pan_tri(mat, b, c, r1)
		_pan_tri(mat, e, a, r0)
	else:
		_pan(mat, b, c, r1, r0)
		_pan(mat, e, a, r0, r1)
		_pan_tri(mat, a, b, r0)
		_pan_tri(mat, c, e, r1)


func _pan(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(d - a).normalized()
	if n.y < 0.0:
		n = -n
	quad_f(mat, a, b, c, d, n)


func _pan_tri(mat: Material, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.y < 0.0:
		n = -n
	tri(mat, a, b, c, n, n, n)


## Toit d'un bâtiment à cour : quatre ailes, faîtage au milieu de chaque aile.
func court_roof(mat: Material, outer: Rect2, inner: Rect2, y: float, rise: float) -> void:
	var o := [Vector2(outer.position.x, outer.position.y), Vector2(outer.end.x, outer.position.y), Vector2(outer.end.x, outer.end.y), Vector2(outer.position.x, outer.end.y)]
	var i := [Vector2(inner.position.x, inner.position.y), Vector2(inner.end.x, inner.position.y), Vector2(inner.end.x, inner.end.y), Vector2(inner.position.x, inner.end.y)]
	var oo := [o[0] + Vector2(-0.6, -0.6), o[1] + Vector2(0.6, -0.6), o[2] + Vector2(0.6, 0.6), o[3] + Vector2(-0.6, 0.6)]
	for k in range(4):
		var r0: Vector2 = ((o[k] as Vector2) + (i[k] as Vector2)) * 0.5
		var r1: Vector2 = ((o[(k + 1) % 4] as Vector2) + (i[(k + 1) % 4] as Vector2)) * 0.5
		var R0 := Vector3(r0.x, y + rise, r0.y)
		var R1 := Vector3(r1.x, y + rise, r1.y)
		var oa: Vector2 = oo[k]
		var ob: Vector2 = oo[(k + 1) % 4]
		var ia: Vector2 = i[k]
		var ib: Vector2 = i[(k + 1) % 4]
		_pan(mat, Vector3(oa.x, y, oa.y), Vector3(ob.x, y, ob.y), R1, R0)
		_pan(mat, Vector3(ia.x, y, ia.y), Vector3(ib.x, y, ib.y), R1, R0)


## Mur percé d'arcades sur plusieurs niveaux (loggias) le long de a → b (dans le plan vertical), `out` vers l'extérieur.
## Chaque niveau : {"h": hauteur, "pil": bool (pilastres), "bal": bool (balustrade d'appui)}. Les ouvertures sont réelles :
## on voit le fond sombre de la galerie, les sols et les plafonds.
func arcade_wall(mat: Material, dark: Material, a: Vector3, b: Vector3, out: Vector3, tiers: Array, bay: float, depth: float = 4.5) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var n := maxi(1, int(round(length / bay)))
	var bw := length / float(n)
	var pw := bw * 0.26
	var basis := Basis(dir, Vector3.UP, out)
	var y := a.y
	for t in tiers:
		var h: float = t["h"]
		var ow := bw - pw
		var r := ow * 0.5
		var spring := y + h - r - h * 0.14
		for i in range(n):
			var x0 := float(i) * bw
			var cx := x0 + bw * 0.5
			var p := func(u: float, v: float) -> Vector3:
				return a + dir * u + Vector3(0, v, 0)
			# piédroits
			quad_f(mat, p.call(x0, y - a.y), p.call(x0 + pw * 0.5, y - a.y), p.call(x0 + pw * 0.5, spring - a.y), p.call(x0, spring - a.y), out)
			quad_f(mat, p.call(x0 + bw - pw * 0.5, y - a.y), p.call(x0 + bw, y - a.y), p.call(x0 + bw, spring - a.y), p.call(x0 + bw - pw * 0.5, spring - a.y), out)
			# écoinçon au-dessus de l'arc (polygone : coins hauts + demi-cercle)
			var pts := PackedVector3Array()
			pts.append(p.call(x0, spring - a.y))
			for k in range(13):
				var th := PI - PI * float(k) / 12.0
				pts.append(p.call(cx + cos(th) * r, spring - a.y + sin(th) * r))
			pts.append(p.call(x0 + bw, spring - a.y))
			pts.append(p.call(x0 + bw, y + h - a.y))
			pts.append(p.call(x0, y + h - a.y))
			poly(mat, pts, out)
			# intrados de l'arc et tableaux
			for k in range(12):
				var t0 := PI - PI * float(k) / 12.0
				var t1 := PI - PI * float(k + 1) / 12.0
				var q0: Vector3 = p.call(cx + cos(t0) * r, spring - a.y + sin(t0) * r)
				var q1: Vector3 = p.call(cx + cos(t1) * r, spring - a.y + sin(t1) * r)
				var nn := -(dir * cos((t0 + t1) * 0.5) + Vector3.UP * sin((t0 + t1) * 0.5))
				quad_f(mat, q0, q1, q1 - out * 0.9, q0 - out * 0.9, nn)
			for sx in [0.0, 1.0]:
				var ux := x0 + pw * 0.5 if sx == 0.0 else x0 + bw - pw * 0.5
				var nside := dir if sx == 0.0 else -dir
				quad_f(mat, p.call(ux, y - a.y), p.call(ux, spring - a.y), p.call(ux, spring - a.y) - out * 0.9, p.call(ux, y - a.y) - out * 0.9, nside)
			# archivolte moulurée
			var arc: Array = []
			for k in range(13):
				var th2 := PI - PI * float(k) / 12.0
				arc.append(p.call(cx + cos(th2) * (r + 0.02), spring - a.y + sin(th2) * (r + 0.02)))
			_in_detail += 1
			sweep_frame(mat, frame_profile(r * 0.16, r * 0.06), arc, out, p.call(cx, spring - a.y), false, true)
			_in_detail -= 1
			if t.get("bal", false):
				balustrade(mat, p.call(x0 + pw * 0.5, y - a.y) - out * 0.3, p.call(x0 + bw - pw * 0.5, y - a.y) - out * 0.3, 1.05, 10.0)
		# pilastres sur les piédroits
		if t.get("pil", false):
			for i in range(n + 1):
				var pc := a + dir * (float(i) * bw) + Vector3(0, y - a.y, 0)
				add_instance("pil_loggia_%.1f_%.1f" % [h, pw], pc, basis, mat, func(k2: ArchKit, mm: Material) -> void:
					k2.corinthian_pilaster(mm, Vector3.ZERO, Vector3.BACK, Vector3.RIGHT, pw * 0.75, h * 0.86, 0.25, false))
		# fond, sol et plafond de la galerie
		var db := depth - 0.08
		quad_f(dark, a + Vector3(0, y - a.y, 0) - out * db, b + Vector3(0, y - a.y, 0) - out * db, b + Vector3(0, y + h - a.y, 0) - out * db, a + Vector3(0, y + h - a.y, 0) - out * db, out)
		quad_f(mat, a + Vector3(0, y - a.y + 0.02, 0) - out * 0.9, b + Vector3(0, y - a.y + 0.02, 0) - out * 0.9, b + Vector3(0, y - a.y + 0.02, 0) - out * depth, a + Vector3(0, y - a.y + 0.02, 0) - out * depth, Vector3.UP)
		quad_f(dark, a + Vector3(0, y + h - a.y - 0.02, 0) - out * 0.9, b + Vector3(0, y + h - a.y - 0.02, 0) - out * 0.9, b + Vector3(0, y + h - a.y - 0.02, 0) - out * depth, a + Vector3(0, y + h - a.y - 0.02, 0) - out * depth, Vector3.DOWN)
		# cordon entre les niveaux
		sweep_wall(mat, cornice_profile(0.55, 0.45), [a + Vector3(0, y + h - a.y - 0.55, 0), b + Vector3(0, y + h - a.y - 0.55, 0)], false, a + Vector3(0, y + h - a.y, 0) - out)
		y += h


# ================================================================ murs percés et voûtes (intérieurs)

## Mur paramétré percé de baies. `map(u, v)` donne le point 3D (u le long du mur, v vers le haut), `nrm(u, v)` la normale
## de la face visible. Région : u dans [u0, u1], v de `v0` à `top(u)` (Callable, sommet du mur : plat, cintre de voûte...).
## `holes` : tableaux de dictionnaires {u0, u1, v0, v1, arch} ; v1 = sommet (baie droite) ou naissance de l'arc (arch = true,
## arc en plein cintre de rayon (u1 - u0) / 2). `step` > 0 : découpage régulier (murs courbes, sommets cintrés).
func pwall(mat: Material, map: Callable, nrm: Callable, u0: float, u1: float, v0: float, top: Callable, holes: Array,
		step: float = 0.0) -> void:
	var cuts: Array = [u0, u1]
	for h in holes:
		var a: float = h["u0"]
		var b: float = h["u1"]
		cuts.append(clampf(a, u0, u1))
		cuts.append(clampf(b, u0, u1))
		if h.get("arch", false):
			for i in range(1, 16):
				cuts.append(clampf(lerpf(a, b, float(i) / 16.0), u0, u1))
	if step > 0.0:
		var n := int(ceil((u1 - u0) / step))
		for i in range(1, n):
			cuts.append(u0 + (u1 - u0) * float(i) / float(n))
	cuts.sort()
	var uu: Array = []
	for c in cuts:
		if uu.is_empty() or float(c) - float(uu[uu.size() - 1]) > 1e-4:
			uu.append(c)
	for i in range(uu.size() - 1):
		var a2: float = uu[i]
		var b2: float = uu[i + 1]
		var m := (a2 + b2) * 0.5
		# baies qui couvrent cette tranche (plusieurs possibles : fenêtres superposées), de bas en haut
		var here: Array = []
		for h in holes:
			if m > float(h["u0"]) and m < float(h["u1"]):
				here.append(h)
		here.sort_custom(func(p, q): return float(p["v0"]) < float(q["v0"]))
		var ta: float = top.call(a2)
		var tb: float = top.call(b2)
		var ca := v0
		var cb := v0
		for hole in here:
			var hv0: float = hole["v0"]
			if hv0 > minf(ca, cb) + 1e-4:
				_pw_quad(mat, map, nrm, a2, b2, ca, cb, minf(maxf(hv0, ca), ta), minf(maxf(hv0, cb), tb))
			ca = maxf(ca, hole_top(hole, a2))
			cb = maxf(cb, hole_top(hole, b2))
		if ta > ca + 1e-4 or tb > cb + 1e-4:
			_pw_quad(mat, map, nrm, a2, b2, minf(ca, ta), minf(cb, tb), ta, tb)


## Sommet d'une baie de `pwall` à l'abscisse u.
static func hole_top(h: Dictionary, u: float) -> float:
	var v1: float = h["v1"]
	if not h.get("arch", false):
		return v1
	var r := (float(h["u1"]) - float(h["u0"])) * 0.5
	var uc := (float(h["u1"]) + float(h["u0"])) * 0.5
	return v1 + sqrt(maxf(r * r - (u - uc) * (u - uc), 0.0))


func _pw_quad(mat: Material, map: Callable, nrm: Callable, a: float, b: float, ya: float, yb: float, ta: float, tb: float) -> void:
	if ta - ya < 1e-4 and tb - yb < 1e-4:
		return
	var p0: Vector3 = map.call(a, ya)
	var p1: Vector3 = map.call(b, yb)
	var p2: Vector3 = map.call(b, tb)
	var p3: Vector3 = map.call(a, ta)
	if ta - ya < 1e-4:
		tri(mat, p0, p1, p2, nrm.call(a, ya), nrm.call(b, yb), nrm.call(b, tb))
	elif tb - yb < 1e-4:
		tri(mat, p0, p1, p3, nrm.call(a, ya), nrm.call(b, yb), nrm.call(a, ta))
	else:
		quad(mat, p0, p1, p2, p3, nrm.call(a, ya), nrm.call(b, yb), nrm.call(b, tb), nrm.call(a, ta))


## Embrasure d'une baie de `pwall` dans un mur plan : tableaux, appui (si `sill`) et intrados (plat ou cintré),
## sur l'épaisseur `depth` dans la direction `into` (vers l'autre face du mur).
func reveal(mat: Material, map: Callable, h: Dictionary, into: Vector3, depth: float, sill: bool = false) -> void:
	var u0: float = h["u0"]
	var u1: float = h["u1"]
	var v0: float = h["v0"]
	var v1: float = h["v1"]
	var t: Vector3 = (map.call(u1, v0) - map.call(u0, v0)).normalized()
	var d := into.normalized() * depth
	for e in [[u0, t], [u1, -t]]:
		var uu: float = e[0]
		var n: Vector3 = e[1]
		var a: Vector3 = map.call(uu, v0)
		var b: Vector3 = map.call(uu, v1)
		quad_f(mat, a, b, b + d, a + d, n)
	if sill:
		var s0: Vector3 = map.call(u0, v0)
		var s1: Vector3 = map.call(u1, v0)
		quad_f(mat, s0, s1, s1 + d, s0 + d, Vector3.UP)
	if h.get("arch", false):
		var r := (u1 - u0) * 0.5
		var uc := (u0 + u1) * 0.5
		var c: Vector3 = map.call(uc, v1)
		var n2 := 16
		for i in range(n2):
			var a0 := PI * float(i) / float(n2)
			var a1 := PI * float(i + 1) / float(n2)
			var q0: Vector3 = map.call(uc - cos(a0) * r, v1 + sin(a0) * r)
			var q1: Vector3 = map.call(uc - cos(a1) * r, v1 + sin(a1) * r)
			quad(mat, q0, q1, q1 + d, q0 + d, (c - q0).normalized(), (c - q1).normalized(), (c - q1).normalized(), (c - q0).normalized())
	else:
		var k0: Vector3 = map.call(u0, v1)
		var k1: Vector3 = map.call(u1, v1)
		quad_f(mat, k0, k1, k1 + d, k0 + d, Vector3.DOWN)


## Voûte en berceau vue de l'intérieur : axe `axis` (horizontal) à partir de `o` (point de l'axe, à la hauteur de naissance),
## `lat` direction latérale (horizontale), rayon `r`, de u0 à u1 le long de l'axe. `lunettes` : [{"u": centre, "w": demi-largeur,
## "side": +1 ou -1 (côté de `lat`)}] : pénétrations cintrées (lunettes) ; le berceau est évidé à leur place et la surface
## de la lunette est construite. Retourne rien ; les tympans sont à construire avec `pwall`.
func barrel(mat: Material, o: Vector3, axis: Vector3, lat: Vector3, r: float, u0: float, u1: float, lunettes: Array = [],
		nth: int = 24) -> void:
	var ths: Array = []
	for i in range(nth + 1):
		ths.append(PI * float(i) / float(nth))
	for l in lunettes:
		var wl: float = l["w"]
		if wl < r:
			var tt := asin(wl / r)
			ths.append(tt)
			ths.append(PI - tt)
	ths.sort()
	var rows: Array = []
	for t in ths:
		if rows.is_empty() or float(t) - float(rows[rows.size() - 1]) > 1e-5:
			rows.append(t)
	var pt := func(u: float, th: float) -> Vector3:
		return o + axis * u + lat * (cos(th) * r) + Vector3.UP * (sin(th) * r)
	var nm := func(th: float) -> Vector3:
		return -(lat * cos(th) + Vector3.UP * sin(th))
	for i in range(rows.size() - 1):
		var t0: float = rows[i]
		var t1: float = rows[i + 1]
		var tm := (t0 + t1) * 0.5
		var side := 1.0 if tm < PI * 0.5 else -1.0
		# intervalles évidés à cette rangée
		var ex: Array = []
		for l in lunettes:
			if float(l["side"]) != side:
				continue
			var wl2: float = l["w"]
			var e0 := sqrt(maxf(wl2 * wl2 - pow(r * sin(t0), 2.0), 0.0))
			var e1 := sqrt(maxf(wl2 * wl2 - pow(r * sin(t1), 2.0), 0.0))
			if e0 > 0.0 or e1 > 0.0:
				ex.append([float(l["u"]), e0, e1])
		ex.sort_custom(func(p, q): return float(p[0]) < float(q[0]))
		var sa := u0
		var sb := u0
		for e in ex:
			var ea: float = float(e[0]) - float(e[1])
			var eb: float = float(e[0]) - float(e[2])
			quad(mat, pt.call(sa, t0), pt.call(ea, t0), pt.call(eb, t1), pt.call(sb, t1), nm.call(t0), nm.call(t0), nm.call(t1), nm.call(t1))
			sa = float(e[0]) + float(e[1])
			sb = float(e[0]) + float(e[2])
		quad(mat, pt.call(sa, t0), pt.call(u1, t0), pt.call(u1, t1), pt.call(sb, t1), nm.call(t0), nm.call(t0), nm.call(t1), nm.call(t1))
	# surfaces des lunettes (cylindre transversal)
	for l in lunettes:
		var wl3: float = l["w"]
		var s: float = l["side"]
		var uc: float = l["u"]
		var n3 := 16
		for k in range(n3):
			var f0 := PI * float(k) / float(n3)
			var f1 := PI * float(k + 1) / float(n3)
			var pts: Array = []
			for f in [f0, f1]:
				var hh := wl3 * sin(f)
				var lat_in := sqrt(maxf(r * r - hh * hh, 0.0))
				var uu := uc + wl3 * cos(f)
				pts.append(o + axis * uu + lat * (s * r) + Vector3.UP * hh)
				pts.append(o + axis * uu + lat * (s * lat_in) + Vector3.UP * hh)
			var na := -(axis * cos(f0) + Vector3.UP * sin(f0))
			var nb := -(axis * cos(f1) + Vector3.UP * sin(f1))
			quad(mat, pts[0], pts[2], pts[3], pts[1], na, nb, nb, na)

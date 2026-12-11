class_name CityPack
extends RefCounted
## Paquet de ville : données historiques (géographie, rues, monuments, typologie, sources) lues depuis un JSON.
## Le moteur ne contient aucune coordonnée en dur : tout vient d'ici, filtré par l'année demandée.
##
## Conventions : x = est, z = sud, en mètres, origine définie par meta.origin_ll (latitude, longitude).
## Chaque élément peut porter : "from" / "to" (années d'existence), "evidence" (documented / inferred / invented),
## "sources" (identifiants de meta.sources), "note".

var data: Dictionary = {}
var year := 1532.0
var _lat0 := 0.0
var _lon0 := 0.0
var _m_lat := 111050.0
var _m_lon := 82866.0


func load_pack(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Paquet de ville introuvable : " + path)
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Paquet de ville illisible : " + path)
		return false
	data = parsed
	var meta: Dictionary = data.get("meta", {})
	year = float(meta.get("year", 1500.0))
	var o: Array = meta.get("origin_ll", [0.0, 0.0])
	_lat0 = float(o[0])
	_lon0 = float(o[1])
	var m: Array = meta.get("m_per_deg", [111050.0, 82866.0])
	_m_lat = float(m[0])
	_m_lon = float(m[1])
	return true


## Latitude/longitude -> mètres locaux (x est, z sud).
func ll_to_local(lat: float, lon: float) -> Vector2:
	return Vector2((lon - _lon0) * _m_lon, -(lat - _lat0) * _m_lat)


## Point local depuis un tableau [x, z] ou depuis "ll" d'un élément.
func v2(p) -> Vector2:
	if p is Array and p.size() >= 2:
		return Vector2(float(p[0]), float(p[1]))
	return Vector2.ZERO


func v3(p) -> Vector3:
	if p is Array and p.size() >= 3:
		return Vector3(float(p[0]), float(p[1]), float(p[2]))
	return Vector3.ZERO


## Position d'un élément : "ll" (+ "offset" éventuel) ou "c".
func pos_of(item: Dictionary, key_ll: String = "ll", key_c: String = "c") -> Vector2:
	if item.has(key_ll):
		var ll: Array = item[key_ll]
		var p := ll_to_local(float(ll[0]), float(ll[1]))
		if item.has("offset"):
			p += v2(item["offset"])
		return p
	return v2(item.get(key_c, [0, 0]))


func poly(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(v2(p))
	return out


func rect(arr: Array) -> Rect2:
	return Rect2(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))


## L'élément existe-t-il à l'année du paquet ?
func present(item: Dictionary) -> bool:
	if item.has("from") and year < float(item["from"]):
		return false
	if item.has("to") and year >= float(item["to"]):
		return false
	return true


## Liste filtrée par l'année.
func list(section: String) -> Array:
	var out: Array = []
	for item in data.get(section, []):
		if item is Dictionary and present(item):
			out.append(item)
	return out


func section(name: String) -> Dictionary:
	return data.get(name, {})


func meta() -> Dictionary:
	return data.get("meta", {})


func bounds() -> Rect2:
	return rect(meta().get("bounds", [-500, -500, 1000, 1000]))


func point(name: String) -> Vector3:
	var pts: Dictionary = data.get("points", {})
	return v3(pts.get(name, [0, 0, 0]))


func points_list(name: String) -> Array:
	var pts: Dictionary = data.get("points", {})
	var out: Array = []
	for p in pts.get(name, []):
		out.append(v3(p))
	return out


## Texte lisible des sources d'un élément.
func source_titles(ids: Array) -> Array:
	var srcs: Dictionary = meta().get("sources", data.get("sources", {}))
	if srcs.is_empty():
		srcs = data.get("sources", {})
	var out: Array = []
	for id in ids:
		var s: Dictionary = srcs.get(id, {})
		out.append(String(s.get("title", id)))
	return out

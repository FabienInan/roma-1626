shader_type spatial;
// Façade. Mode « données de sommet » (use_vertex_data) : chaque maison porte dans sa couleur de sommet
//   rgb = teinte de l'enduit (sRGB), a = graine (0..1) dont on tire le style de façade :
//   enduit sur soubassement de pierre, enduit nu, brique apparente, pierre de taille, moellons ;
//   usure, coulures, écaillage, décalage des motifs : tout varie d'une maison à l'autre.
#include "res://shaders/stone.gdshaderinc"

uniform vec3 plaster_color : source_color = vec3(0.82, 0.70, 0.52);
uniform vec3 stone_color : source_color = vec3(0.64, 0.59, 0.50);
uniform float base_height = 2.4;
uniform float floor_height = 4.0;
uniform float bump_strength = 1.3;
uniform bool use_vertex_data = false;

varying vec3 wpos;
varying vec3 wnorm;
varying vec4 vcol;
varying vec2 vuv;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
	vuv = UV;   // (hauteur du rez-de-chaussée, hauteur d'un étage) propres à chaque maison
}

// Coordonnée horizontale le long du mur : fonctionne pour une orientation quelconque
float wall_u(vec3 p, vec3 n) {
	vec2 hn = normalize(n.xz + vec2(0.00001));
	return dot(p.xz, vec2(-hn.y, hn.x));
}

// Style dérivé de la graine
float style_type(float seed) { return fract(seed * 7.31); }
float style_base_h(float seed) { return fract(seed * 3.17) < 0.8 ? 1.0 + 1.8 * fract(seed * 5.3) : 0.0; }

float rubble_h(vec2 uv, float seed) {
	vec3 v = voronoi(uv * 2.7 + vec2(seed * 40.0, seed * 17.0));
	float edge = v.y - v.x;
	return smoothstep(0.02, 0.3, edge) * 0.055 + (v.z - 0.5) * 0.02;
}

float plane_h(vec2 uv, float y, float seed, float bh, float ftype, float fine, float dist, vec2 fh) {
	float plaster_w = step(ftype, 0.67);
	float brick_w = step(0.67, ftype) * (1.0 - step(0.81, ftype));
	float ashlar_w = step(0.81, ftype) * (1.0 - step(0.91, ftype));
	float rubble_w = step(0.91, ftype);
	float h = 0.0;
	if (plaster_w > 0.0) {
		float rough = 0.6 + 0.8 * fract(seed * 9.1);
		float ph = (fbm3(uv * 5.0) - 0.5) * 0.018 * rough + (fbm3(uv * 21.0) - 0.5) * 0.006 * fine;
		float base_mask = 1.0 - smoothstep(bh - 0.04, bh + 0.04, y);
		float stone_h = stone_height(uv, 0.55, 1.1, 0.03, seed, fine, stone_aa(0.55, dist));
		// cordons d'étage : au niveau du plancher de chaque étage de CETTE maison
		float mm = mod(y - fh.x + 0.1 + fh.y * 0.5, fh.y) - fh.y * 0.5;
		float band = (1.0 - smoothstep(0.09, 0.15, abs(mm))) * step(bh + 0.6, y) * step(fh.x - 0.3, y) * 0.05 * step(0.3, fract(seed * 4.4));
		float cap = (1.0 - smoothstep(0.03, 0.08, abs(y - bh - 0.07))) * 0.035 * step(0.1, bh);
		h += plaster_w * mix(ph + band, stone_h + cap, base_mask * step(0.1, bh));
	}
	if (brick_w > 0.0) {
		h += brick_w * stone_height(uv, 0.075, 0.24, 0.013, seed, fine, stone_aa(0.075, dist)) * 0.55;
	}
	if (ashlar_w > 0.0) {
		h += ashlar_w * stone_height(uv, 0.42 + 0.2 * fract(seed * 2.3), 0.9, 0.026, seed, fine, stone_aa(0.42, dist));
	}
	if (rubble_w > 0.0) {
		h += rubble_w * rubble_h(uv, seed);
	}
	return h;
}

float wall_h(vec3 p, vec3 n, float seed, float bh, float ftype, float fine, float so, float dist, vec2 fh) {
	return plane_h(vec2(wall_u(p, n) + so, p.y), p.y, seed, bh, ftype, fine, dist, fh);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 p = wpos;
	float dist = length(VERTEX);
	float lod = smoothstep(20.0, 80.0, dist);
	float fine = 1.0 - smoothstep(4.0, 16.0, dist);

	float seed = use_vertex_data ? vcol.a : 0.37;
	vec3 pl = use_vertex_data ? pow(vcol.rgb, vec3(2.2)) : plaster_color;
	float ftype = use_vertex_data ? style_type(seed) : 0.0;
	float bh = use_vertex_data ? style_base_h(seed) : base_height;
	float so = seed * 137.0;
	float plaster_w = step(ftype, 0.67);
	float brick_w = step(0.67, ftype) * (1.0 - step(0.81, ftype));
	float ashlar_w = step(0.81, ftype) * (1.0 - step(0.91, ftype));
	float rubble_w = step(0.91, ftype);
	float wear = 0.4 + 1.2 * fract(seed * 2.9);
	vec2 fh = use_vertex_data ? vuv : vec2(floor_height, floor_height);

	vec2 uv = vec2(wall_u(p, n) + so, p.y);
	float y = p.y;

	// ---------------------------------------------------------------- enduit
	float mortar;
	vec3 stone_base = use_vertex_data
		? mix(mix(vec3(0.62, 0.58, 0.50), vec3(0.52, 0.50, 0.46), fract(seed * 6.1)) * (0.85 + 0.3 * fract(seed * 8.3)), pl * 0.8, 0.22)
		: stone_color;
	vec3 base_col;
	float base_mask = 1.0 - smoothstep(bh - 0.04, bh + 0.04, y);
	if (plaster_w > 0.0) {
		float mott = fbm4(uv * 2.3);
		vec3 plaster = pl * (0.86 + 0.28 * mott);
		float repaired = smoothstep(0.55, 0.62, fbm3(uv * 0.45 + 7.0));
		plaster = mix(plaster, plaster * vec3(1.10, 1.05, 0.93), repaired * 0.7);
		float streak = fbm3(vec2(uv.x * 3.2, uv.y * 0.16) + 3.0);
		plaster *= 1.0 - 0.28 * wear * smoothstep(0.5, 0.85, streak);
		// écaillage : la brique apparaît sous l'enduit, plus ou moins selon l'âge de la maison
		float flake_n = fbm4(uv * 0.9 + 11.0);
		float flake = smoothstep(0.74 - 0.09 * wear, 0.75 - 0.09 * wear, flake_n) * smoothstep(9.0, 0.5, y);
		vec2 bu = uv / vec2(0.24, 0.075);
		float brow = floor(bu.y);
		vec2 bf = fract(vec2(bu.x + 0.5 * mod(brow, 2.0), bu.y));
		vec2 be = min(bf, 1.0 - bf);
		float bmort = 1.0 - smoothstep(0.02, 0.09, min(be.x * 0.24 / 0.075, be.y));
		vec3 brick = vec3(0.50, 0.27, 0.19) * (0.7 + 0.6 * hash21(vec2(floor(bu.x + 0.5 * mod(brow, 2.0)), brow)));
		brick = mix(brick, vec3(0.62, 0.57, 0.48), bmort * 0.8 * stone_aa(0.075, dist));
		float rim = smoothstep(0.73 - 0.09 * wear, 0.74 - 0.09 * wear, flake_n) * (1.0 - flake);
		plaster *= 1.0 + 0.1 * rim;
		plaster = mix(plaster, brick, flake);
		plaster *= 1.0 + (hash21(floor(uv * 90.0)) - 0.5) * 0.07 * fine;
		// soubassement en pierre de taille
		vec3 stone = stone_albedo(stone_base, vec3(0.5, 0.47, 0.41), uv, 0.55, 1.1, 0.03, seed, fine, 0.4, stone_aa(0.55, dist), mortar);
		base_col = mix(plaster, stone, base_mask * step(0.1, bh));
		mortar *= base_mask * step(0.1, bh);
	} else {
		mortar = 0.0;
		base_col = vec3(0.0);
	}

	// ---------------------------------------------------------------- brique apparente
	if (brick_w > 0.0) {
		float bm;
		vec3 bc = mix(vec3(0.50, 0.27, 0.19), vec3(0.62, 0.38, 0.25), fract(seed * 4.1));
		bc = mix(bc, pl * vec3(1.0, 0.6, 0.45), 0.25);
		vec3 brick_c = stone_albedo(bc, vec3(0.66, 0.62, 0.53), uv, 0.075, 0.24, 0.013, seed, fine, 0.55, stone_aa(0.075, dist), bm);
		base_col = mix(base_col, brick_c, brick_w);
		mortar = mix(mortar, bm * 0.7, brick_w);
	}
	// ---------------------------------------------------------------- pierre de taille
	if (ashlar_w > 0.0) {
		float am;
		vec3 ac = mix(vec3(0.66, 0.60, 0.50), vec3(0.58, 0.55, 0.50), fract(seed * 6.7)) * (0.9 + 0.2 * fract(seed * 8.9));
		vec3 ash = stone_albedo(ac, vec3(0.52, 0.49, 0.43), uv, 0.42 + 0.2 * fract(seed * 2.3), 0.9, 0.026, seed, fine, 0.4, stone_aa(0.42, dist), am);
		base_col = mix(base_col, ash, ashlar_w);
		mortar = mix(mortar, am, ashlar_w);
	}
	// ---------------------------------------------------------------- moellons (pierraille mortiérée)
	if (rubble_w > 0.0) {
		vec3 v = voronoi(uv * 2.7 + vec2(seed * 40.0, seed * 17.0));
		float edge = v.y - v.x;
		float rm = (1.0 - smoothstep(0.02, 0.1, edge)) * stone_aa(0.37, dist);
		vec3 rc = mix(vec3(0.55, 0.50, 0.42), vec3(0.45, 0.43, 0.40), v.z) * (0.8 + 0.4 * fract(v.z * 13.7));
		rc *= 0.92 + 0.16 * fbm3(uv * 14.0);
		vec3 rub = mix(rc, vec3(0.62, 0.58, 0.50) * (0.8 + 0.3 * vnoise(uv * 30.0)), rm);
		base_col = mix(base_col, rub, rubble_w);
		mortar = mix(mortar, rm * 0.8, rubble_w);
	}

	vec3 col = base_col;
	// Humidité, algues et poussière en pied de mur
	float damp = smoothstep(1.4, 0.0, y);
	col *= 1.0 - 0.38 * damp;
	col = mix(col, col * vec3(0.72, 0.9, 0.6), damp * smoothstep(0.4, 0.8, fbm3(uv * 4.0)) * 0.6);
	col *= 1.0 - 0.18 * smoothstep(4.0, 0.0, y);
	// salissure générale et coulures sous les corniches pour les façades de pierre
	col *= 1.0 - 0.12 * wear * smoothstep(0.55, 0.85, fbm3(vec2(uv.x * 2.0, uv.y * 0.3) + 9.0)) * (1.0 - plaster_w);

	// Relief : normale déduite du gradient de la hauteur
	float e = 0.012;
	float h0 = wall_h(p, n, seed, bh, ftype, fine, so, dist, fh);
	vec3 g = vec3(wall_h(p + vec3(e, 0.0, 0.0), n, seed, bh, ftype, fine, so, dist, fh) - h0,
			wall_h(p + vec3(0.0, e, 0.0), n, seed, bh, ftype, fine, so, dist, fh) - h0,
			wall_h(p + vec3(0.0, 0.0, e), n, seed, bh, ftype, fine, so, dist, fh) - h0) / e;
	vec3 nn = perturb_normal(n, g, bump_strength * (1.0 - lod));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);

	ALBEDO = col;
	ROUGHNESS = mix(0.93, 0.8, clamp(mortar + (1.0 - plaster_w) * 0.3, 0.0, 1.0));
	SPECULAR = 0.25;
	AO = 1.0 - 0.5 * mortar * (1.0 - lod);
}

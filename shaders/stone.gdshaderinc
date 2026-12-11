#ifndef STONE_GDSHADERINC
#define STONE_GDSHADERINC
// Appareil de pierre fin : joints irrégulières, pierres légèrement bombées, arêtes épaufrées,
// grain et piqûres, veinage (travertin), mortier sableux. `fine` (0..1) fait disparaître les détails
// de l'ordre du centimètre avec la distance pour éviter le scintillement.
#include "res://shaders/common.gdshaderinc"

void stone_blocks(vec2 uv, float course, float blen, float mw, float seed,
		out float mortar, out float id, out float dome, out float edge, out vec2 cell) {
	float row = floor(uv.y / course);
	float rs = hash11(row * 3.7 + seed * 11.0);
	float len = blen * (0.72 + 0.56 * rs);
	float x = uv.x + hash11(row * 7.13 + seed * 5.0) * len * 6.0;
	float col = floor(x / len);
	id = hash21(vec2(col, row) + seed * 17.0);
	vec2 f = vec2(fract(x / len), fract(uv.y / course));
	vec2 e = min(f, 1.0 - f) * vec2(len, course);
	// joints qui ondulent : chaque pierre a sa propre irrégularité
	e += (vnoise(uv * 11.0 + id * 9.0) - 0.5) * course * 0.07;
	edge = min(e.x, e.y);
	mortar = 1.0 - smoothstep(mw * 0.35, mw, edge);
	dome = smoothstep(mw * 0.6, course * 0.16 + 0.03, edge);
	cell = vec2(col, row);
}

// aa : 1 de près, 0 quand le motif devient plus fin que ~3 pixels (course * 90 .. course * 220 mètres)
float stone_aa(float course, float dist) {
	return 1.0 - smoothstep(course * 90.0, course * 220.0, dist);
}

float stone_height(vec2 uv, float course, float blen, float mw, float seed, float fine, float aa) {
	float mortar; float id; float dome; float edge; vec2 cell;
	stone_blocks(uv, course, blen, mw, seed, mortar, id, dome, edge, cell);
	float h = dome * 0.032 + (id - 0.5) * 0.012;
	// angles épaufrés sur une partie des pierres
	float chip = (1.0 - smoothstep(0.0, 0.07, edge)) * step(0.6, hash21(cell + seed * 3.0)) * 0.012;
	h -= chip;
	h += (fbm3(uv * 18.0 + id * 31.0) - 0.5) * 0.008 * fine;
	h += (vnoise(uv * 64.0) - 0.5) * 0.003 * fine;
	return h * aa;
}

vec3 stone_albedo(vec3 base, vec3 mortar_col, vec2 uv, float course, float blen, float mw, float seed,
		float fine, float variation, float aa, out float mortar_out) {
	float mortar; float id; float dome; float edge; vec2 cell;
	stone_blocks(uv, course, blen, mw, seed, mortar, id, dome, edge, cell);
	float light = 1.0 - variation * 0.5 + variation * id;
	vec3 c = base * light * vec3(1.0 + 0.07 * (id - 0.5), 1.0, 1.0 - 0.09 * (id - 0.5));
	// veinage : bandes douces, orientées horizontalement, propres à chaque pierre
	float vein = sin((uv.y * 6.0 + id * 20.0 + fbm3(uv * 2.5 + id * 5.0) * 5.0) * 3.0) * 0.5 + 0.5;
	c *= 0.94 + 0.12 * vein;
	c *= 0.9 + 0.2 * fbm3(uv * 6.0 + id * 13.0);
	// piqûres et paillettes
	float speck = step(0.982, hash21(floor(uv * 55.0) + seed * 7.0));
	c *= 1.0 - 0.28 * speck * fine;
	// arêtes un peu plus claires (usure), cœur des pierres plus mat
	c *= 1.0 + 0.1 * (1.0 - smoothstep(0.0, 0.05, edge)) * fine;
	vec3 m = mortar_col * (0.78 + 0.44 * vnoise(uv * 38.0)) * (0.9 + 0.2 * hash21(floor(uv * 90.0)));
	mortar_out = mortar * aa;
	vec3 avg = mix(base * (1.0 - variation * 0.5 + variation * 0.5), mortar_col, 0.13);
	return mix(avg, mix(c, m, mortar), aa);
}
#endif

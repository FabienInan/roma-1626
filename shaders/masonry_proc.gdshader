shader_type spatial;
// Appareil de pierre ou de brique en mapping triplanaire (surfaces droites ou courbes).
#include "res://shaders/stone.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.70, 0.64, 0.52);
uniform vec3 mortar_color : source_color = vec3(0.45, 0.42, 0.37);
uniform float course = 0.5;
uniform float block_len = 1.1;
uniform float tint_variation = 0.35;
uniform float mortar_width = 0.03;
uniform float bump_strength = 1.0;
uniform float seed = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float tri_h(vec3 p, vec3 n, float fine, float aa) {
	vec3 w = triw(n);
	float h = 0.0;
	if (w.x > 0.02) { h += w.x * stone_height(vec2(p.z, p.y), course, block_len, mortar_width, seed, fine, aa); }
	if (w.z > 0.02) { h += w.z * stone_height(vec2(p.x, p.y), course, block_len, mortar_width, seed + 1.3, fine, aa); }
	if (w.y > 0.02) { h += w.y * stone_height(vec2(p.x + 3.1, p.z), course, block_len, mortar_width, seed + 2.6, fine, aa); }
	return h;
}

vec4 plane_col(vec2 uv, float s, float fine, float aa) {
	float m;
	vec3 c = stone_albedo(tint, mortar_color, uv, course, block_len, mortar_width, s, fine, tint_variation, aa, m);
	return vec4(c, m);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 p = wpos;
	vec3 w = triw(n);
	float dist = length(VERTEX);
	float lod = smoothstep(18.0, 70.0, dist);
	float fine = 1.0 - smoothstep(4.0, 16.0, dist);
	float aa = stone_aa(course, dist);

	vec4 c = vec4(0.0);
	if (w.x > 0.02) { c += w.x * plane_col(vec2(p.z, p.y), seed, fine, aa); }
	if (w.z > 0.02) { c += w.z * plane_col(vec2(p.x, p.y), seed + 1.3, fine, aa); }
	if (w.y > 0.02) { c += w.y * plane_col(vec2(p.x + 3.1, p.z), seed + 2.6, fine, aa); }
	vec3 col = c.rgb;

	// Patine : humidité et mousse en pied, poussière sur les faces horizontales, coulures
	float damp = smoothstep(1.4, 0.0, p.y);
	float top = smoothstep(0.5, 1.0, n.y);
	float patch = smoothstep(0.4, 0.75, fbm3(p.xz * 1.8 + p.y * 0.7));
	col = mix(col, col * vec3(0.72, 0.9, 0.58), (damp * 0.6 + top * 0.35) * patch);
	col *= 1.0 - 0.3 * damp;
	float streak = fbm3(vec2(p.x + p.z, p.y * 0.18) * vec2(2.4, 1.0) + 5.0);
	col *= 1.0 - 0.25 * smoothstep(0.5, 0.85, streak) * (1.0 - top);
	// mousse dans les joints du bas
	col = mix(col, col * vec3(0.55, 0.75, 0.4), c.a * damp * 0.5);

	float e = 0.01;
	float h0 = tri_h(p, n, fine, aa);
	vec3 g = vec3(tri_h(p + vec3(e, 0.0, 0.0), n, fine, aa) - h0,
			tri_h(p + vec3(0.0, e, 0.0), n, fine, aa) - h0,
			tri_h(p + vec3(0.0, 0.0, e), n, fine, aa) - h0) / e;
	vec3 nn = perturb_normal(n, g, bump_strength * (1.0 - lod));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);

	ALBEDO = col;
	ROUGHNESS = mix(0.8, 0.95, c.a);
	SPECULAR = 0.3;
	AO = 1.0 - 0.5 * c.a * (1.0 - lod);
}

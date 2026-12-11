shader_type spatial;
render_mode cull_disabled;   // statues : aucune face ne doit laisser voir au travers
// Marbre des statues (variante du travertin, visible des deux côtés).
// Variations de teinte en strates, petites cavités caractéristiques, coulures sombres sur les faces verticales.
#include "res://shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.90, 0.82, 0.66);
uniform float pit_amount = 1.0;
uniform float weathering = 1.0;
uniform float roughness_base = 0.78;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float tri_noise(vec3 p, vec3 w, float sc) {
	return w.x * fbm3(p.zy * sc) + w.y * fbm3(p.xz * sc + 7.1) + w.z * fbm3(p.xy * sc + 3.3);
}

float pits(vec2 p) {
	vec3 v = voronoi(p * 3.2);
	return smoothstep(0.10, 0.02, v.x) * step(0.72, v.z);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 w = abs(n);
	w = pow(w, vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = wpos;
	float dist = length(CAMERA_POSITION_WORLD - p);
	float detail = 1.0 - smoothstep(25.0, 90.0, dist);
	// strates horizontales légèrement ondulées
	float strata = fbm3(vec2(p.y * 1.6 + fbm3(p.xz * 0.15) * 2.0, (p.x + p.z) * 0.05));
	float broad = tri_noise(p, w, 0.18);
	float fine = tri_noise(p, w, 2.2);
	vec3 col = tint * (0.86 + 0.16 * strata + 0.10 * (broad - 0.5) + 0.06 * (fine - 0.5) * detail);
	col = mix(col, col * vec3(1.03, 0.98, 0.9), smoothstep(0.55, 0.8, broad));
	// cavités du travertin
	float pv = (w.x * pits(p.zy) + w.y * pits(p.xz) + w.z * pits(p.xy)) * pit_amount * detail;
	col *= 1.0 - 0.45 * pv;
	// coulures sombres sous les saillies (faces verticales), patine au sol
	float vert = 1.0 - w.y;
	float streak = smoothstep(0.55, 0.95, vnoise(vec2((p.x + p.z) * 1.7, p.y * 0.08))) * vert;
	col *= 1.0 - 0.22 * streak * weathering;
	col *= mix(0.82, 1.0, smoothstep(0.0, 2.5, p.y));
	ALBEDO = col;
	ROUGHNESS = roughness_base + 0.15 * pv;
	SPECULAR = 0.35;
}

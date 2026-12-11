shader_type spatial;
// Terre battue, argile craquelée, cailloux, plaques humides, herbe rase, en coordonnées monde (aucune texture).
// Les pentes (berges) gardent la normale du terrain ; le relief fin est ajouté par-dessus.
#include "res://shaders/common.gdshaderinc"

uniform vec3 earth_color : source_color = vec3(0.47, 0.39, 0.27);
uniform vec3 grass_color : source_color = vec3(0.38, 0.41, 0.22);
uniform float grass_amount = 0.35;
uniform float bump_strength = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Hauteur fine : ondulations, craquelures de l'argile sèche, cailloux enfoncés dans la terre.
float earth_h(vec2 wp, float dry, float fine) {
	float h = (fbm3(wp * 2.5) - 0.5) * 0.12 + (fbm3(wp * 11.0) - 0.5) * 0.04;
	vec3 v = voronoi(wp * 3.2);
	h -= dry * (1.0 - smoothstep(0.0, 0.07, v.y - v.x)) * 0.03 * fine;           // fentes de dessiccation
	vec2 pc = wp * 9.0;
	vec2 cf = fract(pc) - 0.5;
	float pr = hash21(floor(pc));
	h += step(0.85, pr) * (1.0 - smoothstep(0.1, 0.26 + 0.12 * pr, length(cf))) * 0.04 * fine;
	return h;
}

void fragment() {
	vec2 wp = wpos.xz;
	float dist = length(VERTEX);
	float lod = smoothstep(20.0, 90.0, dist);
	float fine = 1.0 - smoothstep(4.0, 30.0, dist);

	float g = smoothstep(1.0 - grass_amount - 0.1, 1.0 - grass_amount + 0.15, fbm4(wp * 0.045));
	float detail = fbm4(wp * 2.2);
	float dry = smoothstep(0.5, 0.75, fbm3(wp * 0.12 + 20.0)) * (1.0 - g);       // argile sèche craquelée
	float damp = smoothstep(0.58, 0.8, fbm3(wp * 0.09 + 60.0));                 // plaques de terre humide et sombre

	vec3 earth = earth_color * (0.72 + 0.55 * detail);
	earth = mix(earth, earth * vec3(1.25, 1.12, 0.92), dry * 0.7);               // argile claire
	earth = mix(earth, earth * 0.58, damp * (1.0 - g));                          // terre humide
	vec3 grass = grass_color * (0.62 + 0.75 * detail);
	grass = mix(grass, grass * vec3(1.3, 1.15, 0.7), smoothstep(0.55, 0.85, fbm3(wp * 0.6 + 7.0)) * 0.6);   // herbe sèche, jaunie
	vec3 col = mix(earth, grass, g);

	// fentes sombres de l'argile
	vec3 v = voronoi(wp * 3.2);
	float crack = dry * (1.0 - smoothstep(0.0, 0.07, v.y - v.x)) * fine;
	col *= 1.0 - 0.55 * crack;

	// cailloux de tailles et de couleurs variées, nets de près seulement
	vec2 pc = wp * 9.0;
	vec2 cf = fract(pc) - 0.5;
	float pr = hash21(floor(pc));
	float stone = step(0.85, pr) * (1.0 - smoothstep(0.1, 0.26 + 0.12 * pr, length(cf))) * fine;
	vec3 scol = mix(vec3(0.55, 0.5, 0.42), vec3(0.4, 0.38, 0.36), hash21(floor(pc) + 3.3)) * (0.8 + 0.4 * hash21(floor(pc) + 9.9));
	col = mix(col, scol, stone * (1.0 - g * 0.8));

	// petites touffes d'herbe rase éparses dans la terre nue, pierres plus fines
	vec2 tc = wp * 14.0;
	float tuft = step(0.93, hash21(floor(tc))) * (1.0 - smoothstep(0.1, 0.3, length(fract(tc) - 0.5))) * (1.0 - g) * fine;
	col = mix(col, grass_color * 0.7, tuft * 0.8);

	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float e = 0.02;
	float h0 = earth_h(wp, dry, fine);
	vec2 gr = vec2(earth_h(wp + vec2(e, 0.0), dry, fine) - h0, earth_h(wp + vec2(0.0, e), dry, fine) - h0) / e;
	gr *= bump_strength * (1.0 - lod);
	vec3 nn = normalize(wn - vec3(gr.x, 0.0, gr.y) * smoothstep(0.6, 0.9, wn.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);

	col = mix(col, earth_color * (0.8 + 0.3 * fbm3(wp * 0.7)) * mix(1.0, 0.62, damp), lod * 0.5);
	ALBEDO = col;
	ROUGHNESS = mix(1.0, 0.75, damp * (1.0 - g)) ;
	SPECULAR = 0.15;
}

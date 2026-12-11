shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Feuillage en cartes : motif de feuilles dessiné ici (aucune texture), découpe alpha, lumière traversante, vent.
// Couleur des sommets : r = poids de balancement, g = phase, b = poids de frémissement.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"

uniform int leaf_type = 1;               // 0 aiguilles, 1 petites feuilles, 2 grandes feuilles, 3 brins d'herbe
uniform vec3 color_a : source_color = vec3(0.16, 0.26, 0.10);
uniform vec3 color_b : source_color = vec3(0.30, 0.40, 0.16);
uniform float leaf_scale = 7.0;
uniform float coverage = 0.55;
uniform float sway_amount = 0.35;
uniform float flutter_amount = 0.04;
uniform float translucency = 0.55;

varying vec3 tint_var;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = wind_offset(origin, wv, COLOR.r, COLOR.g, COLOR.b, sway_amount, flutter_amount, TIME);
	float sc2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * off) / sc2;
	tint_var = vec3(hash11(COLOR.g * 91.7 + origin.x * 0.13), hash11(origin.z * 0.29 + 3.1), COLOR.r);
}

float leaf_mask(vec2 uv, out float shade) {
	shade = 0.5;
	if (leaf_type == 3) {
		// brins d'herbe : nombreux, fins, effilés et légèrement courbés (v = 0 en haut de la carte)
		float v = 1.0 - uv.y;
		float x = uv.x * 26.0;
		float id = floor(x);
		float hgt = 0.45 + 0.55 * hash11(id + 7.0);
		float bend = (hash11(id + 3.0) - 0.5) * 1.6 * v * v;
		float f = fract(x) - 0.5 - (hash11(id) - 0.5) * 0.5 - bend;
		float width = 0.3 * (1.0 - pow(clamp(v / hgt, 0.0, 1.0), 1.4));
		shade = 0.55 + 0.45 * v + 0.15 * hash11(id + 11.0);
		return step(abs(f), width) * step(v, hgt);
	}
	vec2 c = uv - 0.5;
	float edge = 1.0 - smoothstep(0.32, 0.5, length(c) + 0.12 * (vnoise(uv * 6.0) - 0.5));
	// Sortie anticipée exacte : le résultat final est un masque multiplié par `edge` puis comparé à 0,5 ; si edge < 0,5 le pixel est
	// rejeté quoi qu'il arrive. Près de la moitié de chaque carte est dans ce cas : on évite tout le calcul des feuilles.
	if (edge < 0.5) {
		return 0.0;
	}
	if (leaf_type == 0) {
		// aiguilles de pin : traits fins rayonnant depuis plusieurs touffes
		vec3 v = voronoi(uv * leaf_scale * 0.45);
		vec2 dir = normalize(vec2(sin(v.z * 31.0), cos(v.z * 31.0)) + 0.0001);
		float a = atan(c.y + v.z, c.x + v.z * 0.7);
		float strokes = smoothstep(0.55, 0.95, abs(sin(a * 38.0 + v.z * 20.0 + uv.x * 9.0)));
		float tuft = 1.0 - smoothstep(0.2, 0.55, v.x);
		shade = 0.35 + 0.65 * (1.0 - v.x);
		return max(strokes * tuft, step(v.x, 0.12)) * edge;
	}
	// feuilles : une ellipse orientée au hasard par cellule
	float sc = leaf_scale * (leaf_type == 2 ? 0.55 : 1.0);
	vec2 p = uv * sc;
	vec2 ip = floor(p);
	float best = 0.0;
	// Élagage exact : une feuille atteint le point p seulement si son centre en est à moins de 0,35 (décalage maximal du centre)
	// + 0,42 ou 0,46 (demi-longueur de la feuille). Les cellules voisines qui ne peuvent pas le satisfaire sont sautées,
	// et la présence d'une feuille (rnd.y) est testée avant sa rotation. Mêmes pixels, environ 4 fois moins de calcul.
	float reach = 0.352 + (leaf_type == 2 ? 0.46 : 0.42);
	vec2 fp = fract(p);
	for (int j = -1; j <= 1; j++) {
		if ((j == -1 && fp.y > reach - 0.5) || (j == 1 && fp.y < 1.5 - reach)) {
			continue;
		}
		for (int i = -1; i <= 1; i++) {
			if ((i == -1 && fp.x > reach - 0.5) || (i == 1 && fp.x < 1.5 - reach)) {
				continue;
			}
			vec2 cell = ip + vec2(float(i), float(j));
			vec2 rnd = hash22(cell);
			if (rnd.y >= coverage + 0.25) {
				continue;
			}
			vec2 center = cell + 0.5 + (rnd - 0.5) * 0.7;
			float ang = rnd.x * 6.2831;
			vec2 q = p - center;
			q = vec2(cos(ang) * q.x - sin(ang) * q.y, sin(ang) * q.x + cos(ang) * q.y);
			float e = length(q / vec2(0.22, leaf_type == 2 ? 0.46 : 0.42));
			if (e < 1.0) {
				best = 1.0;
				shade = 0.45 + 0.55 * (1.0 - e) * (0.7 + 0.3 * rnd.y) + 0.12 * step(abs(q.x), 0.015);
			}
		}
	}
	return best * edge;
}

void fragment() {
	float shade;
	float m = leaf_mask(UV, shade);
	if (m < 0.5) {
		discard;
	}
	vec3 col = mix(color_a, color_b, clamp(shade * 0.8 + tint_var.x * 0.35 - 0.1, 0.0, 1.0));
	col *= 0.85 + 0.3 * tint_var.y;
	col *= mix(0.65, 1.0, tint_var.z);           // intérieur du houppier plus sombre
	ALBEDO = col;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	BACKLIGHT = col * translucency * (leaf_type == 3 ? 0.35 : 1.0);
}

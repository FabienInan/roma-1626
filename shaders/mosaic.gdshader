shader_type spatial;
// Mosaïques de Saint-Pierre (dessins du Cavalier d'Arpin, 1603-1612 pour la calotte ; Évangélistes des pendentifs, vers 1600) :
// fond d'or, registres de figures sur fond bleu. Les figures ne sont pas copiées : seulement l'ordonnance (seize fuseaux, six
// registres, médaillons, cadres dorés), lisible de loin. Motif en coordonnées du monde.
//  mode 0 : calotte (seize fuseaux entre les nervures, six registres de h0 à h1)
//  mode 1 : tondo (disque de centre `center`, rayon `radius`, plan (axis_u, axis_v))
//  mode 2 : coupolette du lanternon (Dieu le Père dans une gloire)
//  mode 3 : panneau rectangulaire (la Navicella de Giotto), demi-tailles radius × height dans le plan (axis_u, axis_v)
#include "res://shaders/common.gdshaderinc"

uniform vec3 center = vec3(0.0);
uniform int mode = 0;
uniform float h0 = 0.0;
uniform float h1 = 1.0;
uniform float radius = 1.0;
uniform float height = 1.0;
uniform vec3 axis_u = vec3(1.0, 0.0, 0.0);
uniform vec3 axis_v = vec3(0.0, 1.0, 0.0);

varying vec3 wpos;

const vec3 GOLD = vec3(0.80, 0.61, 0.25);
const vec3 BLUE = vec3(0.10, 0.17, 0.42);
const vec3 RED = vec3(0.52, 0.13, 0.11);
const vec3 FLESH = vec3(0.86, 0.68, 0.54);
const vec3 WHITE = vec3(0.90, 0.88, 0.82);
const vec3 GREEN = vec3(0.16, 0.33, 0.30);

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float box2(vec2 p, vec2 h, float aa) {
	vec2 d = abs(p) - h;
	float s = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	return 1.0 - smoothstep(-aa, aa, s);
}

float disc(vec2 p, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, length(p));
}

// Figure stylisée (tête, buste, drapé) dans un cadre de coordonnées p (unités du panneau).
vec3 figure(vec3 col, vec2 p, float sc, vec3 robe, float aa) {
	col = mix(col, robe, box2(p - vec2(0.0, -0.18 * sc), vec2(0.17, 0.30) * sc, aa));
	col = mix(col, robe * 0.75, box2(p - vec2(0.0, -0.05 * sc), vec2(0.21, 0.08) * sc, aa));
	col = mix(col, FLESH, disc(p - vec2(0.0, 0.2 * sc), 0.09 * sc, aa));
	col = mix(col, GOLD * 1.1, disc(p - vec2(0.0, 0.22 * sc), 0.15 * sc, aa) * (1.0 - disc(p - vec2(0.0, 0.2 * sc), 0.1 * sc, aa)) * 0.7);
	return col;
}

void fragment() {
	vec3 d = wpos - center;
	float dist = length(VERTEX);
	vec3 col = GOLD;
	vec2 uv = vec2(0.0);
	if (mode == 0) {
		float a = atan(d.z, d.x);
		float sec = a / (TAU / 16.0);
		float fs = fract(sec) - 0.5;
		float t = clamp((wpos.y - h0) / (h1 - h0), 0.0, 1.0);
		float tier = floor(t * 6.0);
		float ft = fract(t * 6.0) - 0.5;
		// largeur d'un fuseau rapportée à la hauteur d'un registre : la calotte se resserre vers le haut
		float aspect = mix(2.4, 0.6, t);
		vec2 p = vec2(fs * aspect, ft);
		float aa = max(fwidth(p.x), fwidth(p.y)) * 1.5;
		uv = vec2(sec * 40.0, t * 160.0);
		float frame = smoothstep(0.43 - aa, 0.43 + aa, abs(ft));
		if (tier < 0.5) {
			// bustes de papes et de saints dans des rectangles bleus
			col = mix(col, BLUE, box2(p, vec2(0.34 * aspect * 0.5, 0.33), aa));
			col = figure(col, p * vec2(1.0, 1.0), 0.9, WHITE, aa);
		} else if (tier < 1.5) {
			// le Christ, la Vierge, les apôtres : grandes figures debout
			col = mix(col, BLUE, box2(p, vec2(0.36 * aspect * 0.5, 0.38), aa));
			col = figure(col, p, 1.1, mod(floor(sec), 2.0) > 0.5 ? RED : WHITE, aa);
		} else if (tier < 2.5) {
			// anges portant les instruments de la Passion, dans des médaillons
			col = mix(col, BLUE, disc(p, 0.3, aa));
			col = figure(col, p, 0.8, WHITE, aa);
		} else if (tier < 3.5) {
			// anges en buste
			col = mix(col, BLUE * 1.2, box2(p, vec2(0.28 * aspect * 0.5, 0.3), aa));
			col = mix(col, FLESH, disc(p - vec2(0.0, 0.05), 0.08, aa));
		} else if (tier < 4.5) {
			// têtes de chérubins
			col = mix(col, BLUE, disc(p, 0.22, aa));
			col = mix(col, FLESH, disc(p, 0.09, aa));
		} else {
			// séraphins (ailes rouges)
			col = mix(col, RED, disc(p, 0.2, aa) * (1.0 - disc(p, 0.1, aa)));
			col = mix(col, FLESH, disc(p, 0.07, aa));
		}
		col = mix(col, GOLD * 0.8, frame);
	} else if (mode == 1) {
		vec2 p = vec2(dot(d, axis_u), dot(d, axis_v)) / radius;
		float aa = max(fwidth(p.x), fwidth(p.y)) * 1.5;
		uv = p * 60.0;
		float r = length(p);
		col = BLUE;
		col = figure(col, p * 1.6, 1.0, RED, aa);
		col = mix(col, GOLD, smoothstep(0.86 - aa, 0.86 + aa, r));
		col = mix(col, GOLD * 0.7, smoothstep(0.86 - aa, 0.86 + aa, r) * (1.0 - smoothstep(0.92 - aa, 0.92 + aa, r)));
	} else if (mode == 2) {
		vec2 p = d.xz / radius;
		float aa = max(fwidth(p.x), fwidth(p.y)) * 1.5;
		uv = p * 50.0;
		float a = atan(p.y, p.x);
		float rays = 0.5 + 0.5 * sin(a * 24.0);
		col = mix(GOLD, GOLD * 1.25, rays * 0.5);
		col = mix(col, WHITE, disc(p, 0.36, aa));
		col = figure(col, vec2(p.x, p.y) * 1.3, 1.0, RED, aa);
	} else {
		vec2 p = vec2(dot(d, axis_u) / radius, dot(d, axis_v) / height);
		float aa = max(fwidth(p.x), fwidth(p.y)) * 1.5;
		uv = vec2(p.x * radius, p.y * height) * 30.0;
		float sea = 0.5 + 0.5 * sin(p.x * 18.0 + sin(p.y * 9.0) * 2.0);
		col = mix(GREEN, GREEN * 1.4, sea * 0.4);
		col = mix(col, GOLD, smoothstep(0.2, 0.25, p.y));
		col = mix(col, vec3(0.38, 0.24, 0.14), box2(p - vec2(0.0, -0.05), vec2(0.42, 0.08), aa));
		col = mix(col, WHITE, box2(p - vec2(0.02, 0.32), vec2(0.18, 0.28), aa));
		col = mix(col, GOLD * 0.75, smoothstep(0.9, 0.92, max(abs(p.x), abs(p.y))));
	}
	// tesselles : petites variations de teinte et de relief, effacées au loin
	float tess = hash21(floor(uv));
	float near = 1.0 - smoothstep(15.0, 60.0, dist);
	col *= 1.0 + (tess - 0.5) * 0.22 * near;
	ALBEDO = col;
	float goldness = smoothstep(0.15, 0.35, col.r - col.b);
	METALLIC = goldness * 0.35;
	ROUGHNESS = mix(0.75, 0.45, goldness);
}

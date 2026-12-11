#ifndef COMMON_GDSHADERINC
#define COMMON_GDSHADERINC
// Fonctions communes aux shaders de matériaux procéduraux.

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm3(vec2 p) {
	float v = 0.5 * vnoise(p);
	p = p * 2.03 + vec2(17.1, 9.2);
	v += 0.25 * vnoise(p);
	p = p * 2.03 + vec2(5.3, 23.7);
	v += 0.125 * vnoise(p);
	return v / 0.875;
}

float fbm4(vec2 p) {
	float v = 0.5 * vnoise(p);
	p = p * 2.03 + vec2(17.1, 9.2);
	v += 0.25 * vnoise(p);
	p = p * 2.03 + vec2(5.3, 23.7);
	v += 0.125 * vnoise(p);
	p = p * 2.03 + vec2(11.9, 3.1);
	v += 0.0625 * vnoise(p);
	return v / 0.9375;
}

// Voronoi : x = distance au point le plus proche, y = au deuxième, z = identifiant aléatoire
vec3 voronoi(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(ip + g);
			vec2 r = g + o - fp;
			float d = dot(r, r);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = hash21(ip + g);
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec3(sqrt(f1), sqrt(f2), id);
}

// Poids du mapping triplanaire
vec3 triw(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / (w.x + w.y + w.z + 0.00001);
}

// Incline la normale selon le gradient d'une carte de hauteur (espace monde)
vec3 perturb_normal(vec3 n, vec3 g, float s) {
	vec3 gt = g - n * dot(g, n);
	return normalize(n - gt * s);
}

#endif

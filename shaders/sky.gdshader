shader_type sky;
// Ciel procédural : dégradé, soleil/lune, nuages (fbm) et étoiles la nuit.

uniform vec3 top_color : source_color = vec3(0.30, 0.55, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.75, 0.85, 0.95);
uniform vec3 ground_color : source_color = vec3(0.30, 0.28, 0.24);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 cloud_shadow : source_color = vec3(0.55, 0.60, 0.70);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.5;
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float sun_strength : hint_range(0.0, 4.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = dir.y;

	// Dégradé ciel / sol
	vec3 col;
	if (h >= 0.0) {
		col = mix(horizon_color, top_color, pow(clamp(h, 0.0, 1.0), 0.45));
	} else {
		col = mix(horizon_color, ground_color, clamp(-h * 5.0, 0.0, 1.0));
	}

	// Étoiles
	if (h > 0.0 && star_amount > 0.0) {
		vec3 sp = dir * 220.0;
		vec3 cell = floor(sp);
		float r = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float star = step(0.9975, r) * smoothstep(0.0, 0.25, h);
		col += vec3(star) * star_amount * (0.6 + 0.8 * fract(r * 91.7));
	}

	// Soleil (ou lune quand la lumière est faible)
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sd = max(dot(dir, sun_dir), 0.0);
	float disc = smoothstep(0.9993, 0.9997, sd);
	float halo = pow(sd, 24.0) * 0.35 + pow(sd, 6.0) * 0.12;
	col += LIGHT0_COLOR * (disc * 6.0 + halo) * sun_strength * step(0.0, h + 0.02);

	// Nuages
	if (h > 0.0) {
		vec2 uv = dir.xz / (h + 0.18);
		uv = uv * 0.55 + vec2(TIME * 0.006, TIME * 0.002);
		float n = fbm(uv);
		float d = smoothstep(1.0 - cloud_cover * 0.9, 1.0 - cloud_cover * 0.9 + 0.28, n);
		// Éclairage simple : plus clair vers le soleil, ombré en dessous
		float lit = clamp(0.55 + 0.7 * (fbm(uv + sun_dir.xz * 0.08) - n) * 4.0 + pow(sd, 3.0) * 0.5, 0.0, 1.0);
		vec3 ccol = mix(cloud_shadow, cloud_light, lit);
		float fade = smoothstep(0.0, 0.18, h);
		col = mix(col, ccol, d * fade * 0.92);
	}

	COLOR = col;
}

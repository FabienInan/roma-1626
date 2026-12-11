shader_type spatial;
// Terre et gravier à textures photographiques (ambientCG, CC0) : Ground103 (terre battue) et Ground108 (gravier et cailloux),
// posées à deux échelles pour casser la répétition, avec les herbes rases du terrain (teinte). Les pentes (berges) gardent
// la normale du terrain. Mêmes réglages que l'ancien shader : earth_color (teinte), grass_color, grass_amount, bump_strength.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform vec3 earth_color : source_color = vec3(0.47, 0.39, 0.27);
uniform vec3 grass_color : source_color = vec3(0.38, 0.41, 0.22);
uniform float grass_amount = 0.35;
uniform float bump_strength = 1.0;
uniform sampler2D dirt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 3.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = wpos.xz;
	float dist = length(VERTEX);
	float lod = smoothstep(40.0, 170.0, dist);

	float g = smoothstep(1.0 - grass_amount - 0.1, 1.0 - grass_amount + 0.15, fbm4(wp * 0.045));
	// deux échelles de la terre, mélangées par un bruit lent
	vec2 u1 = wp / tile;
	vec2 u2 = rotv(wp, 0.9) / (tile * 0.61) + vec2(3.7, 1.9);
	float mk = smoothstep(0.35, 0.65, fbm3(wp * 0.07));
	vec4 c1 = texture(dirt_c, u1);
	vec4 c2 = texture(dirt_c, u2);
	vec4 dc = mix(c1, c2, mk);
	// plaques de gravier
	float gm = smoothstep(0.5, 0.75, fbm3(wp * 0.06 + 20.0)) * (1.0 - g * 0.8);
	vec2 gu = wp / 2.4;
	vec4 gc = texture(grav_c, gu);
	vec3 col = mix(dc.rgb, gc.rgb, gm);
	col *= earth_color / vec3(0.47, 0.39, 0.27) * (0.9 + 0.2 * fbm3(wp * 0.3));
	// herbe rase : teinte, plus claire où la terre est claire
	float lum = dot(dc.rgb, vec3(0.3, 0.55, 0.15));
	vec3 grass = grass_color * (0.55 + 1.1 * lum);
	grass = mix(grass, grass * vec3(1.3, 1.15, 0.7), smoothstep(0.55, 0.85, fbm3(wp * 0.6 + 7.0)) * 0.6);
	col = mix(col, grass, g * 0.85);

	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 nn = wn;
	float rough = 0.95;
	if (lod < 0.97) {
		vec3 n1 = texture(dirt_n, u1).xyz;
		vec3 gn = texture(grav_n, gu).xyz;
		vec3 tn = unpack_n(mix(n1, gn, gm), bump_strength * (1.0 - lod) * (1.0 - g * 0.5));
		nn = normalize(vec3(tn.x, 0.0, -tn.y) + wn * tn.z);
		rough = mix(n1.z, gn.z, gm);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.5, 1.0);
	SPECULAR = 0.15;
}

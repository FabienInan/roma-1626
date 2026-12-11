shader_type spatial;
// Écorce : sillons verticaux, plaques (pin), lichens ; le tronc suit le balancement du vent.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/wind.gdshaderinc"

uniform vec3 bark_color : source_color = vec3(0.30, 0.24, 0.19);
uniform float plates = 0.0;              // 1 : écorce en plaques (pin parasol)
uniform float sway_amount = 0.35;

varying vec3 lpos;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = wind_offset(origin, wv, COLOR.r, COLOR.g, 0.0, sway_amount, 0.0, TIME);
	float sc2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * off) / sc2;
	lpos = VERTEX;
}

void fragment() {
	vec2 uv = vec2(UV.x * 5.0, UV.y * 1.6);
	// sillons verticaux (écorce fissurée) ou plaques allongées séparées par des fissures sombres (pin parasol)
	float furrow = abs(sin(uv.x * 3.1416 + fbm3(uv * vec2(1.0, 0.5)) * 3.0));
	vec3 v = voronoi(uv * vec2(1.5, 0.55));
	float plate = smoothstep(0.02, 0.16, v.y - v.x);
	float h = mix(furrow, plate, plates);
	vec3 col = bark_color * (0.32 + 0.78 * h);
	col *= 0.9 + 0.2 * v.z * plates;                                         // plaques de teintes variées
	col = mix(col, col * vec3(0.9, 1.02, 0.86), smoothstep(0.6, 0.85, vnoise(uv * 3.0)) * 0.4);   // lichens
	ALBEDO = col;
	ROUGHNESS = 0.95;
	NORMAL_MAP = normalize(vec3((h - 0.5) * 1.1, 0.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}

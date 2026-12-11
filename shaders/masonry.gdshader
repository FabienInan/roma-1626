shader_type spatial;
// Appareil de pierre ou de brique en mapping triplanaire (surfaces droites ou courbes), à textures ambientCG :
// kind 0 : pierre de taille (Bricks076A, luminance teintée par `tint`) ; kind 1 : brique (Bricks094) ; kind 2 : moellons (Rocks025).
// Les réglages historiques (tint, course, block_len, tint_variation, bump_strength, seed) sont conservés ; la taille des blocs fixe
// l'échelle de la texture (`block_len` mètres par bloc).
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.70, 0.64, 0.52);
uniform vec3 mortar_color : source_color = vec3(0.45, 0.42, 0.37);
uniform float course = 0.5;
uniform float block_len = 1.1;
uniform float tint_variation = 0.35;
uniform float mortar_width = 0.03;
uniform float bump_strength = 1.0;
uniform float seed = 0.0;
uniform int kind = 0;
uniform sampler2D ma_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // pierre
uniform sampler2D ma_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mb_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // brique
uniform sampler2D mb_n : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 p = wpos + vec3(seed * 7.3, seed * 3.1, seed * 5.7);
	float dist = length(VERTEX);
	float lod = smoothstep(25.0, 120.0, dist);
	vec3 w = triw(n);
	w *= vec3(step(0.03, w.x), step(0.03, w.y), step(0.03, w.z));
	w /= (w.x + w.y + w.z);

	// échelle : une texture de pierre couvre environ 4,8 blocs, une de brique environ 10
	float sz = kind == 1 ? clamp(block_len * 10.0, 1.5, 6.0) : clamp(block_len * 4.8, 2.4, 6.0);
	vec2 ux = vec2(p.z, -p.y) / sz;
	vec2 uy = vec2(p.x, -p.z) / sz;
	vec2 uz = vec2(p.x, -p.y) / sz;
	vec4 cx = vec4(0.0);
	vec4 cy = vec4(0.0);
	vec4 cz = vec4(0.0);
	vec3 tx = vec3(0.5, 0.5, 0.8);
	vec3 ty = vec3(0.5, 0.5, 0.8);
	vec3 tz = vec3(0.5, 0.5, 0.8);
	if (kind == 1) {
		if (w.x > 0.0) { cx = textureGrad(mb_c, ux, dFdx(ux), dFdy(ux)); tx = textureGrad(mb_n, ux, dFdx(ux), dFdy(ux)).xyz; }
		if (w.y > 0.0) { cy = textureGrad(mb_c, uy, dFdx(uy), dFdy(uy)); ty = textureGrad(mb_n, uy, dFdx(uy), dFdy(uy)).xyz; }
		if (w.z > 0.0) { cz = textureGrad(mb_c, uz, dFdx(uz), dFdy(uz)); tz = textureGrad(mb_n, uz, dFdx(uz), dFdy(uz)).xyz; }
	} else {
		if (w.x > 0.0) { cx = textureGrad(ma_c, ux, dFdx(ux), dFdy(ux)); tx = textureGrad(ma_n, ux, dFdx(ux), dFdy(ux)).xyz; }
		if (w.y > 0.0) { cy = textureGrad(ma_c, uy, dFdx(uy), dFdy(uy)); ty = textureGrad(ma_n, uy, dFdx(uy), dFdy(uy)).xyz; }
		if (w.z > 0.0) { cz = textureGrad(ma_c, uz, dFdx(uz), dFdy(uz)); tz = textureGrad(ma_n, uz, dFdx(uz), dFdy(uz)).xyz; }
	}
	vec3 tex = (cx.rgb * w.x + cy.rgb * w.y + cz.rgb * w.z);
	float rough = tx.z * w.x + ty.z * w.y + tz.z * w.z;

	vec3 col;
	if (kind == 1) {
		col = tex * mix(vec3(1.0), tint / vec3(0.66, 0.36, 0.26), 0.45);
	} else {
		col = tint * clamp(dot(tex, LUMW) / 0.34, 0.4, 1.7);
	}
	col *= 1.0 - tint_variation * 0.5 + tint_variation * fbm3(p.xz * 0.35 + p.y * 0.21);

	// normale : triplanaire « whiteout » (Golus)
	float st = bump_strength * (1.0 - lod * 0.85);
	vec3 nx = unpack_n(tx, st);
	vec3 ny = unpack_n(ty, st);
	vec3 nz = unpack_n(tz, st);
	vec3 s = sign(n);
	nx.x *= s.x;
	ny.x *= s.y;
	nz.x *= -s.z;
	nx = vec3(nx.xy + n.zy, abs(nx.z) * n.x);
	ny = vec3(ny.xy + n.xz, abs(ny.z) * n.y);
	nz = vec3(nz.xy + n.xy, abs(nz.z) * n.z);
	vec3 wn = normalize(nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.5, 1.0);
	SPECULAR = 0.25;
}

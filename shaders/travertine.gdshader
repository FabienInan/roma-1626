shader_type spatial;
// Travertin taillé à texture ambientCG (Travertine009, stratifié, veiné), en mapping triplanaire : pour les moulures, colonnes,
// chapiteaux. Teinté par `tint` ; coulures sombres sous les saillies en plus, légère patine au sol.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.90, 0.82, 0.66);
uniform float pit_amount = 1.0;
uniform float weathering = 1.0;
uniform float roughness_base = 0.78;
uniform sampler2D tv_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tv_n : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 p = wpos;
	float dist = length(VERTEX);
	float lod = smoothstep(25.0, 120.0, dist);
	vec3 w = triw(n);
	w *= vec3(step(0.03, w.x), step(0.03, w.y), step(0.03, w.z));
	w /= (w.x + w.y + w.z);
	float sz = 2.4;
	vec2 ux = vec2(p.z, -p.y) / sz;
	vec2 uy = vec2(p.x, -p.z) / sz;
	vec2 uz = vec2(p.x, -p.y) / sz;
	vec4 cx = vec4(0.0);
	vec4 cy = vec4(0.0);
	vec4 cz = vec4(0.0);
	vec3 tx = vec3(0.5, 0.5, 0.8);
	vec3 ty = vec3(0.5, 0.5, 0.8);
	vec3 tz = vec3(0.5, 0.5, 0.8);
	if (w.x > 0.0) { cx = textureGrad(tv_c, ux, dFdx(ux), dFdy(ux)); tx = textureGrad(tv_n, ux, dFdx(ux), dFdy(ux)).xyz; }
	if (w.y > 0.0) { cy = textureGrad(tv_c, uy, dFdx(uy), dFdy(uy)); ty = textureGrad(tv_n, uy, dFdx(uy), dFdy(uy)).xyz; }
	if (w.z > 0.0) { cz = textureGrad(tv_c, uz, dFdx(uz), dFdy(uz)); tz = textureGrad(tv_n, uz, dFdx(uz), dFdy(uz)).xyz; }
	vec3 tex = cx.rgb * w.x + cy.rgb * w.y + cz.rgb * w.z;
	float rough = tx.z * w.x + ty.z * w.y + tz.z * w.z;

	vec3 col = tex * (tint / vec3(0.87, 0.79, 0.67)) * (0.9 + 0.2 * fbm3(p.xz * 0.2 + p.y * 0.1));
	// coulures sombres sous les saillies (faces verticales), patine au sol
	float vert = 1.0 - w.y;
	float streak = smoothstep(0.55, 0.95, vnoise(vec2((p.x + p.z) * 1.7, p.y * 0.08))) * vert;
	col *= 1.0 - 0.2 * streak * weathering;
	col *= mix(0.82, 1.0, smoothstep(0.0, 2.5, p.y));

	float st = 0.8 * (1.0 - lod * 0.85);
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
	ROUGHNESS = clamp(rough * 0.9, 0.5, 1.0);
	SPECULAR = 0.35;
}

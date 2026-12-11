shader_type spatial;
// Façade à textures ambientCG. Mode « données de sommet » (use_vertex_data) : chaque maison porte dans sa couleur de sommet
//   rgb = teinte de l'enduit (sRGB), a = graine (0..1) dont on tire le style de façade :
//   enduit sur soubassement de pierre (Plaster001 ou, une fois sur cinq, PaintedPlaster007), brique apparente (Bricks094),
//   pierre de taille (Bricks076A), moellons (Rocks025) ; l'enduit écaillé laisse voir la brique.
// L'enduit et la pierre gardent le DÉTAIL de la photo (luminance) mais prennent la teinte de la maison.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform vec3 plaster_color : source_color = vec3(0.82, 0.70, 0.52);
uniform vec3 stone_color : source_color = vec3(0.64, 0.59, 0.50);
uniform float base_height = 2.4;
uniform float floor_height = 4.0;
uniform float bump_strength = 1.0;
uniform bool use_vertex_data = false;
uniform sampler2D pl_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pl_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pp_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pp_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D br_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D br_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D as_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D as_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rk_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rk_n : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wpos;
varying vec3 wnorm;
varying vec4 vcol;
varying vec2 vuv;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
	vuv = UV;   // (hauteur du rez-de-chaussée, hauteur d'un étage) propres à chaque maison
}

// Coordonnée horizontale le long du mur : fonctionne pour une orientation quelconque
float wall_u(vec3 p, vec3 n) {
	vec2 hn = normalize(n.xz + vec2(0.00001));
	return dot(p.xz, vec2(-hn.y, hn.x));
}

float style_type(float seed) { return fract(seed * 7.31); }
float style_base_h(float seed) { return fract(seed * 3.17) < 0.8 ? 1.0 + 1.8 * fract(seed * 5.3) : 0.0; }

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 p = wpos;
	float dist = length(VERTEX);
	float lod = smoothstep(25.0, 120.0, dist);

	float seed = use_vertex_data ? vcol.a : 0.37;
	vec3 pl = use_vertex_data ? pow(vcol.rgb, vec3(2.2)) : plaster_color;
	float ftype = use_vertex_data ? style_type(seed) : 0.0;
	float bh = use_vertex_data ? style_base_h(seed) : base_height;
	float so = seed * 137.0;
	float wear = 0.4 + 1.2 * fract(seed * 2.9);

	vec2 uv = vec2(wall_u(p, n) + so, p.y);     // mètres le long du mur, hauteur
	vec2 uvt = vec2(uv.x, -uv.y);               // v vers le bas : le haut de l'image est en haut du mur
	vec2 dx = dFdx(uvt);
	vec2 dy = dFdy(uvt);
	float y = p.y;

	vec3 col;
	vec3 tr;                                      // texture « _n » brute : normale (R,G) et rugosité (B)
	vec3 stone_base = use_vertex_data
		? mix(mix(vec3(0.62, 0.58, 0.50), vec3(0.52, 0.50, 0.46), fract(seed * 6.1)) * (0.85 + 0.3 * fract(seed * 8.3)), pl * 0.8, 0.22)
		: stone_color;

	if (ftype <= 0.67) {
		// ---------------------------------------------------------------- enduit
		vec4 pc;
		vec3 plaster;
		if (fract(seed * 11.3) < 0.2) {
			vec2 u = uvt / 3.0;
			pc = textureGrad(pp_c, u, dx / 3.0, dy / 3.0);
			tr = textureGrad(pp_n, u, dx / 3.0, dy / 3.0).xyz;
			plaster = mix(pl * clamp(dot(pc.rgb, LUMW) / 0.50, 0.5, 1.4), pc.rgb * vec3(1.15, 1.05, 0.9), 0.6);
		} else {
			vec2 u = uvt / 2.2;
			pc = textureGrad(pl_c, u, dx / 2.2, dy / 2.2);
			tr = textureGrad(pl_n, u, dx / 2.2, dy / 2.2).xyz;
			plaster = pl * clamp(dot(pc.rgb, LUMW) / 0.78, 0.5, 1.3);
		}
		if (dist < 400.0) {
			float mott = fbm4(uv * 2.3);
			plaster *= 0.9 + 0.2 * mott;
			float streak = fbm3(vec2(uv.x * 3.2, uv.y * 0.16) + 3.0);
			plaster *= 1.0 - 0.28 * wear * smoothstep(0.5, 0.85, streak);
		}
		float repaired = smoothstep(0.55, 0.62, fbm3(uv * 0.45 + 7.0));
		plaster = mix(plaster, plaster * vec3(1.10, 1.05, 0.93), repaired * 0.7);
		// écaillage : la brique apparaît sous l'enduit, plus ou moins selon l'âge de la maison (taches d'environ 1 m : toujours calculées)
		float flake_n = fbm4(uv * 0.9 + 11.0);
		float flake = smoothstep(0.74 - 0.09 * wear, 0.75 - 0.09 * wear, flake_n) * smoothstep(9.0, 0.5, y);
		float rim = smoothstep(0.73 - 0.09 * wear, 0.74 - 0.09 * wear, flake_n) * (1.0 - flake);
		plaster *= 1.0 + 0.1 * rim;
		if (flake > 0.01) {
			vec2 ub = uvt / vec2(2.2, 1.1);
			vec4 bc = textureGrad(br_c, ub, dx / vec2(2.2, 1.1), dy / vec2(2.2, 1.1));
			vec3 bt = textureGrad(br_n, ub, dx / vec2(2.2, 1.1), dy / vec2(2.2, 1.1)).xyz;
			plaster = mix(plaster, bc.rgb, flake);
			tr = mix(tr, bt, flake);
		}
		// soubassement en pierre de taille
		float base_mask = (1.0 - smoothstep(bh - 0.04, bh + 0.04, y)) * step(0.1, bh);
		if (base_mask > 0.01) {
			vec2 ua = uvt / 3.0;
			vec4 ac = textureGrad(as_c, ua, dx / 3.0, dy / 3.0);
			vec3 at = textureGrad(as_n, ua, dx / 3.0, dy / 3.0).xyz;
			vec3 stone = stone_base * clamp(dot(ac.rgb, LUMW) / 0.34, 0.4, 1.6);
			plaster = mix(plaster, stone, base_mask);
			tr = mix(tr, at, base_mask);
		}
		col = plaster;
	} else if (ftype <= 0.81) {
		// ---------------------------------------------------------------- brique apparente
		vec2 ub = uvt / vec2(2.2, 1.1);
		vec4 bc = textureGrad(br_c, ub, dx / vec2(2.2, 1.1), dy / vec2(2.2, 1.1));
		tr = textureGrad(br_n, ub, dx / vec2(2.2, 1.1), dy / vec2(2.2, 1.1)).xyz;
		col = bc.rgb * (0.85 + 0.3 * fract(seed * 4.1)) * mix(vec3(1.0), pl * vec3(1.2, 0.85, 0.7), 0.2);
	} else if (ftype <= 0.91) {
		// ---------------------------------------------------------------- pierre de taille
		vec2 ua = uvt / 3.0;
		vec4 ac = textureGrad(as_c, ua, dx / 3.0, dy / 3.0);
		tr = textureGrad(as_n, ua, dx / 3.0, dy / 3.0).xyz;
		vec3 ash = mix(vec3(0.66, 0.60, 0.50), vec3(0.58, 0.55, 0.50), fract(seed * 6.7)) * (0.9 + 0.2 * fract(seed * 8.9));
		col = ash * clamp(dot(ac.rgb, LUMW) / 0.34, 0.4, 1.7);
	} else {
		// ---------------------------------------------------------------- moellons
		vec2 ur = uvt / 2.2;
		vec4 rc = textureGrad(rk_c, ur, dx / 2.2, dy / 2.2);
		tr = textureGrad(rk_n, ur, dx / 2.2, dy / 2.2).xyz;
		vec3 rub = mix(vec3(0.62, 0.57, 0.48), vec3(0.50, 0.47, 0.43), fract(seed * 5.3));
		col = rub * clamp(dot(rc.rgb, LUMW) / 0.46, 0.4, 1.6);
	}

	// humidité et poussière en pied de mur (dégradé bon marché : partout) ; algues et salissures (bruits) : seulement de près
	float damp = smoothstep(1.4, 0.0, y);
	col *= 1.0 - 0.38 * damp;
	col *= 1.0 - 0.18 * smoothstep(4.0, 0.0, y);
	if (dist < 400.0) {
		col = mix(col, col * vec3(0.72, 0.9, 0.6), damp * smoothstep(0.4, 0.8, fbm3(uv * 4.0)) * 0.6);
		col *= 1.0 - 0.12 * wear * smoothstep(0.55, 0.85, fbm3(vec2(uv.x * 2.0, uv.y * 0.3) + 9.0)) * step(0.67, ftype);
	}

	NORMAL = perturb_view(NORMAL, VERTEX, uvt, unpack_n(tr, bump_strength * 0.9 * (1.0 - lod * 0.85)));
	ALBEDO = col;
	ROUGHNESS = clamp(tr.z, 0.5, 1.0);
	SPECULAR = 0.25;
}

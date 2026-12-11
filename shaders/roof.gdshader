shader_type spatial;
// Toit en tuiles à textures ambientCG (RoofingTiles014B propre, RoofingTiles011C moussu), teintées par toit ; pignons enduits.
// Utilise les coordonnées locales du mesh : x = travers, y = hauteur, z = sens du faîtage.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform vec3 tile_color : source_color = vec3(0.56, 0.31, 0.22);
uniform vec3 plaster_color : source_color = vec3(0.80, 0.70, 0.52);
uniform float bump_strength = 1.0;
uniform bool use_vertex_data = false;   // true : UV = (long du faîtage, pente), COLOR = normale locale encodée
uniform sampler2D rt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rm_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rm_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float roof_size = 2.2;          // mètres couverts par une texture

varying vec3 lpos;
varying vec3 lnorm;
varying vec3 wnorm;
varying vec2 vuv;
varying vec4 vcol;
varying float vseed;

void vertex() {
	lpos = VERTEX;
	lnorm = NORMAL;
	vuv = UV;
	vcol = COLOR;
	vseed = UV2.x;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 ln = normalize(lnorm);
	vec2 st = vec2(lpos.z, lpos.y * 2.0);
	if (use_vertex_data) {
		ln = normalize(vcol.rgb * 2.0 - 1.0);
		st = vuv;
	}
	float lod = smoothstep(25.0, 110.0, length(VERTEX));
	vec3 col;
	if (abs(ln.z) > 0.8 || ln.y < -0.5) {
		// pignon / dessous : enduit
		col = plaster_color * (0.8 + 0.3 * fbm3(lpos.xy * 3.0 + lpos.z));
		ROUGHNESS = 0.95;
	} else {
		vec2 uv = vec2(st.x, -st.y) / roof_size;
		vec2 dx = dFdx(uv);
		vec2 dy = dFdy(uv);
		bool mossy = use_vertex_data && fract(vseed * 3.3) > 0.55;
		vec4 tc;
		vec3 tt;
		if (mossy) {
			tc = textureGrad(rm_c, uv, dx, dy);
			tt = textureGrad(rm_n, uv, dx, dy).xyz;
		} else {
			tc = textureGrad(rt_c, uv, dx, dy);
			tt = textureGrad(rt_n, uv, dx, dy).xyz;
		}
		vec3 tint = clamp(tile_color / vec3(0.56, 0.31, 0.22), vec3(0.65), vec3(1.6));
		vec3 c = tc.rgb * (mossy ? 1.45 : 1.0) * tint * (0.88 + 0.24 * hash11(vseed * 91.0 + 3.0));
		// suie, par plaques lentes
		if (length(VERTEX) < 400.0) {
			float soot = smoothstep(0.55, 0.85, fbm3(st * vec2(0.5, 1.4) + 9.0 + vseed * 11.0)) * (0.5 + fract(vseed * 6.1));
			c *= 1.0 - 0.25 * soot;
		}
		col = c;
		ROUGHNESS = clamp(tt.z, 0.4, 1.0);
		NORMAL = perturb_view(NORMAL, VERTEX, uv, unpack_n(tt, bump_strength * (1.0 - lod * 0.85)));
	}
	ALBEDO = col;
	SPECULAR = 0.3;
}

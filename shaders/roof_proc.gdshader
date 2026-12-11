shader_type spatial;
// Toit en tuiles canal (coppi) pour les prismes de toiture ; pignons enduits.
// Utilise les coordonnées locales du mesh : x = travers, y = hauteur, z = sens du faîtage.
#include "res://shaders/common.gdshaderinc"

uniform vec3 tile_color : source_color = vec3(0.56, 0.31, 0.22);
uniform vec3 plaster_color : source_color = vec3(0.80, 0.70, 0.52);
uniform float bump_strength = 1.0;
uniform bool use_vertex_data = false;   // true : UV = (long du faîtage, pente), COLOR = normale locale encodée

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

float tile_h(vec2 st) {
	float w = 0.21;
	float len = 0.36;
	float cx = st.x / w;
	float col = floor(cx);
	float fx = fract(cx);
	float fy = fract(st.y / len);
	float prof = mod(col, 2.0) > 0.5 ? sin(fx * 3.14159) : -0.6 * sin(fx * 3.14159);
	return prof * 0.03 + (1.0 - fy) * 0.035;
}

void fragment() {
	vec3 ln = normalize(lnorm);
	vec2 st = vec2(lpos.z, lpos.y * 2.0);
	if (use_vertex_data) {
		ln = normalize(vcol.rgb * 2.0 - 1.0);
		st = vuv;
	}
	float lod = smoothstep(15.0, 60.0, length(VERTEX));
	vec3 col;
	vec3 nn = normalize(wnorm);

	if (abs(ln.z) > 0.8 || ln.y < -0.5) {
		// Pignon / dessous : enduit
		col = plaster_color * (0.8 + 0.3 * fbm3(lpos.xy * 3.0 + lpos.z));
		ROUGHNESS = 0.95;
	} else {
		float cx = st.x / 0.21;
		float col_id = floor(cx);
		float fx = fract(cx);
		float row = floor(st.y / 0.36);
		float fy = fract(st.y / 0.36);
		float rnd = hash21(vec2(col_id, row));
		vec3 c = tile_color * (0.62 + 0.45 * rnd);
		c = mix(c, c * vec3(1.18, 0.92, 0.82), hash21(vec2(row, col_id) * 1.7));
		// Mousse, lichen et suie
		float moss_amt = use_vertex_data ? 0.3 + 1.5 * fract(vseed * 3.3) : 1.0;
		float moss = smoothstep(0.62 - 0.08 * moss_amt, 0.8 - 0.08 * moss_amt, fbm3(st * 0.9 + 4.0 + vseed * 20.0));
		c = mix(c, vec3(0.16, 0.21, 0.10), moss * 0.7);
		float soot = smoothstep(0.55, 0.85, fbm3(st * vec2(0.5, 1.4) + 9.0 + vseed * 11.0)) * (0.5 + fract(vseed * 6.1));
		c *= 1.0 - 0.3 * soot;
		// Ombre entre les tuiles (le bas de chaque tuile passe sous la suivante)
		float occ = smoothstep(0.82, 1.0, fy) * 0.55 + smoothstep(0.0, 0.12, abs(fx - 0.5)) * 0.0;
		occ += (1.0 - smoothstep(0.0, 0.1, min(fx, 1.0 - fx))) * 0.25;
		c *= 1.0 - occ * (1.0 - lod);
		col = c;
		ROUGHNESS = 0.78;

		float e = 0.01;
		float h0 = tile_h(st);
		vec2 gl = vec2(tile_h(st + vec2(e, 0.0)) - h0, tile_h(st + vec2(0.0, e)) - h0) / e;
		// Les gradients sont dans le plan local ; on les convertit grossièrement en espace monde
		vec3 tz = normalize(cross(nn, vec3(0.0, 1.0, 0.0)) + vec3(0.00001));
		vec3 ty = normalize(cross(tz, nn));
		vec3 pn = normalize(nn - (tz * gl.x + ty * gl.y * 2.0) * bump_strength * (1.0 - lod));
		NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	}
	ALBEDO = col;
	SPECULAR = 0.3;
}

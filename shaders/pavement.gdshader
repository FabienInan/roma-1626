shader_type spatial;
// Pavement intérieur de Saint-Pierre (état de 1626), en coordonnées du monde.
//  - croisée (carré de la coupole) : marqueterie de marbres de couleur (pavement renouvelé sous Clément VIII, années 1590) :
//    disques de porphyre et de serpentine dans des carrés de marbre blanc, bordures de giallo antico ;
//  - ailleurs : grandes dalles de travertin et de marbre blanc posées en rangs décalés (le pavement à dessins de la nef
//    est celui du Bernin sous Innocent X, années 1640 : il n'existe pas encore).
// Le dessin exact du pavement de 1626 n'est pas documenté ici : motif déduit.
#include "res://shaders/common.gdshaderinc"

uniform vec3 center = vec3(0.0);       // centre de la croisée (maître-autel)
uniform float crossing = 21.3;         // demi-côté du carré de la croisée

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 marble(vec2 p, vec3 base, vec3 vein, float sc) {
	float t = fbm3(p * sc);
	float v = abs(sin((p.x * 0.7 + p.y * 0.4) * sc * 1.5 + t * 7.0));
	float vv = 1.0 - smoothstep(0.0, 0.09, v);
	return mix(base * (0.94 + 0.12 * t), vein, vv * 0.45);
}

void fragment() {
	vec2 p = wpos.xz - center.xz;
	float dist = length(VERTEX);
	float fw = max(fwidth(p.x), fwidth(p.y));
	vec3 col;
	float jd;
	if (max(abs(p.x), abs(p.y)) < crossing) {
		float cell = crossing * 2.0 / 10.0;
		vec2 q = p / cell;
		vec2 f = fract(q) - 0.5;
		vec2 id = floor(q);
		float m = max(abs(f.x), abs(f.y));
		float r = length(f);
		vec3 white = marble(p, vec3(0.89, 0.87, 0.83), vec3(0.62, 0.62, 0.64), 0.7);
		vec3 giallo = marble(p, vec3(0.80, 0.65, 0.37), vec3(0.58, 0.43, 0.24), 1.1);
		vec3 porph = marble(p, vec3(0.44, 0.12, 0.11), vec3(0.62, 0.42, 0.40), 3.0);
		vec3 verde = marble(p, vec3(0.15, 0.29, 0.21), vec3(0.48, 0.60, 0.50), 2.0);
		float aa = fw / cell * 1.5;
		float disc = 1.0 - smoothstep(0.29 - aa, 0.29 + aa, r);
		float ring = (1.0 - smoothstep(0.35 - aa, 0.35 + aa, r)) - disc;
		float band = smoothstep(0.42 - aa, 0.42 + aa, m);
		float alt = mod(id.x + id.y, 2.0);
		col = white;
		col = mix(col, giallo, ring);
		col = mix(col, alt > 0.5 ? porph : verde, disc);
		col = mix(col, giallo * 0.92, band);
		jd = min((0.5 - m) * cell, min(abs(m - 0.42) * cell, abs(r - 0.35) * cell));
	} else {
		vec2 s = vec2(1.6, 0.8);
		vec2 q = p / s;
		float row = floor(q.y);
		q.x += mod(row, 2.0) * 0.5;
		vec2 id = floor(q);
		vec2 f = fract(q);
		float rnd = hash21(id);
		vec3 base = mix(vec3(0.84, 0.80, 0.71), vec3(0.93, 0.90, 0.85), rnd);
		col = marble(p + id * 3.7, base, vec3(0.70, 0.66, 0.60), 0.9);
		vec2 e = min(f, 1.0 - f) * s;
		jd = min(e.x, e.y);
	}
	float joint = 1.0 - smoothstep(0.002, 0.002 + fw * 1.2, jd);
	joint *= 1.0 - smoothstep(25.0, 70.0, dist);
	col = mix(col, col * 0.72, joint);
	ALBEDO = col;
	ROUGHNESS = mix(0.3, 0.75, joint);
	SPECULAR = 0.5;
}

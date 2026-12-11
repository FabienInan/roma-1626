shader_type spatial;
// Pavage de rue romain : pavés arrondis de taille, d'orientation, de hauteur et de pierre différentes ; joints de terre ;
// pavés fendus, ébréchés, enfoncés ou manquants ; nids-de-poule (parfois en flaque) ; terre qui recouvre le pavage par plaques ;
// rapiéçages (zones posées dans un autre sens, avec une autre pierre) ; mousse dans les joints humides ; paille éparse.
// Tout est calculé en coordonnées monde, sans texture : aucune répétition visible.
#include "res://shaders/common.gdshaderinc"

uniform vec3 stone_a : source_color = vec3(0.50, 0.46, 0.40);   // calcaire gris chaud
uniform vec3 stone_b : source_color = vec3(0.34, 0.33, 0.32);   // basalte (selce)
uniform vec3 stone_c : source_color = vec3(0.62, 0.56, 0.45);   // travertin de remploi
uniform vec3 stone_d : source_color = vec3(0.47, 0.36, 0.28);   // tuf brun
uniform vec3 dirt_color : source_color = vec3(0.34, 0.26, 0.18);
uniform float cell_size = 0.27;
uniform float bump_strength = 1.0;
uniform float dirt_amount = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float sd_rbox(vec2 q, vec2 hs, float r) {
	vec2 k = abs(q) - hs + vec2(r);
	return length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - r;
}

struct Cob {
	vec2 center;
	vec2 hs;
	vec2 tilt;
	vec2 cell;
	float ang;
	float rad;
	float lvl;
	float d;
};

// Pavé le plus proche de p (p en unités de cellule). Quelques cellules n'ont pas de pavé : trou de terre.
Cob nearest_cobble(vec2 p) {
	vec2 ip = floor(p);
	Cob b;
	b.d = 9.0;
	b.center = ip;
	b.hs = vec2(0.4);
	b.tilt = vec2(0.0);
	b.cell = ip;
	b.ang = 0.0;
	b.rad = 0.1;
	b.lvl = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = ip + vec2(float(i), float(j));
			if (hash21(cell + 41.7) < 0.03) {
				continue;                                           // pavé manquant
			}
			vec2 r1 = hash22(cell);
			vec2 r2 = hash22(cell + 17.3);
			vec2 center = cell + 0.5 + (r1 - 0.5) * 0.3;
			vec2 hs = vec2(0.33 + 0.18 * r2.x, 0.33 + 0.18 * r2.y);
			float ang = (hash21(cell + 3.7) - 0.5) * 0.8;
			float rad = 0.05 + 0.14 * hash21(cell + 9.1);
			float d = sd_rbox(rot2(p - center, ang), hs, rad);
			if (d < b.d) {
				b.d = d;
				b.center = center;
				b.hs = hs;
				b.ang = ang;
				b.rad = rad;
				b.cell = cell;
				b.tilt = (hash22(cell + 5.5) - 0.5) * 0.35;
				float lv = (hash21(cell + 23.1) - 0.5) * 0.018;
				if (hash21(cell + 77.7) < 0.09) {
					lv -= 0.022;                                   // pavé enfoncé
				}
				b.lvl = lv;
			}
		}
	}
	return b;
}

// Hauteur du pavage (mètres) : fond des joints à −0,035, dessus des pavés bombés, bords arrondis.
float cobble_height(Cob c, vec2 p) {
	vec2 q = rot2(p - c.center, c.ang);
	float d = sd_rbox(q, c.hs, c.rad);
	float t = clamp(-d / (c.rad + 0.06), 0.0, 1.0);
	float edge = sqrt(1.0 - (1.0 - t) * (1.0 - t));
	float crown = 1.0 - 0.45 * clamp(length(q / c.hs) - 0.25, 0.0, 1.0);
	float top = 0.052 * (0.65 + 0.35 * crown) + c.lvl + dot(q, c.tilt) * 0.03;
	return mix(-0.035, top, edge);
}

float dirt_height(vec2 wp) {
	vec2 pc = wp * 24.0;
	vec2 cf = fract(pc) - 0.5;
	float peb = step(0.88, hash21(floor(pc))) * (1.0 - smoothstep(0.1, 0.3, length(cf)));
	return (fbm3(wp * 7.0) - 0.5) * 0.02 + (fbm3(wp * 1.4 + 4.0) - 0.5) * 0.02 + peb * 0.012;
}

void fragment() {
	vec2 wp = wpos.xz;
	float dist = length(VERTEX);
	float lod = smoothstep(26.0, 95.0, dist);
	float fine = 1.0 - smoothstep(3.0, 18.0, dist);

	// grandes plaques : terre qui recouvre le pavage, humidité, rapiéçages
	float cover = 0.02 + 0.42 * smoothstep(0.55, 0.85, fbm3(wp * 0.33 + 3.0)) + 0.14 * smoothstep(0.65, 0.92, fbm3(wp * 1.1 + 9.0));
	cover = clamp(cover * dirt_amount, 0.0, 1.1);
	float damp = smoothstep(0.55, 0.78, fbm3(wp * 0.21 + 40.0));
	vec3 patch_v = voronoi(wp / 8.0);
	// angle constant par rapiéçage (une rotation qui varie en continu étirerait le motif : on tourne autour de l'origine du monde)
	float patch_ang = (patch_v.z - 0.5) * 1.1;

	// nids-de-poule : un point d'origine par case de 5 m, un sur trois environ est un trou
	vec3 pv = voronoi(wp / 5.0 + vec2(3.7, 1.3));
	float hole_r = 0.2 + 0.3 * hash11(pv.z * 13.0);
	float ph = pv.x * 5.0 + (fbm3(wp * 6.0) - 0.5) * 0.28;
	float hole = (1.0 - smoothstep(hole_r * 0.55, hole_r, ph)) * step(0.66, pv.z);
	float puddle = hole * step(0.5, hash11(pv.z * 7.3 + 1.0)) * smoothstep(0.1, 0.35, hole_r - ph + 0.1);

	vec3 col;
	float rough;
	float stone_mask = 0.0;
	float joint = 1.0;
	float h_total = 0.0;
	vec3 nn = vec3(0.0, 1.0, 0.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);

	vec3 dirt = dirt_color * (0.68 + 0.65 * fbm3(wp * 8.0)) * (0.88 + 0.24 * fbm3(wp * 0.8 + 2.0));
	dirt = mix(dirt, dirt * vec3(1.18, 1.08, 0.92), smoothstep(0.55, 0.8, fbm3(wp * 2.4 + 6.0)));   // terre plus claire, sèche

	vec3 avg = mix(dirt, mix(stone_a, stone_b, 0.45), 0.72);

	if (lod < 0.985) {
		float cs = 1.0 / cell_size;
		vec2 pr = rot2(wp, patch_ang) * cs;
		// légère déformation : les rangs ne sont jamais droits
		pr += (vec2(fbm3(wp * 0.9), fbm3(wp * 0.9 + 31.0)) - 0.5) * 0.9;
		Cob c = nearest_cobble(pr);

		float e = 0.012;
		vec2 ex = rot2(vec2(e, 0.0), patch_ang) * cs;
		vec2 ey = rot2(vec2(0.0, e), patch_ang) * cs;
		float hc0 = cobble_height(c, pr);
		float hcx = cobble_height(c, pr + ex);
		float hcy = cobble_height(c, pr + ey);
		float hd0 = dirt_height(wp);
		float hdx = dirt_height(wp + vec2(e, 0.0));
		float hdy = dirt_height(wp + vec2(0.0, e));
		float dirt_level = -0.022 + cover * 0.078;
		float hole_drop = hole * 0.085;
		float hs0 = hc0 - hole_drop;
		float hsx = hcx - hole_drop;
		float hsy = hcy - hole_drop;
		float hdd0 = dirt_level + hd0 - hole * 0.05;
		float hddx = dirt_level + hdx - hole * 0.05;
		float hddy = dirt_level + hdy - hole * 0.05;
		h_total = max(hs0, hdd0);
		float hx = max(hsx, hddx);
		float hy = max(hsy, hddy);
		stone_mask = smoothstep(-0.003, 0.004, hs0 - hdd0);
		joint = 1.0 - smoothstep(-0.03, -0.004, hc0);

		// couleur du pavé : pierre selon le pavé et le rapiéçage, ton propre, veinage, bords éclaircis par le passage
		float rc = hash21(c.cell * 1.7 + 5.0);
		// une pierre domine par rapiéçage ; quelques pavés de remploi (une fois sur huit) sont d'une autre pierre
		float k = fract(patch_v.z * 5.3 + rc * 0.3);
		if (hash21(c.cell + 12.9) < 0.13) {
			k = hash21(c.cell + 31.4);
		}
		vec3 sc = stone_a;
		if (k >= 0.40 && k < 0.70) {
			sc = stone_b;
		} else if (k >= 0.70 && k < 0.90) {
			sc = stone_c;
		} else if (k >= 0.90) {
			sc = stone_d;
		}
		vec2 q = rot2(pr - c.center, c.ang);
		sc *= 0.78 + 0.4 * hash21(c.cell + 8.8);
		sc *= 0.92 + 0.16 * fbm3(wp * 11.0 + rc * 20.0);
		sc *= 0.95 + 0.1 * (sin((q.x * 4.0 + q.y * 7.0 + rc * 30.0 + fbm3(wp * 3.0) * 5.0) * 2.0) * 0.5 + 0.5);
		sc *= 1.0 + 0.1 * smoothstep(-0.02, -0.2, c.d) - 0.14 * (1.0 - smoothstep(-0.04, 0.0, c.d));
		// fentes et éclats
		float crack_on = step(hash21(c.cell + 61.3), 0.08);
		float ca = hash21(c.cell + 2.2) * 3.14;
		float cl = abs(dot(q, vec2(cos(ca), sin(ca))) - (hash21(c.cell + 4.4) - 0.5) * 0.3);
		cl += (fbm3(wp * 30.0) - 0.5) * 0.05;
		sc *= 1.0 - 0.55 * crack_on * (1.0 - smoothstep(0.008, 0.02, cl)) * fine;
		sc *= 1.0 - 0.3 * step(0.972, hash21(floor(wp * 60.0) + rc)) * fine;      // cavités de la pierre
		// polissage par le passage : pavés plus clairs et luisants par zones, jamais dans les joints
		float polish = 0.35 + 0.4 * fbm3(wp * 0.15 + 12.0);
		sc = mix(sc, sc * 1.18, polish * 0.4);

		vec3 dcol = dirt;
		// pierres dans la terre
		vec2 pc2 = wp * 24.0;
		float peb = step(0.88, hash21(floor(pc2))) * (1.0 - smoothstep(0.1, 0.3, length(fract(pc2) - 0.5)));
		dcol = mix(dcol, mix(stone_a, stone_c, hash21(floor(pc2))) * 0.9, peb * 0.75 * fine);
		dcol *= 1.0 - 0.45 * hole;                                                  // fond des trous plus sombre et humide
		dcol *= 1.0 - 0.28 * damp;

		col = mix(dcol, sc, stone_mask);

		// mousse et herbes dans les joints humides
		float weeds = joint * (1.0 - stone_mask * 0.5) * smoothstep(0.45, 0.72, fbm3(wp * 1.8 + 9.0)) * (0.35 + 0.65 * damp);
		float speck = smoothstep(0.35, 0.65, vnoise(wp * 55.0));
		col = mix(col, vec3(0.22, 0.29, 0.1) * (0.7 + 0.6 * speck), weeds * 0.45 * (0.4 + 0.6 * fine));

		// paille éparpillée
		vec2 sp = wp * 9.0;
		float straw = step(0.975, hash21(floor(sp))) * (1.0 - smoothstep(0.02, 0.07, abs(fract(sp.x + hash21(floor(sp)) * 3.0) - 0.5) * 0.4 + abs(fract(sp.y) - 0.5) * 0.08));
		col = mix(col, vec3(0.62, 0.5, 0.25), straw * 0.7 * fine);

		// humidité : tout s'assombrit, les pavés brillent un peu
		col *= 1.0 - 0.22 * damp * stone_mask;
		col = mix(col, col * 0.55, puddle);

		rough = mix(0.97, 0.78 - 0.18 * polish * stone_mask, stone_mask);
		rough = mix(rough, 0.42, damp * 0.5 * stone_mask);
		rough = mix(rough, 0.06, puddle);

		// moins de détail au loin : on tend vers la couleur moyenne (sans scintillement)
		col = mix(col, avg * (0.85 + 0.3 * fbm3(wp * 0.7)), lod * 0.8);
		rough = mix(rough, 0.9, lod);

		vec2 gr = vec2(hx - h_total, hy - h_total) / e;
		gr *= bump_strength * (1.0 - lod);
		gr *= 1.0 - puddle;
		float up = smoothstep(0.7, 0.95, wn.y);
		nn = normalize(wn - vec3(gr.x, 0.0, gr.y) * up);
	} else {
		col = avg * (0.85 + 0.3 * fbm3(wp * 0.7));
		col *= 1.0 - 0.22 * damp;
		rough = 0.9;
		nn = wn;
	}

	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.2, 0.55, puddle);
	AO = mix(1.0, mix(0.55, 1.0, stone_mask), (1.0 - lod) * 0.9);
}

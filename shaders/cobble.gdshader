shader_type spatial;
// Pavage de rue à textures photographiques (ambientCG, CC0) :
//   PavingStones153 (moellons irréguliers moussus), PavingStones151 (sampietrini en éventail), Ground103 (terre), Ground108 (gravier).
// Un seul matériau pour tout le sol (moellons en rue, sampietrini sur les places). Le sol est découpé en rapiéçages irréguliers
// (Voronoï de 10 m) qui ne changent que le décalage et le sens de pose, ce qui coupe la répétition sans changer d'aspect. La terre recouvre le pavage par plaques selon la hauteur
// de la texture (les joints d'abord, puis les pavés bas), avec nids-de-poule, flaques et zones humides.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/tex.gdshaderinc"

uniform sampler2D rub_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rub_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fan_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fan_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grav_n : filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec2 rub_size = vec2(4.4, 2.2);    // mètres couverts par une texture de moellons (2:1) : pierres d'environ 26 cm
uniform float fan_size = 3.8;              // sampietrini : pavés d'environ 15 cm, éventails d'environ 1,7 m
uniform float dirt_size = 3.0;
uniform sampler2D plaza_mask : filter_linear, repeat_disable;   // 1 = place (sampietrini), 0 = rue (moellons), lissée
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);             // x0, z0, largeur, hauteur de la carte (m)
uniform float mask_on = 0.0;
uniform float bump_strength = 1.0;
uniform float dirt_amount = 1.0;
const float PATCH = 10.0;                  // taille des rapiéçages, en mètres
const float BLEND = 0.4;                   // largeur du fondu entre deux rapiéçages, en mètres

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Voronoï : x, y = distances aux deux points les plus proches ; z, w = leurs identifiants.
vec4 vor2(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	float i1 = 0.0;
	float i2 = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash22(ip + g) - fp;
			float d = dot(r, r);
			float id = hash21(ip + g);
			if (d < f1) {
				f2 = f1;
				i2 = i1;
				f1 = d;
				i1 = id;
			} else if (d < f2) {
				f2 = d;
				i2 = id;
			}
		}
	}
	return vec4(sqrt(f1), sqrt(f2), i1, i2);
}

// Une couche de pierre pour un rapiéçage : même texture, posée avec son propre sens et son propre décalage.
// Les couleurs des deux matériaux sont étalonnées pour être proches (même luminance, même teinte chaude) :
// le passage d'un matériau à l'autre ne doit pas être un changement de couleur.
void stone_sample(bool fan, float pid, vec2 wp, vec2 dwx, vec2 dwy, vec3 wn, float nstr, out vec4 c, out vec3 n, out float r) {
	float ang = fan ? (fract(pid * 5.1) - 0.5) * 0.25 : fract(pid * 5.1) * 6.2831853;
	vec2 off = vec2(fract(pid * 13.1), fract(pid * 17.3)) * 11.0;
	vec2 q = rotv(wp, ang) + off;
	vec2 dqx = rotv(dwx, ang);
	vec2 dqy = rotv(dwy, ang);
	vec3 t;
	if (fan) {
		c = textureGrad(fan_c, q / fan_size, dqx / fan_size, dqy / fan_size);
		t = textureGrad(fan_n, q / fan_size, dqx / fan_size, dqy / fan_size).xyz;
		c.rgb *= vec3(1.08, 1.0, 0.86);
	} else {
		c = textureGrad(rub_c, q / rub_size, dqx / rub_size, dqy / rub_size);
		t = textureGrad(rub_n, q / rub_size, dqx / rub_size, dqy / rub_size).xyz;
		float l = dot(c.rgb, vec3(0.3, 0.55, 0.15));
		c.rgb = mix(vec3(l), c.rgb, 0.5) * vec3(1.04, 1.0, 0.94);
	}
	r = t.z;
	vec3 tn = unpack_n(t, nstr);
	float ca = cos(ang);
	float sa = sin(ang);
	n = vec3(ca, 0.0, -sa) * tn.x + vec3(-sa, 0.0, -ca) * tn.y + wn * tn.z;
}

// Pierre d'un rapiéçage selon la carte des places : moellons (wf = 0), sampietrini (wf = 1), ou, sur le raccord, les deux
// imbriqués par la hauteur (le dessus des pavés de l'un recouvre les joints de l'autre) : pas de coupure, pas de scintillement.
void stone_layer(float wf, float pid, vec2 wp, vec2 dwx, vec2 dwy, vec3 wn, float nstr, out vec4 c, out vec3 n, out float r) {
	if (wf < 0.02) {
		stone_sample(false, pid, wp, dwx, dwy, wn, nstr, c, n, r);
	} else if (wf > 0.98) {
		stone_sample(true, pid, wp, dwx, dwy, wn, nstr, c, n, r);
	} else {
		vec4 c1;
		vec4 c2;
		vec3 n1;
		vec3 n2;
		float r1;
		float r2;
		stone_sample(false, pid, wp, dwx, dwy, wn, nstr, c1, n1, r1);
		stone_sample(true, pid, wp, dwx, dwy, wn, nstr, c2, n2, r2);
		float ha = c1.a + (0.5 - wf) * 0.9;
		float hb = c2.a + (wf - 0.5) * 0.9;
		float mm = max(ha, hb) - 0.1;
		float wa = max(ha - mm, 0.0);
		float wb = max(hb - mm, 0.0);
		float k = wb / max(wa + wb, 0.0001);
		c = mix(c1, c2, k);
		n = mix(n1, n2, k);
		r = mix(r1, r2, k);
	}
}

void fragment() {
	vec2 wp = wpos.xz;
	float dist = length(VERTEX);
	float lod = smoothstep(45.0, 160.0, dist);
	vec2 dwx = dFdx(wp);
	vec2 dwy = dFdy(wp);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float nstr = bump_strength * (1.0 - lod * 0.85);

	// rapiéçages : bords ondulés, fondu étroit entre deux rapiéçages voisins
	vec4 pv = vor2(wp / PATCH + (vec2(fbm3(wp * 0.17), fbm3(wp * 0.17 + 17.0)) - 0.5) * 1.4);
	float edge_m = (pv.y - pv.x) * PATCH * 0.5;
	float w2 = 0.5 * (1.0 - smoothstep(0.0, BLEND, edge_m));

	// carte des places : raccord ondulé (±1,5 m) et progressif sur quelques mètres
	vec2 mw = (vec2(fbm3(wp * 0.45), fbm3(wp * 0.45 + 9.0)) - 0.5) * 3.0;
	float pm = mask_on > 0.5 ? texture(plaza_mask, (wp + mw - mask_rect.xy) / mask_rect.zw).r : 0.0;
	float wf = smoothstep(0.25, 0.75, pm);

	vec4 sc;
	vec3 nstone;
	float rough;
	stone_layer(wf, pv.z, wp, dwx, dwy, wn, nstr, sc, nstone, rough);
	if (w2 > 0.002) {
		vec4 sc2;
		vec3 n2;
		float r2;
		stone_layer(wf, pv.w, wp, dwx, dwy, wn, nstr, sc2, n2, r2);
		// fondu par la hauteur : au raccord entre rapiéçages, le dessus des pierres de l'un recouvre les joints de l'autre
		float ha = sc.a + (0.5 - w2) * 0.7;
		float hb = sc2.a + w2 * 0.7;
		float mm = max(ha, hb) - 0.1;
		float wa = max(ha - mm, 0.0);
		float wb = max(hb - mm, 0.0);
		float k = wb / max(wa + wb, 0.0001);
		sc = mix(sc, sc2, k);
		nstone = mix(nstone, n2, k);
		rough = mix(rough, r2, k);
	}

	// terre qui recouvre le pavage par plaques, humidité
	// les hauteurs des textures vont de 0,5 (joints) à 0,8 (dessus des pavés) : à 0,45 seuls les joints les plus bas sont comblés
	float cover = 0.44 + (0.24 * smoothstep(0.55, 0.85, fbm3(wp * 0.33 + 3.0)) + 0.1 * smoothstep(0.65, 0.92, fbm3(wp * 1.1 + 9.0))) * dirt_amount * (1.0 - 0.75 * wf);
	float damp = smoothstep(0.55, 0.78, fbm3(wp * 0.21 + 40.0));

	// quelques pavés manquants : petits trous de terre irréguliers (un point d'origine par case de 4 m, un sur quatre est un trou)
	vec3 hv = voronoi(wp / 4.0 + vec2(3.7, 1.3));
	float hole_r = 0.12 + 0.16 * hash11(hv.z * 13.0);
	float hd = hv.x * 4.0 + (fbm3(wp * 4.0) - 0.5) * 0.14;
	float hole = (1.0 - smoothstep(hole_r * 0.5, hole_r, hd)) * step(0.75, hv.z);
	float puddle = 0.0;
	cover = max(cover, hole * 1.2);

	float hgt = sc.a + (fbm3(wp * 4.0) - 0.5) * 0.08;   // bruit lent seulement : un bruit fin scintille de loin
	float stone = smoothstep(cover - 0.12, cover + 0.12, hgt);

	vec3 col = sc.rgb;
	vec3 nfinal = nstone;

	if (stone < 0.995) {
		vec2 du = wp / dirt_size;
		vec2 ddx = dwx / dirt_size;
		vec2 ddy = dwy / dirt_size;
		vec4 dc = textureGrad(dirt_c, du, ddx, ddy);
		vec3 dn = textureGrad(dirt_n, du, ddx, ddy).xyz;
		vec3 dcol = dc.rgb * (1.0 - 0.08 * hole);
		float drough = dn.z;
		vec3 tnd = unpack_n(dn, nstr);
		vec3 ndirt = vec3(tnd.x, 0.0, -tnd.y) + wn * tnd.z;
		col = mix(dcol, col, stone);
		rough = mix(drough, rough, stone);
		nfinal = mix(ndirt, nstone, stone);
	}

	// de loin, couleur moyenne et normale plane : plus rien ne peut scintiller
	float far = smoothstep(14.0, 70.0, dist);
	vec3 avg = vec3(0.40, 0.36, 0.31);
	col = mix(col, avg * (0.8 + 0.4 * dot(col, vec3(0.3, 0.55, 0.15)) / 0.40), far * 0.8);
	rough = mix(rough, 0.92, far);
	// variation à grande échelle : casse la répétition des textures
	col *= 0.88 + 0.24 * fbm3(wp * 0.17 + 3.0);
	col *= 1.0 - 0.2 * damp * stone;
	col = mix(col, col * 0.78, puddle);
	rough = mix(rough, 0.45, damp * 0.4 * stone);
	rough = mix(rough, 0.08, puddle);
	nfinal = normalize(mix(nfinal, wn, puddle));
	nfinal = normalize(mix(nfinal, wn, far * 0.85));

	NORMAL = normalize((VIEW_MATRIX * vec4(nfinal, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = mix(0.25, 0.5, puddle);
}

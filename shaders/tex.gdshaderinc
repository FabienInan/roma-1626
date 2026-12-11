#ifndef TEX_GDSHADERINC
#define TEX_GDSHADERINC
// Aides pour les matériaux à textures ambientCG préparées par tools/textures/prep.py :
//   <nom>_c : RGB = couleur × occlusion, A = hauteur ;  <nom>_n : R,G = normale OpenGL (x, y), B = rugosité.

vec2 rotv(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Normale en espace tangent depuis la texture « _n » (z reconstruit).
vec3 unpack_n(vec3 t, float strength) {
	vec2 xy = (t.xy * 2.0 - 1.0) * strength;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

const vec3 LUMW = vec3(0.3, 0.55, 0.15);

// Normale perturbée (espace vue) par une carte « _n », pour des UV quelconques : le repère tangent vient des dérivées d'écran,
// donc le relief est juste quelle que soit l'orientation de la surface. Le vert OpenGL pointe vers le haut de l'image
// (v croît vers le bas), d'où le signe moins sur B.
vec3 perturb_view(vec3 N, vec3 p, vec2 uv, vec3 tn) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	vec3 T = dp2perp * duv1.x + dp1perp * duv2.x;
	vec3 B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1.0e-12));
	return normalize(T * invmax * tn.x - B * invmax * tn.y + N * tn.z);
}
#endif

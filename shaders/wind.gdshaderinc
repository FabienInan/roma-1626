#ifndef WIND_GDSHADERINC
#define WIND_GDSHADERINC
// Vent global (réglé par scripts/nature/wind.gd) : direction, force, rafale.
global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float wind_gust;

// Déplacement en espace monde d'un sommet de végétation.
//  origin : position de l'arbre (instance), w : poids de balancement (0 au pied, 1 au sommet),
//  phase : décalage propre à la branche, flutter : poids du frémissement des feuilles.
vec3 wind_offset(vec3 origin, vec3 vpos_world, float w, float phase, float flutter, float sway_amp, float flutter_amp, float t) {
	float ph = dot(origin.xz, vec2(0.071, 0.113)) + phase * 6.2831;
	float s = wind_strength + wind_gust;
	vec2 d = normalize(wind_dir + vec2(0.0001));
	// balancement lent du tronc et des grosses branches (déplacement surtout dans le sens du vent)
	float sway = (0.65 + 0.35 * sin(t * 1.15 + ph)) * s + 0.25 * sin(t * 2.3 + ph * 1.7) * s;
	vec3 off = vec3(d.x, 0.0, d.y) * sway * w * w * sway_amp;
	off.y -= w * w * sway * sway_amp * 0.12;
	// branches secondaires
	off += vec3(sin(t * 2.7 + ph + vpos_world.y * 0.6), 0.0, cos(t * 2.3 + ph * 1.3 + vpos_world.x * 0.5)) * w * s * sway_amp * 0.18;
	// frémissement des feuilles
	vec3 fl = vec3(sin(t * 9.0 + ph * 3.0 + vpos_world.y * 4.0 + vpos_world.x * 3.0),
		sin(t * 11.0 + ph * 2.0 + vpos_world.z * 4.0),
		cos(t * 8.0 + ph * 5.0 + vpos_world.x * 4.0));
	off += fl * flutter * (0.25 + s) * flutter_amp;
	return off;
}
#endif

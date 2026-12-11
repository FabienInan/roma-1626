shader_type spatial;
render_mode shadows_disabled;   // l'eau ne reçoit pas d'ombres (le bord crénelé des cascades se voyait)
// Eau : absorption selon la profondeur, réfraction trouble du fond, reflets (Fresnel du ciel/SSR),
// vaguelettes animées par le courant, écume sur les berges et au contact des structures.
#include "res://shaders/common.gdshaderinc"

uniform vec3 shallow_color : source_color = vec3(0.42, 0.62, 0.50);
uniform vec3 deep_color : source_color = vec3(0.07, 0.27, 0.29);
uniform float absorb = 0.75;          // vitesse à laquelle l'eau passe de peu profonde à profonde
uniform float murk = 0.95;            // turbidité : plus c'est grand, moins on voit le fond
uniform vec2 flow_dir = vec2(0.0, 1.0);
uniform float flow_speed = 0.9;
uniform vec2 stretch = vec2(1.0, 0.55);  // étire les vagues dans le sens du courant
uniform float wave_scale = 1.0;
uniform float wave_height = 0.05;
uniform float normal_strength = 1.0;
uniform float foam_amount = 1.0;
uniform float base_roughness = 0.13;
uniform float spec = 0.3;
uniform float refraction_strength = 0.06;
uniform bool use_depth = true;             // false : profondeur fixe (fontaines, bassins)
uniform float fixed_depth = 0.8;
uniform float ripple_amount = 0.0;        // ondes circulaires (fontaines)
uniform float splash_radius = 1.6;         // rayon de retombée des jets
uniform float splash_foam = 0.0;
uniform bool bridge = false;               // écume au pied du pont (murs verticaux)
uniform vec2 bridge_z = vec2(1.0, 11.0);
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 wpos;
varying vec3 wnorm;
varying vec2 wcenter;

float swell(vec2 p, float t) {
	vec2 q = p * stretch * wave_scale;
	return fbm3(q * 0.35 - flow_dir * t * flow_speed * 0.35);
}

float ripple(vec2 p, vec2 c, float t) {
	float d = length(p - c);
	float env = exp(-abs(d - splash_radius) * 0.8);
	return ripple_amount * (sin(d * 12.0 - t * 5.0) + 0.6 * sin(d * 7.0 - t * 3.2 + 1.3)) * env;
}

float surface_h(vec2 p, float t) {
	vec2 q = p * stretch * wave_scale;
	float a = fbm3(q * 0.35 - flow_dir * t * flow_speed * 0.35);
	float b = fbm3(q * 1.35 + vec2(7.3, 2.1) - flow_dir * t * flow_speed * 0.8);
	float c = vnoise(q * 4.6 + vec2(1.7, 9.2) - flow_dir * t * flow_speed * 1.6);
	return a * 0.5 + b * 0.35 + c * 0.15;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wcenter = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	VERTEX.y += (swell(wpos.xz, TIME) - 0.5) * wave_height * 2.0;
}

void fragment() {
	float t = TIME;
	float dist = length(VERTEX);
	float lod = smoothstep(40.0, 220.0, dist);

	// Normale : gradient de la hauteur de surface (espace monde)
	float e = 0.12;
	float h0 = surface_h(wpos.xz, t) + ripple(wpos.xz, wcenter, t);
	float hx = surface_h(wpos.xz + vec2(e, 0.0), t) + ripple(wpos.xz + vec2(e, 0.0), wcenter, t);
	float hz = surface_h(wpos.xz + vec2(0.0, e), t) + ripple(wpos.xz + vec2(0.0, e), wcenter, t);
	vec2 grad = vec2(hx - h0, hz - h0) / e;
	float k = normal_strength * 0.16 * (1.0 - 0.85 * lod);
	vec3 nw = normalize(wnorm + vec3(-grad.x, 0.0, -grad.y) * k);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// Profondeur de l'eau : lue dans le buffer de profondeur, ou fixe pour les bassins
	float thick = fixed_depth;
	float thick2 = fixed_depth;
	vec2 ruv = SCREEN_UV + NORMAL.xy * refraction_strength * 0.5;
	if (use_depth) {
		float d_raw = textureLod(depth_tex, SCREEN_UV, 0.0).r;
		vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d_raw, 1.0);
		vp.xyz /= vp.w;
		thick = max(0.0, -vp.z + VERTEX.z);
		// Réfraction (on ignore ce qui se trouve devant la surface de l'eau)
		ruv = SCREEN_UV + NORMAL.xy * refraction_strength * clamp(thick, 0.0, 1.0);
		float d2 = textureLod(depth_tex, ruv, 0.0).r;
		vec4 vp2 = INV_PROJECTION_MATRIX * vec4(ruv * 2.0 - 1.0, d2, 1.0);
		vp2.xyz /= vp2.w;
		if (-vp2.z < -VERTEX.z) {
			ruv = SCREEN_UV;
			vp2 = vp;
		}
		thick2 = max(0.0, -vp2.z + VERTEX.z);
	}

	float deep = 1.0 - exp(-thick2 * absorb);
	vec3 body = mix(shallow_color, deep_color, deep);
	body *= 0.85 + 0.3 * swell(wpos.xz * 0.6, t * 0.5);   // variations lentes de teinte
	float trans = exp(-thick2 * murk);
	vec3 refr = textureLod(screen_tex, ruv, clamp(thick2 * 2.5, 0.0, 6.0)).rgb;

	// Ecume : bords en contact avec la terre ou les structures + crêtes
	float shore = use_depth ? 1.0 - smoothstep(0.0, 0.2, thick) : 0.0;
	float fn = fbm3(wpos.xz * vec2(2.4, 1.6) * wave_scale - flow_dir * t * flow_speed * 0.5 + 3.0);
	float foam = shore * shore * smoothstep(0.36, 0.6, fn + shore * 0.3);
	foam += smoothstep(0.68, 0.82, h0) * 0.22 * (1.0 - lod);
	if (splash_foam > 0.0) {
		float ring_d = exp(-abs(length(wpos.xz - wcenter) - splash_radius) * 2.4);
		foam = max(foam, splash_foam * ring_d * smoothstep(0.3, 0.6, fn + ring_d * 0.35));
	}
	if (bridge) {
		float up = wpos.z < bridge_z.x ? 1.0 - smoothstep(0.0, 2.0, bridge_z.x - wpos.z) : 0.0;
		float down = wpos.z > bridge_z.y ? 1.0 - smoothstep(0.0, 4.5, wpos.z - bridge_z.y) : 0.0;
		float bn = fbm3(wpos.xz * vec2(2.0, 1.0) * wave_scale - flow_dir * t * flow_speed * 0.6 + 11.0);
		foam = max(foam, up * smoothstep(0.38, 0.6, bn + up * 0.28));
		foam = max(foam, down * 0.85 * smoothstep(0.45, 0.65, bn + down * 0.22));
	}
	foam = clamp(foam * foam_amount, 0.0, 1.0);

	vec3 foam_col = vec3(0.84, 0.80, 0.70);
	ALBEDO = mix(body * (1.0 - trans), foam_col, foam);
	EMISSION = refr * trans * (1.0 - foam) + foam_col * foam * 0.22;   // l'écume reste claire même à l'ombre
	ROUGHNESS = mix(mix(base_roughness, 0.25, lod), 0.85, foam);
	SPECULAR = spec;
	METALLIC = 0.0;
}

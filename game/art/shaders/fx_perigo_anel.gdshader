// FX_Perigo_Anel: anel coral com centro seguro (ring {center, inner_radius, outer_radius}).
// Malha: plano 1x1 horizontal escalado (2*outer, 1, 2*outer) em metros; centro do plano = center.
// O miolo (r < inner_radius) é papel claro com contorno tracejado de tinta: é onde se fica em segurança.
// progress 0..1 enche o anel de dentro para fora; 'dissolve' desfaz o anel (interrupção pela placa lateral).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"
#include "res://art/shaders/watercolor_fx.gdshaderinc"

uniform float inner_radius = 2.0;                              // m
uniform float outer_radius = 6.0;                              // m
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 base_color : source_color = vec4(1.0, 0.412, 0.302, 1.0);   // #FF694D
uniform vec4 ink_color : source_color = vec4(0.42, 0.12, 0.09, 1.0);
uniform vec4 safe_color : source_color = vec4(0.96, 0.93, 0.84, 1.0);
uniform float hatch_per_m = 2.6;
uniform float border_m = 0.17;
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_local;
varying vec2 v_size;

void vertex() {
	v_local = VERTEX.xz;
	v_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 p = v_local * v_size;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float width = max(outer_radius - inner_radius, 0.01);
	float d = max(r - outer_radius, inner_radius - r);
	float t = (r - inner_radius) / width;
	float pulse = (1.0 - reduce_flashes) * 0.07 * sin(TIME * 7.0);
	vec4 c = wc_danger_zone(d, t, progress, p, base_color.rgb, ink_color.rgb, hatch_per_m, border_m, pulse, -1.0);
	// centro seguro: aguada clara e circunferência tracejada
	float safe = smoothstep(inner_radius - 0.04, inner_radius - 0.12, r);
	float dash = step(0.45, fract(ang / TAU * 36.0 + wc_noise(p * 3.0) * 0.4));
	float ring = smoothstep(0.07, 0.02, abs(r - (inner_radius - 0.28))) * dash;
	vec4 s = vec4(safe_color.rgb * (0.95 + 0.1 * wc_noise(p * 26.0)), safe * 0.30);
	s.rgb = mix(s.rgb, ink_color.rgb, ring);
	s.a = max(s.a, ring * 0.85);
	vec4 o = vec4(mix(s.rgb, c.rgb, c.a), max(s.a, c.a));
	if (dissolve > 0.001) {
		float n = wc_fbm(p * 1.6);
		o.a *= 1.0 - smoothstep(dissolve - 0.12, dissolve, n * 0.9 + 0.05);
	}
	ALBEDO = o.rgb;
	ALPHA = o.a;
}

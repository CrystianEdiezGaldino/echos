// FX_Perigo_Faixa: limite sólido + hachuras coral #FF694D, preenchimento progressivo (progress 0..1 em 1,2 s).
// Malha: plano 1x1 horizontal, escalado por (largura, 1, comprimento) em metros. +Z local = direção do golpe.
//   shape_mode 0 = faixa (rect {origin,dir,length,width}); 1 = cone {origin,dir,radius,angle_deg}
//   no cone o plano é 2R x 2R centrado na origem do golpe e cone_half_angle = angle_deg/2 em radianos.
// Legível em cinza: limite escuro contínuo + hachuras escuras; o miolo é claro e a borda escura.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"
#include "res://art/shaders/watercolor_fx.gdshaderinc"

uniform int shape_mode : hint_range(0, 1) = 0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;          // 0 = só contorno, 1 = cheia
uniform float cone_half_angle = 0.7854;                        // rad, só shape_mode 1
uniform vec4 base_color : source_color = vec4(1.0, 0.412, 0.302, 1.0);   // #FF694D
uniform vec4 ink_color : source_color = vec4(0.42, 0.12, 0.09, 1.0);
uniform float hatch_per_m = 2.6;
uniform float border_m = 0.17;
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;     // 1 = sem pulsação

varying vec2 v_local;
varying vec2 v_size;

void vertex() {
	v_local = VERTEX.xz;
	v_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 p = v_local * v_size;                                 // metros, centrado
	float d;
	float t;
	if (shape_mode == 1) {
		float r = length(p);
		float radius = v_size.x * 0.5;
		float a = abs(atan(p.x, p.y));
		float d_ang = (a - cone_half_angle) * max(r, 0.001);
		d = max(r - radius, cone_half_angle >= 3.1 ? -1.0 : d_ang);
		t = r / radius;
	} else {
		d = max(abs(p.x) - v_size.x * 0.5, abs(p.y) - v_size.y * 0.5);
		t = (p.y + v_size.y * 0.5) / v_size.y;
	}
	float pulse = (1.0 - reduce_flashes) * 0.07 * sin(TIME * 7.0);
	vec4 c = wc_danger_zone(d, t, progress, p, base_color.rgb, ink_color.rgb, hatch_per_m, border_m, pulse, 1.0);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}

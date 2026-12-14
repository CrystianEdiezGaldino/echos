// FX_Placa_Ativa: espiral incompleta gravada na placa que acende do centro para fora.
// Malha: plano horizontal do tamanho da placa (GameConst.PLATE_SIZE = 2 m), centrado nela.
// 'lit' 0..1 (animado pela apresentação ao confirmar o contato; ao soltar volta a 0, salvo trava).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float turns = 2.4;                                     // voltas da espiral
uniform float line_width = 0.13;                               // fração do passo
uniform vec4 lit_color : source_color = vec4(0.329, 0.898, 0.933, 1.0);  // eco #54E5EE
uniform vec4 ink_color : source_color = vec4(0.36, 0.28, 0.21, 1.0);     // sépia
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_local;
varying vec2 v_size;

void vertex() {
	v_local = VERTEX.xz;
	v_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 p = v_local * v_size;
	float half_size = min(v_size.x, v_size.y) * 0.5;
	float rn = length(p) / half_size;                          // 0 centro, 1 borda
	float ang = atan(p.y, p.x) / TAU;
	rn += (wc_fbm(p * 3.0) - 0.47) * 0.05;
	float ph = fract(rn * turns - ang);
	float dist = abs(ph - 0.5) * 2.0;                          // 0 no meio do passo
	float stroke = 1.0 - smoothstep(line_width, line_width + 0.06, dist);
	float inc = step(0.96, rn);                                // espiral incompleta: some perto da borda
	stroke *= (1.0 - inc) * smoothstep(0.02, 0.1, rn);
	float lit_here = 1.0 - smoothstep(lit - 0.12, lit, rn);
	lit_here *= step(0.001, lit);
	float pulse = (1.0 - reduce_flashes) * 0.08 * sin(TIME * 4.0);
	vec3 glow = mix(lit_color.rgb, vec3(0.9, 1.0, 1.0), 0.45);
	vec3 core_col = mix(lit_color.rgb, glow, 0.6);
	float rim = smoothstep(line_width * 0.45, line_width, dist);   // borda do traço: tinta escura
	vec3 col = mix(core_col, ink_color.rgb, rim * lit_here);
	col = mix(ink_color.rgb, col, lit_here);
	float halo = lit_here * smoothstep(0.55, 0.0, rn) * 0.18 * lit;
	float a = stroke * mix(0.55, 0.95, lit_here) * (1.0 + pulse * lit_here) + halo;
	ALBEDO = col;
	ALPHA = clamp(a * (0.92 + 0.16 * wc_noise(p * 30.0)), 0.0, 1.0);
}

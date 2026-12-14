// FX_Tempo_Ponte: anéis dourados #FFC85C concêntricos sobre as tábuas em restauração.
// Malha: plano 1x1 horizontal escalado (largura, 1, comprimento); os anéis saem do centro do plano e
// são recortados pelo retângulo. progress 0..1 abre os anéis do centro para fora e para na posição final
// (progress = 1 deixa os anéis fixos, sem pulsar). Miolo claro, borda de ocre escuro.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform int ring_count : hint_range(1, 8) = 4;
uniform float max_radius = 3.0;                                // m, raio do último anel
uniform vec4 base_color : source_color = vec4(1.0, 0.784, 0.361, 1.0);   // #FFC85C
uniform vec4 ink_color : source_color = vec4(0.48, 0.30, 0.06, 1.0);
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;

varying vec2 v_local;
varying vec2 v_size;

void vertex() {
	v_local = VERTEX.xz;
	v_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 p = v_local * v_size;
	float r = length(p) + (wc_fbm(p * 2.0) - 0.47) * 0.12;
	float spacing = max_radius / float(ring_count);
	float reach = progress * max_radius;
	float k = clamp(round(r / spacing), 1.0, float(ring_count));
	float dr = abs(r - k * spacing);                           // distância ao anel mais próximo
	float open = smoothstep(reach + 0.05, reach - 0.15, k * spacing);
	float body = smoothstep(0.20, 0.15, dr);                   // faixa do anel
	float core = smoothstep(0.10, 0.05, dr);                   // miolo claro
	vec3 light = mix(base_color.rgb, vec3(1.0, 0.95, 0.78), 0.55);
	vec3 col = mix(base_color.rgb, light, core);              // miolo claro
	col = mix(col, ink_color.rgb, smoothstep(0.08, 0.14, dr)); // borda de ocre escuro
	float shimmer = (1.0 - reduce_flashes) * (1.0 - step(0.999, progress)) * 0.1 * sin(TIME * 5.0 - r * 3.0);
	float a = body * open * (0.65 + 0.35 * core) * (1.0 + shimmer);
	// recorte pelo retângulo das tábuas, com beira irregular
	vec2 q = abs(p) - v_size * 0.5 + vec2((wc_noise(p * 3.0) - 0.5) * 0.08);
	a *= smoothstep(0.05, -0.05, max(q.x, q.y));
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}

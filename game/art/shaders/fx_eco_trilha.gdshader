// FX_Eco_Trilha: ciano #54E5EE em dois usos.
//  ribbon = false: silhueta do eco (material_overlay/override da cópia do personagem): contorno duplo por fresnel,
//                  miolo claro, aguada translúcida.
//  ribbon = true : rastro no chão (fita com UV.x 0..1 na largura e UV.y em metros ao longo do caminho):
//                  pontos descontínuos com contorno duplo. 'reveal_m' limita o trecho visível (até 4 s de caminho).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform bool ribbon = false;
uniform float reveal_m = 1000.0;                               // metros visíveis a partir do início da fita
uniform float trail_width = 0.55;                              // m, largura da fita
uniform float dot_spacing = 0.6;                               // m entre pontos
uniform float alpha_scale : hint_range(0.0, 1.0) = 1.0;        // aliados: reduzir pela metade nas partículas
uniform vec4 base_color : source_color = vec4(0.329, 0.898, 0.933, 1.0);  // #54E5EE
uniform vec4 ink_color : source_color = vec4(0.04, 0.30, 0.38, 1.0);
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;

vec4 silhouette(vec3 n, vec3 view, vec2 uv) {
	float f = 1.0 - clamp(dot(normalize(n), normalize(view)), 0.0, 1.0);
	float outer = smoothstep(0.55, 0.68, f);
	float second = smoothstep(0.045, 0.0, abs(f - 0.40)) * (1.0 - outer);
	float wash = 0.24 + 0.14 * wc_fbm(uv * 22.0);
	vec3 light = mix(base_color.rgb, vec3(0.9, 1.0, 1.0), 0.5);
	vec3 col = mix(light, base_color.rgb, smoothstep(0.1, 0.55, f));
	col = mix(col, ink_color.rgb, max(outer, second * 0.85));
	float a = max(wash, max(outer * 0.95, second * 0.8));
	return vec4(col, a);
}

vec4 trail(vec2 uv) {
	float v = uv.y;
	float cell = floor(v / dot_spacing);
	float present = step(0.2, wc_hash(vec2(cell, 3.0)));
	vec2 c = vec2((uv.x - 0.5) * trail_width, (fract(v / dot_spacing) - 0.5) * dot_spacing);
	c.x += (wc_hash(vec2(cell, 9.0)) - 0.5) * trail_width * 0.3;
	float rad = 0.13 + 0.05 * wc_hash(vec2(cell, 5.0));
	float d = length(c) - rad;
	float ring1 = smoothstep(0.035, 0.0, abs(d));
	float ring2 = smoothstep(0.022, 0.0, abs(d + 0.05)) * 0.9;
	float fill = smoothstep(0.02, -0.02, d + 0.075);
	float core = smoothstep(0.02, -0.02, d + 0.075 + 0.04);
	vec3 light = mix(base_color.rgb, vec3(0.92, 1.0, 1.0), 0.6);
	vec3 col = mix(base_color.rgb, light, core);
	col = mix(col, ink_color.rgb, max(ring1, ring2));
	float a = max(fill * 0.62, max(ring1, ring2)) * present;
	float lane = smoothstep(0.5, 0.2, abs(uv.x - 0.5)) * 0.10 * (0.6 + 0.4 * wc_noise(vec2(v * 6.0, uv.x * 9.0)));
	a = max(a, lane);
	a *= smoothstep(0.0, 0.4, v) * (1.0 - smoothstep(reveal_m - 0.3, reveal_m, v));
	return vec4(col, a);
}

void fragment() {
	vec4 c;
	if (ribbon) {
		c = trail(UV);
	} else {
		c = silhouette(NORMAL, VIEW, UV);
	}
	float breathe = 1.0 + (1.0 - reduce_flashes) * 0.08 * sin(TIME * 3.0);
	ALBEDO = c.rgb;
	ALPHA = clamp(c.a * alpha_scale * breathe, 0.0, 1.0);
}

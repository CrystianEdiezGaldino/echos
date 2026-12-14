// FX_Corrupcao: fissuras angulares violeta #673E83 com luz interna, em sobreposição (material_overlay)
// do guardião ou em um plano no chão. Projeção por eixo dominante da normal no espaço do mundo.
// 'dissolve' 0..1 (uniform normal): a corrupção se desfaz célula a célula na libertação do Cervo.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float cell_scale = 1.6;                                // células por metro
uniform float crack_width = 0.13;                              // largura da fissura (espaço da célula)
uniform float coverage : hint_range(0.0, 1.0) = 0.8;           // fração de células afetadas
uniform vec4 base_color : source_color = vec4(0.404, 0.243, 0.514, 1.0);  // #673E83
uniform vec4 glow_color : source_color = vec4(0.73, 0.52, 0.92, 1.0);     // luz interna
uniform float reduce_flashes : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world;
varying vec3 v_normal;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(v_normal);
	vec2 q;
	if (an.y >= an.x && an.y >= an.z) {
		q = v_world.xz;
	} else if (an.x >= an.z) {
		q = v_world.zy;
	} else {
		q = v_world.xy;
	}
	q *= cell_scale;
	vec3 v = wc_voronoi(q);
	float gap = v.y - v.x;                                     // pequeno junto às arestas das células
	float crack = 1.0 - smoothstep(crack_width * 0.5, crack_width, gap);
	float halo = 1.0 - smoothstep(crack_width, crack_width * 4.0, gap);
	float alive = step(v.z, coverage);                         // só parte das células é corrompida
	float gone = smoothstep(dissolve - 0.1, dissolve, v.z) ;   // células saem em ordem
	float keep = dissolve < 0.001 ? 1.0 : gone;
	float pulse = 1.0 + (1.0 - reduce_flashes) * 0.18 * sin(TIME * 2.5 + v.z * 6.0);
	vec3 ink = base_color.rgb * 0.45;                           // borda escura da fissura
	float rim = smoothstep(crack_width * 0.3, crack_width * 0.8, gap) * (1.0 - smoothstep(crack_width * 0.8, crack_width * 2.2, gap));
	vec3 col = mix(base_color.rgb, ink, rim);
	col = mix(col, glow_color.rgb * pulse, crack);             // miolo claro, luz interna
	float a = (crack * 0.97 + rim * 0.85 * (1.0 - crack) + halo * 0.12) * alive * keep;
	a *= 0.92 + 0.16 * wc_noise(q * 20.0);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}

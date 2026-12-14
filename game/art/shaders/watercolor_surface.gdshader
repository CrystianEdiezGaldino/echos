// Aquarela para personagens e adereços: toon em duas faixas de sombra violeta,
// borda de pigmento, ruído de papel na aguada. Sem preto puro, sem brilho especular.
// 'dissolve' (instance uniform, 0..1) é escrito pela frente Câmera via meta occluder_shader_param.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, diffuse_lambert, cull_back;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform vec4 base_color : source_color = vec4(1.0);                 // multiplicador da textura
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float wash : hint_range(0.0, 1.0) = 0.22;                   // quanto a aguada é diluída em direção ao papel
uniform float saturation : hint_range(0.0, 1.5) = 0.85;
uniform vec4 shadow1_color : source_color = vec4(0.80, 0.76, 0.90, 1.0);  // 1ª faixa de sombra (violeta claro)
uniform vec4 shadow2_color : source_color = vec4(0.55, 0.49, 0.72, 1.0);  // 2ª faixa (violeta acinzentado)
uniform float band1 : hint_range(0.0, 1.0) = 0.60;
uniform float band2 : hint_range(0.0, 1.0) = 0.34;
uniform float band_softness : hint_range(0.0, 0.3) = 0.05;
uniform float pigment_edge : hint_range(0.0, 1.0) = 0.55;           // pigmento acumulado na borda da forma
uniform float blotch_scale = 5.0;
uniform float blotch_amount : hint_range(0.0, 0.5) = 0.10;
uniform float grain_amount : hint_range(0.0, 0.5) = 0.10;
uniform float ambient_floor : hint_range(0.0, 0.5) = 0.18;          // piso de luz: nunca preto puro
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;       // 0 = inteiro, 1 = dissolvido

void fragment() {
	float burn = 0.0;
	if (dissolve > 0.001) {
		float n = wc_fbm(UV * 38.0) * 0.75 + wc_hash(floor(UV * 420.0)) * 0.25;
		float edge = dissolve * 1.05;
		if (n < edge) {
			discard;
		}
		burn = 1.0 - smoothstep(0.0, 0.07, n - edge); // borda da dissolução: pigmento queimado
	}
	vec3 tex = texture(albedo_tex, UV).rgb * base_color.rgb;
	float lum = wc_luma(tex);
	tex = mix(vec3(lum), tex, saturation);
	tex = mix(tex, wc_srgb(vec3(0.957, 0.925, 0.863)) * lum * 1.1, wash * 0.5);
	float blotch = wc_fbm(UV * blotch_scale);
	tex *= 1.0 + (blotch - 0.47) * blotch_amount * 2.0;
	float grain = wc_hash(floor(UV * 640.0)) - 0.5;
	tex *= 1.0 + grain * grain_amount * (1.5 - lum);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	tex = wc_pigment(tex, clamp(pigment_edge * fres + burn * 0.9, 0.0, 1.0));
	ALBEDO = tex;
	ROUGHNESS = 0.95;
	EMISSION = tex * shadow2_color.rgb * ambient_floor;
}

void light() {
	float lit = (dot(NORMAL, LIGHT) * 0.5 + 0.5) * ATTENUATION;
	float s1 = smoothstep(band1 - band_softness, band1 + band_softness, lit);
	float s2 = smoothstep(band2 - band_softness, band2 + band_softness, lit);
	vec3 shade = mix(shadow2_color.rgb, mix(shadow1_color.rgb, vec3(1.0), s1), s2);
	DIFFUSE_LIGHT += LIGHT_COLOR * shade / PI;
}

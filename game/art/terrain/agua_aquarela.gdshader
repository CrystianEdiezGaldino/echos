shader_type spatial;
// Água rasa e funda em aquarela: turquesa diluída, mais clara onde o fundo está perto (depth buffer), com aguada de
// baixa frequência, uma faixa de pigmento na linha da costa e grão fino. Sem brilho especular.

render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 cor_funda : source_color = vec4(0.5, 0.67, 0.64, 1.0);
uniform vec4 cor_rasa : source_color = vec4(0.84, 0.91, 0.87, 1.0);
uniform vec4 cor_pigmento : source_color = vec4(0.4, 0.6, 0.58, 1.0);
uniform float alcance_rasa = 6.0;       // metros de água até a cor de água rasa
uniform float faixa_costa = 1.1;        // metros da linha da costa onde o pigmento se acumula

varying vec3 pos_mundo;

float ruido_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = ruido_hash(i);
	float b = ruido_hash(i + vec2(1.0, 0.0));
	float c = ruido_hash(i + vec2(0.0, 1.0));
	float d = ruido_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float prof = texture(depth_tex, SCREEN_UV).r;
	vec4 ponto = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, prof, 1.0);
	vec3 chao = ponto.xyz / ponto.w;
	float dist = abs(chao.z - VERTEX.z);
	float rasa = 1.0 - smoothstep(0.5, alcance_rasa, dist);
	vec3 cor = mix(cor_funda.rgb, cor_rasa.rgb, rasa);

	float aguada = ruido(pos_mundo.xz * 0.05) * 0.6 + ruido(pos_mundo.xz * 0.17 + 3.3) * 0.4;
	cor *= mix(0.93, 1.06, aguada);

	// Pigmento acumulado na linha da costa: faixa estreita onde o fundo está a uns metros.
	float linha = 0.0;
	linha = (1.0 - smoothstep(0.0, faixa_costa, dist)) * smoothstep(0.1, 0.4, dist);
	cor = mix(cor, cor_pigmento.rgb, linha * 0.55);

	float g = ruido(pos_mundo.xz * 60.0);
	cor *= 1.0 - 0.04 * (1.0 - g);

	ALBEDO = cor;
	ALPHA = mix(0.8, 0.52, rasa);
}

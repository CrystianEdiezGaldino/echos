shader_type spatial;
// Água rasa e funda em aquarela: turquesa diluída, mais clara onde o fundo está perto (depth buffer), com aguada de
// baixa frequência, uma faixa de pigmento na linha da costa e grão fino. Sem brilho especular.

render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 cor_funda : source_color = vec4(0.20, 0.54, 0.59, 1.0);
uniform vec4 cor_rasa : source_color = vec4(0.50, 0.83, 0.76, 1.0);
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
	vec4 ponto = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, prof), 1.0);
	vec3 chao = ponto.xyz / ponto.w;
	// Espessura vertical constante mesmo na vista rente ao mar.
	float dist = max(0.0, pos_mundo.y - (INV_VIEW_MATRIX * vec4(chao,1.0)).y);
	if (prof < 0.000001) { dist = 1000.0; }
	float rasa = 1.0 - smoothstep(0.5, alcance_rasa, dist);
	vec3 cor = mix(cor_funda.rgb, cor_rasa.rgb, rasa);

	float aguada = ruido(pos_mundo.xz * 0.05) * 0.6 + ruido(pos_mundo.xz * 0.17 + 3.3) * 0.4;
	cor *= mix(0.93, 1.06, aguada);

	// Pigmento acumulado na linha da costa: faixa estreita onde o fundo está a uns metros.
	float linha = 0.0;
	linha = (1.0 - smoothstep(0.0, faixa_costa, dist)) * smoothstep(0.1, 0.4, dist);
	cor = mix(cor, cor_pigmento.rgb, linha * 0.55);

	float g = ruido(pos_mundo.xz * 6.0);
	cor *= 1.0 - 0.04 * (1.0 - g);

	vec2 p = pos_mundo.xz;
	float onda = ruido(p * vec2(0.38, 1.2) + vec2(0.0, TIME * 0.22));
	float largura = clamp(fwidth(dist), 0.06, 0.55);
	float espuma = 1.0 - smoothstep(0.035, 0.19 + largura, abs(dist - 0.22 - onda * 0.78));
	espuma *= 0.62 + 0.3 * onda;
	float longe = smoothstep(35.0, 140.0, length(VERTEX));
	float onda_longa = ruido(p * vec2(0.08,0.52) - vec2(0.0,TIME*0.16));
	cor *= mix(0.90,1.09,onda_longa);
	cor = mix(cor, cor_rasa.rgb, longe * 0.51);
	float pegada = length(fwidth(p));
	float reflexo = smoothstep(0.76, 0.92, ruido(p * vec2(0.46, 3.8) + vec2(TIME * 0.3, onda)));
	reflexo *= 1.0-smoothstep(0.18,0.58,pegada);
	float crista = smoothstep(0.80,0.91,onda_longa)*(1.0-smoothstep(0.90,0.98,onda_longa));
	cor = mix(cor,vec3(0.86,0.95,0.91),crista*(1.0-longe)*0.16);
	ALBEDO = mix(cor, vec3(0.94, 1.0, 0.93), espuma * 0.74 + reflexo * (1.0-longe) * 0.18);
	ALPHA = min(1.0, mix(0.99, 0.72, rasa) + 0.2 * espuma);
}

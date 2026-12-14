shader_type spatial;
// Terreno de ilha em aquarela. Mistura as texturas coast pela cor de vértice (R grama, G areia, B rocha, A terra,
// vinda do splat da forja), põe lodo na faixa baixa perto da maré e um piso de cidade ou templo dentro de um círculo.
// Acabamento: aguada de baixa frequência (variação lenta de tom), borda de pigmento nas curvas de nível e nas trocas
// de material, e grão fino. Só cor e rugosidade; a luz e o grão de papel da tela ficam no pós de aquarela.

render_mode cull_back, specular_disabled;

uniform sampler2D tex_grama : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_areia : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rocha : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_terra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_lodo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_piso : source_color, filter_linear_mipmap, repeat_enable;
uniform float escala_grama = 0.12;
uniform float escala_areia = 0.12;
uniform float escala_rocha = 0.07;
uniform float escala_terra = 0.12;
uniform float escala_lodo = 0.10;
uniform float escala_piso = 0.2;
uniform float altura_lodo_max = 0.9;     // acima disso não há lodo
uniform float piso_raio = 0.0;           // 0 = sem piso
uniform vec2 piso_centro = vec2(0.0);
uniform vec3 piso_tom = vec3(1.0);       // tom do piso (templo: azul-violeta)
uniform float piso_tom_forca = 0.0;
uniform float grama_saturacao : hint_range(0.0, 1.0) = 0.5;   // a grama da forja é muito verde
uniform float saturacao : hint_range(0.0, 1.5) = 0.86;
uniform float pigmento_borda : hint_range(0.0, 1.0) = 0.55;   // escurecimento do pigmento nas bordas
uniform float grao : hint_range(0.0, 0.2) = 0.05;             // grão fino do papel

varying vec3 pos_local;

float ruido_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Ruído de valor suave: base da aguada, que varia devagar e nunca em degradê liso.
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
	pos_local = VERTEX;
}

void fragment() {
	vec2 uv = pos_local.xz;
	vec3 grama = texture(tex_grama, uv * escala_grama).rgb;
	float luma_grama = dot(grama, vec3(0.299, 0.587, 0.114));
	grama = mix(vec3(luma_grama), grama, grama_saturacao);
	vec3 areia = texture(tex_areia, uv * escala_areia).rgb;
	vec3 rocha = texture(tex_rocha, uv * escala_rocha).rgb;
	vec3 terra = texture(tex_terra, uv * escala_terra).rgb;
	vec4 peso = COLOR;
	float soma = max(peso.r + peso.g + peso.b + peso.a, 0.001);
	vec3 cor = (grama * peso.r + areia * peso.g + rocha * peso.b + terra * peso.a) / soma;

	vec3 lodo = texture(tex_lodo, uv * escala_lodo).rgb;
	float faixa_lodo = (1.0 - smoothstep(0.2, altura_lodo_max, pos_local.y)) * 0.85;
	cor = mix(cor, lodo, faixa_lodo);

	if (piso_raio > 0.0) {
		float d = distance(uv, piso_centro);
		float no_piso = 1.0 - smoothstep(piso_raio - 1.5, piso_raio, d);
		vec3 pedra = texture(tex_piso, uv * escala_piso).rgb;
		pedra = mix(pedra, pedra * piso_tom, piso_tom_forca);
		cor = mix(cor, pedra, no_piso);
	}

	// Aguada: variação lenta de tom, em duas escalas, sem degradê liso.
	float trilha = 1.0 - smoothstep(1.25, 2.25, UV2.x + ruido(uv * 0.9) * 0.6);
	cor = mix(cor, terra * vec3(1.26, 1.07, 0.82), trilha * 0.88);
	float aguada = ruido(uv * 0.04) * 0.6 + ruido(uv * 0.11 + 7.1) * 0.4;
	cor *= mix(0.9, 1.07, aguada);

	// Pigmento na borda: mais escuro onde a curva de nível muda depressa e onde troca o material.
	float curva = clamp(fwidth(pos_local.y) * 22.0, 0.0, 1.0);
	float troca = clamp((fwidth(peso.r) + fwidth(peso.g) + fwidth(peso.b)) * 6.0, 0.0, 1.0);
	float borda = max(curva, troca) * pigmento_borda;
	cor = mix(cor, cor * 0.74, borda);

	// Grão fino do papel, mais visível nas cores escuras.
	float g = ruido(uv * 70.0);
	cor *= 1.0 - grao * (1.0 - g) * (1.0 - dot(cor, vec3(0.333)));

	float luma = dot(cor, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(luma), cor, saturacao);
	ROUGHNESS = 0.9;
}

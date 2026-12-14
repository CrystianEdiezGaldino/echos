shader_type canvas_item;
// Desfazer em aguada (prólogo): o papel avança das bordas para dentro, com franja úmida e pigmento
// sépia na borda da mancha. progress 0 = nenhum papel (transparente); 1 = papel inteiro.
// Não é o watercolor_post: é um véu próprio da narração.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 paper_color : source_color = vec4(0.957, 0.925, 0.863, 1.0);    // #F4ECDC
uniform vec4 pigment_color : source_color = vec4(0.357, 0.275, 0.212, 1.0);  // #5B4636
uniform float rim_strength : hint_range(0.0, 1.0) = 0.6;
uniform float noise_scale : hint_range(1.0, 12.0) = 5.0;
uniform float grain : hint_range(0.0, 0.2) = 0.035;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	return 0.5 * value_noise(p) + 0.3 * value_noise(p * 2.03) + 0.2 * value_noise(p * 4.01);
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 uv = SCREEN_UV;
	// Distância até a borda mais próxima, em alturas de tela: 0 na borda, 0,5 no centro.
	float edge = min(min(uv.x * aspect, (1.0 - uv.x) * aspect), min(uv.y, 1.0 - uv.y));
	float n = fbm(vec2(uv.x * aspect, uv.y) * noise_scale);
	// Frente irregular: 0 na borda (com ruído baixo) até 0,7 no centro. A frente chega a 0,8 no fim.
	float front = edge + (n - 0.5) * 0.2 + 0.1;
	float threshold = progress * 0.8;
	float paper_mask = 1.0 - smoothstep(threshold - 0.03, threshold, front);
	float rim = (1.0 - smoothstep(0.0, 0.025, abs(front - threshold))) * rim_strength;
	float wash = 0.97 + 0.03 * fbm(uv * 9.0);
	float speck = (hash(floor(uv * vec2(aspect, 1.0) * 540.0)) - 0.5) * grain;
	vec3 col = paper_color.rgb * wash + speck;
	col = mix(col, pigment_color.rgb, rim * 0.6);
	COLOR = vec4(col, paper_mask);
}

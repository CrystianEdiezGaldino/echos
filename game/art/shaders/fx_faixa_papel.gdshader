shader_type canvas_item;
// Faixa de papel desenhada por shader (legenda de narração e cartão de capítulo sobre o jogo).
// Não estica imagem: bordas irregulares por ruído, grão de papel e sépia junto à borda.

uniform vec2 size_px = vec2(800.0, 200.0);
uniform vec4 paper_color : source_color = vec4(0.957, 0.925, 0.863, 1.0);  // #F4ECDC
uniform vec4 edge_color : source_color = vec4(0.357, 0.275, 0.212, 1.0);   // #5B4636
uniform float edge_px : hint_range(0.0, 40.0) = 12.0;
uniform float tear_px : hint_range(0.0, 20.0) = 5.0;
uniform float grain : hint_range(0.0, 0.2) = 0.03;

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
	vec2 p = UV * size_px;
	float d = min(min(p.x, size_px.x - p.x), min(p.y, size_px.y - p.y));
	float tear = (fbm(p * 0.08) - 0.5) * 2.0 * tear_px;
	float dist = d + tear;
	float alpha = smoothstep(0.0, 1.5, dist);
	float edge = 1.0 - smoothstep(0.0, edge_px, dist);
	float wash = 0.97 + 0.03 * fbm(p * 0.02);
	float speck = (hash(floor(p)) - 0.5) * grain;
	vec3 col = paper_color.rgb * wash + speck;
	col = mix(col, edge_color.rgb, edge * 0.45);
	COLOR = vec4(col, alpha);
}

shader_type canvas_item;
// Fundo do diálogo: desfoca e escurece a cena por baixo, puxando para o índigo (sem preto puro).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.094, 0.149, 0.255, 1.0);
uniform float blur_px = 4.0;
uniform float darken = 0.5;
uniform float vignette = 0.35;

void fragment() {
	vec2 step_uv = SCREEN_PIXEL_SIZE * blur_px * strength;
	float lod = 3.5 * strength;
	vec3 acc = vec3(0.0);
	float wsum = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float w = 1.0 / (1.0 + float(x * x + y * y));
			acc += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * step_uv, lod).rgb * w;
			wsum += w;
		}
	}
	vec3 col = mix(acc / wsum, tint.rgb, darken * strength);
	float v = smoothstep(0.35, 0.95, distance(SCREEN_UV, vec2(0.42, 0.55)));
	col = mix(col, tint.rgb, v * vignette * strength);
	COLOR = vec4(col, 1.0);
}

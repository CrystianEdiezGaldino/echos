// Passe de tela da aquarela (quad de tela cheia no mundo 3D, primeiro entre os transparentes: só opacos entram).
// Como é 3D, a interface (CanvasLayer) é desenhada por cima e nunca recebe grão nem contorno.
// Cores em linear antes do tonemap Linear da cena; conversões para sRGB são feitas aqui.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, fog_disabled;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D normal_tex : hint_normal_roughness_texture, repeat_disable, filter_nearest;
#endif

uniform float paper_grain : hint_range(0.0, 1.0) = 1.0;      // 0 desliga grão, papel e vinheta (Settings.paper_grain)
uniform float sepia_outline : hint_range(0.0, 1.0) = 1.0;    // 0 desliga o contorno sépia (Settings.sepia_outline)
uniform float flash_limit : hint_range(0.5, 1.0) = 1.0;      // teto de brilho; <1 com reduce_flashes
uniform float contrast_boost : hint_range(0.0, 1.0) = 0.0;   // high_contrast: contorno mais forte, menos grão
uniform float grain_strength : hint_range(0.0, 0.5) = 0.30;    // reforçado em 14/12/2026 (pedido do criador)
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.38;
uniform float outline_px : hint_range(0.5, 3.0) = 1.35;      // espessura do traço em pixels a 1080p
uniform float outline_strength : hint_range(0.0, 1.0) = 0.85;
uniform float depth_threshold : hint_range(0.001, 0.2) = 0.045;
uniform float normal_threshold : hint_range(0.05, 1.0) = 0.55;
uniform float pigment_edge : hint_range(0.0, 1.0) = 0.38;    // escurecimento do pigmento nas bordas das aguadas
uniform float color_edge_threshold : hint_range(0.01, 0.5) = 0.09;  // troca de cor (material) que vira borda
uniform float color_edge_weight : hint_range(0.0, 1.0) = 0.7;       // peso da borda de cor no contorno e no pigmento
uniform float wash_strength : hint_range(0.0, 0.3) = 0.09;          // manchas largas de aguada (variação de tom)
uniform float bleed_px : hint_range(0.0, 4.0) = 1.4;         // sangramento de cor
uniform float quant_levels : hint_range(6.0, 64.0) = 22.0;   // patamares de cor
uniform float quant_amount : hint_range(0.0, 1.0) = 0.45;
uniform vec4 sepia_color : source_color = vec4(0.357, 0.275, 0.212, 1.0);   // #5B4636
uniform vec4 paper_color : source_color = vec4(0.957, 0.925, 0.863, 1.0);   // #F4ECDC
uniform vec4 black_floor : source_color = vec4(0.094, 0.082, 0.149, 1.0);   // índigo fundo, nunca preto puro

float linear_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).x;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, d), 1.0);
	v.xyz /= v.w;
	return d <= 0.0 ? 1000.0 : -v.z;
}

vec3 view_normal(vec2 uv) {
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
#else
 return vec3(0.,0.,1.);
#endif
}

// Borda por profundidade relativa + normal, amostrada com raio 'r' (em UV).
float edge_at(vec2 uv, vec2 r, mat4 inv_proj) {
	float d0 = linear_depth(uv, inv_proj);
	vec3 n0 = view_normal(uv);
	float dd = 0.0;
	float nd = 0.0;
	vec2 offs[4] = vec2[4](vec2(r.x, 0.0), vec2(-r.x, 0.0), vec2(0.0, r.y), vec2(0.0, -r.y));
	for (int i = 0; i < 4; i++) {
		vec2 u = uv + offs[i];
		dd += abs(linear_depth(u, inv_proj) - d0);
		nd += 1.0 - dot(n0, view_normal(u));
	}
	float de = smoothstep(depth_threshold, depth_threshold * 2.0, dd / max(d0, 0.5));
	float ne = smoothstep(normal_threshold, normal_threshold * 2.0, nd);
	return max(de, ne);
}

// Borda por troca de cor (materiais diferentes em superfície lisa, onde profundidade e normal não mudam).
float color_edge(vec2 uv, vec2 r) {
	float l0 = wc_luma(texture(screen_tex, uv).rgb);
	vec3 c0 = texture(screen_tex, uv).rgb;
	float diff = 0.0;
	vec2 offs[4] = vec2[4](vec2(r.x, 0.0), vec2(-r.x, 0.0), vec2(0.0, r.y), vec2(0.0, -r.y));
	for (int i = 0; i < 4; i++) {
		vec3 c = texture(screen_tex, uv + offs[i]).rgb;
		diff += abs(wc_luma(c) - l0) + 0.5 * length(c - c0);
	}
	return smoothstep(color_edge_threshold, color_edge_threshold * 2.5, diff * 0.25);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float res_scale = VIEWPORT_SIZE.y / 1080.0;
	vec2 frag = FRAGCOORD.xy;

	// 1. sangramento: o pigmento escorre um pouco, com jitter de papel
	vec2 jit = (vec2(wc_noise(frag * 0.045), wc_noise(frag * 0.045 + vec2(37.0, 11.0))) - 0.5) * 2.0;
	vec2 b = px * bleed_px * res_scale * (1.0 - contrast_boost * 0.7);
	vec3 col = texture(screen_tex, uv).rgb;
	vec3 soft = 0.25 * (texture(screen_tex, uv + jit * b).rgb + texture(screen_tex, uv - jit * b).rgb
			+ texture(screen_tex, uv + vec2(-jit.y, jit.x) * b).rgb + texture(screen_tex, uv + vec2(jit.y, -jit.x) * b).rgb);
	// Preserva detalhes próximos e afasta o horizonte em camadas de tinta.
	float depth_m = linear_depth(uv, INV_PROJECTION_MATRIX);
	float geometry = 1.0 - step(999.0, depth_m);
	float haze = smoothstep(19.0, 84.0, depth_m) * geometry;
	float detail = smoothstep(0.025, 0.18, abs(wc_luma(col) - wc_luma(soft)));
	col = mix(col, soft, mix(0.45, 0.16, detail) * (1.0 - 0.5 * contrast_boost));
	float lightness = wc_luma(col);
	vec3 grade = mix(vec3(0.92, 1.015, 1.075), vec3(1.04, 1.005, 0.945), smoothstep(0.04,0.62,lightness));
	col *= mix(vec3(1.0),grade,geometry);
	col = mix(col, vec3(0.53,0.67,0.74) * (0.38 + 0.62 * lightness), haze * 0.54 * (1.0 - contrast_boost));

	// 2. pigmento nas bordas das aguadas (halo largo e suave de profundidade/normal)
	float wide = edge_at(uv, px * 2.6 * res_scale, INV_PROJECTION_MATRIX);
	wide = max(wide, color_edge(uv, px * 2.6 * res_scale) * color_edge_weight);
	col = wc_pigment(col, wide * pigment_edge);

	// 2b. aguada: manchas largas de pigmento mais ou menos carregado (nada de cor lisa)
	float wash = wc_fbm(frag * 0.0045 + vec2(17.0, 3.0)) - 0.5;
	col *= 1.0 + wash * 2.0 * wash_strength * paper_grain;

	// 3. quantização em patamares, com o grão do papel quebrando os degraus
	vec3 g = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2));
	float dither = wc_hash(frag) - 0.5;
	vec3 q = floor(g * quant_levels + 0.5 + dither * 0.30) / quant_levels;
	g = mix(g, q, quant_amount * (1.0 - contrast_boost * 0.5));

	// 4. contorno sépia fino, interrompido por ruído, de espessura variável
	if (sepia_outline > 0.001) {
		float vary = mix(0.7, 1.35, wc_noise(frag * 0.021 + vec2(5.0, 2.0)));
		vec2 lr = px * outline_px * vary * res_scale;
		float line = max(edge_at(uv, lr, INV_PROJECTION_MATRIX), color_edge(uv, lr) * color_edge_weight);
		float gap = smoothstep(0.32, 0.5, wc_noise(frag * 0.04 + vec2(3.0, 7.0)));
		float strength = clamp(outline_strength + contrast_boost * 0.28, 0.0, 1.0);
		vec3 ink = pow(sepia_color.rgb, vec3(1.0 / 2.2));
		g = mix(g, ink, line * gap * strength * sepia_outline * (1.0 - haze * 0.75 * (1.0 - contrast_boost)));
	}

	// 5. papel: tom quente, grão que pesa mais nas cores escuras, vinheta suave
	if (paper_grain > 0.001) {
		vec3 paper = pow(paper_color.rgb, vec3(1.0 / 2.2));
		g *= mix(vec3(1.0), paper, 0.85 * paper_grain);
		float lum = wc_luma(g);
		float fine = wc_hash(frag * 0.9 + vec2(13.0, 29.0)) - 0.5;
		float fibre = wc_fbm(frag * 0.35) - 0.47;
		float amount = grain_strength * (1.0 - contrast_boost * 0.5) * paper_grain;
		g *= 1.0 + (fine * 0.18 + fibre * 0.38) * amount * (1.45 - lum);
		vec2 c = (uv - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
		float v = smoothstep(0.55, 1.25, length(c));
		g = mix(g, g * pow(paper, vec3(2.0)) * vec3(0.96, 0.9, 0.95), v * vignette_strength * paper_grain);
	}

	// 6. sem preto puro; teto de brilho opcional (reduce_flashes)
	vec3 floor_c = pow(black_floor.rgb, vec3(1.0 / 2.2));
	g = max(g, floor_c * 0.65) + floor_c * 0.12 * (1.0 - g);
	g = min(g, vec3(flash_limit));
	ALBEDO = pow(max(g, vec3(0.0)), vec3(2.2));
	ALPHA = 1.0;
}

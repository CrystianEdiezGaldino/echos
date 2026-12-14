// Lavagem do sino (07-Arte, "O toque do sino lava a aquarela"). Véu de papel sem cor sobre o mundo que ainda
// não foi curado. Um anel sai do sino e, por onde passa, o véu some: primeiro no chão, depois na água,
// por último no céu. Na frente do anel fica uma borda de pigmento dourado, como tinta molhada se espalhando.
// Além do raio final o véu continua, mais fraco: "o que falta fica no horizonte" (RenderBellWash).
// Quad de tela cheia no mundo 3D, depois da água do mar (prioridade 0, transparente e sem profundidade) e antes
// dos sinais de jogo (10). Não lê a cópia de tela, só a profundidade. Só Forward+/Mobile (profundidade reversa);
// no renderizador de compatibilidade o nó esconde o quad.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

uniform vec3 origin = vec3(0.0);                              // centro do anel (o sino), em metros
uniform float radius_ground = 0.0;                             // até onde o chão já voltou a ter cor
uniform float radius_water = 0.0;                              // até onde a água já voltou a ter cor
uniform float sky_restored : hint_range(0.0, 1.0) = 0.0;       // 0 céu sem cor, 1 céu curado
uniform float veil_strength : hint_range(0.0, 1.0) = 0.55;     // quanto o véu apaga a cor
uniform float water_level = 0.05;                              // abaixo desta altura conta como água
uniform float water_blend = 0.15;                              // faixa de mistura entre chão e água (metros)
uniform float sea_level = -1.3;                                // superfície do mar (a água não escreve profundidade)
uniform float edge_width = 2.2;                                // largura da borda de pigmento, em metros
uniform float edge_strength : hint_range(0.0, 1.0) = 0.6;
uniform float bleed = 1.6;                                     // irregularidade da borda (metros)
uniform vec4 veil_color : source_color = vec4(0.80, 0.78, 0.80, 1.0);   // papel acinzentado, sem matiz
uniform vec4 edge_color : source_color = vec4(1.0, 0.784, 0.361, 1.0);  // dourado do Tempo (#FFC85C)

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// 1 dentro do raio curado, 0 fora; edge recebe a borda de pigmento do anel (0 enquanto o anel não andou).
float restored_at(vec2 xz, float r, inout float edge) {
	float wobble = (noise(xz * 0.35) - 0.5) * bleed;
	float dist = length(xz - origin.xz) + wobble;
	edge = max(edge, r > 0.001 ? 1.0 - smoothstep(0.0, edge_width, abs(dist - r)) : 0.0);
	return 1.0 - smoothstep(r - edge_width * 0.5, r, dist);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).x;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float restored;
	float edge = 0.0;
	if (d <= 0.0) {
		// sem profundidade: céu acima do horizonte; abaixo dele, o mar (plano transparente que não escreve profundidade)
		vec4 near_v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
		vec3 dir = normalize((INV_VIEW_MATRIX * vec4(near_v.xyz / near_v.w, 1.0)).xyz - cam);
		if (dir.y < -0.0001 && cam.y > sea_level) {
			vec3 hit = cam + dir * ((sea_level - cam.y) / dir.y);
			restored = restored_at(hit.xz, radius_water, edge);
		} else {
			restored = sky_restored;
		}
	} else {
		vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		view.xyz /= view.w;
		vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
		float e_ground = 0.0;
		float e_water = 0.0;
		float g = restored_at(world.xz, radius_ground, e_ground);
		float w = restored_at(world.xz, radius_water, e_water);
		float is_ground = smoothstep(water_level, water_level + water_blend, world.y);
		restored = mix(w, g, is_ground);
		edge = mix(e_water, e_ground, is_ground);
	}
	float veil = veil_strength * (1.0 - restored);
	float pigment = edge * edge_strength;
	ALBEDO = mix(veil_color.rgb, edge_color.rgb, pigment / max(pigment + veil, 0.001));
	ALPHA = clamp(veil + pigment * 0.55, 0.0, 1.0);
}

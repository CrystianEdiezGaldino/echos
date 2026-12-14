shader_type sky;
// Céu em aquarela do arquipélago: gradiente de aguada, sol com halo e o eclipse como lua violeta-índigo sobre o disco.
// Nunca preto puro nem vermelho agressivo (07-Arte, 13-Historia: paz). A lua só aparece sobre o disco do sol.
// Os valores vêm de world/ilhas/ceu_estados.gd, aplicados por world/ilhas/ceu_ciclo.gd.

uniform vec4 ceu_topo : source_color = vec4(0.66, 0.78, 0.89, 1.0);
uniform vec4 ceu_horizonte : source_color = vec4(0.95, 0.90, 0.85, 1.0);
uniform vec4 ceu_chao : source_color = vec4(0.80, 0.78, 0.85, 1.0);
uniform vec4 sol_cor : source_color = vec4(1.0, 0.95, 0.76, 1.0);
uniform vec4 lua_cor : source_color = vec4(0.17, 0.14, 0.34, 1.0);
uniform vec4 coroa_cor : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform vec3 sol_direcao = vec3(0.0, 1.0, 0.0);
uniform float sol_raio : hint_range(0.01, 0.4) = 0.09;      // raio angular do disco, em radianos
uniform float lua_desloc : hint_range(0.0, 3.0) = 2.2;      // centro da lua em raios do sol: >= 2 = fora (sol inteiro), 0 = cobre tudo
uniform float coroa_forca : hint_range(0.0, 1.0) = 0.55;

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D arquipelago : source_color, filter_linear_mipmap, repeat_disable;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float altura = dir.y;

	// Aguada do céu: horizonte claro, topo mais frio, chão do mar em tom de névoa.
	vec3 cor = mix(ceu_horizonte.rgb, ceu_topo.rgb, smoothstep(0.0, 0.55, altura));
	cor = mix(cor, ceu_chao.rgb, (1.0 - smoothstep(-0.25, 0.0, altura)));

	// Projeção cilíndrica. Dissolver a emenda e os polos antes de sobrepor o eclipse.
	float az = atan(dir.x, -dir.z + 0.00001);
	float el = asin(clamp(altura, -1.0, 1.0));
	float u = fract(0.5 + az / TAU);
	vec3 nuvens = texture(panorama, vec2(u, clamp(0.65 - el * 0.42, 0.01, 0.99))).rgb;
	float borda_uv = smoothstep(0.0, 0.065, min(u, 1.0-u));
	float faixa = smoothstep(-0.22, 0.01, altura) * (1.0-smoothstep(0.70, 0.99, altura));
	vec2 uv = vec2(0.5 + az / 1.12, 0.86 - el * 3.35);
	vec3 ilhas = texture(arquipelago, uv).rgb;
	float janela = smoothstep(0.0,0.10,min(uv.x,1.0-uv.x)) * smoothstep(0.0,0.14,uv.y);
	janela *= 1.0 - smoothstep(0.79,0.87,uv.y);
	vec3 pintura = mix(nuvens, ilhas, janela);
	vec3 tinta = mix(vec3(1.0), ceu_horizonte.rgb, 0.48) * (0.48 + 0.52 * ceu_horizonte.g);
	cor = mix(cor, pintura * tinta, faixa * borda_uv * 0.94);

	// Centro da lua: girado do sol por lua_desloc raios, numa tangente qualquer ao disco (distância angular exata).
	vec3 apoio = abs(sol_direcao.y) > 0.99 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	vec3 tangente = normalize(cross(sol_direcao, apoio));
	float giro = lua_desloc * sol_raio;
	vec3 centro_lua = normalize(sol_direcao * cos(giro) + tangente * sin(giro));

	float angulo_sol = acos(clamp(dot(dir, sol_direcao), -1.0, 1.0));
	float angulo_lua = acos(clamp(dot(dir, centro_lua), -1.0, 1.0));
	float borda = 0.0035;
	float disco = 1.0 - smoothstep(sol_raio - borda, sol_raio + borda, angulo_sol);
	float cobertura = 1.0 - smoothstep(sol_raio - borda, sol_raio + borda, angulo_lua);

	// Halo suave em volta do sol, mais fraco quando o eclipse avança.
	float halo = exp(-max(angulo_sol - sol_raio, 0.0) * 14.0);
	cor = mix(cor, coroa_cor.rgb, halo * coroa_forca);

	// Disco: sol onde a lua não cobre; a parte coberta é índigo, nunca preta.
	vec3 disco_cor = mix(sol_cor.rgb, lua_cor.rgb, cobertura);
	cor = mix(cor, disco_cor, disco);

	COLOR = cor;
}

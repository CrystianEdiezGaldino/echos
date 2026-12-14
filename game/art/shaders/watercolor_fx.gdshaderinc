// Pintura de sinais em aquarela: "tinta se abrindo na água, miolo claro e borda escura".
// Depende de watercolor_common.gdshaderinc (incluir antes).

// Zona de perigo: d = distância assinada em metros (negativa dentro), t = 0..1 ao longo do preenchimento,
// p = posição em metros (para hachura). Devolve rgba.
vec4 wc_danger_zone(float d, float t, float progress, vec2 p, vec3 base, vec3 ink,
		float hatch_per_m, float border_m, float pulse, float flip) {
	d += (wc_fbm(p * 2.2) - 0.47) * 0.16;
	float inside = smoothstep(0.03, -0.03, d);
	float edge_near = smoothstep(-0.9, 0.0, d);                       // 1 na beira, 0 no miolo
	float fill = progress >= 0.999 ? 1.0 : 1.0 - smoothstep(progress - 0.05, progress, t);
	vec3 light = mix(base, vec3(1.0, 0.86, 0.78), 0.38);              // miolo claro
	vec3 col = mix(light, base, edge_near);
	float a = inside * mix(0.10 + 0.12 * edge_near, 0.34 + 0.30 * edge_near, fill);
	float h = wc_hatch(vec2(p.x * flip, p.y), hatch_per_m, 0.34, 1.0);
	vec3 hatch_col = mix(base, ink, 0.55);
	col = mix(col, hatch_col, h * inside);
	a = max(a, h * inside * mix(0.50, 0.95, fill));
	float border = inside * smoothstep(-border_m - 0.05, -border_m, d); // limite sólido, pigmento acumulado
	col = mix(col, ink, border);
	a = max(a, border * 0.97);
	a *= (0.95 + 0.1 * wc_noise(p * 14.0)) * (1.0 + pulse * fill);
	col *= 0.94 + 0.12 * wc_noise(p * 31.0 + vec2(5.0));
	return vec4(col, clamp(a, 0.0, 1.0));
}

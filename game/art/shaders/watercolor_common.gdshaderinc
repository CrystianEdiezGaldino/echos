// Funções comuns da aquarela (ruído de papel, voronoi, hachura, cores em sRGB).
// Incluir DEPOIS de shader_type/render_mode:  #include "res://art/shaders/watercolor_common.gdshaderinc"

float wc_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float wc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = wc_hash(i);
	float b = wc_hash(i + vec2(1.0, 0.0));
	float c = wc_hash(i + vec2(0.0, 1.0));
	float d = wc_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Manchas largas de aguada: 4 oitavas, média perto de 0,47.
float wc_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * wc_noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v / 0.9375;
}

// x = distância ao ponto mais próximo, y = distância ao segundo, z = id (0..1) da célula mais próxima.
vec3 wc_voronoi(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 cell = i + g;
			vec2 o = vec2(wc_hash(cell), wc_hash(cell + vec2(19.7, 7.3)));
			float d = length(g + o - f);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = wc_hash(cell + vec2(3.1, 11.9));
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec3(f1, f2, id);
}

vec3 wc_srgb(vec3 c) {
	return pow(c, vec3(2.2));
}

float wc_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Hachura diagonal em metros: 1 na linha (largura = 'width' da distância entre linhas), 0 entre linhas,
// bordas ligeiramente irregulares.
float wc_hatch(vec2 p, float lines_per_m, float width, float wobble_seed) {
	float wob = (wc_noise(p * 2.3 + vec2(wobble_seed)) - 0.5) * 0.12;
	float t = fract((p.x + p.y) * lines_per_m * 0.7071 + wob);
	float w = width * (0.75 + 0.5 * wc_noise(p * 1.7 + vec2(wobble_seed + 5.0)));
	return 1.0 - smoothstep(w * 0.6, w, abs(t - 0.5) * 2.0);
}

// Pigmento acumulado: escurece e satura a cor (cor^1,35) conforme 'amount'.
vec3 wc_pigment(vec3 c, float amount) {
	vec3 dark = pow(max(c, vec3(0.0)), vec3(1.35)) * vec3(0.94, 0.9, 1.0);
	return mix(c, dark, clamp(amount, 0.0, 1.0));
}

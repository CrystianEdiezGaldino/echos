// Chão em aquarela: mistura dois pares de texturas da forja (albedo_height / normal_rough)
// com o uvScale do manifesto (materials.json). UV em metros do mundo (XZ), então a escala é 1/uvScale m por repetição.
// Normal fraca, rugosidade perto de 0,9, sem especular. Serve a malhas horizontais (piso, cais, encosta suave).
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, cull_back;
#include "res://art/shaders/watercolor_common.gdshaderinc"

uniform sampler2D albedo_height_a : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_rough_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float uv_scale_a = 0.2;
uniform sampler2D albedo_height_b : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_rough_b : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float uv_scale_b = 0.2;
uniform float mix_amount : hint_range(0.0, 1.0) = 0.0;     // 0 = só A, 1 = só B; manchas de aguada no meio
uniform float mix_noise_scale = 0.18;                      // manchas por metro
uniform float normal_strength : hint_range(0.0, 1.0) = 0.3;
uniform float roughness_target : hint_range(0.0, 1.0) = 0.9;
uniform float saturation : hint_range(0.0, 1.5) = 0.85;
uniform float blotch_amount : hint_range(0.0, 0.5) = 0.10; // variação larga de tom, como aguada
uniform float contrast_flatten : hint_range(0.0, 1.0) = 0.25; // reduz contraste no piso jogável

uniform bool cais = false;
varying vec2 world_xz;

float traco(float d, float largura) {
	float aa = max(fwidth(d),0.003);
	return 1.0 - smoothstep(largura-aa, largura+aa,abs(d));
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

uniform bool enseada = false;
float trilha(vec2 p, vec2 a, vec2 b) {
	vec2 v = b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}
void fragment() {
	vec2 uv_a = world_xz * uv_scale_a;
	vec2 uv_b = world_xz * uv_scale_b;
	float t = wc_fbm(world_xz * mix_noise_scale);
	float mask = smoothstep(1.0 - mix_amount - 0.08, 1.0 - mix_amount + 0.08, t);
	if (enseada) {
		vec2 p = world_xz-vec2(80.0,0.0);
		float d = abs(p.x + sin(p.y*0.37)*1.1);
		d = min(d,trilha(p,vec2(0.,12.),vec2(-20.,8.)));
		d = min(d,trilha(p,vec2(-20.,8.),vec2(-14.,-12.)));
		d = min(d,trilha(p,vec2(-14.,-12.),vec2(0.,-14.)));
		d = min(d,trilha(p,vec2(0.,-14.),vec2(16.,-11.)));
		d = min(d,trilha(p,vec2(16.,-11.),vec2(19.,-3.)));
		d = min(d,trilha(p,vec2(19.,-3.),vec2(0.,9.)));
		float borde = min(24.-abs(p.x),18.-abs(p.y));
		float shore = 1.-smoothstep(0.2,2.8,borde+t*1.8);
		float path = 1.-smoothstep(0.45,1.65,d+(t-.5)*1.7);
		mask = max(max(shore,path),mask*.48);
	}
	vec3 col = mix(texture(albedo_height_a, uv_a).rgb, texture(albedo_height_b, uv_b).rgb, mask);
	vec4 nr = mix(texture(normal_rough_a, uv_a), texture(normal_rough_b, uv_b), mask);
	float lum = wc_luma(col);
	col = mix(vec3(lum), col, saturation);
	col = mix(col, vec3(0.5) * wc_srgb(vec3(0.957, 0.925, 0.863)) * 2.0, contrast_flatten * 0.15);
	float blotch = wc_fbm(world_xz * 0.35 + vec2(41.0, 7.0));
	col *= 1.0 + (blotch - 0.47) * blotch_amount * 2.0;
	if (cais) {
		vec2 p = world_xz;
		float r = length(p);
		float margem = min(12.0-abs(p.x),8.0-abs(p.y));
		float aro = max(traco(r-2.38,0.18),traco(margem-0.52,0.22));
		float fio = max(traco(r-2.38,0.023),traco(margem-0.52,0.028));
		float raio = atan(p.y,p.x+0.0001);
		float rosa = traco(sin(raio*4.0)*r,0.027)*(1.0-smoothstep(1.65,2.15,r));
		float banda = 1.0-smoothstep(0.18,0.23,abs(r-2.38));
		float dentes = banda*traco(sin(raio*24.0),0.12);
		col = mix(col,vec3(0.33,0.31,0.27),0.22);
		col *= mix(0.67,1.0,smoothstep(0.0,1.8,margem));
		col = mix(col,col*vec3(0.26,0.47,0.58),aro*0.94);
		col = mix(col,vec3(0.79,0.51,0.19),max(max(fio,dentes),rosa*0.58)*0.78);
	}
	ALBEDO = col;
	ROUGHNESS = mix(nr.a, roughness_target, 0.75);
	NORMAL_MAP = nr.rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}

shader_type spatial;
render_mode cull_disabled;
uniform vec4 pigmento : source_color = vec4(0.38,0.56,0.32,1.0);
uniform float intensidade = 1.0;
uniform float amplitude = 0.12;
uniform vec2 altura = vec2(0.,1.);
varying float topo;
varying vec3 ponto;

void vertex(){
	ponto = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	topo = smoothstep(altura.x, altura.y, VERTEX.y);
	float fase = dot(ponto.xz, vec2(0.31,0.13));
	float rajada = sin(TIME*1.15-fase)*0.72 + sin(TIME*2.43-fase*1.9)*0.28;
	float flexao = amplitude * intensidade * (0.12 + topo*0.88);
	vec3 deslocamento = vec3(1.0,-0.08,0.36) * (0.24+rajada)*flexao;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * deslocamento;
}
void fragment(){
	float folha = sin(ponto.x*6.3+ponto.y*3.2)*sin(ponto.z*5.8-ponto.y*5.1);
	vec3 cor = pigmento.rgb * mix(vec3(0.55,0.8,0.92),vec3(1.34,1.22,0.96),topo);
	ALBEDO = cor*(1.0 + folha*0.095);
	ROUGHNESS = 0.99;
	SPECULAR = 0.07;
}

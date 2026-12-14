shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://art/shaders/watercolor_common.gdshaderinc"
uniform vec4 rasa:source_color;
uniform float densidade=.55;
uniform float relogio=0.;
uniform float pulso=0.;
uniform vec2 placa;
uniform float meia;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 d=abs(p-placa)-vec2(meia);
	float margem=length(max(d,vec2(0.)));
	float lavada=wc_noise(p*.61+vec2(relogio*.08,.0));
	float reflexo=wc_noise(p*vec2(.88,4.1)+vec2(lavada,relogio*.29));
	float tinta=smoothstep(.72,.91,reflexo)*(1.-smoothstep(.14,.53,length(fwidth(p))));
	float franja=1.-smoothstep(.035,.22+lavada*.24,margem);
	float corrente=sin(p.y*3.2+lavada*4.-relogio*2.)*.5+.5;
	vec3 base=rasa.rgb*mix(.76,1.12,lavada);
	ALBEDO=mix(base,vec3(.77,.93,.87),.36*tinta+.55*franja+.1*corrente*pulso);
	ALPHA=densidade+.11*franja+.06*tinta;
}

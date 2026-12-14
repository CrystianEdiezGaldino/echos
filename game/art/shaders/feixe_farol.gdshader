shader_type spatial;
render_mode blend_add,unshaded,depth_draw_never,cull_back,shadows_disabled;
varying float alcance;
void vertex(){
	alcance=clamp(VERTEX.y/27.0+0.5,0.0,1.0);
}
void fragment(){
	float centro=pow(abs(dot(normalize(NORMAL),normalize(VIEW))),1.7);
	ALBEDO=vec3(1.0,0.78,0.36);
	ALPHA=0.38*centro*(1.0-smoothstep(0.04,1.0,alcance));
}

// The plane spans the existing swept collision capsule, plus an AA margin.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float radius = 1.05;
uniform float path_length = 3.;
uniform int stage = 0;
void fragment(){
	vec2 p = (UV-.5)*vec2(2.*radius+.12,path_length+2.*radius+.12);
	vec2 q = vec2(p.x,max(0.,abs(p.y)-path_length*.5));
	float d = length(q)-radius;
	float aa = clamp(fwidth(d),.008,.065);
	float edge = 1.-smoothstep(.018,.018+aa,abs(d));
	if (stage==0) {
		edge *= smoothstep(.28,.4,fract((p.y+p.x)*1.83));
	}
	ALBEDO = stage==2 ? vec3(1.,.125,.045) : vec3(1.,.59,.15);
	ALPHA = max(edge*(stage==0 ? .64 : .96),(stage==2 ? .19 : .08)*(1.-smoothstep(-aa,aa,d)));
}

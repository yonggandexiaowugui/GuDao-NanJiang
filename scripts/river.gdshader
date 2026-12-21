shader_type spatial;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex() {
	p = (mat3(MODEL_MATRIX) * VERTEX).xz;
}
void fragment() {
	vec2 flow = vec2(TIME*.028,TIME*.009);
	float swell = texture(grain,p*.08-flow).r;
	vec2 q = p*vec2(.094,.31)+swell*.09;
	float v = texture(grain,q-flow).r;
	float w = texture(grain,q*1.37+flow.yx).r;
	float bank = smoothstep(3.1,4.,abs(p.y)+.27*w);
	float edge = 1.-smoothstep(.005,.053,abs(v-w));
	float glint = smoothstep(.67,.83,v)*smoothstep(.38,.58,w);
	float reflection = smoothstep(.22,.79,swell+.27*w-.11);
	vec3 water = mix(vec3(.024,.126,.213),vec3(.085,.498,.54),reflection);
	water = mix(water,vec3(.19,.38,.48),bank);
	water += vec3(.3,.64,.74)*(edge*.17+bank*edge*.49+glint*.95);
	ALBEDO = water;
	ALPHA = .74+.18*glint;
}

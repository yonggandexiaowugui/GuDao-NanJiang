shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = UV-vec2(.5,.71);
	float y = clamp(-p.y*1.55,0.,1.);
	p.x += (.058*sin(TIME*9.+p.y*9.)+.033*cos(TIME*13.-p.y*21.))*y;
	float r = length(p*vec2(2.85+y*4.1,1.46));
	float flicker = .04*sin(TIME*17.+p.x*8.)+.045*cos(TIME*23.);
	float flame = 1.-smoothstep(.33,.43,r+flicker+.07*sin(p.y*17.+TIME*7.));
	ALBEDO = mix(vec3(1.,.29,.04),vec3(1.,.94,.53),1.-smoothstep(.04,.36,r+flicker));
	ALPHA = flame+.43*pow(max(0.,1.-length(p)*1.9),2.);
}

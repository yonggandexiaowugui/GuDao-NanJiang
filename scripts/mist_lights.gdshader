shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec3 glow : source_color = vec3(.6,.9,1.);
uniform float drift = .5;
varying float twinkle;
void vertex() {
	vec4 center = MODEL_MATRIX[3];
	float phase = center.x*15.9+center.z*4.58;
	twinkle = .24+.76*pow(.5+.5*sin(TIME*1.26+phase),2.);
	center.x += drift*sin(TIME*.54+phase);
	center.y += drift*.83*cos(TIME*.75+phase);
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],center);
}
void fragment(){
	float r = length(UV-.5)*2.;
	ALBEDO = glow;
	ALPHA = twinkle*(.83*(1.-smoothstep(.0,.096,r))+.31*pow(max(1.-r,0.),3.));
}

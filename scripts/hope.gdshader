shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void vertex() {
	// Keep the glow circular even when the camera looks down at the flowers.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	float r = length(UV-.5)*2.;
	ALBEDO = vec3(.94,.98,1.);
	ALPHA = (1.-smoothstep(.07,.19,r)) + .56*pow(max(1.-r,0.),3.);
}

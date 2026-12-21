shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float wave = sin(TIME*1.25 + MODEL_MATRIX[3].z*1.2 + MODEL_MATRIX[3].x*.74);
	VERTEX.x += wave * VERTEX.y * VERTEX.y * .09;
	float patch_tone = sin(MODEL_MATRIX[3].x*1.2+MODEL_MATRIX[3].z*.69);
	float h = smoothstep(.01,.63,VERTEX.y);
	COLOR.rgb *= mix(vec3(.31,.51,.58),vec3(.98,.94,1.),h);
	COLOR.rgb *= .88 + wave*.086 + patch_tone*.12;
}
void fragment() {
	ALBEDO = COLOR.rgb;
}

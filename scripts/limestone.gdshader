shader_type spatial;
render_mode unshaded;
void vertex() {
	// Imported vertex colors store the reflected light in linear space.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = pow(max(COLOR.rgb,vec3(0.)),vec3(.52));
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
}

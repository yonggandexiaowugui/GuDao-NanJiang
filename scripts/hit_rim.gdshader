// CC0 adaptation of Gh0st2779's 3d Flash hit.
// https://godotshaders.com/shader/3d-flash-hit/
// Only the struck surface gets the overlay. Keep its centre readable.
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never;
uniform vec3 custom_color : source_color = vec3(1.);
uniform float flash : hint_range(0., 1.) = 0.;

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0., 1.);
	ALBEDO = custom_color;
	ALPHA = flash * (.15 + .71 * edge * edge);
}

// Use the existing unposed Academy mesh and its atlas for the thrown coat.
// Keep its sleeves and upper cloth. Fade out skin, hair and boots.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
uniform float phase = 0.;
varying vec3 rest;
void vertex() {
	rest = VERTEX;
	float loose = 1.-smoothstep(.44,1.46,rest.y);
	float width = 1.52 + .42*loose;
	float fold = .049*sin(rest.x*39.+rest.y*3.+phase*6.);
	VERTEX.x = rest.x*width + loose*.058*sin(phase*9.+rest.y*5.);
	VERTEX.z = rest.z*(2.45+loose)+loose*fold;
	VERTEX.y += (loose*.07+.04)*sin(phase*7.+rest.x*6.)+.12;
}
void fragment() {
	vec3 texel = texture(cloth,UV).rgb;
	if (rest.y<.38 || rest.y>1.53 || texel.r>texel.b*1.24 || (rest.y>1.31 && texel.b<.023)) discard;
	ALBEDO = texel*vec3(1.28,1.72,1.92);
	ROUGHNESS = .86;
}

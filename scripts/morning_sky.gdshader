// Adapted from Cartoon sky shader, CC0, published on Godot Shaders.
// https://godotshaders.com/shader/cartoon-sky-shader/
// Sample the terrain grain instead of running a noise loop or rebuilding radiance every frame.
shader_type sky;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color = vec3(1.0,.795,.538);
uniform vec3 zenith : source_color = vec3(.265,.526,.655);

void sky() {
	float h = max(EYEDIR.y, 0.);
	vec3 air = mix(horizon, zenith, smoothstep(.015,.51,h));
	vec2 ray = EYEDIR.xz / (.3+h);
	float vapour = texture(grain, ray*vec2(.106,.31)).r;
	vapour += texture(grain, ray*vec2(.23,.68)).r*.24;
	float veil = smoothstep(.47,.83,vapour)*smoothstep(.07,.27,h);
	air = mix(air,vec3(.93,.76,.55),veil*.63);
	float d = distance(EYEDIR,normalize(vec3(-.46,.172,-1.)));
	float disc = 1. - smoothstep(.032,.038,d);
	COLOR = mix(air+vec3(.39,.22,.08)*exp(-7.*d),vec3(1.,.93,.77),disc);
}

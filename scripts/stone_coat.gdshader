shader_type spatial;
uniform sampler2D coat : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 jade : source_color;
uniform float dead = 0.0;
uniform float focus = 0.0;

void fragment() {
	vec3 hair = texture(coat,UV).rgb;
	float shade = dot(hair,vec3(.38,.47,.15));
	vec3 ash = tint * (.09+1.37*sqrt(max(.001,shade)));
	vec2 local = vec2(abs(UV2.x-.5)-.124,(1.-UV2.y)-.587);
	local.y -= .25*local.x;
	float rim = length(local/vec2(.057,.044));
	float iris = 1.-smoothstep(.78,1.,rim);
	ash *= .26+.74*smoothstep(.96,1.45,rim);
	float catchlight = 1.-smoothstep(.006,.015,length(local-vec2(-.016,.015)));
	float pupil = smoothstep(.007,.016,length(local*vec2(1.5,.69)));
	ALBEDO = mix(mix(ash, jade*pupil,iris),vec3(.19,.18,.175)*(.52+shade),dead);
	EMISSION = (1.-dead)*(1.+.65*focus)*iris*(jade*(.36+.72*(1.-rim))*pupil+vec3(catchlight));
	ROUGHNESS = mix(.91,.2,iris);
}

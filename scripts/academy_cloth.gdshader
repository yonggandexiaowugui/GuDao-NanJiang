shader_type spatial;

uniform sampler2D cloth : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color = vec4(1.);
uniform float strength = 0.;
uniform bool crowd = false;
uniform bool freckled = false;
varying vec4 tint;
// UV2 stores the undistorted face in model space. The eyelids and lips
// therefore stay registered while the head turns or the jaw moves.
uniform vec4 features = vec4(1.74,1.675,.036,0.);
uniform float speech = 0.;
uniform vec3 lid_color : source_color = vec3(.95,.76,.64);

void vertex() {
	tint = crowd ? COLOR : dye;
}
void fragment() {
	vec3 base = texture(cloth,UV).rgb;
	float blue = smoothstep(.025,.19,(base.b-base.r)/max(.07,base.b));
	float luma = dot(base,vec3(.23,.65,.12));
	vec3 color = mix(base,tint.rgb*luma*3.3,blue*(crowd ? .93 : strength));
	vec2 local = vec2((UV2.x-.5)/2.25, UV2.y*.5+1.5);
	if (!crowd && local.y>1.63 && local.y<1.79 && abs(local.x)<.066) {
		vec2 p = vec2(abs(local.x)-features.z,local.y-features.x);
		p.y -= .13*p.x;
		float lid = 1.-smoothstep(.69,1.11,length(p/vec2(.0195,.012)));
		float arc = p.y+.003-.002*pow(abs(p.x)*54.,2.);
		float ink = 1.-smoothstep(.0005,.00157,abs(arc));
		color = mix(color,mix(lid_color*(.9+.06*clamp(p.y*94.,-1.,1.)),vec3(.19,.122,.105),ink),features.w*lid);
		float glint = (1.-smoothstep(.0003,.0016,length(p-vec2(-.001,.002))))*(1.-features.w);
		color += vec3(.7,.77,.8)*glint;
		vec2 lip = vec2(local.x-.001,local.y-features.y+.00045);
		float gap = length(lip / vec2(.018,.00045+.0031*speech));
		vec3 mouth = mix(vec3(.33,.134,.124),vec3(.106,.055,.052),smoothstep(-.003,.0,lip.y));
		color = mix(color,mouth,smoothstep(.05,.81,speech)*(1.-smoothstep(.69,1.1,gap)));
	}
	if (freckled && local.y>1.686 && local.y<1.724 && abs(local.x)>.017 && abs(local.x)<.056) {
		vec2 q = local*281.;
		float noise = fract(sin(dot(floor(q),vec2(36.8,93.1)))*4375.3);
		color *= 1.-.32*step(.77,noise)*(1.-smoothstep(.05,.23,length(fract(q)-.5)));
	}
	ALBEDO = color;
	ROUGHNESS = .89;
}

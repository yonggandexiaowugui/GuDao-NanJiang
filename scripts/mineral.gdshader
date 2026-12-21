shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 stone : source_color = vec3(.45);
uniform int kind = 0;
uniform bool batch = false;
uniform vec2 extent = vec2(7.);
varying vec3 world_pos;
varying vec3 model_pos;
varying vec3 paint;
void vertex(){
	world_pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	model_pos = VERTEX;
	paint = batch ? COLOR.rgb : stone;
}
void fragment(){
	vec2 p = world_pos.xz+vec2(.53,1.4)*world_pos.y;
	float cloud = texture(grain,p*.076).r;
	float mid = texture(grain,p*.28).r;
	float fine = texture(grain,p*1.68).r;
	float veins = texture(grain,p*.131+cloud*.075).r;
	float cut = 1.-smoothstep(.002,.023+min(.12,fwidth(veins)*.4),abs(veins-.44));
	float grit = clamp(.67*cloud+.24*mid+.09*fine,0.,1.);
	vec3 base = paint*(.67+.69*grit+.13*(fine-.5));
	float gloss = .86;
	if (kind==0){
		// Moist limestone and iron deposits. Each layer follows the strata.
		float h = world_pos.y+.42*cloud+.11*mid;
		float stripe = texture(grain,vec2(p.x+p.y*.3,h*7.)*.1).r;
		base *= .55+.69*stripe+.14*mid;
		base += paint*.23*smoothstep(.67,.78,stripe);
		base *= 1.-.22*cut;
		base *= mix(.55,1.,smoothstep(-.12,1.08,world_pos.y));
		gloss = .82-.48*smoothstep(.55,.71,grit);
	} else if (kind==5) {
		// Use the terrain noise at plank scale, with a bevel along box edges.
		vec2 board = vec2(world_pos.x*.065+world_pos.y*.074,world_pos.z*1.48+world_pos.y*.83);
		float fibre = texture(grain,board+.087*mid).r;
		vec3 q = abs(model_pos);
		float bevel = max(min(q.x,q.y),max(min(q.y,q.z),min(q.x,q.z)));
		base *= .54+.68*fibre+.13*mid;
		base *= 1. - .34*smoothstep(.479,.50,bevel);
		gloss = .68;
	} else if (kind==4) {
		vec2 track = abs(world_pos.xz);
		float distance_to_track = min(abs(track.x-8.),min(abs(track.y-22.),abs(track.y-54.))+max(track.x-8.,0.));
		float trail = (1.-smoothstep(.36,1.48,distance_to_track+1.75*(grit-.47)))*smoothstep(20.,22.,track.y)*(1.-smoothstep(54.,56.,track.y));
		float moss = smoothstep(.26,.7,grit);
		base = mix(base,vec3(.16,.32,.21),(.32+.66*moss)*(1.-trail));
		base *= .52+.68*mid+.21*trail;
		float damp = smoothstep(.41,.67,grit)*trail;
		base *= mix(vec3(1.),vec3(.56,.66,.73),damp);
		gloss = mix(.83,.28,damp);
	} else if (kind==3) {
		// Scuffed slate, darker crevices and a thin worn lip on each slab.
		vec2 border = vec2(.5)-abs(model_pos.xz);
		float edge = min(border.x,border.y)+.009*(mid-.5);
		base *= .56+.44*smoothstep(.0,.012,edge);
		base += .044*(1.-smoothstep(.0,.003,abs(edge-.012)));
		base *= 1.-.07*cut;
		float leaf = texture(grain,p*.055+vec2(.03*sin(TIME*.31),.0)).r;
		float sun = smoothstep(.35,.62,leaf+.22*(mid-.5));
		base *= mix(vec3(.51,.61,.69),vec3(1.19,1.04,.85),sun);
		gloss = mix(.82,.51,sun*grit);
	} else {
		vec2 q = abs(model_pos.xz)*2.;
		float margin = min((1.-q.x)*extent.x,(1.-q.y)*extent.y);
		float ao = smoothstep(-.4,2.35,margin+.95*(grit-.56));
		base *= mix(.4,1.,ao)*(.94+.14*mid);
		vec3 metal = kind==1 ? vec3(.55,.12,.074) : vec3(.78,.46,.12);
		float seam = smoothstep(.48,.76,cloud)*(1.-smoothstep(.005,.047,abs(veins-.526)));
		base *= 1.-.19*cut;
		base += metal*seam*(1.-ao*.88);
		float wet = smoothstep(.56,.68,grit);
		base = mix(base,base*vec3(.52,.67,.85),wet*.54);
		gloss = mix(.93,.39,wet);
	}
	ALBEDO = base;
	ROUGHNESS = gloss;
}

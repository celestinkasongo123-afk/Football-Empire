shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock = 0.;
uniform float power = 1.;
uniform float wind = 0.;	// metres a second. Below three they are only waved
varying flat float design;
varying float fold;
void vertex() {
	float phase = INSTANCE_CUSTOM.x*6.283;
	design = INSTANCE_CUSTOM.y;
	float run = UV.x;
	float swing = sin(clock*2.3+phase)*.38;
	float gale = smoothstep(2.5,10.,wind);
	fold = sin(run*(7.+5.*gale)-clock*(6.5+15.*gale)+phase);
	VERTEX.z += run*fold*(.16+.05*gale)+run*swing*(1.-.6*gale);
	VERTEX.y += run*(sin(clock*3.1+phase)*.10-.12*(1.-gale))+abs(sin(clock*1.1+phase))*.35;
}
void fragment() {
	vec3 tone = COLOR.rgb;
	if (design > .75) tone = mix(tone,vec3(.9),step(.5,UV.y));
	else if (design > .25) tone = mix(tone,vec3(.92),step(abs(UV.x-.5),.13)+step(abs(UV.y-.5),.13)*(1.-step(abs(UV.x-.5),.13)));
	ALBEDO = tone*(.8+.24*fold)*power;
}

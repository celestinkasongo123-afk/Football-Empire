shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock = 0.;
uniform float power = 1.;
varying flat float design;
varying float fold;
void vertex() {
	float phase = INSTANCE_CUSTOM.x*6.283;
	design = INSTANCE_CUSTOM.y;
	float run = UV.x;
	float swing = sin(clock*2.3+phase)*.38;
	fold = sin(run*7.-clock*6.5+phase);
	VERTEX.z += run*fold*.16+run*swing;
	VERTEX.y += run*(sin(clock*3.1+phase)*.10-.12)+abs(sin(clock*1.1+phase))*.35;
}
void fragment() {
	vec3 tone = COLOR.rgb;
	if (design > .75) tone = mix(tone,vec3(.9),step(.5,UV.y));
	else if (design > .25) tone = mix(tone,vec3(.92),step(abs(UV.x-.5),.13)+step(abs(UV.y-.5),.13)*(1.-step(abs(UV.x-.5),.13)));
	ALBEDO = tone*(.8+.24*fold)*power;
}

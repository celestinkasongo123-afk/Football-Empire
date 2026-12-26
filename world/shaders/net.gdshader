shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float fade = 1.;	// thinner when a camera looks through it
uniform vec3 hit = vec3(0.,-9.,0.);	// where the ball met it, how far it is pushed, seconds since
uniform vec3 pull = vec3(0.);
uniform float age = 99.;
void vertex() {
	// COLOR.r is how loose the cloth hangs: nothing moves at the frame.
	if (age < 6.) {
		vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		float d = distance(world,hit);
		vec3 push = pull*(exp(-d*d/.22)*.55+exp(-d*d/1.7)*.62);
		vec3 way = normalize(pull+vec3(1e-4));
		push += way*sin(d*5.5-age*17.)*exp(-d*.45-age*2.2)*.10*smoothstep(0.,.08,age);
		VERTEX += (inverse(MODEL_MATRIX)*vec4(push,0.)).xyz*COLOR.r;
	}
}
void fragment() {
	vec2 at = UV/.12;
	vec2 px = max(fwidth(at),vec2(1e-4));
	vec2 gap = abs(fract(at)-.5);
	float w = .034;
	vec2 cord = clamp((gap-(.5-w)+px*.5)/px,vec2(0.),min(vec2(1.),2.*w/px));
	ALBEDO = vec3(.80,.86,.92);
	ALPHA = clamp(max(cord.x,cord.y)+.35*min(cord.x,cord.y),0.,1.)*.82*fade;
}

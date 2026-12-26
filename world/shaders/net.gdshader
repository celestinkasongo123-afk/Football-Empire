shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float fade = 1.;	// thinner when a camera looks through it
void fragment() {
	vec2 at = UV/.12;
	vec2 px = max(fwidth(at),vec2(1e-4));
	vec2 gap = abs(fract(at)-.5);
	float w = .034;
	vec2 cord = clamp((gap-(.5-w)+px*.5)/px,vec2(0.),min(vec2(1.),2.*w/px));
	ALBEDO = vec3(.80,.86,.92);
	ALPHA = clamp(max(cord.x,cord.y)+.35*min(cord.x,cord.y),0.,1.)*.82*fade;
}

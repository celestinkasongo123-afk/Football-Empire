shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// INSTANCE_CUSTOM: opacity, then 1 for a directional floodlight shadow.
varying flat vec2 spec;
void vertex() { spec = INSTANCE_CUSTOM.xy; }
void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float soft = smoothstep(1.,.05,r);
	if (spec.y > .5) soft *= smoothstep(1.1,-.6,p.y);
	ALBEDO = vec3(.004,.012,.006);
	ALPHA = soft*soft*spec.x;
}

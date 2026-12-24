shader_type spatial;
// Covers the picture of the measuring camera with how far each point is out of
// focus: red behind the subject, green in front of it.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float focus = 10.;
uniform float room = 1.2;	// metres that stay sharp on both sides
uniform float softness = 1.;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2., 1., 1.);
}

void fragment() {
	vec4 point = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(depth, SCREEN_UV).x) * 2. - 1., 1.);
	float z = -point.z / point.w;
	float far = clamp((1. - (focus + room) / max(z, .01)) * softness, 0., 1.);
	float near = clamp(((focus - room) / max(z, .01) - 1.) * softness, 0., 1.);
	// The picture is written as sRGB, so this arrives as a plain value.
	ALBEDO = vec3(pow(far, 2.2), pow(near, 2.2), 0.);
}

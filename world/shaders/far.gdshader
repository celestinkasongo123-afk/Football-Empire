shader_type spatial;
render_mode cull_disabled, fog_disabled, ambient_light_disabled, specular_disabled;
// A panorama around the actors. Its lower half is laid on the ground as it was seen by
// the camera that took it, so that the ground stays in place when our camera moves.
uniform sampler2D far : source_color, filter_linear;
uniform float eye = 1.6;	// height of that camera
uniform float turn = 0.;
uniform float power = 1.;
uniform float shade = .5;	// how dark a shadow is
uniform vec3 mood : source_color = vec3(1.);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec3 d = normalize(at - vec3(0., eye, 0.));
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + .5 + turn, acos(clamp(d.y, -1., 1.)) / PI);
	// The picture holds the part between a fifth and three quarters of the height.
	uv.y = clamp((uv.y - .20) / .58, .002, .998);
	vec3 seen = textureLod(far, vec2(fract(uv.x), uv.y), 0.).rgb * power * mood;
	// Shadows of the actors darken the ground around them.
	float ground = 1. - smoothstep(.02, .25, at.y);
	float share = shade * ground;
	EMISSION = seen * (1. - share);
	ALBEDO = seen * share;
}

void light() {
	DIFFUSE_LIGHT += vec3(ATTENUATION);
}

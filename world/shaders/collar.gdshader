shader_type spatial;
render_mode cull_disabled;
// Fold-down collar. COLOR.r runs from the fold to the free edge, g is 0 at the opening.
uniform sampler2D cloth : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 base : source_color = vec3(1.);
uniform vec3 line : source_color = vec3(0.);
uniform int lines = 2;
varying vec3 state;

void vertex() {
	state = COLOR.rgb;
}

void fragment() {
	float d = max(fwidth(state.r), .0001);
	float trim = 0.;
	for (int k = 0; k < lines; k++) trim = max(trim, clamp(.5 - (abs(state.r - (.90 - float(k) * .17)) - .035) / d, 0., 1.));
	float rib = texture(cloth, UV * vec2(9., 2.)).b;
	ALBEDO = mix(base, line, trim) * mix(.86, 1.04, rib) * .74 * (FRONT_FACING ? 1. : .55);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = .9;
	SPECULAR = .18;
}

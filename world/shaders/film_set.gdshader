shader_type spatial;
// Walls and furniture of a film set. Their light was worked out before and lies in a
// picture of its own. COLOR: rgb tint, a which club colour (40 and 80) and how much it glows.
render_mode specular_schlick_ggx;
uniform sampler2D tile : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D light : filter_linear;
uniform vec3 one : source_color = vec3(.2);
uniform vec3 two : source_color = vec3(.8);
uniform float power = 1.;	// of all lamps together
uniform vec3 mood : source_color = vec3(1.);
uniform float rough = .62;
uniform float baked = 1.;	// 0 for loose things, which the lamps of the moment light
varying flat float code;

void vertex() {
	code = floor(COLOR.a * 255. + .5);
}

void fragment() {
	float club = floor(code / 40. + .001);
	vec3 tone = club > 1.5 ? two : club > .5 ? one : pow(COLOR.rgb, vec3(2.2));
	vec3 base = texture(tile, UV).rgb * tone;
	vec3 lit = texture(light, UV2).rgb;
	lit *= lit * 6.;
	ALBEDO = base * mix(1., .10, baked);
	ROUGHNESS = rough;
	SPECULAR = .35;
	// A little light reaches every corner, as it does for the eye.
	// Bright spots under a lamp keep their colour instead of burning out.
	vec3 shine = (lit + .035) * power;
	shine /= 1. + .22 * max(shine.r, max(shine.g, shine.b));
	EMISSION = base * (shine * 1.08 * mood + mod(code, 40.) * .25) * baked;
}

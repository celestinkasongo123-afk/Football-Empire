// Shared skin response: light wraps softly and bleeds red at the terminator.
uniform sampler2D skin_grain : repeat_enable, filter_linear_mipmap;
uniform vec4 condition = vec4(0.);
uniform float field_bounce = 0.;
uniform float sweat : hint_range(0., 1.) = .35;
varying float oil;
varying float glass;

vec3 bent(vec3 n, vec3 t, vec3 b, vec2 slope) {
	return normalize(n * sqrt(max(.05, 1. - dot(slope, slope))) + t * slope.x + b * slope.y);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float hard = clamp(nl, 0., 1.);
	float wrap = clamp((nl + .30) / 1.30, 0., 1.);
	wrap *= wrap;
	vec3 soft = mix(vec3(wrap), vec3(hard), vec3(.45, .82, .92));
	// Diffuse return from the pitch and terraces, strongest on the side
	// facing away from the key. Scale with lamp energy through the walkout.
	float bounce = field_bounce * (1. - .80 * hard) * (.55 + .45 * clamp(dot(NORMAL, VIEW), 0., 1.));
	DIFFUSE_LIGHT += (soft * ATTENUATION + vec3(1.,.99,.93) * bounce) * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0., 1.);
	float fresnel = .035 + .5 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.);
	// Diffuse skin sheen and a smaller highlight on moist skin or the cornea.
	float wide = pow(nh, 15.) * .42 * (1. - glass);
	float wet = mix(.25, 1., sweat);
	float tight = mix(pow(nh, 96.) * 2.8 * wet, pow(nh, 310.) * 7., glass);
	float side = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float rim = side * side * side * .042 * (1. - glass);
	SPECULAR_LIGHT += ((wide + tight) * fresnel * oil + rim * min(1., oil)) * hard * ATTENUATION * LIGHT_COLOR;
}

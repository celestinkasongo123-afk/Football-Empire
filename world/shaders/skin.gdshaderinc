// Shared skin response: light wraps softly and bleeds red at the terminator.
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
	DIFFUSE_LIGHT += soft * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0., 1.);
	float fresnel = .035 + .5 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.);
	float wide = pow(nh, 14.) * .55 * (1. - glass);
	float tight = mix(pow(nh, 70.) * 2.6 * sweat, pow(nh, 420.) * 9., glass);
	SPECULAR_LIGHT += (wide + tight) * fresnel * oil * hard * ATTENUATION * LIGHT_COLOR;
}

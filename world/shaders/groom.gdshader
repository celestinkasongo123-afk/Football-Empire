shader_type spatial;
render_mode cull_disabled;
#include "groom.gdshaderinc"
// For matches and for ropes: edges are cut, not blended.
varying float shift;
varying vec3 run;	// direction of the hair as the camera sees it

void vertex() {
	vec3 point = VERTEX;
	vec3 n = NORMAL;
	vec3 way;
	vec2 at;
	vec4 kept;
	grow(length((MODELVIEW_MATRIX * vec4(0., .05, 0., 1.)).xyz), point, n, way, at, kept);
	VERTEX = point;
	NORMAL = n;
	run = MODELVIEW_NORMAL_MATRIX * way;
	place = at;
	column = kept.x;
	tone = kept.y;
	shade = kept.z;
	woven = kind == 3 && kept.x > .5 ? 1. : 0.;
}

void fragment() {
	float light;
	float cover = 1.;
	if (kind == 3) {
		light = texture(strands, vec2((fract(place.x) * .8 + .1 + 1.) / 8., fract(place.y * .22) * .5 + .05)).r;
		light = mix(.35, 1., light) * mix(.75, 1., abs(sin(place.y * 5. + place.x * 6.28)));
		if (woven > .5) {
			// The bundles lean to the left and to the right of the middle.
			float half_ = place.x < .5 ? place.x * 2. : 2. - place.x * 2.;
			float bundle = fract(place.y / 3.1416 + (place.x < .5 ? 0. : .5) + half_ * .9);
			light = mix(.12, .78, smoothstep(0., .28, bundle) * smoothstep(1., .62, bundle)) + .16 * (texture(strands, vec2((fract(bundle * .5) + 1.) / 8., half_)).r - .5);
		}
	} else {
		vec4 map = texture(strands, vec2((min(column,7.) + clamp(place.x, .02, .98)) / 8., place.y * .97 + .01));
		light = map.r;
		cover = map.g;
		if (column > 7.5) {
			// The inside of a volume is dark and closed.
			light = .19 + .58 * map.r;
			cover = 1. - smoothstep(.42, .80 + .20 * map.g, length(place * 2. - 1.));
		}
	}
	light = clamp(.5 + (light - .5) * 1.25 + (tone - .5) * .20, 0., 1.);
	ALBEDO = dyed(light) * mix(.42, 1., shade);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	shift = (light - .5) * .30 + (tone - .5) * .16;
	ROUGHNESS = .6;
	SPECULAR = .2;
	AO = shade;
	AO_LIGHT_AFFECT = .35;
	ALPHA = cover;
	ALPHA_SCISSOR_THRESHOLD = kind == 3 ? .01 : .22;
	ALPHA_ANTIALIASING_EDGE = .30;
	ALPHA_TEXTURE_COORDINATE = vec2((column + place.x) / 8., place.y) * vec2(1024., 512.);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + .30) / 1.30, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += sheen(normalize(run), NORMAL, VIEW, LIGHT, shift) * (kind == 0 || kind == 1 ? .42 : .16) * shade * clamp(nl * 1.4 + .25, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

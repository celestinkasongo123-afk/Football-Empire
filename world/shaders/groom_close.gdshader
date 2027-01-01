shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#define DETAIL_GROOM
#include "groom.gdshaderinc"
// For portraits: single hairs fade out softly.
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
	risen = kept.w;
}

void fragment() {
	// At the rim of a strip this thin the values run on past its edge, and single points
	// glitter.
	float depth_ = clamp(shade, 0., 1.);
	float own = clamp(tone, 0., 1.);
	float light;
	float cover = 1.;
	if (column > 8.5) {
		light = .48 + .32 * own;
		cover = (.68 + .16 * own) * (1. - smoothstep(.36,1.,abs(place.x * 2. - 1.))) * smoothstep(.0,.18,place.y);
	} else {
		vec4 map = texture(strands, vec2((min(column,7.) + clamp(place.x, .02, .98)) / 8., place.y * .97 + .01));
		light = map.r;
		cover = map.g * (kind < 2 ? rooted() : 1.);
		if (column > 7.5) {
			// The inside of a volume is dark and closed.
			light = .19 + .58 * map.r;
			cover = 1. - smoothstep(.42, .80 + .20 * map.g, length(place * 2. - 1.));
		}
	}
	light = clamp(.5 + (light - .5) * 1.04 + (own - .5) * .19, 0., 1.);
	ALBEDO = dyed(light) * mix(.42, 1., depth_);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	shift = (light - .5) * .30 + (own - .5) * .16;
	ROUGHNESS = .6;
	SPECULAR = .2;
	AO = depth_;
	AO_LIGHT_AFFECT = .35;
	ALPHA = clamp(cover * 1.35 - .06, 0., 1.);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	// The shadow map is far too coarse for hair on hair and left black smears. Most of the
	// depth comes from `shade`, which knows how deep a strand lies.
	float seen = mix(.42, 1., ATTENUATION);
	DIFFUSE_LIGHT += clamp((nl + .30) / 1.30, 0., 1.) * seen * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += sheen(normalize(run), NORMAL, VIEW, LIGHT, shift) * (kind < 2 ? .55 : .24) * clamp(shade, 0., 1.) * clamp(nl * 1.4 + .25, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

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
	risen = kept.w;
	shade = kept.z;
	woven = kind == 3 && kept.x > .5 ? 1. : 0.;
}

void fragment() {
	// At the rim of a strip this thin the values run on past its edge, and single points
	// glitter.
	float depth_ = clamp(shade, 0., 1.);
	float own = clamp(tone, 0., 1.);
	float light;
	float cover = 1.;
	if (kind == 3) {
		// Filter the fine helical ridges once they become subpixel.
		float turn = fract(place.x);
		float thread = 12.*place.x + place.y*.48 + .11*sin(place.y*4.);
		float relief = 1.-smoothstep(.2,.65,fwidth(thread));
		float fibre = cos(thread*TAU)*relief;
		float grain = texture(strands,vec2((turn*.8+1.1)/8.,fract(place.y*.22)*.5+.05)).r;
		light = .32 + .48*grain + .14*fibre;
		if (woven > .5) {
			// Alternating bundles cross the middle of the braid.
			float half_ = 1.-abs(turn*2.-1.);
			float bundle = fract(place.y / 3.1416 + (turn < .5 ? 0. : .5) + half_ * .9);
			float peak = smoothstep(0.,.32,bundle)*(1.-smoothstep(.56,1.,bundle));
			light = .12+.56*peak+.20*grain+.10*fibre;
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
	light = clamp(.5 + (light - .5) * 1.25 + (own - .5) * .20, 0., 1.);
	ALBEDO = dyed(light) * mix(.42, 1., depth_);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	shift = (light - .5) * .30 + (own - .5) * .16;
	ROUGHNESS = .6;
	SPECULAR = .2;
	AO = depth_;
	AO_LIGHT_AFFECT = .35;
	ALPHA = cover;
	ALPHA_SCISSOR_THRESHOLD = kind == 3 ? .01 : .22;
	ALPHA_ANTIALIASING_EDGE = .30;
	ALPHA_TEXTURE_COORDINATE = vec2((column + place.x) / 8., place.y) * vec2(1024., 512.);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	// The shadow map is far too coarse for hair on hair and left black smears. Most of the
	// depth comes from `shade`, which knows how deep a strand lies.
	float seen = mix(.42, 1., ATTENUATION);
	DIFFUSE_LIGHT += clamp((nl + .30) / 1.30, 0., 1.) * seen * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += sheen(normalize(run), NORMAL, VIEW, LIGHT, shift) * (kind == 0 || kind == 1 ? .42 : .16) * clamp(shade, 0., 1.) * clamp(nl * 1.4 + .25, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

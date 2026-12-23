shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Hair cards and grown caps. The strand maps are neutral; colour is a uniform.
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(.03);
uniform vec3 band : source_color = vec3(.03);
uniform bool cap = false;
uniform float curl = 0.;
uniform float cut = .42;
// Trims a fringe above the eyebrows, measured from the skull joint.
uniform float brow = -1.;
uniform float shine = 1.;
uniform bool layered = false;	// strips from People.cards: green is a tone per strip
uniform float round_off = .82;
uniform bool dyed = false;	// the outer half of every strip takes the band colour
varying vec3 state;
varying vec3 spot;
varying float gloss;

void vertex() {
	state = COLOR.rgb;
	spot = VERTEX;
	// Overlapping cards share the rounded normal of the head, otherwise each
	// one catches the floodlights at its own angle and the cut looks patchy.
	if (!cap) {
		NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0., .055, .012)), round_off));
	}
}

void fragment() {
	float lum;
	float mask;
	if (cap) {
		vec3 near = texture(strands, UV * mix(vec2(7., 9.), vec2(5., 7.5), curl)).rgb;
		vec3 far = texture(strands, UV * vec2(2.4, 3.6)).rgb;
		lum = mix(near.r * .92 + far.b * .12, near.g * .75 + far.b * .35, curl);
		// Thin out where the cut fades into the scalp, then end at the hairline.
		float grit = clamp((texture(strands, UV * vec2(15., 19.)).g - .5) * 3.2 + .5, 0., 1.);
		mask = smoothstep(-.05, .30, state.b - .42 * grit * (1. - smoothstep(.25, .75, state.b)));
		mask *= smoothstep(-.001, .001, (state.g - .5) * .05 - grit * .0045);
		// Loose curls break up the outline of the cut.
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		float facing = max(abs(dot(NORMAL, VIEW)), abs(dot(facet, VIEW)));
		mask *= mix(1., smoothstep(.02, .20, facing - .40 * near.g * near.g), curl);
		vec2 slope = (vec2(texture(strands, UV * vec2(7., 9.) + vec2(.004, 0.)).g, texture(strands, UV * vec2(7., 9.) + vec2(0., .004)).g) - near.g) * mix(2., 5., curl);
		NORMAL = normalize(NORMAL + TANGENT * slope.x + BINORMAL * slope.y);
	} else {
		vec4 card = texture(strands, UV);
		lum = mix(.5, card.r, .62);
		mask = card.a;
		if (layered) lum = clamp((lum - .5) * 1.25 + .5 + (state.g - .5) * .22, 0., 1.);
		float front = smoothstep(-.035, -.060, spot.z) * smoothstep(.070, .058, abs(spot.x));
		mask *= mix(1., smoothstep(brow - .003, brow + .006, spot.y + (card.r - .5) * .030), front);
	}
	if (!FRONT_FACING && cap) {
		NORMAL = -NORMAL;
	}
	ALBEDO = mix(color, band, dyed ? smoothstep(.92, .55, state.b) : smoothstep(.45, .95, lum)) * mix(.42, 1.55, lum) * mix(.55, 1., state.r);
	gloss = mix(.25, 1., lum) * state.r * mix(1., .25, curl) * (cap ? .45 : 1.);
	ROUGHNESS = .55;
	SPECULAR = .3;
	ALPHA = mask;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = .35;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	AO = state.r;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + .25) / 1.25, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI;
	// Strands run roughly downwards: a soft band replaces the round highlight.
	vec3 h = normalize(LIGHT + VIEW);
	vec3 along = normalize((VIEW_MATRIX * vec4(0., 1., .0, 0.)).xyz);
	along = normalize(along - NORMAL * dot(along, NORMAL));
	float s = sqrt(max(0., 1. - pow(dot(along, h), 2.)));
	SPECULAR_LIGHT += (color * .8 + vec3(.012)) * (pow(s, 22.) * .10 + pow(s, 80.) * .20) * gloss * shine * clamp(nl + .15, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

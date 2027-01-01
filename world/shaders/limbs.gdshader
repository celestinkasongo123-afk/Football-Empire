shader_type spatial;
render_mode cull_back;
#include "skin.gdshaderinc"
// Arms and knees. COLOR: r cavity, g distance along the arm, b arm mask.
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D blend_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D cloth : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.);
uniform float blend = 0.;
uniform vec3 wrap_color : source_color = vec3(1.);
// 0 bare, 1 wrist tape, 2 base layer to the wrist.
uniform int cover = 0;
// Supporters wear long trousers.
uniform bool high_socks = false;
uniform bool trousers = false;
uniform vec3 flex = vec3(0.); // elbow bend on each side, grip
uniform float definition = 0.;
uniform float sleeve_edge = .300;
// Under a suit only the hands are seen.
uniform bool hands_only = false;
// Long trousers are a part of their own.
uniform bool legs_off = false;
// Thin gloves in the cold.
uniform bool mittens = false;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 ink_arms = vec2(0.);	// left and right
uniform vec3 trouser_color : source_color = vec3(.02);
varying vec3 state;

float mound(vec2 p, vec2 at, vec2 size) {
	vec2 q = (p - at) / size;
	return exp(-dot(q, q));
}

// Muscles, tendons and veins as a height in millimetres. Arms and legs lie beside each other
// on the skin sheet. `g` is the distance along the arm.
float relief(vec2 uv, bool arm, float g) {
	if (arm) {
		// Across: 0 in the middle of the sheet, 1 at the seam.
		float w = (uv.y - .187) / .075;
		vec2 p = vec2(g, w);
		float h = 2.6 * mound(p, vec2(.365, .12), vec2(.055, .42));
		h += 2.1 * mound(p, vec2(.350, -.78), vec2(.060, .26));
		h -= 1.5 * mound(p, vec2(.365, -.42), vec2(.060, .10));
		h -= 1.1 * mound(p, vec2(.372, .62), vec2(.055, .10));
		// The long muscle from the elbow over the forearm, and the two beside it.
		float run = (g - .50) / .20;
		float taper = smoothstep(-.10, .15, run) * smoothstep(1.05, .35, run);
		h += taper * (2.2 * exp(-pow((w - .30 + .35 * run) / .20, 2.)) + 1.6 * exp(-pow((w + .28 + .10 * run) / .17, 2.)) + 1.3 * exp(-pow((w - .82) / .16, 2.)));
		h -= .9 * mound(p, vec2(.452, .05), vec2(.016, .5));
		// Tendons at the wrist.
		float wrist = smoothstep(.64, .72, g) * smoothstep(.80, .76, g);
		h += wrist * .32 * (exp(-pow((w - .10) / .055, 2.)) + exp(-pow((w + .12) / .05, 2.)));
		// Veins wander down the forearm and over the biceps.
		float a = w - .16 - .09 * sin(g * 31.) - .04 * sin(g * 83.);
		float b = w + .18 + .11 * sin(g * 27. + 1.1) + .03 * sin(g * 97.);
		float shown = smoothstep(.47, .54, g) * smoothstep(.78, .70, g);
		h += shown * .15 * (exp(-pow(a / .030, 2.)) + exp(-pow(b / .026, 2.)));
		h += smoothstep(.30, .34, g) * smoothstep(.45, .41, g) * .12 * exp(-pow((w - .22 - .05 * sin(g * 44.)) / .030, 2.));
		return h;
	}
	// Both legs are mirrored around the middle of the sheet.
	vec2 p = vec2(abs(uv.x - .3805), uv.y);
	float cap = length((p - vec2(.136, .708)) / vec2(.0170, .0150));
	float h = 4.2 * (1. - smoothstep(.45, 1.15, cap)) - 1.4 * exp(-pow((cap - 1.35) / .28, 2.));
	h += 1.8 * mound(p, vec2(.136, .735), vec2(.0075, .014));
	// Over the knee: the drop shaped muscle inside, the long one outside, the one between.
	h += 4.0 * mound(p, vec2(.1130, .678), vec2(.0150, .0210));
	h += 3.2 * mound(p, vec2(.1640, .660), vec2(.0150, .0300));
	h += 2.4 * mound(p, vec2(.1380, .640), vec2(.0130, .0400));
	h -= 1.2 * mound(p, vec2(.1265, .655), vec2(.0045, .0280));
	h -= 1.0 * mound(p, vec2(.1510, .655), vec2(.0045, .0300));
	// The tendons behind the knee.
	h += 2.0 * (mound(p, vec2(.072, .700), vec2(.0050, .030)) + mound(p, vec2(.205, .700), vec2(.0050, .030)));
	return h;
}

void vertex() {
	state = COLOR.rgb;
	if (state.b < .5 && high_socks) {
		float cover_knee = 1.-smoothstep(.488,.532,UV2.y);
		VERTEX -= NORMAL*.015*cover_knee;
	}
	if (state.b > .5) {
		float lift = cover == 2 ? smoothstep(.86, .80, state.g) * .0022 : 0.;
		// Arm coordinates stay attached to the mesh even as the elbow bends.
		// Taper to zero at the cuff, elbow and both edges of the wrist tape.
		float biceps = smoothstep(.28, .35, state.g) * (1. - smoothstep(.35, .44, state.g));
		float forearm = smoothstep(.46, .54, state.g) * (1. - smoothstep(.54, .72, state.g));
		VERTEX += NORMAL * (lift + (.0035 + definition * .0055) * biceps + (.0025 + definition * .0035) * forearm);
		// In the shared arm UV islands the positive side occupies the
		// first half. Avoid the wrist and fingers, which use other islands.
		float bent_arm = smoothstep(.03,1.25,UV.x < .5 ? flex.y : flex.x);
		float curl = smoothstep(.24,.34,state.g) * (1. - smoothstep(.34,.43,state.g));
		float grip = smoothstep(.49,.61,state.g) * (1. - smoothstep(.61,.715,state.g));
		VERTEX += NORMAL * ((.004 + definition * .003) * curl * bent_arm
			+ .0033 * grip * flex.z + .0021 * forearm * bent_arm);
		// The arm is a little slimmer inside the sleeve, so it never breaks through.
		VERTEX -= NORMAL * .0085 * smoothstep(sleeve_edge + .014, sleeve_edge - .012, state.g);
	}
}

void fragment() {
	vec3 flesh = mix(texture(skin_map, UV).rgb, texture(blend_map, UV).rgb, blend) * tint;
	float shade = mix(.35, 1., state.r);
	bool arm = state.b > .5;
	if (cover == 2 && arm && state.g < .754) discard;
	if (hands_only && (!arm || state.g < .800)) discard;
	if (legs_off && !arm) discard;
	glass = 0.;
	bool gloved = mittens && arm && state.g > .776;
	bool fabric = arm && ((cover == 2 && state.g < .762) || (cover == 1 && state.g > .725 && state.g < .806));
	if (trousers && !arm) {
		ALBEDO = trouser_color * shade;
		ROUGHNESS = .9;
		SPECULAR = .1;
		oil = 0.;
	} else if (gloved) {
		vec4 knit = texture(cloth, UV * vec2(16., 16.));
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, (knit.rg * 2. - 1.) * .5);
		ALBEDO = vec3(.018,.020,.026) * mix(.8, 1.3, knit.b) * shade;
		ROUGHNESS = .85;
		SPECULAR = .2;
		oil = 0.;
	} else if (fabric) {
		vec4 weave = texture(cloth, UV * vec2(9., 9.));
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, (weave.rg * 2. - 1.) * .35);
		ALBEDO = wrap_color * mix(.86, 1.06, weave.b) * shade;
		ROUGHNESS = .8;
		SPECULAR = .25;
		oil = .15;
	} else {
		float drawn = UV.x < .5 ? ink_arms.x : ink_arms.y;
		if (arm && drawn > 0.) {
			drawn *= smoothstep(.10, .14, state.g) * smoothstep(.795, .775, state.g);
			flesh = mix(flesh, flesh * vec3(.19, .22, .25), .80 * drawn * texture(ink, UV * 6.5).r);
		}
		ALBEDO = flesh * mix(vec3(1.), vec3(shade), vec3(.75, 1., 1.));
		if (arm) {
			float crease = smoothstep(.374,.435,state.g) * (1. - smoothstep(.435,.486,state.g));
			float bent_arm = smoothstep(.03,1.25,UV.x < .5 ? flex.y : flex.x);
			ALBEDO *= 1. - .115 * bent_arm * crease;
		}
		float muscle = arm ? smoothstep(.32,.46,state.g) * (1. - smoothstep(.52,.70,state.g)) : .5;
		ALBEDO *= mix(vec3(1.), vec3(1.0,.94,.91), muscle);
		// Fair skin is never white out there: blood and sun show on it.
		float fair = smoothstep(.34, .62, dot(flesh, vec3(.3, .6, .1)));
		ALBEDO *= mix(vec3(1.), vec3(.93, .82, .76), fair);
		// Use the same fine skin grain as the head. Let the mip chain
		// average the grain back out on broadcast cameras.
		vec4 grain = texture(skin_grain, UV * vec2(17.3, 23.1));
		vec2 slope = (grain.rg * 2. - 1.) * .27;
		// Body shape, where the lens is near enough to see it.
		float near = 1. - smoothstep(.0020, .0060, length(fwidth(UV)));
		if (near > .01 && !(arm && state.g > .80)) {
			float firm = near * (.70 + 1.1 * definition) * (arm ? .0023 : .0011);
			float step_ = .0016;
			// One unit of the sheet is about 2.2 metres of skin.
			float here = relief(UV, arm, state.g);
			float along = relief(UV + vec2(step_, 0.), arm, state.g + (UV.x < .5 ? -1. : 1.) * step_ * 2.1);
			float across = relief(UV + vec2(0., step_), arm, state.g);
			slope -= vec2(along - here, across - here) / step_ * firm;
			ALBEDO *= 1. + clamp(here * .018 - .02, -.07, .05) * near;
			if (!arm) {
				vec2 knee = (vec2(abs(UV.x - .3805), UV.y) - vec2(.136, .712)) / vec2(.022, .024);
				ALBEDO *= mix(vec3(1.), vec3(.99, .87, .83), exp(-dot(knee, knee)) * .75);
			}
		}
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, clamp(slope, vec2(-.75), vec2(.75)));
		ALBEDO *= .946 + .108 * grain.b;
		oil = (.42 + .21 * muscle) * (.72 + .56 * grain.b);
		float wet = max(condition.x,condition.y);
		ALBEDO *= mix(vec3(1.),vec3(1.01,.94,.93),condition.x);
		ROUGHNESS = .55-.18*wet;
		oil *= 1.+.48*wet;
		SPECULAR = .35;
	}
	// Less sky from below.
	AO = shade * mix(.50, 1., smoothstep(-.9, .7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y));
	AO_LIGHT_AFFECT = .25;
}

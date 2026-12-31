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
		// Use the same fine skin grain as the head. Let the mip chain
		// average the grain back out on broadcast cameras.
		vec4 grain = texture(skin_grain, UV * vec2(17.3, 23.1));
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, (grain.rg * 2. - 1.) * .27);
		ALBEDO *= .946 + .108 * grain.b;
		oil = (.42 + .21 * muscle) * (.72 + .56 * grain.b);
		float wet = max(condition.x,condition.y);
		ALBEDO *= mix(vec3(1.),vec3(1.01,.94,.93),condition.x);
		ROUGHNESS = .55-.18*wet;
		oil *= 1.+.48*wet;
		SPECULAR = .35;
	}
	AO = shade;
	AO_LIGHT_AFFECT = .25;
}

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
uniform bool trousers = false;
uniform float sleeve_edge = .300;
// Jacket sleeves and suit trousers stand off a little and end in a white cuff.
uniform bool tailor = false;
uniform sampler2D ink : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 ink_arms = vec2(0.);	// left and right
uniform vec3 trouser_color : source_color = vec3(.02);
varying vec3 state;

void vertex() {
	state = COLOR.rgb;
	if (state.b > .5) {
		float lift = cover == 2 ? smoothstep(.86, .80, state.g) * .0022 : 0.;
		VERTEX += NORMAL * lift;
		// The arm is a little slimmer inside the sleeve, so it never breaks through.
		VERTEX -= NORMAL * .0085 * smoothstep(sleeve_edge + .014, sleeve_edge - .012, state.g);
		// Wide enough at the top to fill the short sleeve it grows out of.
		if (tailor) VERTEX += NORMAL * mix(.030, .0085, smoothstep(sleeve_edge, .62, state.g)) * smoothstep(sleeve_edge - .06, sleeve_edge - .01, state.g) * smoothstep(.815, .800, state.g);
	} else if (tailor) VERTEX += NORMAL * mix(.014, .034, smoothstep(.46, .70, VERTEX.y));
}

void fragment() {
	vec3 flesh = mix(texture(skin_map, UV).rgb, texture(blend_map, UV).rgb, blend) * tint;
	float shade = mix(.35, 1., state.r);
	bool arm = state.b > .5;
	glass = 0.;
	bool fabric = arm && ((cover == 2 && state.g < .828) || (cover == 1 && state.g > .725 && state.g < .806));
	if (trousers && !arm) {
		ALBEDO = trouser_color * shade;
		ROUGHNESS = .9;
		SPECULAR = .1;
		oil = 0.;
	} else if (fabric) {
		vec4 weave = texture(cloth, UV * vec2(9., 9.));
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, (weave.rg * 2. - 1.) * .35);
		ALBEDO = (tailor && state.g > .800 ? vec3(.80, .81, .84) : wrap_color) * mix(.86, 1.06, weave.b) * shade;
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
		oil = .62;
		ROUGHNESS = .55;
		SPECULAR = .35;
	}
	AO = shade;
	AO_LIGHT_AFFECT = .25;
}

shader_type spatial;
render_mode cull_back;
#include "skin.gdshaderinc"
#include "whiskers.gdshaderinc"
// Face, neck, mouth and eyes share one atlas. Hair cover is painted on the
// scalp so short cuts keep a natural hairline from any distance.
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D blend_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D masks : filter_linear_mipmap_anisotropic;
uniform sampler2D detail : filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.);
uniform float blend = 0.;
uniform vec3 hair : source_color = vec3(.03);
uniform float scalp = 0.;
uniform float under = 0.;	// shadow of the facial hair on the skin
uniform vec3 whisker_tone : source_color = vec3(.03);
uniform float recede = 0.;
uniform float crown_spot = 0.;
uniform vec2 skin_fade = vec2(-1., -.5);	// heights between bare and covered sides
uniform float ridge = 0.;
uniform float brows = 0.;	// -1 thin, 1 thick
uniform float wrinkles = 0.;
uniform float freckles = 0.;
uniform float eye_row = 0.;
varying float cavity;
varying float crown;

float speckle(vec2 p) {
	vec2 cell = floor(p);
	vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	return smoothstep(.34, .12, length(fract(p) - .25 - .5 * h)) * step(.55, h.x);
}

void vertex() {
	cavity = COLOR.r;
	crown = COLOR.g;
	if (UV.x > .715 && UV.y < .56) {
		UV.y += eye_row * 284. / 1536.;
	}
}

void fragment() {
	bool inner = UV.x > .7155;
	glass = 0.;
	vec3 base = mix(texture(skin_map, UV).rgb, texture(blend_map, UV).rgb, blend);
	float shade = mix(.42, 1., cavity);
	if (inner) {
		bool eye = UV.y < .75;
		ALBEDO = base * (eye ? mix(.42, .88, cavity) : mix(.25, .8, cavity));
		ROUGHNESS = eye ? .30 : .45;
		SPECULAR = .3;
		oil = eye ? 3. : 1.;
		glass = eye ? 1. : 0.;
	} else {
		vec4 mask = texture(masks, UV);
		vec4 fine = texture(detail, UV);
		vec2 slope = (fine.rg * 2. - 1.) * (.85 + 1.1 * wrinkles);
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, slope);
		vec3 flesh = base * tint;
		flesh *= mix(vec3(1.), vec3(.92, .70, .62), fine.a * .35);
		if (freckles > 0.) {
			float zone = smoothstep(.060, .0, abs(UV.y - .455)) * smoothstep(.33, .37, UV.x) * smoothstep(.50, .44, UV.x);
			flesh *= 1. - freckles * .42 * zone * max(speckle(UV * vec2(330., 420.)), .7 * speckle(UV * vec2(210., 260.) + 7.));
		}
		// Position on the skull, from the joint at its base.
		vec4 place = field(UV, 2.);
		vec3 spot = vec3(place.g * .2, place.b * .2 - .1257, .0497 - place.a * .2);
		float top = mask.r * scalp;
		float line = spot.y + .30 * max(0., spot.z - .01);
		top *= mix(.10, 1., smoothstep(skin_fade.x, skin_fade.y, line));
		if (ridge > 0.) top *= mix(.25, 1., smoothstep(.040, .018, spot.x));
		float temple = smoothstep(.018, .050, spot.x) * smoothstep(-.030, -.075, spot.z) + .45 * smoothstep(-.055, -.085, spot.z);
		top *= 1. - smoothstep(.25, .75, recede * temple) * .96;
		if (crown_spot > 0.) top *= smoothstep(.6, 1.1, length(spot - vec3(0., .150, .040)) / (.045 * crown_spot));
		// Stubble shows as single dark dots, thicker growth as an even shadow.
		float d = whisker(UV);
		float stubs = .55 + .9 * (fine.b - .5) + .5 * (speckle(UV * vec2(520., 780.)) - .3);
		float shadow = under * burn(UV) * smoothstep(-.0008, .0035, d) * clamp(mix(stubs, 1., under * under), 0., 1.);
		float brow_cover = pow(mask.a, exp2(-1.5 * brows)) * mix(.80, 1., clamp(brows + 1., 0., 1.));
		float cover = clamp(max(top, brow_cover * .92), 0., .97);
		vec3 cloth_tone = hair * mix(.70, 1.15, mask.r);
		ALBEDO = mix(mix(flesh, whisker_tone * .9, shadow * (1. - cover)), cloth_tone, cover) * mix(vec3(1.), vec3(shade), vec3(.75, 1., 1.));
		cover = max(cover, shadow);
		// Whiskers and stubble scatter the floodlights.
		oil = mix(.35 + fine.b * .9, .06, smoothstep(.04, .45, cover));
		ROUGHNESS = mix(.62 - .22 * fine.b * sweat, .7, cover);
		SPECULAR = .35;
	}
	AO = shade;
	AO_LIGHT_AFFECT = .25;
}

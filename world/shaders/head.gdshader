shader_type spatial;
render_mode cull_back;
#include "skin.gdshaderinc"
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
uniform float beard = 0.;
uniform float tache = 0.;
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
		vec2 slope = (fine.rg * 2. - 1.) * vec2(1., 1.) * .85;
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, slope);
		vec3 flesh = base * tint;
		flesh *= mix(vec3(1.), vec3(.92, .70, .62), fine.a * .35);
		if (freckles > 0.) {
			float zone = smoothstep(.060, .0, abs(UV.y - .455)) * smoothstep(.33, .37, UV.x) * smoothstep(.50, .44, UV.x);
			flesh *= 1. - freckles * .42 * zone * max(speckle(UV * vec2(330., 420.)), .7 * speckle(UV * vec2(210., 260.) + 7.));
		}
		float cover = max(mask.r * scalp, max(mask.g * beard, mask.b * max(tache, beard)));
		cover = clamp(max(cover, mask.a * .92), 0., .97);
		ALBEDO = mix(flesh, hair * mix(.70, 1.15, mask.r), cover) * mix(vec3(1.), vec3(shade), vec3(.75, 1., 1.));
		// Whiskers and stubble scatter the floodlights.
		oil = mix(.35 + fine.b * .9, .06, smoothstep(.04, .45, cover));
		ROUGHNESS = mix(.62 - .22 * fine.b * sweat, .7, cover);
		SPECULAR = .35;
	}
	AO = shade;
	AO_LIGHT_AFFECT = .25;
}

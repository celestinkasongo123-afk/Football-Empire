shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
#include "beard.gdshaderinc"
// Beards for portraits: single hairs fade out softly.
varying vec3 run;	// direction of the hair as the camera sees it

void vertex() {
	vec3 point = VERTEX;
	vec3 n = NORMAL;
	vec3 way;
	vec2 at;
	vec3 kept;
	sprout(length((MODELVIEW_MATRIX * vec4(0., 0., 0., 1.)).xyz), point, n, way, at, kept);
	VERTEX = point;
	NORMAL = n;
	run = MODELVIEW_NORMAL_MATRIX * way;
	place = at;
	column = kept.x;
	tone = kept.y;
	shade = kept.z;
}

void fragment() {
	vec4 map = texture(strands, vec2((column + clamp(place.x, .02, .98)) / 8., place.y * .97 + .01));
	float light = clamp(.46 + (map.r - .5) * 1.2 + (tone - .5) * .35, 0., 1.);
	ALBEDO = dyed(light) * mix(.45, 1., shade);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = .7;
	SPECULAR = .15;
	AO = shade;
	AO_LIGHT_AFFECT = .35;
	ALPHA = clamp(map.g * 1.5 - .05, 0., 1.);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + .30) / 1.30, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += sheen(normalize(run), NORMAL, VIEW, LIGHT, 0.) * .45 * shade * clamp(nl * 1.4 + .25, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

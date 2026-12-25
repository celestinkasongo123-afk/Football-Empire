shader_type spatial;
// People in the dark rows of a hall. COLOR.r: 0 cloth, .25 skin, .5 hair, .75 shirt, 1 tie.
// INSTANCE_CUSTOM: tone of the cloth, skin, hair, how much light reaches the place.
uniform bool gowns = false;
varying flat vec4 kind;

void vertex() {
	kind = INSTANCE_CUSTOM;
	// Everybody breathes and moves a little.
	VERTEX.x += sin(TIME * .7 + kind.x * 40.) * .006 * VERTEX.y;
}

vec3 gown(float k) {
	if (k < .30) return vec3(.014, .014, .018);
	if (k < .45) return vec3(.200, .012, .022);
	if (k < .58) return vec3(.012, .090, .060);
	if (k < .72) return vec3(.018, .030, .130);
	if (k < .84) return vec3(.260, .170, .060);
	return vec3(.330, .300, .290);
}

void fragment() {
	int part = int(COLOR.r * 4. + .5);
	vec3 suit = kind.x < .5 ? vec3(.012, .013, .018) : kind.x < .8 ? vec3(.016, .024, .058) : vec3(.050, .052, .060);
	vec3 skin = mix(vec3(.60, .35, .235), vec3(.080, .038, .021), kind.y);
	vec3 hair = kind.z < .72 ? mix(vec3(.008, .006, .005), vec3(.060, .030, .014), kind.z) : kind.z < .88 ? vec3(.330, .200, .085) : vec3(.200, .200, .210);
	vec3 tone = part == 0 ? (gowns ? gown(kind.x) : suit) : part == 1 ? skin : part == 2 ? hair : part == 3 ? vec3(.62, .64, .68) : vec3(.012);
	ALBEDO = tone * kind.w;
	ROUGHNESS = part == 2 ? .6 : .85;
	SPECULAR = (part == 2 ? .35 : .15) * kind.w;
}

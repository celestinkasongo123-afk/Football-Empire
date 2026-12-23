shader_type spatial;
render_mode cull_back;
#include "whiskers.gdshaderinc"
// Standing hair. Look.shells() stacks copies of the skin, and each copy shows a
// slice through every strand. UV2.x is the height of the copy from root to tip.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(.03);
uniform vec3 tips : source_color = vec3(.03);
uniform bool facial = false;
uniform float cell = .0011;	// metres between strands
uniform float ragged = .35;	// variation in strand length
uniform float curl = 0.;
uniform float clump = 0.;	// gathers strands into locks this many cells wide
uniform float thin = 0.;	// bare patches between strands
uniform float edge = .004;	// distance over which the hair reaches full length
uniform vec3 comb = vec3(0.);	// direction the tips lean, in the space of the head
// Facial hair
uniform float length_all = .006;
uniform float length_chin = .0;
uniform float length_tache = .0;
// Scalp, heights measured from the skull joint
uniform float length_top = .010;
uniform float length_side = .004;
uniform float length_back = .004;
uniform vec2 fade = vec2(.02, .08);
uniform float fringe = 0.;	// extra length above the forehead
uniform float recede = 0.;
uniform float crown_spot = 0.;
uniform float ridge = 0.;	// mohawk: how far the sides are taken down
uniform float rows = 0.;	// cornrows across the head
uniform float globe = 0.;	// grows out to a sphere of this radius
uniform float core = 0.;	// solid share of the length, for thick hair
uniform float waves = 0.;
uniform float plane = 0.;	// flat top: height at which every strand is cut
varying vec3 root;
varying float grow;
varying float inside;
varying flat float height;
varying flat float lowest;
varying float turn;

float ease(float a, float b, float x) {
	return smoothstep(a, b, x);
}

float scalp_length(vec3 p, float edge_in) {
	// Barbers cut the line lower behind the ear.
	float line = p.y + .30 * max(0., p.z - .01);
	float side = mix(length_side, length_back, ease(.010, .050, p.z));
	float out_length = mix(side, length_top, ease(fade.x, fade.y, line));
	out_length += fringe * ease(-.045, -.085, p.z) * ease(.075, .105, p.y);
	if (ridge > 0.) out_length *= mix(1. - ridge, 1., ease(.034, .018, abs(p.x)));
	return out_length;
}

void vertex() {
	height = UV2.x;
	lowest = UV2.y;
	root = VERTEX;
	float out_length;
	if (facial) {
		float d = whisker(UV);
		vec4 a = (field(UV, 0.) - .5) * .06;
		vec4 b = (field(UV, 1.) - .5) * .06;
		out_length = length_all + length_chin * ease(-.012, .012, b.r) + length_tache * ease(-.001, .004, a.a);
		out_length *= burn(UV);
		out_length *= ease(-.0005, edge, d);
		inside = d;
		vec3 down = normalize(vec3(0., -1., -.18) - NORMAL * dot(vec3(0., -1., -.18), NORMAL));
		VERTEX += NORMAL * (out_length * height + .0002) + down * out_length * height * height * .55;
	} else {
		inside = (COLOR.g - .5) * .05;
		// Receding temples and a thinning crown move the hairline.
		float temple = ease(.018, .050, abs(root.x)) * ease(-.030, -.075, root.z) + .45 * ease(-.055, -.085, root.z);
		inside -= recede * temple * .034;
		inside = min(inside, mix(.05, length(root - vec3(0., .150, .040)) - .045 * crown_spot, step(.01, crown_spot)));
		out_length = scalp_length(root, inside);
		if (plane > 0.) out_length = min(out_length, mix(out_length, clamp((plane - root.y) / max(NORMAL.y, .3), length_side, .06), ease(fade.x, fade.y, root.y)));
		vec3 away = NORMAL;
		if (globe > 0.) {
			vec3 middle = vec3(0., .072, .016);
			away = normalize(NORMAL * .35 + normalize(root - middle));
			out_length = clamp(globe - length(root - middle), length_side, length_top);
		}
		out_length *= ease(-.0005, edge, inside);
		if (rows > 0.) {
			float across = atan(root.x, root.y - .030) * rows;
			out_length *= .25 + .75 * sqrt(max(0., 1. - pow(abs(fract(across) * 2. - 1.), 2.)));
		}
		vec3 lean = comb - NORMAL * dot(comb, NORMAL);
		float t = lowest > .5 && core > 0. ? core * .96 : mix(core, 1., height);
		VERTEX += away * (out_length * t + .0003) + lean * out_length * t * t;
		turn = atan(root.x, root.y - .030);
	}
	grow = out_length;
}

vec4 random(vec2 p) {
	vec4 q = vec4(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)), dot(p, vec2(73.7, 157.1)));
	return fract(sin(q) * 43758.5453);
}

void fragment() {
	// Atlas texels are close to a third of a millimetre on the skin.
	vec2 p = UV * vec2(1024., 1536.) * .00034 / cell;
	float blur = max(length(dFdx(p)), length(dFdy(p)));
	vec4 lump = texture(grain, UV * vec2(9., 13.));
	vec2 gather = vec2(0.);
	float lock_edge = 0.;
	float tone = 1.;
	if (clump > 0.) {
		// Strands lean towards the middle of their lock as they rise.
		vec2 q = p / clump;
		vec2 base = floor(q);
		float near = 9.;
		vec2 seat = vec2(0.);
		vec4 pick = vec4(0.);
		for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
			vec2 c = base + vec2(float(i), float(j));
			vec4 r = random(c + 7.);
			vec2 at = c + .5 + (r.xy - .5) * .7;
			float d = distance(q, at);
			if (d < near) { near = d; seat = at; pick = r; }
		}
		lock_edge = near;
		float spin = height * curl * 5. + pick.z * 6.28;
		gather = (seat - q) * clump * height * .55 + vec2(cos(spin), sin(spin)) * curl * height * 1.2;
		tone = .72 + .56 * pick.w;
	}
	vec2 s = p - gather;
	vec2 id = floor(s);
	vec4 rnd = random(id);
	vec2 seat2 = (rnd.xy - .5) * .5;
	if (clump <= 0.) seat2 += curl * .45 * height * vec2(sin(height * 7. + rnd.z * 6.28), cos(height * 7. + rnd.z * 6.28));
	float tall = 1. - ragged * rnd.z;
	float width = .52 * sqrt(max(0., 1. - height / max(tall, .01) * .92));
	float strand = width - distance(fract(s) - .5, seat2) + (rnd.w < thin ? -1. : 0.);
	float cover = clamp(strand * 6. + .5, 0., 1.);
	if (clump > 0.) cover *= smoothstep(1.02 - .62 * height, .80 - .62 * height, lock_edge);
	// Below pixel size the strands merge into an even mass.
	float mass = clamp((1. - ragged * .5 - height) * 2.6 + .5 + (lump.b - .5) * 1.4, 0., 1.) * (1. - thin * .8);
	cover = mix(cover, mass, smoothstep(.55, 1.1, blur));
	if (lowest > .5 && core > 0.) cover = smoothstep(.0035, .0060, inside);
	// The edge of the style is made of single hairs.
	cover *= smoothstep(-.0004, .0004, inside + (rnd.x - .55) * min(edge, .0035));
	// Density builds up over the first millimetres of a hairline, and a fade
	// thins out before it ends.
	if (!facial) {
		cover *= step(rnd.w, .30 + .75 * smoothstep(-.0005, .0075, inside));
		cover *= step(fract(rnd.w * 7.3), smoothstep(.0003, .0034, grow));
	}
	cover *= smoothstep(.0003, .0010, grow);
	if (rows > 0. && !facial) {
		float across = abs(fract(turn * rows) * 2. - 1.);
		float weave = .5 + .5 * sin(root.z * 900. + (fract(turn * rows) < .5 ? 0. : 3.14));
		cover *= smoothstep(1., .86, across + height * .30);
		tone *= mix(.62, 1.25, weave * (1. - across));
	}
	if (waves > 0.) {
		float ring = length(root - vec3(0., .150, .030)) * 420.;
		tone *= mix(1., .55 + .9 * smoothstep(-.4, .9, sin(ring + lump.b * 2.5)), waves);
	}
	ALPHA = cover;
	ALPHA_SCISSOR_THRESHOLD = .5;
	ALPHA_ANTIALIASING_EDGE = .35;
	ALPHA_TEXTURE_COORDINATE = s * 8.;
	float lit = mix(.34, 1.12, pow(lowest > .5 ? core * .5 : height, .8)) * tone * mix(.78, 1.22, rnd.y) * mix(.86, 1.14, lump.r);
	ALBEDO = mix(color, tips, smoothstep(.45, 1., height)) * lit;
	ROUGHNESS = .62;
	SPECULAR = .25;
	AO = mix(.40, 1., height);
	AO_LIGHT_AFFECT = .5;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((nl + .22) / 1.22, 0., 1.) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = sqrt(max(0., 1. - pow(dot(normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz), h), 2.)));
	SPECULAR_LIGHT += (color * .5 + vec3(.010)) * (pow(s, 18.) * .10 + pow(s, 60.) * .14) * clamp(nl + .1, 0., 1.) * ATTENUATION * LIGHT_COLOR;
}

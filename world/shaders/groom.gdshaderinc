// Strips of hair, built from a picture of points. See world/groom.gd.
#include "taper.gdshaderinc"
uniform sampler2D points : filter_nearest, repeat_disable;
uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 color : source_color = vec3(.03);
uniform vec3 tips : source_color = vec3(.03);
uniform int count = 0;
uniform int steps = 2;
uniform int kind = 0;	// 0 lies on the head, 1 tail or knot, 2 coils, 3 ropes
uniform float widen = 1.;
uniform vec2 thin_out = vec2(1.);	// share of the strips that is left far away, and how much wider they get
uniform float trim = 1.;	// shortens every hair
uniform float recede = 0.;
uniform float crown_spot = 0.;
uniform float bare = 0.;	// metres above the line of the neck without strips, where the light head has only paint
uniform float waves = 0.;
uniform vec2 skin_fade = vec2(-1., -.5);	// heights between bare and covered sides, as on the skin
uniform float sink = 0.;	// metres into the head, whose light version is a little smaller
uniform vec2 dye = vec2(2., 3.);	// from where to where the tips take their colour
uniform vec3 knot = vec3(0.);	// middle of a tail or knot
uniform vec3 sway = vec3(0.);	// how far loose ends trail behind, in the space of the head
uniform vec2 gust = vec2(0.);	// how restless single strands are, and the clock of it
varying vec2 place;	// across and along the strip
varying float column;
varying float shade;
varying float tone;
varying float woven;	// a braid, not a lock
varying float risen;	// from the skin, see grow()

vec3 spot(int strip, int row) {
	vec4 a = texelFetch(points, ivec2(strip, 2 * row), 0) * 255.;
	vec4 b = texelFetch(points, ivec2(strip, 2 * row + 1), 0) * 255.;
	return vec3((a.r * 256. + a.g) / 65535. - .5, (a.b * 256. + a.a) / 65535. - .5, (b.r * 256. + b.g) / 65535. - .5) * .56;
}

// Catmull-Rom through the authored points, with one-sided end tangents.
// Derive the direction from the same curve to avoid a crease at each knot.
vec3 path(int strip, float t, vec3 root, out vec3 tangent) {
	float at = t * float(steps - 1);
	int k = min(int(at), steps - 2);
	float u = at - float(k);
	vec3 a = spot(strip, k);
	vec3 b = spot(strip, k + 1);
	vec3 m = k == 0 ? b - a : .5 * (b - spot(strip, max(0,k-1)));
	vec3 n = k == steps - 2 ? b - a : .5 * (spot(strip, min(k+2,steps-1)) - a);
	vec3 q = 3. * (b-a) - 2. * m - n;
	vec3 r = m + n - 2. * (b-a);
	vec3 d = m + u * (2. * q + u * 3. * r);
	tangent = dot(d,d) > 1e-12 ? normalize(d) : vec3(0.,1.,0.);
	return root + (a - root + u * (m + u * (q + u * r))) * trim;
}

// Fills in the place of a strip: point, normal, direction, and across, along, column, tone,
// shade, and how far from the skin it is, where 1 is as long as the shortest hairs are missing.
void grow(float far, inout vec3 vertex, inout vec3 normal, out vec3 along_, out vec2 place_, out vec4 kept) {
	along_ = vec3(0., -1., 0.);
	place_ = vec2(0.);
	kept = vec4(0., 0., 0., 1.);
	int strip = int(vertex.x + .5);
	// Each group of count ribbons follows the same set of stored paths.
	int fibre = 0;
	if (kind == 3 && strip >= count) {
		fibre = strip / count;
		strip -= fibre * count;
	}
	#ifdef DETAIL_GROOM
	bool loose = strip >= count;
	if (loose) strip = (strip - count) * 2 + 1;
#endif
	float t = vertex.y;
	float side = vertex.z;
	// Fewer and wider strips from a distance. They shrink one after the other.
	float less = smoothstep(4.5, 22., far);
	float left_ = float(count) * mix(1., thin_out.x, less);
	float fade_ = clamp((left_ - float(strip)) / (.12 * float(count)), 0., 1.);
	if (strip >= count || fade_ <= 0.) {
		vertex = vec3(0., .05, 0.);
		return;
	}
	vec4 meta = texelFetch(points, ivec2(strip, 2 * steps), 0);
	vec3 root = spot(strip, 0);
	float edge = texelFetch(points, ivec2(strip, 1), 0).b * .03;
	float temple = smoothstep(.018, .050, abs(root.x)) * smoothstep(-.030, -.075, root.z) + .45 * smoothstep(-.055, -.085, root.z);
	edge = taper_edge(root, edge);
	edge -= recede * temple * .034;
	edge -= bare * smoothstep(-.020, .030, root.z) * smoothstep(.040, -.020, root.y);
	if (crown_spot > .01) edge = min(edge, length(root - vec3(0., .150, .040)) - .045 * crown_spot);
	// The skin carries a fade. No hairs stand on the bare part.
	if (root.y + .30 * max(0., root.z - .01) < mix(skin_fade.x, min(skin_fade.y, .073), .55 + .45 * meta.b)) edge = -1.;
	vec3 p = path(strip, t, root, along_);
	vec3 out_ = normalize(p - vec3(0., .066, .008));
	if (kind == 1) out_ = normalize(mix(p - knot, vec3((p.x - knot.x) * 5., 0., .05), smoothstep(-.01, -.05, p.y - knot.y)));
	float wide = meta.r * 255. * 1e-4 * widen * (kind == 3 ? 1. : fade_ * mix(1., thin_out.y, less));
	// Keep the opaque centre of curly styles below strand tips. Fade the
	// volume towards the perimeter so a card cannot cover the forehead.
	if (kind == 2 && meta.g > .49) {
		float density = smoothstep(.0, .018, edge);
		wide *= mix(.25,.84,density);
		p -= out_ * mix(.0055,.002,density);
	}
	if (line_up > 0.) {
		// Trim both length and width into the temple so no full curl hangs
		// over a bare sideburn. Vary the tips while keeping each root fixed.
		float fade = smoothstep(.059, .108, root.y + .30 * max(0., root.z - .01));
		float border = smoothstep(0., .017, edge);
		// Coil guides start above the scalp. Lower the opaque undercoat too
		// when trimming, so individual fibres break the silhouette.
		if (kind == 2) {
			float core = step(7.5, floor(meta.g * 255. / 16. + .5));
			p -= out_ * (.002 + .005 * core) * (1. - trim) * fade;
			wide *= mix(.77, .58, core);
		}
		p = mix(root, p, fade * mix(.28, .88 + .26 * meta.b, border));
		wide *= fade * mix(.40, .95, border);
	}
	if (edge < 0.) wide = 0.;
	vec3 across = cross(along_, out_);
	if (dot(across,across) < 1e-8) {
		across = cross(along_, abs(along_.x) < .9 ? vec3(1.,0.,0.) : vec3(0.,0.,1.));
	}
	across = normalize(across);
	p -= out_ * sink * (1. - .4 * t) * smoothstep(-.06, -.02, root.y);
	kept.x = floor(meta.g * 255. / 16. + .5);
	if (kind < 2) kept.w = length(p - root) / min(.0044, .22 * length(spot(strip, steps - 1) - root) * trim + .0004);
	float span = length(spot(strip, steps - 1) - root) * trim;
	// Keep the short hairs at the temple anchored as a ponytail swings. Curls are short and
	// stand on each other, so there it counts how far from the head they are.
	float give = kind == 2 ? .40 * smoothstep(.086, .150, length(p - vec3(0., .066, .008))) : t * t * smoothstep(.012, .104, span);
	if (give > 0. && dot(sway, sway) + gust.x > 1e-7) {
		// Each strand answers in its own time, those below less, and none goes into the head.
		vec3 off = sway * (.60 + .80 * meta.b) * mix(.55, 1., meta.a);
		off += across * gust.x * sin(gust.y + meta.b * 12.6 - t * 4.) * (.4 + .6 * meta.a);
		float inward = dot(off, out_);
		off -= out_ * min(0., inward) * .84;
		float before = length(p - root);
		p += off * give;
		// It swings, it does not stretch.
		if (kind != 2 && before > .004) p = root + (p - root) * mix(1., before / max(length(p - root), 1e-4), .90);
	}
#ifdef DETAIL_GROOM
	if (loose) {
		// Guard hairs break the outline of a lock. Never grow them from
		// the opaque fill cards inside a coil.
		if (kept.x > 7.5) wide = 0.;
		float seed = fract(meta.b * 17.3 + float(strip) * .618);
		float turn = seed * 6.283 + t * (kind == 2 ? 7.4 : 3.4);
		float reach = min(wide * .65, .009) * smoothstep(0.,.012,span);
		float lift = sin(t * 2.4) * (.36 + .9 * meta.b);
		p += reach * (out_ * (lift + .23 * sin(turn)) + across * (.32 * cos(turn) + seed - .5));
		p += along_ * t * t * reach * (.26 + seed);
		wide = min(wide * .16, .00086) * (1. - .88 * t * t);
		kept.x = 9.;
	} else if (kept.x < 7.5) {
		wide *= 1. - (.26 + .36 * meta.b) * smoothstep(.68,1.,t);
	}
#endif
	if (kind == 3) {
		bool braid = kept.x > .5;
		float seed = fract(meta.b*21.39 + float(fibre)*.618034);
		float beat = t * float(steps - 1) * 3.4;
		float turn = side;
		if (fibre > 0) {
			turn = seed + (.11+.40*seed)*t + .063*sin(beat*.52+seed*19.);
		}
		float a = turn * 6.283185;
		vec3 up = cross(across, along_);
		vec3 ring = across * cos(a) + up * sin(a);
		float taper = 1.-smoothstep(.84,1.,t);
		float ridge = braid ? .88+.16*abs(sin(beat+a)) : .94+.10*sin(beat+meta.b*40.+3.*a);
		// Ease the first rows into the scalp, including the cut end at
		// the temple. Keep the guide anchored under the first crossing.
		float rooted_width = smoothstep(0.,braid ? .12 : .17,t);
		p -= out_*(1.-rooted_width)*wide*.36;
		float r = wide*.5*ridge*mix(.24,1.,rooted_width);
		if (fibre > 0) {
			// A short loop leaves the body of the twist and then rejoins
			// it. Loose fibres at its end finish at different lengths.
			float curl_loop = sin(beat*(.44+.25*seed)+seed*23.);
			float fray = smoothstep(.68,1.,t);
			float width = min(.00042,wide*.068)*(.82+.36*seed)*(1.-smoothstep(.82,1.,t));
			p += cross(ring,along_)*width*(side*2.-1.);
			p += along_*min(.005,wide*.60)*fray*seed;
			r *= (.96+.26*curl_loop+.18*seed)*mix(1.,.18+.52*seed,fray);
		} else {
			r *= taper;
		}
		vertex = p + ring*r;
		normal = normalize(ring + out_*.26 + along_*(1.-taper)*.58);
		place_ = vec2(turn,braid ? beat : t*9.+meta.b*7.);
		kept.w = t;
		kept.z = mix(.42,.94,.5+.5*dot(ring,out_))*mix(.42,1.,smoothstep(0.,.22,t));
		if (fibre > 0) kept.z *= 1.18;
	} else {
		float u = side * 2. - 1.;
		wide *= (kind == 2 ? .75 : .55) + .45 * smoothstep(0., .25, t);
		// Strips never turn their edge to the eye completely.
		vertex = p + across * u * wide * .5 + out_ * wide * .10 * (1. - u * u);
		vec3 face = cross(across, along_);
		normal = normalize(mix(out_, face * sign(dot(face, out_) + 1e-4), kind == 2 ? .18 : .30) + across * u * (kind == 2 ? .20 : .42));
		place_ = vec2((meta.b > .5 ? u : -u) * .5 + .5, t);
		float deep = mix(kind == 2 ? .34 : .52, 1., meta.a);
		// Short hair has no depth to lose light in.
		float body = smoothstep(.012, .045, span);
		kept.z = mix(1., deep, body) * mix(mix(.82, .50, body), 1., smoothstep(0., .38, t));
		if (kind == 2) kept.z = deep * (kept.x > 7.5 ? 1. : mix(.55, 1., smoothstep(0., .6, t)));
	}
	kept.y = meta.b;
	if (waves > 0.) kept.z *= mix(1., .58 + .62 * smoothstep(-.5, .9, sin(length(root - vec3(0., .150, .030)) * 430. + 2. * sin(atan(root.x, root.z) * 3.))), waves);
}

// Hairs of a strip do not start in one line.
float rooted() {
	float start = fract(sin(floor(place.x * 7.) * 12.9898 + tone * 78.233 + column * 37.7) * 43758.5453);
	return smoothstep(start - .14, start + .22, risen);
}

vec3 dyed(float light) {
	vec3 c = mix(color, tips, max(smoothstep(.55, 1., light) * .8, smoothstep(dye.x, dye.y, kind == 3 ? risen : place.y)));
	return c * mix(.40, 1.42, light);
}

// Light runs along a hair: one bright band and a wider one in the colour of the hair.
vec3 sheen(vec3 tangent, vec3 normal, vec3 view, vec3 light, float shift) {
	vec3 h = normalize(light + view);
	float a = dot(normalize(tangent + normal * (shift - .10)), h);
	float b = dot(normalize(tangent + normal * (shift + .16)), h);
	return (vec3(.012) + color * .10) * pow(sqrt(max(0., 1. - a * a)), 90.) + (color * .9 + .010) * pow(sqrt(max(0., 1. - b * b)), 24.) * .32;
}

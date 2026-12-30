#include "whiskers.gdshaderinc"
#include "reaction.gdshaderinc"
#include "groom.gdshaderinc"
// Whiskers: all beards share the strips of groom.bin. A style decides where they grow
// and how much of each one is left. See world/groom.gd.
uniform sampler2D roots : filter_nearest, repeat_disable;	// where this face carries them
uniform vec3 mood = vec3(0.);	// smile, effort and open mouth, as on the face
uniform float length_all = .006;
uniform float length_chin = 0.;
uniform float length_tache = 0.;
uniform float edge = .004;	// distance over which whiskers reach their full length
uniform float thin = 0.;	// share that is missing
const float REACH = .050;

vec3 shift_of(int strip, int row) {
	vec4 a = texelFetch(points, ivec2(strip, row), 0) * 255.;
	vec4 b = texelFetch(points, ivec2(strip, row + 1), 0) * 255.;
	return vec3((a.r * 256. + a.g) / 65535. - .5, (a.b * 256. + a.a) / 65535. - .5, (b.r * 256. + b.g) / 65535. - .5) * .56;
}

void sprout(float far, inout vec3 vertex, inout vec3 normal, out vec3 along_, out vec2 place_, out vec3 kept) {
	along_ = vec3(0., -1., 0.);
	place_ = vec2(0.);
	kept = vec3(0.);
	int strip = int(vertex.x + .5);
	float t = vertex.y;
	float side = vertex.z;
	if (strip >= count) {
		vertex = vec3(0., .02, 0.);
		return;
	}
	vec4 meta = texelFetch(points, ivec2(strip, 2 * steps), 0);
	vec4 u = texelFetch(points, ivec2(strip, 2 * steps + 1), 0) * 255.;
	vec2 at = vec2(u.r * 256. + u.g, u.b * 256. + u.a) / 65535.;
	float d = whisker(at);
	vec4 a = (field(at, 0.) - .5) * .06;
	vec4 b = (field(at, 1.) - .5) * .06;
	float size = length_all + length_chin * smoothstep(-.012, .012, b.r) + length_tache * smoothstep(-.001, .004, a.a);
	float grow_ = burn(at) * smoothstep(-.0006, edge, d);
	size *= mix(grow_, 1., .15) * mix(.72, 1.12, meta.b);
	// The edge of a beard is made of single hairs.
	bool gone = d < (fract(meta.b * 37.) - .62) * min(edge, .0022) || grow_ < .06 || fract(meta.b * 91.) < thin;
	if (gone) {
		vertex = vec3(0., .02, 0.);
		return;
	}
	vec3 first = spot(strip, 0);
	vec3 root = texelFetch(roots, ivec2(strip, 0), 0).rgb;
	root += expression_shift(root.xy)*smoothstep(.065,.092,-root.z);
	for (int k = 0; k < 3; k++) root += shift_of(strip, 2 * steps + 2 + 2 * k) * mood[k];
	// The stored points lie closer together near the skin.
	float s = pow(clamp(t * size / REACH, 0., 1.), 1. / 1.5) * float(steps - 1);
	int k = min(int(s), steps - 2);
	vec3 p0 = spot(strip, k);
	vec3 p1 = spot(strip, k + 1);
	vec3 p = root + mix(p0, p1, s - float(k)) - first;
	along_ = normalize(p1 - p0 + vec3(0., 1e-6, 0.));
	vec3 out_ = normalize(root - vec3(0., .010, .020) + vec3(0., -.35, 0.) * max(0., -.045 - root.y) * 6.);
	float wide = meta.r * 255. * 1e-4 * widen * mix(.80, 1.75, smoothstep(.006, .034, size)) * mix(.62, 1., smoothstep(0., min(edge, .004), d));
	vec3 across = normalize(cross(along_, out_));
	float w = side * 2. - 1.;
	wide *= .62 + .38 * smoothstep(0., .3, t);
	vertex = p + across * w * wide * .5 + out_ * wide * .10 * (1. - w * w);
	normal = normalize(out_ + across * w * .30);
	place_ = vec2((meta.b > .5 ? w : -w) * .5 + .5, t);
	kept.x = floor(meta.g * 255. / 16. + .5);
	kept.y = meta.b;
	kept.z = mix(.62, 1., meta.a) * mix(.62, 1., smoothstep(0., .5, t));
}

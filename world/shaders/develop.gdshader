shader_type canvas_item;
// Develops a photograph: blur by distance with round highlights, then contrast,
// colour, a darker edge and grain.
uniform sampler2D measure : filter_linear;
uniform float reach = 15.;	// radius of the largest blur in pixels
uniform float contrast = 1.04;
uniform float colour = .98;
uniform vec3 tone : source_color = vec3(1.);
uniform int taps = 56;
uniform float edge = .24;
uniform float grain = .028;
uniform float seed = 0.;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 out_of = texture(measure, UV).rg;
	float here = max(out_of.r, out_of.g);
	vec3 sum = pow(texture(TEXTURE, UV).rgb, vec3(2.2));
	float total = 1.;
	// The widest blur that could reach this point comes from things in front.
	float radius = reach * max(here, .0);
	for (int i = 0; i < 8; i++) {
		vec2 look = vec2(cos(float(i) * .785), sin(float(i) * .785)) * reach * .6;
		radius = max(radius, reach * texture(measure, UV + look * px).g);
	}
	if (radius > .6) {
		for (int i = 1; i < 220; i++) {
			if (i >= taps) break;
			float r = sqrt(float(i) / float(taps)) * radius;
			float a = float(i) * 2.39996;
			vec2 at = UV + vec2(cos(a), sin(a)) * r * px;
			vec2 m = texture(measure, at).rg;
			// A sharp point never spreads, a blurred one as far as its own disc.
			float w = smoothstep(r - 1.5, r + .5, reach * max(m.g, min(m.r, max(here, .02) + .04)));
			vec3 c = pow(texture(TEXTURE, at).rgb, vec3(2.2));
			w *= 1. + 5. * smoothstep(.55, 1., max(c.r, max(c.g, c.b)));
			sum += c * w;
			total += w;
		}
	}
	vec3 c = pow(sum / total, vec3(1. / 2.2));
	c = mix(vec3(dot(c, vec3(.299, .587, .114))), c, colour) * tone;
	c = clamp((c - .5) * contrast + .5, 0., 1.);
	vec2 q = UV - .5;
	c *= 1. - edge * smoothstep(.18, .62, dot(q, q) * 1.9);
	c += (hash(UV * 977.) - .5) * grain;
	COLOR = vec4(c, 1.);
}

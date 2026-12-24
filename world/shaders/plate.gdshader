shader_type canvas_item;
// A picture of the library in the colours of a club. Marker pink and marker
// cyan are taken out of the light of each point and replaced, so shading, blur
// and edges stay as they were.
// Plain values, because a canvas is drawn in the colours of the screen.
uniform vec3 one = vec3(1., 0., 0.);
uniform vec3 two = vec3(1.);
uniform vec3 tone = vec3(1.);
// Share of cyan below which a point belongs to the sky.
uniform float sky = .10;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float pink = max(0., min(c.r, c.b) - c.g);
	float cyan = max(0., min(c.g, c.b) - c.r);
	// A blue sky holds a little cyan of its own.
	cyan *= smoothstep(sky, sky * 1.7 + .02, cyan / max(max(c.g, c.b), .01));
	pink *= smoothstep(.05, .16, pink / max(max(c.r, c.b), .01));
	// Where both markers touch, a compressed picture shows a pale violet.
	float seam = smoothstep(.18, .34, c.b - max(c.r, c.g)) * smoothstep(.25, .40, min(c.r, c.g)) * (1. - smoothstep(.05, .14, abs(c.r - c.g)));
	seam *= c.b - max(c.r, c.g);
	pink += seam * .5;
	cyan += seam * .5;
	vec3 rest = max(c - vec3(pink, 0., pink) - vec3(0., cyan, cyan), vec3(0.));
	// What the lens washed out of the marker is not part of the picture.
	float dyed = clamp((pink + cyan) / max(max(c.r, max(c.g, c.b)), .01), 0., 1.);
	rest *= 1. - .82 * smoothstep(.25, .75, dyed);
	pink *= 1.18;
	cyan *= 1.12;
	// Colours are kept away from pure black, or folds would vanish.
	vec3 a = max(one, vec3(.07));
	vec3 b = max(two, vec3(.07));
	COLOR = vec4(min((rest + pink * a + cyan * b) * tone, vec3(1.)), 1.);
}

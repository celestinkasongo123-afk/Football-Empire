// Facial hair is described by distances stored in head_fields.png. A style turns
// some of them on and shifts their edges, in metres. Off is any value below -.5.
uniform sampler2D fields : filter_linear, repeat_disable;
uniform vec4 grown = vec4(-1.);	// full beard, moustache, chin, ring around the mouth
uniform vec4 grown_more = vec4(-1.);	// jawline strap, sideburns, soul patch, unused
uniform float cheek_line = 0.;	// raises or lowers the top edge of a full beard
uniform float neck_line = 0.;
uniform float bare_chin = 0.;
uniform float burn_fade = 1.;	// growth left where the beard meets the sideburns

vec4 field(vec2 uv, float tile) {
	// Three pictures side by side. None may bleed into the next.
	return textureLod(fields, vec2((clamp(uv.x, .0012, .9988) + tile) / 3., uv.y), 0.);
}

// Growth from full at the jaw to burn_fade beside the ear.
float burn(vec2 uv) {
	return mix(1., burn_fade, smoothstep(.006, .052, field(uv, 2.).b * .2 - .1));
}

// Metres inside the styled area, negative on bare skin.
float whisker(vec2 uv) {
	vec4 a = (field(uv, 0.) - .5) * .06;
	vec4 b = (field(uv, 1.) - .5) * .06;
	float soul = (field(uv, 2.).r - .5) * .06;
	float d = -.03;
	if (grown.x > -.5) d = max(d, min(min(a.r + cheek_line, a.g + neck_line), a.b) + grown.x);
	if (grown.y > -.5) d = max(d, min(a.a + grown.y, a.b));
	if (grown.z > -.5) d = max(d, min(b.r + grown.z, a.b));
	if (grown.w > -.5) d = max(d, min(b.g + grown.w, a.b));
	if (grown_more.x > -.5) d = max(d, b.b + grown_more.x);
	if (grown_more.y > -.5) d = max(d, b.a + grown_more.y);
	if (grown_more.z > -.5) d = max(d, soul + grown_more.z);
	// Mutton chops stop short of the chin.
	if (bare_chin > .5) d = min(d, max(-(b.r + .006), a.a));
	return d;
}

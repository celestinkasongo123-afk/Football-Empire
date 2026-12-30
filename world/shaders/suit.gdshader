shader_type spatial;
render_mode cull_disabled;
// Suits. COLOR: r part / 20, g ambient light, b edge. UV: metres on the pattern.
// Parts: 0 jacket, 1 trousers, 2 lapel, 3 shirt, 4 button, 5 tie, 6 handkerchief,
// 7 shoe, 8 sole, 9 T-shirt, 10 skin.
uniform sampler2D cloth : repeat_enable, filter_linear_mipmap;
uniform vec3 jacket : source_color = vec3(.03);
uniform vec3 trousers : source_color = vec3(.03);
uniform vec3 lapel : source_color = vec3(.02);
uniform vec3 linen : source_color = vec3(.9);
uniform vec3 tie : source_color = vec3(.02);
uniform vec3 tie_ink : source_color = vec3(.8);
uniform vec3 handkerchief : source_color = vec3(.9);
uniform vec3 shoe : source_color = vec3(.02);
uniform vec3 button : source_color = vec3(.02);
uniform vec3 waistcoat : source_color = vec3(.03);
uniform vec3 skin = vec3(.6, .4, .3);
uniform float satin = 0.;	// how much the lapels shine
uniform int weave = 0;	// 0 plain, 1 pinstripe, 2 check, 3 velvet
uniform int tie_print = 0;	// 0 plain, 1 stripes, 2 dots, 3 knitted
uniform bool pleats = false;	// evening shirt with studs
uniform bool vested = false;	// a waistcoat over the shirt
uniform bool crossed = false;	// double-breasted: its own buttons instead
uniform bool single = false;	// one button
uniform float flutter = 0.;
uniform bool legs_only = false;	// trousers and shoes below another top
uniform bool everyday = false;	// a plain jacket without buttons
varying vec3 state;
varying float gloss;
varying float fuzz;
varying vec3 bare;
varying float flesh;

float inside(float d) {
	return clamp(.5 - d / max(fwidth(d), 1e-5), 0., 1.);
}

vec3 woven(vec3 tone, vec2 p) {
	// Patterns fade out before they get finer than a pixel.
	float fine = 1. - smoothstep(.0012, .0050, fwidth(p.x) + fwidth(p.y));
	if (weave == 1) {
		float d = abs(fract(p.x / .017) - .5) * .017;
		float broken = .55 + .45 * step(.35, fract(p.y / .0032));
		tone = mix(tone, tone * 1.6 + .10, inside(d - .00055) * broken * .75 * mix(.35, 1., fine));
	} else if (weave == 2) {
		vec2 q = fract(p / .052);
		float band = max(step(.62, q.x), step(.62, q.y));
		float hound = step(.5, fract((p.x + p.y) / .0042));
		tone = mix(tone, tone * 1.45 + .025, band * mix(.5, hound, fine) * .8);
		vec2 l = abs(q - .31) * .052;
		tone = mix(tone, tone * 1.9 + .045, max(inside(l.x - .0006), inside(l.y - .0006)) * .55);
	}
	return tone;
}

void vertex() {
	state = COLOR.rgb;
	// Under a T-shirt the waistband lies closer to the body than under a jacket.
	if (legs_only && int(state.r * 20. + .5) == 1) VERTEX -= NORMAL * .024 * smoothstep(1.34, 1.42, UV2.y);
}

void fragment() {
	int part = int(state.r * 20. + .5);
	if (everyday && part == 4) discard;
	vec2 p = UV;
	if (legs_only && (part != 1 && part != 7 && part != 8 || part == 1 && p.y > 1.49)) discard;
	vec3 tone = jacket;
	float rough = .86;
	float grain = .30;
	gloss = .05;
	fuzz = weave == 3 ? .55 : .16;
	flesh = part == 10 ? 1. : 0.;
	// The lower line of the waistcoat runs down to the button of the jacket.
	bool below = vested && p.y < 1.232 + abs(p.x) * 1.25 && p.y < 1.9;
	if (part == 0) {
		tone = woven(jacket, p);
	} else if (part == 1) {
		tone = woven(trousers, p);
	} else if (part == 2) {
		bool plain = satin < .01;
		tone = plain ? woven(lapel, p.yx) : lapel;
		grain = mix(.28, .04, satin);
		rough = mix(.86, .40, satin);
		gloss = mix(.05, .62, satin);
		fuzz *= 1. - satin;
		// A row of stitches along the edge.
		tone *= 1. - .22 * smoothstep(.55, .75, state.b) * (1. - smoothstep(.85, .95, state.b));
	} else if (part == 3) {
		if (p.y < 1.172 && abs(p.x) < .2) discard;
		tone = linen;
		rough = .74;
		grain = .12;
		fuzz = .05;
		float side = abs(p.x);
		if (below) {
			tone = woven(waistcoat, p);
			grain = .28;
			float line = p.y - 1.232 - side * 1.25;
			tone *= 1. - .5 * inside(abs(line + .004) - .0009);
			tone = mix(tone, tone * .4, inside(side - .0008));
			float knob = length(vec2(p.x + .010, mod(p.y, .046) - .023));
			tone = mix(tone, button * 1.3 + .01, inside(knob - .0055));
		} else if (p.y < 1.9 && side < .2) {
			if (pleats) {
				float pleat = fract(side * 82.);
				tone *= 1. - .20 * smoothstep(.70, 1., pleat) * step(.017, side) * step(side, .066);
			}
			tone *= 1. - .20 * inside(abs(side - .0165) - .0006);
			float knob = length(vec2(p.x, mod(p.y - 1.13, .062) - .031));
			vec3 stud = pleats ? vec3(.012) : linen * .80;
			tone = mix(tone, stud, inside(knob - (pleats ? .0046 : .0050)));
			gloss = mix(gloss, .8, inside(knob - .0046) * (pleats ? 1. : .3));
		}
		tone *= 1. - .10 * smoothstep(.4, .9, state.b);
	} else if (part == 4) {
		if (abs(p.x) < .03 && (crossed || (single && p.y < 1.08))) discard;
		tone = button;
		rough = .35;
		grain = 0.;
		gloss = .5;
		fuzz = 0.;
	} else if (part == 5) {
		if (below || p.y < 1.176) discard;
		tone = tie;
		grain = .10;
		rough = .52;
		gloss = .34;
		fuzz = .05;
		if (tie_print == 1) {
			float d = abs(fract((p.x + p.y * .92) / .026) - .5) * .026;
			tone = mix(tone, tie_ink, inside(d - .0052));
			tone = mix(tone, tie * .55, inside(abs(d - .0066) - .0005) * .8);
		} else if (tie_print == 2) {
			vec2 q = p / .0125;
			q.x += .5 * mod(floor(q.y), 2.);
			tone = mix(tone, tie_ink, inside(length(fract(q) - .5) * .0125 - .0021));
		} else if (tie_print == 3) {
			tone *= .80 + .35 * step(.5, fract(p.y / .0044)) * step(.25, fract(p.x / .0036));
			gloss = .04;
			fuzz = .3;
		}
	} else if (part == 6) {
		tone = handkerchief;
		rough = .7;
		grain = .1;
		tone *= 1. - .16 * inside(abs(fract(p.y * 180.) - .5) - .06);
	} else if (part == 7 || part == 8) {
		tone = part == 8 ? vec3(.012) : shoe;
		// The sock below the trousers.
		if (state.b > .5) tone = trousers * .6;
		rough = part == 8 || state.b > .5 ? .8 : .25;
		grain = 0.;
		gloss = part == 8 || state.b > .5 ? .05 : .8;
		fuzz = 0.;
	} else if (part == 9) {
		tone = linen;
		grain = .16;
		fuzz = .10;
		tone *= 1. - .25 * smoothstep(.45, .6, state.b);
	} else {
		tone = skin;
		rough = .55;
		grain = 0.;
		gloss = .12;
		fuzz = .05;
	}
	// The cloth lies along the pattern. Its direction follows from the layout.
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) n = -n;
	bare = n;
	if (grain > 0.) {
		vec3 a = dFdx(VERTEX);
		vec3 b = dFdy(VERTEX);
		vec2 u = dFdx(UV);
		vec2 v = dFdy(UV);
		vec3 t = a * v.y - b * u.y;
		float size = length(t);
		if (size > 1e-12) {
			t = normalize(t - n * dot(t, n));
			vec3 s = cross(n, t);
			vec4 small = texture(cloth, p * 11.);
			vec4 wide = texture(cloth, p * vec2(.9, .45) + .37);
			vec2 slope = ((small.rg * 2. - 1.) * .24 + (wide.rg * 2. - 1.) * .07) * grain;
			n = normalize(n + t * slope.x + s * slope.y);
			tone *= mix(1., .86 + .28 * small.b, grain * 1.4);
		}
	}
	float shade = part == 10 ? .96 : mix(.40, 1., state.g);
	if (!FRONT_FACING) tone *= part == 3 ? .6 : .30;
	NORMAL = n;
	ALBEDO = tone * shade;
	ROUGHNESS = rough;
	SPECULAR = .3 * gloss;
	AO = shade;
	AO_LIGHT_AFFECT = .4;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float turn = smoothstep(-.10, .25, dot(bare, LIGHT));
	float soft = clamp((nl + .18) / 1.18, 0., 1.) * turn;
	vec3 lamp = ATTENUATION * LIGHT_COLOR;
	// Skin is lit like the head above it.
	float wrap = clamp((nl + .30) / 1.30, 0., 1.);
	vec3 warm = mix(vec3(wrap * wrap), vec3(clamp(nl, 0., 1.)), vec3(.45, .82, .92));
	DIFFUSE_LIGHT += mix(vec3(soft), warm * 1.15, flesh) * lamp / PI;
	// Loose fibres catch the light at the rim, more of them in velvet.
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	SPECULAR_LIGHT += (ALBEDO * 1.7 + .005) * rim * fuzz * soft * lamp;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0., 1.);
	SPECULAR_LIGHT += (pow(nh, 9.) * .030 + pow(nh, 60.) * .15) * gloss * turn * lamp;
}

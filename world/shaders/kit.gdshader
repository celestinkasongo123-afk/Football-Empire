shader_type spatial;
render_mode cull_disabled;
// One surface for shirt, collar, shorts, socks, boots and gloves.
// UV: baked folds. UV2: tailoring space in metres. COLOR: r part and panel
// (part * 5 + panel) / 50, g looseness, b distance from the armhole, a cavity.
// Panels: 4 front, 3 back, 1 left, 2 right.
uniform float field_bounce = 0.;
uniform float waist_ease = 0.;
uniform sampler2D bake : filter_linear_mipmap_anisotropic;
uniform sampler2D cloth : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D prints : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 shirt : source_color = vec3(.1, .3, 1.);
uniform vec3 trim : source_color = vec3(1.);
uniform vec3 shorts : source_color = vec3(1.);
uniform bool civil = false;	// only the shirt, worn over trousers
uniform vec3 socks : source_color = vec3(.1, .3, 1.);
uniform vec3 ring : source_color = vec3(1.);
uniform vec3 leg_trim : source_color = vec3(1.);
uniform vec3 ink : source_color = vec3(1.);
uniform vec3 chest_ink : source_color = vec3(1.);
uniform vec3 short_ink : source_color = vec3(1.);
uniform vec3 boot : source_color = vec3(.9, .2, .1);
uniform vec3 boot_accent : source_color = vec3(1.);
uniform vec3 crest : source_color = vec3(1.);
uniform vec3 crest_ink : source_color = vec3(0.);
uniform int pattern = 0;
// Season kits. The pattern prints in weave_ink, which can be a second tone of
// the shirt. Sleeves and collar have their own colours.
uniform vec3 weave_ink : source_color = vec3(1.);
uniform vec3 accent : source_color = vec3(1.);
uniform vec3 arms : source_color = vec3(1.);
uniform vec3 collar : source_color = vec3(1.);
uniform float gauge = .078;	// width of one repeat in metres
uniform int sleeve_end = 0;	// 0 band and line, 1 none, 2 wide accent band, 3 two lines
uniform int piping = 0;	// lines along the top of the arm
uniform sampler2D brands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sponsor_sheet : filter_linear_mipmap_anisotropic, repeat_disable;
// Season kits print straight onto the design. Nothing is cut out around a print:
// a keyline follows the letters where the design below is loud.
uniform bool season_kit = false;
uniform bool loud = false;
uniform vec4 keyline : source_color = vec4(0.);
uniform bool raglan = false;	// the sleeve colour runs over the shoulders
uniform int neck = 0;	// 1 V insert below the collar
uniform bool arm_both = false;
uniform float badge_x = .076;	// maker and badge move out beside a centre stripe
uniform vec4 shoulder_brand = vec4(0.);
uniform vec2 shoulder_size = vec2(.05, .015);
uniform vec4 arm_brand = vec4(0.);
uniform vec2 arm_brand_size = vec2(.06, .02);
uniform int weave_style = 0;
uniform bool long_sleeves = false;
// Shorts panels, 0 to 4. Below zero is the plain cut with one side stripe.
uniform int cut = -1;
// Clear the print area when no ink reads on both colours of the strip.
uniform bool plain_print = false;
// Full colour badge or flag. mark_rect picks one from a shared sheet.
uniform sampler2D mark : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 mark_rect = vec4(0.);
uniform vec2 mark_size = vec2(1.);
uniform vec4 sponsor;
uniform vec4 badge;
uniform vec4 emblem;
uniform vec4 maker;
uniform vec2 sponsor_size = vec2(.25, .05);
// Flexion at each thigh and reach of each arm, from the animated skeleton.
uniform vec4 pull = vec4(0.);
// Chest twist, lateral bend, respiratory phase and airflow, sampled by replays.
uniform vec4 motion = vec4(0.);
uniform float dirt = 0.;
varying vec3 bare;
varying float sheen;
varying float fuzz;
varying vec3 state;
varying float cavity;

float inside(float d) {
	return clamp(.5 - d / max(fwidth(d), 1e-5), 0., 1.);
}

float strip(float x, float centre, float half_width) {
	return inside(abs(x - centre) - half_width);
}

// Clip every print before sampling the atlas. Compute gradients outside
// the branch so mip selection is stable along the edge of a patch.
float stamp(sampler2D sheet, vec4 rect, vec2 p, vec2 centre, vec2 size) {
	vec2 q = (p - centre) / size + .5;
	vec2 at = rect.xy + vec2(q.x, 1. - q.y) * rect.zw;
	vec2 dx = dFdx(at), dy = dFdy(at);
	if (rect.z <= 0. || any(greaterThan(abs(p - centre), size * .5))) return 0.;
	return textureGrad(sheet, at, dx, dy).r;
}

// The print and a soft border around it, read from a blurred copy of the sheet.
vec2 stamp_outlined(sampler2D sheet, vec4 rect, vec2 p, vec2 centre, vec2 size) {
	float ink_value = stamp(sheet, rect, p, centre, size);
	if (any(greaterThan(abs(p - centre), size * .5 + .0075))) return vec2(0.);
	vec2 q = (p - centre) / size + .5;
	vec2 at = rect.xy + vec2(q.x, 1. - q.y) * rect.zw;
	return vec2(ink_value, smoothstep(.10, .30, textureLod(sheet, at, 3.2).r));
}

vec4 seal(vec2 p, vec2 centre, float size) {
	if (mark_rect.z <= 0.) return vec4(0.);
	vec2 extent = size * mark_size;
	vec2 q = (p - centre) / extent + .5;
	vec2 span = mark_rect.zw * vec2(1., -1.);
	vec2 dx = dFdx(q) * span, dy = dFdy(q) * span;
	if (any(greaterThan(abs(p - centre), extent * .5))) return vec4(0.);
	q = clamp(q, .004, .996);
	return textureGrad(mark, mark_rect.xy + vec2(q.x, 1. - q.y) * mark_rect.zw, dx, dy);
}

// Plain cloth behind the chest print and the back number.
float clear_print(vec2 p, bool front) {
	if (!front) return inside(max(abs(p.x) - .142, abs(p.y - 1.272) - .175));
	if (sponsor.z > 0.) return inside(max(abs(p.x) - sponsor_size.x * .5 - .012, abs(p.y - 1.236) - sponsor_size.y * .5 - .013));
	return inside(max(abs(p.x) - .062, abs(p.y - 1.262) - .062));
}

vec2 cell_noise(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
}

// Backs carry a number, so loud designs leave whole stripes or hoops out there
// instead of being cut.
float back_cover(vec2 p) {
	if (pattern == 7 || pattern == 17 || pattern == 36 || pattern == 11) {
		float middle = (floor(p.x / gauge + .25) + .25) * gauge;
		return 1. - step(abs(middle) - gauge * .25, .142) * step(1.098, p.y);
	}
	if (pattern == 34 || pattern == 32) {
		float middle = (floor((p.y - .905) / (gauge * 1.35)) + .5) * gauge * 1.35 + .905;
		return step(middle + gauge * .34, 1.115);
	}
	return loud ? smoothstep(1.125, 1.02, p.y) : 1.;
}

// Thin shards of light with a soft wedge on one side.
float splinters(vec2 p) {
	vec2 q = p / (gauge * 1.15);
	vec2 c = floor(q);
	float out_cover = 0.;
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
		vec2 at = c + vec2(float(i), float(j));
		vec2 r = cell_noise(at);
		vec2 r2 = cell_noise(at + 31.7);
		vec2 d = q - at - r2;
		vec2 way = vec2(cos(r.x * 6.28), sin(r.x * 6.28));
		float along = dot(d, way);
		float across = dot(d, vec2(-way.y, way.x));
		float reach = .38 + .55 * r2.y;
		float on = step(abs(along), reach);
		// Lines taper to a point and the wedges glow from one end.
		float taper = 1. - abs(along) / reach;
		float line = inside((abs(across) - .016 * sqrt(max(taper, 0.))) * gauge) * on;
		float room = (reach - along) * .34;
		float wedge = step(.30, r.y) * on * step(0., across) * step(across, room) * pow(max(0., 1. - across / max(room, .001)), .6) * smoothstep(-reach, reach, along) * .80;
		out_cover = max(out_cover, max(line * .95, wedge));
	}
	return out_cover;
}

// Large overlapping panels, each with its own direction of light.
float panels(vec2 p) {
	float sum = 0.;
	for (int k = 0; k < 6; k++) {
		vec2 r = cell_noise(vec2(float(k) + gauge * 900., 3.1));
		vec2 r2 = cell_noise(vec2(float(k) * 1.7, gauge * 700.));
		float a = (r.x - .5) * 2.4;
		vec2 d = p - vec2((r2.x - .5) * .36, .95 + r2.y * .45);
		vec2 q = vec2(d.x * cos(a) + d.y * sin(a), -d.x * sin(a) + d.y * cos(a));
		vec2 half_size = vec2(.055 + .075 * r.y, .08 + .10 * r2.x);
		float on = inside(max(abs(q.x) - half_size.x, abs(q.y) - half_size.y));
		float ribs = .72 + .28 * strip(fract(q.x / .0105), .5, .30);
		sum = mix(sum, (.25 + .75 * (q.x / half_size.x * .5 + .5)) * ribs, on * .8);
	}
	return sum;
}

// Designs that change from season to season.
float season_pattern(vec2 p, bool front, float open) {
	float side = abs(p.x);
	float mist = texture(cloth, p * .9 + .17).a;
	if (pattern == 35) return splinters(p) * open;
	if (pattern == 36) {
		// Stripes whose edges break into blocks.
		vec2 cell = vec2(floor(p.x / (gauge * .25)), floor(p.y / .019));
		float shift = (cell_noise(cell).x - .5) * step(.62, cell_noise(cell + 9.3).y) * .44;
		return strip(fract(p.x / gauge + .25 + shift), .5, .25) * (1. - .45 * step(.88, cell_noise(cell + 4.1).x)) * open;
	}
	if (pattern == 37) {
		// A centre stripe that dissolves into fine lines.
		float core = gauge * .36;
		float fade = 1. - smoothstep(core, core * 1.95, side);
		float lines = strip(fract(side / .0062), .5, .5 * fade);
		float gap = sponsor.z > 0. && front ? 1. - inside(abs(p.y - 1.236) - sponsor_size.y * .5 - .014) : 1.;
		return front ? max(inside(side - core), lines * step(side, core * 1.95)) * gap : 0.;
	}
	if (pattern == 38) return panels(p) * open;
	if (pattern == 17) {
		// Stripes that dissolve towards the hem.
		float stripe = strip(fract(p.x / gauge + .25), .5, .25 * smoothstep(.90, 1.30, p.y) + .02);
		return front ? stripe * smoothstep(.93, 1.12, p.y) : 0.;
	}
	if (pattern == 18) {
		float bolt = fract((p.y + abs(fract(p.x / (gauge * 1.3)) - .5) * gauge * .9) / gauge);
		return strip(bolt, .5, .13) * open;
	}
	if (pattern == 19) {
		// Triangular facets, each in its own depth of tone.
		vec2 q = vec2(p.x + p.y * .5, p.y * .9) / (gauge * .95);
		vec2 c = floor(q);
		float upper = step(1., fract(q.x) + fract(q.y));
		float tone = cell_noise(c * 2. + upper).x;
		return (tone * tone * .9 + .05) * open;
	}
	if (pattern == 20) return strip(fract((p.y + sin(p.x * 21.) * .013 + sin(p.x * 9. + p.y * 6.) * .012) / gauge), .5, .17) * open;
	if (pattern == 21) {
		// The stripe stops cleanly above and below the sponsor.
		float gap = sponsor.z > 0. && front ? 1. - inside(abs(p.y - 1.236) - sponsor_size.y * .5 - .014) : 1.;
		return front ? strip(p.x, 0., gauge * .62) * gap : 0.;
	}
	if (pattern == 22) {
		// Broad brush marks across the body.
		float drag = texture(cloth, vec2(p.x * .35 + p.y * .2, p.y * 4.5)).a;
		float band = p.y + p.x * .55 - 1.16;
		return smoothstep(.46, .56, drag + .32 - abs(band) * 2.4) * open;
	}
	if (pattern == 23) {
		vec2 q = vec2(p.x / gauge, p.y / (gauge * 1.7));
		vec2 f = abs(fract(q) - .5);
		float body = inside((f.x + f.y - .40) * gauge);
		float line = strip(abs(fract(q.x + q.y) - .5), .0, .018);
		return max(body * .75 * mod(floor(q.x) + floor(q.y), 2.), line) * open;
	}
	if (pattern == 24) {
		vec2 q = p / .0135;
		float size = .52 * smoothstep(1.30, .92, p.y);
		return inside((length(fract(q) - .5) - size) * .0135) * open;
	}
	if (pattern == 25) {
		float hill = sin(p.x * 17. + 1.3) + sin(p.y * 13. + p.x * 8.) + sin((p.x - p.y) * 11.) * .8 + mist * 1.1;
		return strip(fract(hill * 2.2), .5, .10) * open;
	}
	if (pattern == 26) return inside((front ? 1.392 : 1.462) + side * .10 - p.y);
	if (pattern == 27) {
		// Hugs the flank and stays clear of the sponsor and the badges.
		float curve = .178 - .034 * cos((p.y - 1.02) * 13.);
		return inside(curve - side) * step(p.y, 1.318);
	}
	if (pattern == 28) return front ? max(strip(p.y, 1.236, sponsor.z > 0. ? sponsor_size.y * .5 + .020 : .044), 0.) : 0.;
	if (pattern == 29) {
		// Veins of stone.
		float grain = texture(cloth, p * vec2(1.1, .8) + .4).a * .7 + texture(cloth, p * 2.6).a * .3;
		return (1. - smoothstep(.004, .040, abs(grain - .50))) * .85 * open + (1. - smoothstep(.002, .016, abs(grain - .60))) * .5 * open;
	}
	if (pattern == 30) return smoothstep(-.06, .10, (1.17 - p.y) + p.x * .42) * open;
	if (pattern == 31) return front ? max(max(strip(p.x, -.170, .0085), strip(p.x, -.155, .0048)), strip(p.x, -.1455, .0025)) : 0.;
	if (pattern == 32) {
		// Each hoop is thinner than the one below, and the last ones are left out.
		float hoop = floor((p.y - .905) / (gauge * 1.35));
		float middle = (hoop + .5) * gauge * 1.35 + .905;
		float thick = .25 * smoothstep(1.34, 1.00, middle);
		return strip(fract((p.y - .905) / (gauge * 1.35)), .5, thick) * step(.055, thick) * open;
	}
	if (pattern == 34) return strip(fract((p.y - .905) / (gauge * 1.35)), .5, .25) * open;
	return 0.;
}

// The ten match strips. Returns how much trim colour covers the shirt.
float weave_pattern(vec2 p, bool front) {
	float side = abs(p.x);
	float open = season_kit ? (front ? 1. : back_cover(p)) : 1. - clear_print(p, front);
	// Badges keep a plain field on the busiest strips.
	if (front && !season_kit && (pattern == 7 || pattern == 10 || pattern == 16)) open *= 1. - inside(length((p - vec2(.076, 1.352)) * vec2(1., .92)) - .041);
	if (pattern == 7) return strip(fract(p.x / gauge + .25), .5, .25) * open;
	if (pattern == 8) return front ? strip((p.x + (p.y - (season_kit ? 1.162 : 1.19)) * .86) / 1.319, 0., season_kit ? .036 : .042) * (sponsor.z > 0. ? open : 1.) : 0.;
	if (pattern == 9) return front ? inside(-p.x) * (plain_print ? open : 1.) : 0.;
	if (pattern == 10) {
		vec2 cell = floor(p / .052 + vec2(.5, 0.));
		float odd = mod(cell.x + cell.y, 2.);
		return odd * open * mix(.26, 1., step(p.y, 1.12));
	}
	if (pattern == 11) return strip(fract(p.x / .026), .5, .055) * .75;
	if (pattern == 12) {
		if (!front) return 0.;
		float v = p.y - side * .72;
		float row = fract(v / .066);
		return strip(row, .5, .20) * mix(.24, 1., step(p.y, 1.185)) * open;
	}
	if (pattern == 13) return front ? max(strip(p.x, -.112, .0095), strip(p.x, -.142, .0095)) : 0.;
	if (pattern == 14) return pow(clamp((1.34 - p.y) / .46, 0., 1.), 2.2) * .88;
	if (pattern == 15) return front && (p.x < 0.) != (p.y < 1.150) ? (plain_print ? open : 1.) : 0.;
	if (pattern == 16) return strip(fract(p.y / .034), .5, .20) * mix(.22, 1., step(p.y, .985)) * open;
	return season_pattern(p, front, open);
}

// Half width of the pattern pieces, so side trims follow the seams.
float shirt_side(float y) {
	return y < 1.16 ? mix(.160, .211, smoothstep(1.16, .87, y)) : .160 + .030 * smoothstep(1.16, 1.31, y);
}

float shorts_side(float y) {
	return mix(.229, .167, smoothstep(.74, 1.06, y));
}

float sublimation(vec2 p) {
	// Tone-on-tone textures that only read up close.
	if (weave_style == 1) return strip(fract((p.x + p.y * .6) * 24.), .5, .22);
	if (weave_style == 2) return strip(fract((p.y - abs(fract(p.x * 9.) - .5) * .06) * 22.), .5, .25);
	if (weave_style == 3) return step(.5, fract(p.x * 28.)) * step(.5, fract(p.y * 28.));
	if (weave_style == 4) return smoothstep(1.36, .92, p.y) * 1.3;
	if (weave_style == 5) return strip(fract(p.x * 34.), .5, .12);
	return 0.;
}

// Oblique tension folds from the waist and across the front of each
// thigh. UV2 is in tailoring metres and follows the player through a stride.
vec2 tension(float x) {
	float right = smoothstep(-.055, .055, x);
	return vec2(mix(pull.x, pull.y, right), mix(pull.z, pull.w, right));
}

vec2 gather(vec2 p, bool shirt_panel) {
	float x = abs(p.x);
	float side = smoothstep(.025,.13,x);
	float y = p.y + (shirt_panel ? -.24 : .16) * x;
	float zone = shirt_panel ? smoothstep(.91,.98,p.y) * (1. - smoothstep(1.02,1.25,p.y))
	                         : smoothstep(.69,.75,p.y) * (1. - smoothstep(.78,.91,p.y));
	float phase = y * (shirt_panel ? 86. : 113.) + 1.3 * sin(x * 24. + y * 12.) + p.x * 6.;
	vec2 load = tension(p.x);
	// Diagonal folds move with the twist and fall flatter on the long side.
	float stretch = clamp(.52 * load.y + 2.3 * p.x * motion.y, -.35, 1.);
	phase += shirt_panel ? 23. * motion.x * p.x - 2.4 * stretch : 1.9 * load.x;
	float depth = shirt_panel ? 1. - .65 * stretch : .85 + .67 * abs(load.x);
	return vec2(sin(phase),cos(phase)) * zone * (.32 + .68 * side) * depth;
}

void vertex() {
	state = COLOR.rgb;
	cavity = COLOR.a;
	int part_of = int(round(COLOR.r * 50.)) / 5;
	int panel_of = int(round(COLOR.r * 50.)) - part_of * 5;
	if (part_of == 0 && panel_of > 2) {
		// A shirt hangs from the chest and the shoulder blades, it does not cling to the
		// waist. Soft folds run down from there and gather above the hem.
		vec3 aside = normalize(vec3(VERTEX.x, 0., VERTEX.z + .0001));
		float hang = smoothstep(1.26, 1.09, UV2.y) * smoothstep(.86, .93, UV2.y);
		float turn = atan(VERTEX.x, VERTEX.z);
		float drape = sin(turn * 7. + UV2.y * 9.) * .6 + sin(turn * 13. - UV2.y * 5. + 1.7) * .4;
		VERTEX += aside * hang * (.0150 + waist_ease + .0075 * drape * smoothstep(1.24, .96, UV2.y));
		VERTEX += aside * .0038 * gather(UV2,true).x;
		float lift = tension(UV2.x).y * smoothstep(.012, .158, abs(UV2.x));
		float ribs = smoothstep(1.03, 1.29, UV2.y) * (1. - smoothstep(1.31, 1.46, UV2.y));
		float inhale = .5 + .5 * sin(motion.z);
		VERTEX += aside * ribs * inhale * (.004 + .003 * motion.w);
		VERTEX.y += .013 * lift * (1. - smoothstep(1.02, 1.36, UV2.y));
		VERTEX.y += .0025 * inhale * ribs;
	} else if (part_of == 1) {
		// Shorts end wide around the thigh.
		float middle = sign(VERTEX.x) * .10;
		vec3 aside = normalize(vec3(VERTEX.x - middle, 0., VERTEX.z + .0001));
		VERTEX += aside * smoothstep(.90, .72, UV2.y) * .0060;
		VERTEX += aside * .0026 * gather(UV2,false).x;
		float bend = tension(UV2.x).x;
		float hem = (1. - smoothstep(.635, .84, UV2.y)) * smoothstep(.012, .075, abs(UV2.x));
		// Draw up the leading edge without tightening the opening on the thigh.
		VERTEX.y += hem * (.009 * abs(bend) - .007 * bend * aside.z);
		VERTEX += aside * hem * abs(bend) * .003;
	}
	float loose = COLOR.g * motion.w;
	if (loose > .001) {
		float wave = sin(VERTEX.y * 23. + VERTEX.x * 9. - motion.z * 3.4) + .6 * sin(VERTEX.x * 31. + VERTEX.z * 14. + motion.z * 4.6);
		// Cloth and its turned-in lining face opposite ways, so both move along a
		// shared direction. Following the normal let the lining swing into view.
		int piece = int(round(COLOR.r * 50.)) / 5;
		bool sleeve = piece == 0 && COLOR.b > .5;
		float middle = piece == 1 ? sign(VERTEX.x) * .10 : 0.;
		vec3 away = sleeve ? vec3(0., 0., 1.) : normalize(vec3(VERTEX.x - middle, 0., VERTEX.z + .0001));
		VERTEX += away * wave * loose * .0042;
		VERTEX.z += loose * .010 * (1. + .4 * wave);
	}
}

void fragment() {
	int packed = int(round(state.r * 50.));
	int part = packed / 5;
	int panel_id = packed - part * 5;
	if (civil && part != 0 && !(part == 4 && UV2.y > 1.2)) discard;
	float seam = (state.b - .5) * .2;
	vec2 p = UV2;
	vec4 folds = part == 4 ? vec4(.5,.5,1.,0.) : texture(bake, UV);
	bool body_panel = panel_id > 2;
	bool front = panel_id == 4;
	vec3 colour = shirt;
	float rough = .78;
	float depth = 1.;
	float fine = .5;
	float shine = .22;
	vec2 weave_uv = p * 3.1;
	float ink_cover = 0.;

	if (part == 0) {
		float tone = sublimation(p) * (pattern >= 17 ? .5 : 1.);
		if (body_panel) {
			float side = abs(p.x);
			float trimmed = 0.;
			if (pattern == 0) {
				// A broad V band with a hairline below. The yoke keeps the shirt colour.
				float v = p.y - side * 1.05;
				trimmed = max(strip(v, 1.372, .0125), strip(v, 1.346, .0032)) * (front ? 1. : 0.);
			} else if (pattern == 1) {
				trimmed = max(inside(1.402 - p.y - side * .10), strip(p.y + side * .10, 1.386, .004));
			} else if (pattern == 3) {
				trimmed = front ? max(strip(p.x, 0., .042), strip(side, .058, .005)) : 0.;
				// The stripe breaks for a sponsor so the name keeps one background.
				if (sponsor.z > 0.) trimmed *= 1. - inside(abs(p.y - 1.236) - .036);
			} else if (pattern == 4) {
				trimmed = front ? max(strip(p.y, 1.236, .046), max(strip(p.y, 1.172, .005), strip(p.y, 1.300, .005))) : 0.;
			} else if (pattern == 5) {
				trimmed = strip(fract((p.y - .905) / .128), .5, .21);
				// Plain cloth behind the prints: number on the back, crest and sponsor in front.
				if (!front) trimmed *= 1. - inside(max(side - .142, abs(p.y - 1.272) - .175));
				else trimmed *= 1. - max(inside(1.296 - p.y), inside(max(side - sponsor_size.x * .5 - .014, abs(p.y - 1.236) - .040)));
			}
			if (pattern >= 7) trimmed = weave_pattern(p, front);
			colour = mix(shirt, pattern >= 7 ? weave_ink : trim, trimmed);
			if (pattern == 28 && front) colour = mix(colour, accent, strip(abs(p.y - 1.236), (sponsor.z > 0. ? sponsor_size.y * .5 + .020 : .044) + .007, .0028));
			if (pattern == 21 && front) colour = mix(colour, accent, strip(side, gauge * .62 + .009, .0035) * (1. - inside(abs(p.y - 1.236) - sponsor_size.y * .5 - .014)));
			if (raglan) {
				float over = side - .070 - (1.470 - p.y) * .62;
				colour = mix(colour, arms, inside(-over) * inside(1.300 - p.y));
				colour = mix(colour, accent, strip(over, 0., .0016) * inside(1.300 - p.y));
			}
			if (neck == 1 && front) {
				float vee = p.y - 1.414 - side * 1.85;
				colour = mix(colour, collar, inside(-vee));
				colour = mix(colour, accent, strip(vee, -.004, .0022));
			}
			colour *= 1. + (tone * .13 - .03) * (dot(shirt, vec3(1.)) > .25 ? -1. : 3.);
			// Breathable side panels with piping.
			float edge = shirt_side(p.y) - side;
			float below = inside(seam + .006);
			colour = mix(colour, colour * .78, inside(edge - .030) * below * inside(p.y - 1.318));
			colour = mix(colour, trim, strip(edge, .030, .0022) * below * inside(p.y - 1.318) * .9);
			colour = mix(colour, trim, inside(p.y - .884) * .9);
			// Set-in sleeves: the seam is cut per pixel, not per triangle.
			bool full = pattern == 1 || pattern == 2 || pattern == 13 || pattern == 15;
			colour = mix(colour, full ? trim : pattern >= 7 ? arms : shirt, inside(-seam) * (full || pattern >= 5 ? 1. : 0.));
			colour *= 1. - .22 * strip(seam, 0., .0012);
			if (front) {
				float print = 0.;
				if (sponsor.z > 0.) {
					vec2 worn = stamp_outlined(sponsor_sheet, sponsor, p, vec2(0., 1.236), sponsor_size);
					colour = mix(colour, keyline.rgb, worn.y * keyline.a);
					print = worn.x;
				}
				if (shoulder_brand.z > 0.) print = max(print, stamp(brands, shoulder_brand, vec2(abs(p.x) * (p.x < 0. ? -1. : 1.), p.y), vec2(p.x < 0. ? -.112 : .112, 1.408), shoulder_size));
				print = max(print, stamp(brands, maker, p, vec2(.002 - badge_x, 1.352), vec2(.034)));
				// Club shirts carry a sponsor, national shirts a chest number.
				if (sponsor.z <= 0.) print = max(print, stamp(letters, vec4(.765, .01, .225, .30), p, vec2(0., 1.262), vec2(.094, .100)));
				vec2 at = vec2(badge_x, 1.352);
				float drawn = mark_rect.z > 0. ? 0. : 1.;
				float rim = stamp(prints, badge, p, at, vec2(.064, .076)) * drawn;
				float field = stamp(prints, badge, p, at, vec2(.055, .066)) * drawn;
				float sign_cover = stamp(prints, emblem, p, at + vec2(0., .001), vec2(.036, .040)) * field;
				colour = mix(colour, chest_ink, print);
				colour = mix(colour, crest_ink, rim);
				colour = mix(colour, crest, field);
				colour = mix(colour, crest_ink, sign_cover);
				vec4 worn = seal(p, at, .072);
				colour = mix(colour, worn.rgb, worn.a);
				ink_cover = max(max(print, rim), worn.a);
			} else {
				float print = stamp(letters, vec4(0., 0., .75, 1.), p, vec2(0., 1.272), vec2(.33, .33));
				colour = mix(colour, ink, print);
				ink_cover = print;
			}
		} else {
			bool full = pattern == 1 || pattern == 2 || pattern == 13 || pattern == 15;
			colour = full ? trim : pattern >= 7 ? arms : shirt;
			colour *= 1. + (tone * .10 - .02) * (dot(colour, vec3(1.)) > .25 ? -1. : 3.);
			vec3 other = full ? shirt : trim;
			if (pattern == 5) colour = mix(colour, trim, strip(fract(p.y * 2.2 + .1), .5, .21));
			if (pattern == 34) colour = mix(colour, weave_ink, strip(fract(p.y / (gauge * 1.35)), .5, .25));
			if (sleeve_end == 0) {
				colour = mix(colour, other, inside(.672 - p.y));
				colour = mix(colour, other, strip(p.y, .640, .008));
			} else if (sleeve_end == 2) {
				colour = mix(colour, accent, inside(.700 - p.y));
				colour = mix(colour, other, strip(p.y, .703, .0035));
			} else if (sleeve_end == 3) {
				colour = mix(colour, other, max(strip(p.y, .668, .0045), strip(p.y, .686, .0045)));
			}
			if (piping > 0) {
				float along = abs(p.x);
				colour = mix(colour, piping > 1 ? accent : other, piping == 1 ? strip(along, 0., .030) : strip(along, .026, .011));
			}
			// League patch on the outside of each arm.
			vec2 q = vec2(p.x * .46, -p.y * .265);
			bool advert = arm_brand.z > 0. && (panel_id == 1 || arm_both);
			float patch_cover = stamp(prints, badge, q, vec2(0., -.108), vec2(.050, .058)) * (advert ? 0. : 1.);
			colour = mix(colour, vec3(.95), patch_cover);
			colour = mix(colour, vec3(.05, .09, .22), stamp(prints, emblem, q, vec2(0., -.108), vec2(.030, .033)) * patch_cover);
			ink_cover = patch_cover;
			if (advert) {
				float worn_brand = stamp(brands, arm_brand, q, vec2(0., -.108), arm_brand_size);
				vec3 plate = arms;
				if (pattern == 34) colour = mix(colour, plate, inside(abs(q.y + .108) - arm_brand_size.y * .5 - .008));
				colour = mix(colour, dot(plate, vec3(.3, .6, .1)) > .32 ? vec3(.02, .03, .06) : vec3(1.), worn_brand);
				ink_cover = worn_brand;
			}
		}
	} else if (part == 1) {
		colour = shorts;
		float side = abs(p.x);
		float edge = shorts_side(p.y) - side;
		vec3 half_tone = mix(shorts, leg_trim, .26);
		if (cut < 1) {
			colour = mix(colour, leg_trim, inside(edge - .024));
			colour = mix(colour, leg_trim, strip(edge, .034, .0022));
		} else if (cut == 1) {
			// Slash opening upwards from the hem.
			colour = mix(colour, half_tone, inside(edge - (.905 - p.y) * .52));
			colour = mix(colour, leg_trim, inside(edge - (.845 - p.y) * .52));
		} else if (cut == 2) {
			colour = mix(colour, half_tone, inside(edge - .052));
			colour = mix(colour, leg_trim, inside(edge - .026));
		} else if (cut == 3) {
			colour = mix(colour, leg_trim, inside(edge - .020) * inside(.862 - p.y));
			colour = mix(colour, leg_trim, strip(p.y, .862, .0125));
		} else {
			vec2 cell = floor(vec2(edge, p.y) / .021);
			float odd = mod(cell.x + cell.y, 2.);
			colour = mix(colour, mix(half_tone, leg_trim, odd), inside(edge - .063) * inside(p.y - .861));
		}
		if (front) {
			float print = stamp(letters, vec4(.765, .34, .225, .30), p, vec2(.118, .742), vec2(.070, .075));
			// The badge takes the maker's place on the other leg.
			if (mark_rect.z <= 0.) print = max(print, stamp(brands, maker, p, vec2(-.122, .742), vec2(.030)));
			colour = mix(colour, short_ink, print);
			vec4 worn = seal(p, vec2(-.118, .744), .058);
			colour = mix(colour, worn.rgb, worn.a);
			ink_cover = max(print, worn.a);
		}
	} else if (part == 2) {
		colour = trim;
		colour = pattern == 1 ? shirt : pattern >= 7 ? collar : trim;
		depth = 0.;
	} else if (part == 3 || part == 4) {
		colour = part == 4 ? ring : socks;
		if (part == 3) {
			colour = mix(colour, ring, max(strip(p.y, .398, .0055), strip(p.y, .379, .0055)));
			colour = mix(colour, ring, stamp(brands, maker, vec2(p.x * .36, p.y), vec2(0., .325), vec2(.030)));
			colour *= mix(1., .90, folds.a);
		}
		weave_uv = vec2(p.x * 1.4, p.y * 3.4);
		fine = .7;
		rough = .9;
	} else if (part == 5) {
		// Knitted upper, moulded heel and an original split-chevron flash.
		float heel = inside(-.028 - p.y + abs(p.x) * .25);
		float flash_line = p.y * 1. + abs(p.x) * .9;
		float flash = strip(flash_line, -.066, .0075) + strip(flash_line, -.090, .0055) + strip(flash_line, -.110, .0038);
		colour = mix(boot, boot * .62, heel * .55);
		colour = mix(colour, boot_accent, clamp(flash, 0., 1.) * smoothstep(.012, .020, abs(p.x)));
		colour = mix(colour, boot * .45, smoothstep(-.170, -.196, p.y) * .5);
		float laces = folds.a * step(abs(p.x), .028) * step(p.y, -.034) * step(-.150, p.y);
		colour = mix(colour, boot_accent, laces);
		fine = .12;
		rough = .36;
		shine = .5;
		weave_uv = p * 9.;
	} else if (part == 6) {
		colour = mix(boot_accent, vec3(.08), .25);
		rough = .3;
		shine = .5;
		depth = 0.;
	} else {
		bool cuff = p.x < -.014;
		float ridge = strip(fract(p.x * 58.), .5, .36);
		colour = cuff ? ring : mix(shirt, vec3(.96), .82);
		colour *= cuff ? 1. : mix(.84, 1., ridge);
		depth = 0.;
		fine = .3;
		rough = .7;
	}

	vec4 small = texture(cloth, weave_uv);
	vec3 crumple = vec3(texture(cloth, weave_uv * vec2(.52, .30) + .31).rg * 2. - 1., 0.);
	float weave = texture(cloth, weave_uv * 5.3).b;
	vec2 slope = (folds.rg * 2. - 1.) * depth * 1.05;
	if (part == 1 || (part == 0 && body_panel)) {
		vec2 fold = gather(p,part == 0);
		slope += vec2(.048 * sign(p.x),-.16) * fold.y;
		colour *= 1. + .09 * fold.x;
		// Twin needle hems, filtered out before they can shimmer at distance.
		float hem = p.y - (part == 0 ? .915 : .708);
		float stitch = strip(hem,.0,.00085) + strip(hem,.004,.00085);
		colour *= 1. - .18 * stitch * (1. - smoothstep(.001,.004,fwidth(hem)));
	}
	float loose_amount = (part <= 1 ? .42 + .38 * state.g : .10) * fine * 2.;
	slope += crumple.xy * loose_amount * .44 + (small.rg * 2. - 1.) * loose_amount * .30;
	vec3 n = normalize(NORMAL * sqrt(max(.06, 1. - min(dot(slope, slope), .94))) + TANGENT * slope.x + BINORMAL * slope.y);
	// The rolled cuff has no usable tangent UVs for the normal map.
	// Shade its knitted ribs in tailoring space.
	if (part == 4) {
		n = normalize(NORMAL);
		float ribs = p.x * 92.;
		colour *= 1. - .065 * (1. - smoothstep(.20, .50, fwidth(ribs))) * (.5 + .5 * cos(ribs * TAU));
	}
	bare = FRONT_FACING ? NORMAL : -NORMAL;
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = n;
	float shade = mix(.42, 1., cavity) * mix(.82, 1., folds.b);
	colour *= mix(.90, 1.05, weave * fine + (1. - fine) * .6);
	if (part <= 1) colour *= 1. - .22 * folds.a * (1. - ink_cover);
	if (!FRONT_FACING) colour *= .38;
	if (dirt > 0.) {
		float mud = smoothstep(.58, .85, texture(cloth, p * 1.7 + .2).a + dirt * .5 - .25) * dirt;
		colour = mix(colour, vec3(.14, .11, .05), mud * (part == 0 ? .5 : .75));
	}
	// Dyed polyester never reaches full screen white or pure primaries.
	ALBEDO = mix(vec3(dot(colour, vec3(.3, .55, .15))), colour, .90) * .74 * mix(.72, 1., shade);
	ROUGHNESS = mix(rough, .55, ink_cover * .5);
	SPECULAR = shine;
	sheen = shine;
	fuzz = part <= 1 ? .16 : .06;
	AO = shade;
	AO_LIGHT_AFFECT = .35;
}

void light() {
	// Fade out just before the garment turns away from the lamp. A shadow map
	// cannot follow every fold there and would leave hard edged patches.
	float turn = smoothstep(-.04, .34, dot(bare, LIGHT));
	float nl = clamp((dot(NORMAL, LIGHT) + .10) / 1.10, 0., 1.) * turn;
	vec3 lamp = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += nl * lamp + field_bounce * .65 * (1. - nl) * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float a = ROUGHNESS * ROUGHNESS;
	float tight = 2. / max(a * a, .004) - 1.;
	float edge = pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0., 1.), tight) * (tight + 2.) * .125 * mix(.16 * sheen, 1., edge) * nl * lamp;
	// Loose fibres catch light along the outline.
	SPECULAR_LIGHT += fuzz * pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 4.) * turn * ALBEDO * lamp;
}

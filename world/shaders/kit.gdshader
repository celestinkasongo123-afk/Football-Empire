shader_type spatial;
render_mode cull_disabled;
// One surface for shirt, collar, shorts, socks, boots and gloves.
// UV: baked folds. UV2: tailoring space in metres. COLOR: r part and panel
// (part * 5 + panel) / 50, g looseness, b distance from the armhole, a cavity.
// Shirt panels: 4 front, 3 back, 1 left, 2 right. On boots b holds
// ankle-relative height. Panels 0/3 are the uppers, 1/2 the lace/eyelet.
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
uniform int ankle_tape = 0;
uniform int boot_style = 0;
uniform bool raised_laces = false;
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
uniform int sleeve_length = 0;
uniform vec2 elbows = vec2(0.);
uniform int wrist_tape = 0;
uniform int shirt_fit = 0;
uniform bool captain = false;
uniform vec3 band_color : source_color = vec3(1.,.63,.06);
uniform bool tucked = false;
// Shorts panels, 0 to 4. Below zero is the plain cut with one side stripe.
uniform int cut = -1;
// Clear the print area when no ink reads on both colours of the strip.
uniform bool plain_print = false;
// Full colour badge or flag. mark_rect picks one from a shared sheet.
uniform sampler2D mark : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 mark_rect = vec4(0.);
uniform vec2 mark_size = vec2(1.);
uniform vec4 sponsor;
uniform bool chest_number = true;
uniform vec4 badge;
uniform vec4 emblem;
uniform vec4 maker;
uniform vec2 sponsor_size = vec2(.25, .05);
// Flexion at each thigh and reach of each arm, from the animated skeleton.
uniform vec4 pull = vec4(0.);
// Chest twist, lateral bend, respiratory phase and airflow, sampled by replays.
uniform vec4 motion = vec4(0.);
// How far the tail of the shirt, both legs and both sleeves swing, and how restless they are.
// See world/drape.gd.
uniform vec3 hang_by[5];
uniform float live = 0.;
uniform vec4 condition = vec4(0.);
varying vec3 bare;
varying float sheen;
varying float fuzz;
varying vec3 state;
varying float cavity;
varying vec2 ripple;	// slope of the waves that run through moving cloth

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

// Folds fan out from each armpit. The upper crease stretches first
// when signalling, then the steeper fold down the side of the ribs.
// The two channels describe displacement and the corresponding slope.
vec2 chest_fold(vec2 p) {
	float x = abs(p.x);
	float reach = clamp(tension(p.x).y,0.,1.);
	float side = smoothstep(.028,.132,x) * (1. - smoothstep(.152,.191,x));
	float y = p.y - 1.315 - .040 * reach;
	float distance_ = .174 - x;
	float a = (y + (.53 + .66 * reach) * distance_ + .017 * sin(p.x * 14. + motion.x * 3.)) * 62.;
	float b = (y - .044 + (.23 + .27 * reach) * distance_) * 84.;
	vec2 arc = vec2(a,b);
	vec2 w = exp(-arc*arc) - .56 * exp(-(arc + 1.68)*(arc + 1.68));
	vec2 slope = -2. * arc * exp(-arc*arc) + 1.12 * (arc + 1.68) * exp(-(arc + 1.68)*(arc + 1.68));
	return vec2(w.x + .68*w.y,slope.x + .8*slope.y) * side * (.84 + .31 * reach);
}

// Cloth that is blown against the body stays there, on the other side it stands off.
vec3 swung(vec3 way, vec3 aside) {
	float out_ = dot(way, aside);
	return way - aside * (out_ < 0. ? out_ * .84 : -out_ * .30);
}

void vertex() {
	ripple = vec2(0.);
	state = COLOR.rgb;
	cavity = COLOR.a;
	int part_of = int(round(COLOR.r * 50.)) / 5;
	int panel_of = int(round(COLOR.r * 50.)) - part_of * 5;
	if (part_of == 0 && panel_of > 2) {
		// A shirt hangs from the chest and the shoulder blades, it does not cling to the
		// waist. Soft folds run down from there and gather above the hem.
		vec3 aside = normalize(vec3(VERTEX.x, 0., VERTEX.z + .0001));
		float pinned = tucked ? smoothstep(1.04,1.113,UV2.y) : 1.;
		float hang = (tucked ? .4 : 1.)*(1.-smoothstep(1.09,1.26,UV2.y))*smoothstep(.86,.93,UV2.y)*pinned;
		float ease = shirt_fit == 1 ? -.014 : shirt_fit == 2 ? .018 : 0.;
		float drape_zone = 1.-smoothstep(1.12,1.50,UV2.y);
		VERTEX += aside*ease*drape_zone*pinned*(tucked ? smoothstep(1.080,1.162,UV2.y) : 1.);
		if (tucked) {
			float roll = sin(28.*UV2.x+motion.x*3.+4.*UV2.y)+.5*sin(53.*UV2.x);
			VERTEX += aside*(.006+.004*roll)*smoothstep(1.046,1.087,UV2.y)*(1.-smoothstep(1.094,1.158,UV2.y));
		}
		float turn = atan(VERTEX.x, VERTEX.z);
		float drape = sin(turn * 7. + UV2.y * 9.) * .6 + sin(turn * 13. - UV2.y * 5. + 1.7) * .4;
		VERTEX += aside * hang * (.0150 + waist_ease + .0075 * drape * smoothstep(1.24, .96, UV2.y));
		// The hem stays clear of the shorts when a thigh comes up.
		if (!tucked) VERTEX += aside * .007 * smoothstep(.975, .905, UV2.y);
		VERTEX += aside * (.0038 * gather(UV2,true).x + .0042 * chest_fold(UV2).x);
		float lift = tension(UV2.x).y * smoothstep(.012, .158, abs(UV2.x));
		float ribs = smoothstep(1.03, 1.29, UV2.y) * (1. - smoothstep(1.31, 1.46, UV2.y));
		float inhale = .5 + .5 * sin(motion.z);
		VERTEX += aside * ribs * inhale * (.004 + .003 * motion.w);
		VERTEX.y += .013 * lift * (1. - smoothstep(1.02, 1.36, UV2.y));
		VERTEX.y += .0025 * inhale * ribs;
	} else if (part_of == 0 && panel_of == 1 && captain) {
		VERTEX += NORMAL*.0016*(1.-smoothstep(.087,.100,abs(UV2.y-.551)));
	} else if (part_of == 8) {
		// Compression around the flexed elbow, fixed to the material
		// coordinates so a raised hand does not slide through the sleeve.
		float bend = panel_of == 0 ? elbows.x : elbows.y;
		float zone = 1.-smoothstep(.022,.104,abs(UV2.y-.264));
		float crease = sin(UV2.y*174.+1.6*sin(UV2.x*TAU)+2.*bend);
		VERTEX += NORMAL*zone*bend*(.0018+.0022*crease)*(sleeve_length==1 ? 1. : .43);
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
	if (part_of == 0 && panel_of > 2) {
		float low = smoothstep(1.32, .90, UV2.y);
		vec3 aside = normalize(vec3(VERTEX.x, 0., VERTEX.z + .0001));
		VERTEX += swung(hang_by[0], aside) * low * low * (tucked ? .20 : shirt_fit == 1 ? .62 : shirt_fit == 2 ? 1.22 : 1.);
	} else if (part_of == 0) {
		VERTEX += hang_by[panel_of == 1 ? 3 : 4] * smoothstep(.34, .72, UV2.y) * (sleeve_length == 0 ? 1. : .25);
	} else if (part_of == 1) {
		float middle = sign(VERTEX.x) * .10;
		vec3 aside = normalize(vec3(VERTEX.x - middle, 0., VERTEX.z + .0001));
		VERTEX += swung(hang_by[VERTEX.x < 0. ? 1 : 2], aside) * smoothstep(.90, .64, UV2.y);
	}
	float loose = COLOR.g * max(motion.w, live);
	if (part_of == 0) loose *= shirt_fit == 1 ? .42 : shirt_fit == 2 ? 1.28 : 1.;
	if (loose > .001) {
		float one = UV2.y * 23. + UV2.x * 9. - motion.z * 3.4;
		float two = UV2.x * 31. + UV2.y * 14. + motion.z * 4.6;
		float wave = sin(one) + .6 * sin(two);
		ripple = loose * .0062 * vec2(9. * cos(one) + 18.6 * cos(two), 23. * cos(one) + 8.4 * cos(two));
		// Cloth and its turned-in lining face opposite ways, so both move along a
		// shared direction. Following the normal let the lining swing into view.
		int piece = int(round(COLOR.r * 50.)) / 5;
		bool sleeve = piece == 0 && COLOR.b > .5;
		float middle = piece == 1 ? sign(VERTEX.x) * .10 : 0.;
		vec3 away = sleeve ? vec3(0., 0., 1.) : normalize(vec3(VERTEX.x - middle, 0., VERTEX.z + .0001));
		VERTEX += away * wave * loose * .0050;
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
	vec4 folds = (part == 2 || part == 4 || part == 5 || part == 6 || part == 8) ? vec4(.5,.5,1.,0.) : texture(bake, UV);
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
		// The enclosed tail cannot be seen from outside the waistband.
		if (tucked && body_panel && p.y<1.012) discard;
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
				if (sponsor.z <= 0. && chest_number) print = max(print, stamp(letters, vec4(.765, .01, .225, .30), p, vec2(0., 1.262), vec2(.094, .100)));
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
			if (sleeve_length == 1) {
				colour *= 1.-.08*strip(p.y,.684,.003);
			} else if (sleeve_end == 0) {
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
			bool skipper = captain && panel_id == 1;
			vec2 q = vec2(p.x * .46, -p.y * .265 - (skipper ? .024 : 0.));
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
			if (skipper) {
				// Woven elastic, a stitched edge and an open captain's C.
				float y = p.y-.551;
				float area = strip(y,0.,.095);
				vec3 print = vec3(.016,.024,.042);
				vec3 tape = band_color*(1.-.14*strip(abs(y),.078,.005));
				tape = mix(tape,print,strip(abs(y),.066,.004));
				vec2 at = vec2(p.x*.46,y*.265);
				float letter = strip(length(at),.0118,.0038);
				letter *= smoothstep(-.001,.001,abs(at.y)-at.x*.58);
				tape = mix(tape,print,letter);
				colour = mix(colour,tape,area);
				ink_cover = max(ink_cover,letter);
			}
		}
	} else if (part == 8) {
		// The wale direction runs from the arm opening to the wrist.
		bool layer = sleeve_length == 2;
		bool contrast = pattern == 1 || pattern == 2 || pattern == 13 || pattern == 15;
		vec3 fabric = contrast ? trim : pattern >= 7 ? arms : shirt;
		colour = fabric;
		float edge = abs(fract(p.x+.5)-.5);
		float join = .13+.033*sin(p.y*17.);
		float cuff = smoothstep(.497,.502,p.y);
		float ribs = .5+.5*sin(p.x*TAU*68.);
		float filter_ribs = 1.-smoothstep(.003,.010,fwidth(p.x));
		colour *= .959+.055*state.b;
		if (layer) {
			colour *= mix(.67,.93,smoothstep(join-.003,join+.003,edge));
			colour *= 1.-.17*strip(edge,join,.009);
		} else {
			if (piping>0) colour = mix(colour,accent,strip(edge,.28,.021)*(1.-cuff));
			colour = mix(colour,sleeve_end==2 ? accent : fabric*.72,cuff);
			if (sleeve_end!=1) colour = mix(colour,contrast ? shirt : trim,strip(p.y,.511,.002));
			if (sleeve_end==3) colour = mix(colour,trim,strip(p.y,.519,.002));
		}
		colour *= 1.-.14*filter_ribs*cuff*ribs;
		if (wrist_tape!=0 && p.y>.494) {
			float band = p.y+.0015*sin(p.x*TAU);
			vec3 tape = wrist_tape==1 ? vec3(.86) : vec3(.02,.021,.026);
			colour = mix(colour,tape*(1.-.24*strip(band,.515,.0013)),smoothstep(.495,.499,band));
		}
		// Compression folds radiate diagonally from the elbow. The
		// middle of the forearm stays taut between the elbow and cuff.
		float bend = panel_id == 0 ? elbows.x : elbows.y;
		float crease = p.y+.018*sin(p.x*TAU+motion.y*1.7)+.006*cos(16.*p.x+26.*p.y)+bend*.006;
		float wrinkle = sin(crease*163.)+.35*cos(crease*228.+4.*p.x);
		float gathered = smoothstep(.386,.478,p.y)+(.4+bend)*(1.-smoothstep(.022,.085,abs(p.y-.263)));
		colour *= 1.+(layer ? .025 : .068)*wrinkle*gathered*(1.-cuff);
		weave_uv = vec2(p.x,p.y*4.);
		fine = .85;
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
		if (tucked && p.y>.982) {
			float edge = p.y-.991;
			float rib = .5+.5*cos(p.x*872.);
			float coarse = 1.-smoothstep(.001,.005,fwidth(p.x));
			vec3 elastic = shorts*(.90-.13*rib*coarse);
			elastic *= 1.-.16*strip(edge,.007,.001);
			elastic = mix(elastic,leg_trim,strip(edge,.014,.0017));
			colour = mix(colour,elastic,smoothstep(-.002,.002,edge));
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
			// The sock continues into the folded turn-over.
			colour = mix(colour,ring,smoothstep(.422,.426,p.y));
			// Overlapping turns of tape around the ankle. The top of a
			// white grip sock is tucked behind the lower edge of the kit.
			float wave = sin(p.x * TAU);
			float band = p.y + .004*wave;
			float crease = p.y + .006*sin(p.x*TAU + p.y*15.);
			float fabric_shade = .13*strip(crease,.145,.0028)+.08*strip(crease,.161,.0018);
			fabric_shade += .09*strip(crease,.179,.003);
			colour *= 1. - fabric_shade;
			if (ankle_tape > 0) {
				vec3 wrap = ankle_tape == 2 ? vec3(.019) : ankle_tape == 3 ? ring : vec3(.92);
				float grip = inside(band-.211);
				float tape = strip(band,.159,.029);
				if (ankle_tape == 4) {
					colour = mix(colour,wrap*(1.-fabric_shade),grip);
					colour = mix(colour,socks,strip(band,.198,.003));
					tape = strip(band,.211,.012);
					wrap = ring;
				}
				float turn = strip(band+.007*wave,ankle_tape==4 ? .212 : .156,.0015);
				float border = strip(abs(band-(ankle_tape==4 ? .211 : .159)),ankle_tape==4 ? .012 : .029,.002);
				colour = mix(colour,wrap*(1.-.20*turn),tape)*(1.-.33*border);
				rough = mix(rough,.64,tape);
			}
			// Shadow under the padded boot collar.
			colour *= mix(.53,1.,smoothstep(.106,.127,p.y));
		}
		weave_uv = vec2(p.x * 1.4, p.y * 3.4);
		fine = .7;
		rough = .9;
	} else if (part == 5) {
		// Bind-space tailoring coordinates in millimetres, mirrored at
		// the ankle. The height channel keeps the laces off the outsole.
		float z = p.y * 1000.;
		float x = p.x * 1000. - 6.;
		float h = (state.b - .5) * 200.;
		float u = abs(x);
		float side = smoothstep(15.,32.,u) * smoothstep(-61.,-46.,h);
		float front = 1. - smoothstep(-69.,-46.,z);
		float heel = smoothstep(-20.,6.,z);
		float top = smoothstep(-47.,-29.,h) * front;
		float bottom = 1. - smoothstep(-62.,-55.,h);
		float collar_rim = smoothstep(16.,25.,h+.22*z);
		float pattern_ink = 0.;
		float middle = h + 23.;
		colour = boot;
		if (boot_style == 0) {
			// Split, tapered speed lines converge towards the tip.
			float line = middle - .23 * (z+54.);
			float tail = smoothstep(-170.,-52.,z);
			pattern_ink = side * (strip(line,0.,2.+7.*tail) + strip(line,-14.,2.2));
			colour *= 1. - .32 * heel;
		} else if (boot_style == 1) {
			// Leather quarters and double-stitched toe cap.
			float cap = z + 148. + .013*x*x;
			float welt = strip(cap,0.,1.) + strip(cap,4.,.75);
			colour *= 1. - .19 * welt * (1.-bottom);
			float seam = z - .48*middle;
			pattern_ink = max(heel*.62,side*strip(seam,-45.,9.));
			float stitch = strip(seam,-57.,1.25) * strip(fract(h*.19),.5,.32);
			pattern_ink += stitch*side;
			colour *= mix(.80,1.,smoothstep(-35.,0.,cap));
		} else if (boot_style == 2) {
			// Two angular panels with a repeating triangular texture.
			float diagonal = z + .52*h;
			float facet = abs(fract((diagonal + 99.) / 34.) - .5);
			pattern_ink = side * smoothstep(-146.,-82.,z) * inside(middle - 24. + 56.*facet);
			pattern_ink += top * (1.-smoothstep(-156.,-132.,z)) * .86;
			colour *= 1. - .18 * inside(fract(h/11.) - facet);
		} else {
			// A pair of offset elliptical arcs on a gradient knit.
			vec2 arc = vec2((z+57.)*.42,middle + 6.);
			float rings = strip(length(arc),24.,4.5)+strip(length(arc),34.,1.7);
			pattern_ink = rings * side;
			colour = mix(colour,boot_accent,.65*smoothstep(-53.,64.,z));
		}
		colour = mix(colour,boot_accent,clamp(pattern_ink,0.,1.));
		colour *= 1. - .44*collar_rim;
		float tongue = (1. - smoothstep(16.,25.,u)) * top * smoothstep(-158.,-133.,z);
		colour *= 1. - .34 * tongue;
		// Use a printed approximation only when the lace mesh is absent.
		if (!raised_laces) {
			float lace = max(strip(fract((z+143.+x*.45)/16.5),.5,.086),
				strip(fract((z+143.-x*.45)/16.5),.5,.086));
			colour = mix(colour,boot_accent,lace*tongue*.87);
		}
		float boot_rim = strip(h+.22*z,15.,1.7);
		colour = mix(colour,boot_accent,boot_rim*.45);
		colour *= 1.-.23*strip(h+.22*z,12.,.8);
		// Each heel carries the player's number. Undo the mirrored
		// material coordinates so both numbers read from behind.
		vec2 heel_at = vec2(p.x*(panel_id==0 ? -1. : 1.),h*.001);
		float number = stamp(letters,vec4(.765,.34,.225,.30),heel_at,vec2(0.,-.016),vec2(.033,.030));
		float patch = inside(length((heel_at-vec2(0.,-.016))*vec2(.87,1.))-.018);
		float back = smoothstep(44.,59.,z);
		colour = mix(colour,boot*.43,patch*back);
		colour = mix(colour,boot_accent,number*back);
		if (panel_id == 1) colour = boot_accent*.96;
		if (panel_id == 2) colour = mix(boot,vec3(.075),.42);
		colour *= 1. - .38 * bottom;
		rough = panel_id==1 ? .86 : boot_style==1 ? .48 : .64;
		shine = panel_id==1 ? .09 : .23;
		depth = 0.;
		fine = .52;
		weave_uv = vec2(p.x+.12*state.b,p.y+.03*state.b)*5.;
	} else if (part == 6) {
		float h = (state.b - .5) * 200.;
		if (panel_id == 1) {
			float line = strip(h,-64.,1.4);
			colour = mix(mix(boot,vec3(.024),.65),boot_accent,.29+.55*line);
		} else {
			colour = mix(boot_accent,vec3(.024),.28+.55*(1.-smoothstep(-80.,-74.,h)));
		}
		rough = .47;
		shine = .38;
		depth = 0.;
		fine = .0;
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
	vec2 slope = (folds.rg * 2. - 1.) * depth * 1.65;
	if (part == 0 && body_panel) {
		// The long folds that the cloth hangs in, see vertex(). Only their shading.
		float turn = p.x / .165 + (front ? 0. : 3.1416);
		float hang = (tucked ? .4 : 1.) * (1. - smoothstep(1.09, 1.27, p.y)) * smoothstep(.86, .95, p.y);
		float one = turn * 7. + p.y * 9.;
		float two = turn * 13. - p.y * 5. + 1.7;
		slope.x -= hang * .0075 / .165 * (cos(one) * 4.2 + cos(two) * 5.2);
		slope.y -= hang * .0075 * (cos(one) * 5.4 - cos(two) * 2.);
		colour *= 1. + .055 * hang * (.6 * sin(one) + .4 * sin(two));
	}
	if (part == 1 || (part == 0 && body_panel)) {
		vec2 fold = gather(p,part == 0);
		slope += vec2(.075 * sign(p.x),-.25) * fold.y;
		colour *= 1. + .13 * fold.x;
		if (part == 0) {
			vec2 crease = chest_fold(p);
			slope += vec2(.16 * sign(p.x),-.38) * crease.y;
			colour *= 1. + .15 * crease.x;
			// A soft contact shadow radiates out from the collar.
			float neck_edge = length(vec2(p.x,1.575-p.y)) - .085;
			colour *= 1. - .22 * (1. - smoothstep(.0,.043,neck_edge));
		}
		// Twin needle hems, filtered out before they can shimmer at distance.
		float hem = p.y - (part == 0 ? .915 : .708);
		float stitch = strip(hem,.0,.00085) + strip(hem,.004,.00085);
		colour *= 1. - .18 * stitch * (1. - smoothstep(.001,.004,fwidth(hem)));
	}
	if (part <= 1) {
		slope -= ripple;
		colour *= 1. + .05 * clamp((ripple.x + ripple.y) * 4., -1., 1.);
	}
	float loose_amount = (part <= 1 ? .42 + .38 * state.g : .10) * fine * 2.;
	slope += crumple.xy * loose_amount * (part <= 1 ? .86 : .44) + (small.rg * 2. - 1.) * loose_amount * .30;
	vec3 n = normalize(NORMAL * sqrt(max(.06, 1. - min(dot(slope, slope), .94))) + TANGENT * slope.x + BINORMAL * slope.y);
	// Rolled cuffs and collars have no usable tangent UVs for the normal map.
	// Shade its knitted ribs in tailoring space.
	if (part == 5 || part == 6) n = normalize(NORMAL);
	if (part == 2) {
		n = normalize(NORMAL);
		float angle = atan(p.y,p.x+.000001);
		float stitch = .5 + .5 * cos(angle * 126.);
		float detail = 1. - smoothstep(.008,.025,fwidth(angle));
		colour *= mix(.90,1.02,stitch) * detail + .945 * (1. - detail);
		colour *= mix(.42,1.,smoothstep(.0,.68,cavity));
	}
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
	// Heat spreads from the collar, armpits and spine. Rain soaks the
	// outside uniformly. The print absorbs less than the cloth around it.
	float damp = condition.y;
	if (part == 0 && condition.x > .04) {
		float damp_edge = (small.a-.5)*.25 + (weave-.5)*.08;
		float axilla = length(vec2((abs(p.x)-.192)*10.,(p.y-1.328)*8.));
		float chest = length(vec2(p.x*(front ? 7.5 : 9.),(p.y-1.51)*(front ? 4.2 : 2.2)));
		float patch = body_panel ? min(axilla,chest) : length(vec2((.50-abs(p.x))*3.,(p.y-.28)*3.));
		float border = condition.x*1.38 + damp_edge;
		float soaked = condition.x * (1.-smoothstep(border-.36,border+.10,patch));
		damp = max(damp,soaked);
	}
	if (part <= 4 || part == 8) {
		colour *= 1.-damp*(.24+.06*small.a)*(1.-.87*ink_cover);
		rough = mix(rough,.60,damp);
		shine += damp*.055;
	} else if (part <= 6) {
		rough *= 1.-.32*damp;
		shine += .12*damp;
	}
	// Turf transfer follows the contacting knee. Streaks stay fixed to
	// the fabric as the shorts and the cuffs stretch during the stride.
	if ((part == 1 || part == 3 || (part == 5 && (panel_id == 0 || panel_id == 3))) && condition.z+condition.w > 0.) {
		bool left_leg = part == 1 ? (front ? p.x > 0. : p.x < 0.) : part == 3 ? panel_id == 1 : panel_id == 0;
		float amount = left_leg ? condition.z : condition.w;
		vec2 at = vec2(abs(p.x)-.139,p.y-.676);
		if (part == 3) at = vec2(.34*p.x,p.y-.414);
		if (part == 5) at = vec2(p.y*.52,.17*(state.b-.19));
		at.x += at.y*.43;
		float radius = length(at * vec2(11.,part == 5 ? 17. : 7.));
		float drag = texture(cloth,at*vec2(12.,3.)+.36).a;
		float stain = .86*drag+.78*small.a+.28*weave-.64*radius;
		float feather = .11+min(.32,fwidth(stain));
		float smudge = smoothstep(.42-feather,.62+feather,stain);
		vec3 turf = mix(vec3(.25,.156,.066),vec3(.224,.283,.106),smoothstep(.42,.66,drag));
		colour = mix(colour,turf*(.54+.7*weave),amount*smudge*.83);
		rough = mix(rough,.73,smudge*amount);
	}
	// Dyed polyester never reaches full screen white or pure primaries.
	ALBEDO = mix(vec3(dot(colour, vec3(.3, .55, .15))), colour, .90) * .74 * mix(.72, 1., shade);
	ROUGHNESS = mix(rough, .55, ink_cover * .5);
	SPECULAR = shine;
	sheen = shine;
	fuzz = part <= 1 ? .16 : .06;
	// Less sky from below: under the chest, the sleeves and the hem.
	AO = shade * mix(.42, 1., smoothstep(-.9, .7, (INV_VIEW_MATRIX * vec4(n, 0.)).y));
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

shader_type spatial;
render_mode cull_back;
#include "skin.gdshaderinc"
#include "whiskers.gdshaderinc"
#include "taper.gdshaderinc"
#include "reaction.gdshaderinc"
uniform mat3 skull_frame = mat3(1.);
// Face, neck, mouth and eyes share one atlas. Hair cover is painted on the
// scalp so short cuts keep a natural hairline from any distance.
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D blend_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D masks : filter_linear_mipmap_anisotropic, repeat_disable;	// the back of the head is at the edge
uniform sampler2D detail : filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.);
uniform float blend = 0.;
uniform vec3 hair : source_color = vec3(.03);
uniform float scalp = 0.;
uniform float under = 0.;	// shadow of the facial hair on the skin
uniform vec3 whisker_tone : source_color = vec3(.03);
uniform float recede = 0.;
uniform float crown_spot = 0.;
uniform vec2 skin_fade = vec2(-1., -.5);	// heights between bare and covered sides
uniform float ridge = 0.;
uniform float dense = 0.;	// solid undercoat below long hair
uniform vec3 brow_tone : source_color = vec3(.03);	// natural colour below dyed hair
uniform float brows = 0.;	// -1 thin, 1 thick
uniform float wrinkles = 0.;
uniform float freckles = 0.;
uniform vec4 expression; // blink, smile, effort and jaw opening
uniform float eye_row = 0.;
uniform vec2 glance = vec2(0.); // in iris radii
uniform sampler2D ink : filter_linear_mipmap_anisotropic;
uniform vec4 ink_pick = vec4(0.);	// which neck design shows
varying float cavity;
varying float lower_row;

// Soft oval spot around a point of the face, in metres.
float dab(vec2 p, vec2 at, vec2 size) {
	vec2 q = (p - at) / size;
	return exp(-dot(q, q));
}

// Blood shows at the nose, cheeks, ears and chin. Eye sockets are cooler.
vec3 complexion(vec3 flesh, vec3 spot, float mottle) {
	float front = smoothstep(-.035, -.070, spot.z);
	float warm = front * (.85 * dab(spot.xy, vec2(0., .004), vec2(.017, .015)) + .70 * dab(spot.xy, vec2(.043, .002), vec2(.020, .018)) + .35 * dab(spot.xy, vec2(0., -.062), vec2(.020, .012)));
	warm += .65 * smoothstep(.0725, .080, spot.x);
	float cool = front * (.80 * dab(spot.xy, vec2(.030, .033), vec2(.017, .008)) + .45 * dab(spot.xy, vec2(.014, .044), vec2(.007, .010)));
	float pale = front * dab(spot.xy, vec2(0., .095), vec2(.045, .024));
	float light = clamp(dot(flesh, vec3(.4, .5, .1)) * 2.2, .35, 1.);
	flesh *= mix(vec3(1.), vec3(1.02, .86, .84), warm * light * (.55 + .9 * mottle));
	flesh *= mix(vec3(1.), vec3(.80, .74, .80), cool * .62);
	flesh *= mix(vec3(1.), vec3(1.03, 1.02, .95), pale);
	return flesh * mix(.93, 1.07, mottle);
}

float speckle(vec2 p) {
	vec2 cell = floor(p);
	vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	return smoothstep(.34, .12, length(fract(p) - .25 - .5 * h)) * step(.55, h.x);
}

void vertex() {
	cavity = COLOR.r;
	lower_row = COLOR.b;
	if (COLOR.g>.0 && UV.x<.7155 && dot(abs(reaction),vec4(1.))>.001) {
		VERTEX += skull_frame*expression_shift(UV2)*COLOR.g;
	}
}

void fragment() {
	bool inner = UV.x > .7155;
	glass = 0.;
	vec2 sample_uv = UV;
	vec2 iris = vec2(0.);
	vec2 local_eye = vec2(0.);
	bool eye_surface = inner && UV.y < .56;
	if (eye_surface) {
		// Move only the iris. Blending at the perimeter of the eye in
		// fragment space avoids stretching it across sparse triangles.
		vec2 tile = (UV * vec2(1024.,1536.) - vec2(740.,8.)) / 276.;
		vec2 centre = tile.x < .5 ? vec2(.2895,.7070) : vec2(.7055,.2970);
		local_eye = (tile-centre) / .1165;
		vec2 offset = glance * (1. - smoothstep(1.46,1.79,length(local_eye)));
		// Enlarge the iris within the existing white of the eye.
		iris = (local_eye-offset) * .974;
		offset = local_eye - iris;
		sample_uv -= offset * (276. * .1165) / vec2(1024.,1536.);
		sample_uv.y += eye_row * 284. / 1536.;
	}
	vec3 base = mix(texture(skin_map, sample_uv).rgb, texture(blend_map, sample_uv).rgb, blend);
	float shade = mix(.42, 1., cavity);
	if (inner) {
		bool eye = eye_surface;
		bool tooth = UV.y > .906;
		// The back of the mouth falls into shadow, teeth stay bright in front.
		ALBEDO = base * (eye ? mix(.60, .96, cavity) : tooth ? 1. : mix(.10, .55, cavity));
		ROUGHNESS = eye ? .30 : .45;
		SPECULAR = .3;
		oil = eye ? 3. : 1.;
		glass = eye ? 1. : 0.;
		if (eye) {
			float radius = length(iris);
			float white = smoothstep(.90, 1.08, radius);
			// Recessed iris, limbal ring and a warm, shaded sclera under the lids.
			float border = smoothstep(.70, .95, radius) * (1. - white);
			float shadow = smoothstep(.10, .95, cavity);
			// Dark lash shadow above, fine radial fibres inside the limbus.
			float angle = atan(iris.y, iris.x + .00001);
			float fibre = sin(57. * angle + 3. * radius) * sin(23. * angle - radius);
			float ring = smoothstep(.35, .48, radius) * (1. - border * .64);
			ring *= 1. + .20 * fibre * (1. - smoothstep(.06,.25,fwidth(radius)));
			float lid = smoothstep(-.68, .34, local_eye.y - .48 * expression.x);
			vec3 pigment = base * ring * (eye_row < .5 ? vec3(.80,.71,.63) : vec3(.89));
			// A little reflected light below the pupil gives dark irises
			// volume without lifting the pupil or recolouring light eyes.
			float crescent = smoothstep(-.20,.68,iris.y) * ring;
			pigment += mix(vec3(.018,.008,.003),.09*base,step(.5,eye_row)) * crescent;
			ALBEDO = mix(pigment,base * vec3(.73,.69,.65),white) * mix(.40,.94,shadow) * mix(.48,1.,lid);
			// Reflections sit on the curved cornea, above the moving iris.
			float sky = smoothstep(.06,.86,-local_eye.y) * (1. - white);
			vec2 glint = local_eye - glance * .32 + vec2(.29,.23);
			float width = clamp(fwidth(radius),.0,.6);
			float spread = .017 + width * width * .26;
			float catchlight = exp(-dot(glint,glint)/spread) * .017/spread;
			float bounce = exp(-dot(glint-vec2(.52,.45),glint-vec2(.52,.45))*27.);
			ALBEDO += (vec3(.046,.061,.083)*sky + vec3(.68,.77,.87)*catchlight + vec3(.078,.075,.069)*bounce) * mix(.48,1.,shadow);
			oil = mix(.78, .15, white) * mix(.55, 1., shadow);
			ROUGHNESS = .18 + .14 * white;
		}
		if (tooth) {
			// Taper the crowns towards the cutting edges. Let the lips
			// occlude the rows when the jaw is relaxed or the lips purse.
			vec2 row = (UV*vec2(1024.,1536.)-vec2(740.,1396.))/vec2(276.,132.);
			float side = abs(row.x-.5);
			float tooth_phase = side*14.;
			float arch = 1.-smoothstep(.042,.19,side);
			float groove = 1.-smoothstep(.025,.15,abs(fract(tooth_phase+.5)-.5));
			float depth = mix(row.y,1.-row.y,lower_row);
			float end = .958-.10*groove-.08*(1.-arch);
			float crown = 1.-smoothstep(end-.07,end,depth);
			float gap = smoothstep(.035,.41,expression.w+.34*expression.y);
			float light = mix(.08,.88,gap)*(.21+.79*arch)*(1.-.42*lower_row);
			light *= (1.-.32*groove)*(1.-.56*reaction.z);
			NORMAL = normalize(NORMAL * .48 + VIEW);
			ALBEDO = mix(vec3(.029,.009,.009),base*vec3(.78,.72,.64)*light,crown);
			shade = mix(.56,.92,cavity);
			ROUGHNESS = .48;
			oil = .09*light;
		}
	} else {
		vec4 mask = texture(masks, UV);
		vec4 fine = texture(detail, UV);
		vec4 pores = texture(skin_grain, UV * vec2(17.2,25.8) + .13);
		vec2 slope = (fine.rg * 2. - 1.) * (1.05 + 1.1 * wrinkles) + (pores.rg * 2. - 1.) * .30;
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, slope);
		vec3 flesh = base * tint;
		// The same as on the arms.
		flesh *= mix(vec3(1.), vec3(.95, .86, .81), smoothstep(.34, .62, dot(flesh, vec3(.3, .6, .1))));
		flesh *= mix(vec3(1.), vec3(.92, .70, .62), fine.a * .35);
		// Position on the skull, from the joint at its base.
		vec4 place = field(UV, 2.);
		vec3 spot = vec3(place.g * .2, place.b * .2 - .1257, .0497 - place.a * .2);
		if (freckles > 0.) {
			float zone = max(dab(spot.xy,vec2(.039,.011),vec2(.026,.015)),
				.86 * dab(spot.xy,vec2(0.,.016),vec2(.019,.024)));
			float dots = max(speckle(UV * vec2(330.,420.)), .72 * speckle(UV * vec2(210.,260.) + 7.));
			flesh *= vec3(1.) - vec3(.20,.34,.39) * freckles * dots * zone * smoothstep(.050,.090,-spot.z);
		}
		if (dot(ink_pick, vec4(1.)) > 0.) flesh = mix(flesh, flesh * vec3(.17, .20, .23) + vec3(.004, .006, .008), .84 * dot(texture(ink, UV), ink_pick));
		float mottle = clamp(.5 + (texture(skin_grain, UV * vec2(3.9,5.8) + .37).b - .5) * 1.1, 0., 1.);
		flesh = complexion(flesh, spot, mottle) * mix(1., .94 + .12 * pores.b, .8);
		// Occlusion beneath the supraorbital ridge. Keep it out of the ear and neck.
		float socket = dab(spot.xy,vec2(.031,.046),vec2(.021,.010)) * smoothstep(.070,.090,-spot.z);
		flesh *= 1. - .26 * socket;
		// The underside of the jaw blocks the broad return from the sky.
		float throat = (1. - smoothstep(-.102,-.057,spot.z))
			* (1. - smoothstep(-.065,-.040,spot.y));
		float jaw = smoothstep(-.099,-.043,spot.z) * (1. - smoothstep(-.050,.0,spot.z));
		jaw *= dab(spot.xy,vec2(.0,-.078),vec2(.071,.055));
		flesh *= 1. - .30 * jaw - .07 * throat;
		float front = smoothstep(.074,.096,-spot.z);
		float nostril = dab(spot.xy,vec2(.010,-.008),vec2(.006,.0038));
		float underlip = dab(spot.xy,vec2(0.,-.046),vec2(.019,.005));
		flesh *= 1. - front * (.23 * nostril + .14 * underlip);
		// Stretch the skin around the mouth in a grin and pinch the
		// brow on a strike. Coordinates follow the face through all poses.
		float smile = expression.y;
		float effort = expression.z;
		float crease = (.016 - spot.y * .54 - .003 * smile) - spot.x;
		float fold = dab(vec2(crease,spot.y),vec2(0.,-.018),vec2(.0026,.014));
		float gather = dab(vec2(spot.x-.13*spot.y,spot.y),vec2(-.002,.055),vec2(.0022,.011));
		float lid_edge = dab(spot.xy,vec2(.033,.030),vec2(.016,.003));
		flesh *= 1. - front * (fold * (.055 + .25 * smile + .14 * expression.w)
			+ .30 * effort * gather + lid_edge * (.055 + .17 * smile));
		flesh *= mix(vec3(1.),vec3(1.02,.94,.93),effort * front * dab(spot.xy,vec2(.039,.008),vec2(.027,.023)));
		// Fold down the corners and pull the skin towards the nose.
		float mouth = dab(spot.xy,vec2(.024,-.033),vec2(.004,.004));
		float tension = max(-reaction.y,0.)+.18*reaction.w;
		float pinch = dab(vec2(spot.x-.11*spot.y,spot.y),vec2(-.002,.064),vec2(.0018,.012));
		float raised = dab(vec2(spot.x,spot.y+.16*spot.x),vec2(.020,.078),vec2(.033,.0016));
		flesh *= 1.-front*(mouth*.25*reaction.x + .16*tension*pinch + .16*max(0.,reaction.y)*raised);
		float heat = condition.x*front;
		float flush = dab(spot.xy,vec2(.042,.003),vec2(.024,.023));
		flesh *= mix(vec3(1.),vec3(1.03,.90,.88),heat*(.19+.64*flush));
		float roots = .74 + .2 * fine.b;
		float top = mix(roots, smoothstep(.08, .42, roots) * .96, dense) * scalp;
		// A hairline as people have it: round at the temples and soft over some millimetres.
		float forehead = smoothstep(-.045, -.080, spot.z);
		float inside = (mask.g - .5) * .0255 - forehead * .0050 * dab(vec2(spot.x, spot.y), vec2(.049, .104), vec2(.015, .020)) + .0016 * (fine.b - .5) + .0010 * sin(spot.x * 900.) * forehead;
		inside = taper_edge(vec3(UV2, spot.z), inside);
		if (line_up > 0.) {
			inside += .004 - .0012 * fine.b;
			float clipper = smoothstep(-.0008,.0038,inside);
			top *= .84 + .25 * fine.b + .12 * pores.b;
			top *= mix(.77,1.,clipper);
		}
		top *= mix(smoothstep(-.0020, .0080, inside), smoothstep(-.0008, .0075, inside), dense);
		float line = (line_up > 0. ? UV2.y : spot.y) + .30 * max(0., spot.z - .01);
		float finish = line_up > 0. ? skin_fade.y : min(skin_fade.y, .073);
		float fade = smoothstep(skin_fade.x, finish, line);
		top *= mix(.10, 1., fade);
		// Short down along the temples bridges the scalp and long strands.
		float baby = smoothstep(-.003,.004,inside) * (1. - smoothstep(.004,.011,inside));
		top = max(top, baby * scalp * fade * (.35 + .50 * pores.b));
		if (line_up > 0.) top *= mix(.70 + .50 * pores.b, 1., fade);
		// Clipped hair at the sides breaks into short, sloped strokes.
		// Fade them out once projected width falls below a pixel.
		vec2 comb = vec2(spot.z + spot.y * .32,spot.y - spot.z * .24) * vec2(730.,430.);
		float visible = 1. - smoothstep(.6,2.5,length(fwidth(comb)));
		float clipped = smoothstep(.046,.070,spot.x) * (1. - smoothstep(.66,1.,top));
		top *= 1. + clipped * visible * (.59 * speckle(comb) - .05);
		if (ridge > 0.) top *= mix(.25, 1., smoothstep(.040, .018, spot.x));
		float temple = smoothstep(.018, .050, spot.x) * smoothstep(-.030, -.075, spot.z) + .45 * smoothstep(-.055, -.085, spot.z);
		top *= 1. - smoothstep(.25, .75, recede * temple) * .96;
		if (crown_spot > 0.) top *= smoothstep(.6, 1.1, length(spot - vec3(0., .150, .040)) / (.045 * crown_spot));
		// Stubble shows as single dark dots, thicker growth as an even shadow.
		float d = whisker(UV);
		float stubs = .55 + .9 * (fine.b - .5) + .5 * (speckle(UV * vec2(520., 780.)) - .3);
		float shadow = under * burn(UV) * smoothstep(-.0010, mix(.0150, .0035, smoothstep(.52, .80, under)), d) * clamp(mix(stubs, 1., under * under), 0., 1.);
		float brow_cover = pow(mask.a, exp2(-1.2 * brows - .34)) * mix(.80, 1., clamp(brows + 1., 0., 1.));
		// Fine breaks in the brow rather than a solid painted band.
		brow_cover *= .72 + .43 * pores.b;
		float arch = smoothstep(.012,.019,spot.x) * (1. - smoothstep(.046,.061,spot.x));
		brow_cover *= mix(.63,1.,arch);
		float cover = clamp(max(top, brow_cover * .81), 0., .97);
		vec3 cloth_tone = mix(hair, brow_tone, step(top, brow_cover)) * mix(.80, 1.12, fine.b) * mix(1., mix(.55, .92, smoothstep(.02, .30, dot(hair, vec3(.3, .6, .1)))), dense * step(mask.a, .2));	// under fair hair the scalp is not dark
		ALBEDO = mix(mix(flesh, whisker_tone * .9, shadow * (1. - cover)), cloth_tone, cover) * mix(vec3(1.), vec3(shade), vec3(.75, 1., 1.));
		cover = max(cover, shadow);
		// Whiskers and stubble scatter the floodlights.
		oil = mix(.24 + fine.b * .62 + .25 * dab(spot.xy, vec2(0., .010), vec2(.014, .030)), .05, smoothstep(.04, .45, cover));
		// Break the highlight across the brow, cheek ridge, nose and lower lip.
		float brow = dab(spot.xy, vec2(0., .068), vec2(.046,.019));
		float cheek = dab(spot.xy, vec2(.045,.016), vec2(.021,.011));
		float lip = dab(spot.xy, vec2(0.,-.034), vec2(.021,.006));
		float zone = (.48 * brow + .70 * cheek + .92 * lip + .36 * effort) * forehead * (1. - cover);
		ALBEDO *= mix(vec3(1.),vec3(1.02,.91,.91),lip * forehead);
		oil = (oil + .58 * zone) * (.65 + .34 * pores.b) * (1. - .46 * socket);
		// Vary the film of water across the cheekbones and brow.
		// Break it into rounded droplets where the lens resolves them.
		float moisture = max(condition.x,condition.y);
		float damp = moisture*(.35+.64*max(brow,cheek))*forehead*(1.-cover);
		ALBEDO *= 1.-.092*damp;
		oil *= 1.+.96*damp;
		ROUGHNESS = mix(.66 - .20 * fine.b * sweat - .14 * zone, .78, cover);
		if (moisture>.15) {
			vec2 grid = UV*vec2(175.,262.);
			vec2 h = fract(sin(vec2(dot(floor(grid),vec2(17.9,8.2)),dot(floor(grid),vec2(48.2,77.1))))*421.79);
			vec2 drop = (fract(grid)-.22-.56*h)*vec2(1.,.72);
			float radius = length(drop);
			float fade = 1.-smoothstep(.24,.72,length(fwidth(grid)));
			float water = smoothstep(.15,.91,moisture)*fade*smoothstep(.46,.82,h.y);
			water *= (1.-smoothstep(.065,.18,radius))*forehead*(1.-cover)*max(.21,max(cheek,brow));
			NORMAL = normalize(NORMAL+water*(TANGENT*drop.x+BINORMAL*drop.y)*4.5);
			oil += 1.85*water;
			ALBEDO += vec3(.23,.27,.31)*water*smoothstep(.06,-.10,drop.y);
			ROUGHNESS = mix(ROUGHNESS,.14,water);
		}
		SPECULAR = .35;
	}
	// Less sky from below: under the brow, the nose, the chin.
	AO = shade * mix(.55, 1., smoothstep(-.9, .7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y));
	AO_LIGHT_AFFECT = .25;
}

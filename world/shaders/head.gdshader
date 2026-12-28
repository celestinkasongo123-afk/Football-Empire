shader_type spatial;
render_mode cull_back;
#include "skin.gdshaderinc"
#include "whiskers.gdshaderinc"
#include "taper.gdshaderinc"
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
uniform float eye_row = 0.;
uniform vec2 glance = vec2(0.); // in iris radii
uniform sampler2D ink : filter_linear_mipmap_anisotropic;
uniform vec4 ink_pick = vec4(0.);	// which neck design shows
varying float cavity;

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
		iris = local_eye-offset;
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
			float ring = smoothstep(.31, .45, radius) * (1. - border * .64);
			ring *= 1. + .20 * fibre * (1. - smoothstep(.06,.25,fwidth(radius)));
			float lid = smoothstep(-.85, .25, local_eye.y);
			vec3 pigment = base * ring * (eye_row < .5 ? vec3(1.08,.96,.86) : vec3(.95));
			// A little reflected light below the pupil gives dark irises
			// volume without lifting the pupil or recolouring light eyes.
			float crescent = smoothstep(-.20,.68,iris.y) * ring;
			pigment += mix(vec3(.035,.015,.006),.09*base,step(.5,eye_row)) * crescent;
			ALBEDO = mix(pigment,base * vec3(.72,.67,.64),white) * mix(.45,.96,shadow) * mix(.52,1.,lid);
			// Reflections sit on the curved cornea, above the moving iris.
			float sky = smoothstep(.06,.86,-local_eye.y) * (1. - white);
			vec2 glint = local_eye - glance * .32 + vec2(.29,.23);
			float width = clamp(fwidth(radius),.0,.6);
			float spread = .017 + width * width * .26;
			float catchlight = exp(-dot(glint,glint)/spread) * .017/spread;
			float bounce = exp(-dot(glint-vec2(.52,.45),glint-vec2(.52,.45))*27.);
			ALBEDO += (vec3(.046,.061,.083)*sky + vec3(.86,.92,1.)*catchlight + vec3(.078,.075,.069)*bounce) * mix(.48,1.,shadow);
			oil = mix(1.22, .21, white) * mix(.55, 1., shadow);
			ROUGHNESS = .18 + .14 * white;
		}
		if (tooth) {
			// Rounded crowns catch light from everywhere, so they never go dark.
			NORMAL = normalize(NORMAL * .35 + VIEW);
			ALBEDO = mix(vec3(dot(base, vec3(.33))), base, .8) * .55 + vec3(.26, .25, .23);
			shade = mix(.72, 1., cavity);
			ROUGHNESS = .5;
			oil = 0.;
		}
	} else {
		vec4 mask = texture(masks, UV);
		vec4 fine = texture(detail, UV);
		vec4 pores = texture(skin_grain, UV * vec2(17.2,25.8) + .13);
		vec2 slope = (fine.rg * 2. - 1.) * (1.05 + 1.1 * wrinkles) + (pores.rg * 2. - 1.) * .30;
		NORMAL = bent(NORMAL, TANGENT, BINORMAL, slope);
		vec3 flesh = base * tint;
		flesh *= mix(vec3(1.), vec3(.92, .70, .62), fine.a * .35);
		if (freckles > 0.) {
			float zone = smoothstep(.060, .0, abs(UV.y - .455)) * smoothstep(.33, .37, UV.x) * smoothstep(.50, .44, UV.x);
			flesh *= 1. - freckles * .42 * zone * max(speckle(UV * vec2(330., 420.)), .7 * speckle(UV * vec2(210., 260.) + 7.));
		}
		// Position on the skull, from the joint at its base.
		vec4 place = field(UV, 2.);
		vec3 spot = vec3(place.g * .2, place.b * .2 - .1257, .0497 - place.a * .2);
		if (dot(ink_pick, vec4(1.)) > 0.) flesh = mix(flesh, flesh * vec3(.17, .20, .23) + vec3(.004, .006, .008), .84 * dot(texture(ink, UV), ink_pick));
		float mottle = clamp(.5 + (texture(skin_grain, UV * vec2(3.9,5.8) + .37).b - .5) * 1.1, 0., 1.);
		flesh = complexion(flesh, spot, mottle) * mix(1., .94 + .12 * pores.b, .8);
		// Occlusion beneath the supraorbital ridge. Keep it out of the ear and neck.
		float socket = dab(spot.xy,vec2(.031,.046),vec2(.021,.010)) * smoothstep(.070,.090,-spot.z);
		flesh *= 1. - .22 * socket;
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
		float cover = clamp(max(top, brow_cover * .92), 0., .97);
		vec3 cloth_tone = mix(hair, brow_tone, step(top, brow_cover)) * mix(.80, 1.12, fine.b) * mix(1., .55, dense * step(mask.a, .2));
		ALBEDO = mix(mix(flesh, whisker_tone * .9, shadow * (1. - cover)), cloth_tone, cover) * mix(vec3(1.), vec3(shade), vec3(.75, 1., 1.));
		cover = max(cover, shadow);
		// Whiskers and stubble scatter the floodlights.
		oil = mix(.24 + fine.b * .62 + .25 * dab(spot.xy, vec2(0., .010), vec2(.014, .030)), .05, smoothstep(.04, .45, cover));
		// Break the highlight across the brow, cheek ridge, nose and lower lip.
		float brow = dab(spot.xy, vec2(0., .068), vec2(.046,.019));
		float cheek = dab(spot.xy, vec2(.045,.016), vec2(.021,.011));
		float lip = dab(spot.xy, vec2(0.,-.034), vec2(.021,.006));
		float zone = (.44 * brow + .70 * cheek + .92 * lip) * forehead * (1. - cover);
		ALBEDO *= mix(vec3(1.),vec3(1.02,.91,.91),lip * forehead);
		oil = (oil + .58 * zone) * (.65 + .34 * pores.b) * (1. - .46 * socket);
		ROUGHNESS = mix(.66 - .20 * fine.b * sweat - .14 * zone, .78, cover);
		SPECULAR = .35;
	}
	AO = shade;
	AO_LIGHT_AFFECT = .25;
}

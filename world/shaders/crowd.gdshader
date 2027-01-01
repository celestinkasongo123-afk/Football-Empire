shader_type spatial;
render_mode unshaded, cull_disabled;
// Each supporter is one upright card facing the lens. COLOR tints the shirt.
// INSTANCE_CUSTOM: figure, phase, brightness, restlessness.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shirts : filter_linear_mipmap, repeat_disable;
uniform float clock = 0.;
uniform float excitement = 0.;
uniform vec3 light : source_color = vec3(1.);
uniform float power = 1.;
// A mosaic of cards held up before big matches.
uniform float cards = 0.;
uniform vec3 card_a : source_color = vec3(1.);
uniform vec3 card_b : source_color = vec3(1.);
// Winter coats over the shirts, and plastic ponchos in the rain, as shares of the crowd.
uniform float coats = 0.;
uniform float ponchos = 0.;
uniform float flashes = 0.;	// cameras and phones after dark
varying flat vec4 card;
varying flat vec2 cell;
varying vec3 tint;
varying flat float spark;

void vertex() {
	vec3 feet = MODEL_MATRIX[3].xyz;
	float phase = INSTANCE_CUSTOM.y*6.283;
	float figure = floor(INSTANCE_CUSTOM.x*15.99);
	// A stand never rises as one. Each person has their own threshold.
	float mood = excitement*1.35-INSTANCE_CUSTOM.w*.9;
	float ripple = smoothstep(.9,1.,sin(clock*.55+feet.x*.055+feet.z*.075))*step(.18,excitement);
	float up = step(.16,mood+ripple*.7+.12*sin(clock*1.3+phase));
	cell = vec2(mod(figure,8.),floor(figure/8.)+up*2.);
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
	vec3 rise = normalize(mix(vec3(0.,1.,0.),INV_VIEW_MATRIX[1].xyz,.42));
	float size = .93+.13*fract(INSTANCE_CUSTOM.y*7.31);
	float hop = up*abs(sin(clock*5.2+phase))*.17*clamp(mood,0.,1.);
	float sway = sin(clock*(1.1+INSTANCE_CUSTOM.y)+phase)*(.012+.05*up)*UV.y;
	float mirror = fract(INSTANCE_CUSTOM.y*13.7)>.5 ? 1. : -1.;
	vec3 world = feet+side*(VERTEX.x*size*mirror+sway)+rise*(VERTEX.y*size+hop);
	VERTEX = (inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
	tint = COLOR.rgb;
	float dresses = fract(INSTANCE_CUSTOM.y*31.7+INSTANCE_CUSTOM.x*5.3);
	if (dresses < coats) tint = mix(tint*.30,mix(vec3(.035,.045,.075),vec3(.10,.08,.06),fract(dresses*23.)),.62);
	if (fract(dresses*7.9+.13) < ponchos) tint = mix(vec3(.50,.58,.68),vec3(.80,.72,.22),step(.72,fract(dresses*61.)));
	float along = abs(feet.x) > 54. ? feet.z : feet.x;
	float stripe = step(.5,fract(along/9.+.25));
	float middle = step(abs(along),11.)*step(abs(feet.y-7.),2.6);
	card = vec4(mix(card_a,card_b,mix(stripe,1.-stripe,middle)),step(INSTANCE_CUSTOM.w*.92+.02,cards));
	// The lower rows get light back from the pitch.
	COLOR = vec4(light*power*INSTANCE_CUSTOM.z*mix(1.28,.80,smoothstep(1.5,24.,feet.y)),1.);
	float tick = floor(clock*5.+INSTANCE_CUSTOM.y*91.);
	float luck = fract(sin(dot(vec2(tick,INSTANCE_CUSTOM.y*517.+INSTANCE_CUSTOM.x*91.),vec2(12.9898,78.233)))*43758.5453);
	spark = step(1.-flashes*(.00022+.0016*excitement),luck);
	// A few keep their phone up all the time.
	spark = max(spark,.30*step(1.-.012*flashes,fract(INSTANCE_CUSTOM.y*613.7)));
}

void fragment() {
	bool spark_lit = false;
	if (spark > 0.) {
		float bright = length((UV-vec2(.66,.40))*vec2(1.32,2.2));
		float wide = .045+.9*fwidth(UV.y)*2.2;
		if (bright < wide) {
			ALBEDO = vec3(.90,.95,1.)*3.2*spark;
			spark_lit = true;
		}
	}
	if (spark_lit) {
	} else if (card.a > .5 && abs(UV.x-.5) < .34 && UV.y > .52 && UV.y < .86) {
		ALBEDO = card.rgb*COLOR.rgb*(.86+.14*smoothstep(.52,.86,UV.y));
	} else {
	vec2 inside = clamp(vec2(UV.x,1.-UV.y),vec2(.008),vec2(.992));
	vec2 at = (cell+inside)/vec2(8.,8.);
	vec4 body = texture(atlas,at);
	// Mip averages thin people out. Keep their coverage as they shrink.
	float level = max(0.,log2(max(length(dFdx(UV)),length(dFdy(UV)))*160.));
	if (body.a < mix(.5,.24,clamp(level/3.5,0.,1.))) discard;
	float cloth = texture(shirts,at+vec2(0.,.5)).r;
	vec3 tone = body.rgb+tint*cloth*cloth*1.25;
	ALBEDO = tone*COLOR.rgb*(.55+.45*smoothstep(.0,.5,UV.y));
	}
}

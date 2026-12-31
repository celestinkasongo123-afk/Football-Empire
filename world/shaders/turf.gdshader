shader_type spatial;
render_mode specular_schlick_ggx;
#include "turf.gdshaderinc"
varying vec3 at;
uniform vec3 mirror : source_color = vec3(.3,.34,.4);
uniform float used = 0.;	// marks of the match on dry grass
uniform float pools = 0.;	// brighter where the floodlights cross
uniform float drops = 0.;	// seconds, while it rains

void vertex() { at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment() {
	vec2 m = at.xz;
	vec2 ray = normalize(m-CAMERA_POSITION_WORLD.xz+vec2(1e-4));
	float d = markings(m);
	float pixel = max(length(dFdx(m)),length(dFdy(m)));
	vec3 tone = turf_colour(m,ray,.02+pixel*.22);
	float white = paint(d,fwidth(d));
	float leaf = .5;
	if (detailed) {
		// Two turned samples swap places slowly, so no tile can be made out. Only
		// the seams between them need both. Gradients are taken outside the branches.
		vec2 dx = dFdx(m);
		vec2 dy = dFdy(m);
		float turnover = smoothstep(.45,.55,textureLod(turf,m*.047,0.).b);
		bool relieved = pixel < .040;
		vec3 photo = vec3(0.);
		vec2 slope = vec2(0.);
		if (turnover < .995) {
			vec3 one = textureGrad(lawn,m*.62,dx*.62,dy*.62).rgb;
			photo += one*one*(1.-turnover);
			if (relieved) slope += (textureGrad(relief,m*.62,dx*.62,dy*.62).rg*2.-1.)*(1.-turnover);
		}
		if (turnover > .005) {
			mat2 spin = mat2(vec2(.41,.29),vec2(-.29,.41));
			vec3 two = textureGrad(lawn,spin*m+.43,spin*dx,spin*dy).rgb;
			photo += two*two*turnover;
			if (relieved) slope += (textureGrad(relief,spin*m+.43,spin*dx,spin*dy).rg*2.-1.)*turnover;
		}
		// Stored as the root of a quarter of the ratio to the mean.
		photo *= 4.;
		if (used > 0.) {
			// Bent and bruised blades: paler, and a little brown where many have been.
			float marks = ground_state(m).r;
			tone = mix(tone,vec3(.150,.166,.062),used*.42*smoothstep(.10,.75,marks));
		}
		vec3 far = texture(turf,vec2(m.y*.31-m.x*.17,m.x*.31+m.y*.17)).rgb;
		leaf = clamp(dot(photo,vec3(.3,.6,.1))*.5,0.,1.);
		tone *= mix(vec3(1.),photo,.86)*(.80+.40*far.r);
		float bare = worn(m);
		if (bare > .02) {
			vec3 soil = textureGrad(earth,m*.55,dx*.55,dy*.55).rgb;
			soil *= soil*4.;
			float shows = smoothstep(.35,.85,bare+(.5-leaf)*.5);
			tone = mix(tone,vec3(.138,.112,.040)*mix(vec3(1.),soil,.62),shows*.62);
		}
		white *= smoothstep(.10,.34,leaf+.06);
		// Light catches single blades close by and evens out further away.
		slope *= (1.-smoothstep(.006,.040,pixel))*.85;
		NORMAL = normalize((VIEW_MATRIX*vec4(slope.x,1.,-slope.y,0.)).xyz);
	}
	ALBEDO = mix(tone,vec3(.70,.73,.68)*(.58+.62*leaf),white*.92);
	ROUGHNESS = mix(.80,.56,wetness*(.6+.4*sin(m.x*.7)*sin(m.y*.9)));
	SPECULAR = mix(.13,.34,wetness);
	if (snow > 0.) {
		vec2 state = ground_state(m);
		float c = lying(m,d,state);
		// Single blades still stand out of a thin layer.
		c = clamp(c+(c*(1.-c))*(leaf-.75)*-2.4*(1.-smoothstep(.02,.09,pixel)),0.,1.);
		// Three sizes that never line up, so that no grid shows from the stands.
		float lumps = textureLod(turf,m*.36,0.).b*.40+textureLod(turf,mat2(vec2(.8,.6),vec2(-.6,.8))*m*.13,0.).b*.34+textureLod(turf,m.yx*1.3,0.).b*.26;
		vec3 white_snow = mix(vec3(.42,.465,.54),vec3(.62,.645,.69),smoothstep(.22,.74,lumps+.55*(state.g-.5)))*mix(1.,.72,state.r);
		ALBEDO = mix(ALBEDO,white_snow,c);
		ROUGHNESS = mix(ROUGHNESS,.86,c);
		SPECULAR = mix(SPECULAR,.22,c);
		if (detailed) {
			vec2 hump = vec2(dFdx(lumps),dFdy(lumps));
			NORMAL = normalize(mix(NORMAL,normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz+vec3(-hump.x,hump.y,0.)*1.2),c));
			// Crystals that catch the light, close by only.
			float glint = fract(sin(dot(floor(m*70.),vec2(127.1,311.7)))*43758.5);
			ALBEDO += vec3(.55,.62,.75)*step(.992,glint)*c*(1.-smoothstep(.004,.014,pixel));
		}
	} else if (soaked > 0.) {
		vec2 state = ground_state(m);
		float water = standing_water(state);
		// Boots turn the softest places to mud.
		float mud = clamp(state.r*1.3-.12,0.,1.)*soaked;
		ALBEDO = mix(ALBEDO,vec3(.072,.055,.030),mud*.55*(1.-white*.6));
		ALBEDO *= 1.-.22*water;
		vec2 cell = floor(m*5.);
		float when = fract(drops*1.3+fract(sin(dot(cell,vec2(41.3,289.1)))*4758.5));
		float ring = length(fract(m*5.)-.5);
		float wave = sin((ring-when*.5)*46.)*exp(-abs(ring-when*.5)*22.)*(1.-when);
		vec3 up = (VIEW_MATRIX*vec4(wave*.30,1.,wave*.22,0.)).xyz;
		NORMAL = normalize(mix(NORMAL,normalize(up),water));
		ROUGHNESS = mix(ROUGHNESS,.07,water);
		SPECULAR = mix(SPECULAR,.55,water);
		float low = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		// The sky and the lamps in it, broken by the wind.
		float broken = .7+.6*textureLod(turf,m*.9+vec2(drops*.05,0.),0.).b;
		EMISSION = mirror*water*(.30+1.3*low)*broken;
	}
	if (pools > 0.) {
		vec2 q = (abs(m)-vec2(27.,15.))/vec2(23.,17.);
		ALBEDO *= 1.+pools*(exp(-dot(q,q))-.42);
	}
	// Thin blades glow slightly when the floodlights sit behind them.
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	ALBEDO *= 1.+grazing*.38*(1.-step(.001,snow)*.7);
}

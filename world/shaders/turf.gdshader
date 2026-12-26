shader_type spatial;
render_mode specular_schlick_ggx;
#include "turf.gdshaderinc"
varying vec3 at;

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
	SPECULAR = mix(.26,.34,wetness);
	// Thin blades glow slightly when the floodlights sit behind them.
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	ALBEDO *= 1.+grazing*.38;
}

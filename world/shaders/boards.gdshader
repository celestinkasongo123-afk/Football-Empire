shader_type spatial;
render_mode unshaded, cull_disabled;
// UV.x is metres along the ring. COLOR.r stores the advert row over eight.
uniform sampler2D adverts : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float clock = 0.;
uniform float power = 1.;
uniform float party = 0.;
uniform vec3 club : source_color = vec3(.1,.3,.9);
// The first board belongs to the competition and wears its colours.
uniform vec3 ground : source_color = vec3(.02,.05,.55);
uniform vec3 letters : source_color = vec3(1.);

void fragment() {
	float base = floor(COLOR.r*8.+.5);
	float x = UV.x;
	vec3 tone;
	if (base > 7.5) {
		// Slow light chase around the roof edge in the club colour.
		float wave = .5+.5*sin(x*.13-clock*1.1);
		tone = mix(club,vec3(1.),.14)*(.55+.75*wave*wave);
	} else {
		float beat = clock/9.;
		float slot = floor(beat);
		float change = smoothstep(.93,1.,fract(beat));
		float cell = step(1.-change,fract(x/24.+UV.y*.05));
		float row = mod(base+(slot+cell)*3.,8.);
		vec2 at = vec2(x/24.,(row+clamp(UV.y,.02,.98))/8.);
		tone = textureGrad(adverts,at,dFdx(vec2(x/24.,UV.y/8.)),dFdy(vec2(x/24.,UV.y/8.))).rgb;
		if (row < .5) tone = mix(ground,letters,smoothstep(.10,.62,dot(tone,vec3(.4,.55,.05))));
		tone = mix(tone,mix(club,vec3(1.),step(.5,fract(x*.18+UV.y*.35-clock*1.6))),party);
	}
	float pixel = fwidth(x);
	vec2 dots = abs(fract(vec2(x,UV.y)*vec2(36.,34.))-.5);
	tone *= mix(1.,1.24-.9*max(dots.x,dots.y),1.-smoothstep(.004,.016,pixel));
	ALBEDO = tone*power*(FRONT_FACING ? 1. : .0);
}

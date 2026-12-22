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
		// Two rotated scales hide the repeat of the baked grass tile.
		vec3 near = texture(turf,m*.714).rgb;
		vec3 far = texture(turf,vec2(m.y*.31-m.x*.17,m.x*.31+m.y*.17)).rgb;
		leaf = near.r*.68+far.r*.32;
		tone *= .34+1.32*leaf;
		tone = mix(tone,tone*vec3(1.42,1.05,.62),(near.g-.5)*1.1);
		white *= smoothstep(.16,.40,leaf+(1.-smoothstep(.0,.012,pixel))*.0+.12);
	}
	ALBEDO = mix(tone,vec3(.72,.76,.70)*(.62+.6*leaf),white*.93);
	ROUGHNESS = mix(.86,.42,wetness*(.6+.4*sin(m.x*.7)*sin(m.y*.9)));
	SPECULAR = mix(.22,.5,wetness);
	// Thin blades glow slightly when the floodlights sit behind them.
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	ALBEDO *= 1.+grazing*.38;
}

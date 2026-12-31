shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords, depth_draw_always;
#include "turf.gdshaderinc"
// Instances sit on an endless grid that follows the lens. Nothing is
// updated from the CPU and no blade slides as the camera moves.
uniform float span = 15.;
uniform float clock = 0.;
varying vec3 tint;

void vertex() {
	vec2 seed = MODEL_MATRIX[3].xz;
	vec3 point = VERTEX-MODEL_MATRIX[3].xyz;
	vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
	vec2 centre = CAMERA_POSITION_WORLD.xz+normalize(ahead.xz+vec2(1e-4))*span*.38;
	vec2 base = centre+mod(seed-centre+span*.5,span)-span*.5;
	vec2 gap = base-CAMERA_POSITION_WORLD.xz;
	float fade = 1.-smoothstep(span*.32,span*.49,length(base-centre));
	fade *= step(abs(base.x),64.)*step(abs(base.y),43.);
	float angle = INSTANCE_CUSTOM.x*6.283;
	float tall = (.46+.58*INSTANCE_CUSTOM.y)*fade*(1.-.8*worn(base));
	if (snow+soaked > 0.) {
		vec2 state = ground_state(base);
		tall *= 1.-.86*max(snow > 0. ? lying(base,markings(base),state) : 0.,snow > 0. ? 0. : standing_water(state));
	}
	mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
	vec2 spread = turn*point.xz;
	float sway = point.y*point.y*24.*(INSTANCE_CUSTOM.z-.35+.12*sin(clock*1.7+base.x*.8+base.y));
	vec3 world = vec3(base.x+spread.x+sway*.3,point.y*tall-.002,base.y+spread.y+sway*.2);
	float tip = clamp(point.y/.042,0.,1.);
	// Close to the lawn below, so that single blades stand out only by their shape.
	tint = turf_colour(base,normalize(gap+vec2(1e-4)),.03)*(.80+.46*tip)*(.84+.42*INSTANCE_CUSTOM.w);
	tint = mix(tint,tint*vec3(1.32,1.05,.70),INSTANCE_CUSTOM.z*.55);
	float above = normalize(CAMERA_POSITION_WORLD-vec3(base.x,0.,base.y)).y;
	tint *= 1.+pow(1.-clamp(above,0.,1.),4.)*.38;
	tint = mix(tint,vec3(.66,.70,.63)*(.42+.72*tip),paint(markings(base),.02)*.93);
	VERTEX = world;
	NORMAL = normalize(vec3(spread.x*6.,1.,spread.y*6.));
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz*.8+NORMAL*.2);
	// Multisampling can extrapolate past the edge of a blade this thin.
	vec3 leaf = clamp(tint,vec3(.004,.006,.001),vec3(.75));
	ALBEDO = leaf;
	ROUGHNESS = 1.;
	SPECULAR = 0.;
	BACKLIGHT = leaf*vec3(.34,.30,.12);
	// Writing alpha keeps blades out of the depth pre-pass. Their position is
	// computed here, and the two passes may round it differently, which left
	// holes that showed the sky through the grass.
	ALPHA = 1.;
}

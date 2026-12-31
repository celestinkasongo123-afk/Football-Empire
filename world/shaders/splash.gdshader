shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
// Little crowns where drops hit the grass near a low lens.
uniform vec3 centre;
uniform float span = 26.;
uniform float clock = 0.;
uniform vec3 tone : source_color = vec3(1.);
varying float seen;

float roll(vec2 p) { return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5); }

void vertex() {
	float own = INSTANCE_CUSTOM.x;
	float beat = clock*2.6+own*17.;
	float turn = floor(beat);
	float t = fract(beat);
	vec2 at = vec2(roll(vec2(turn,own*91.)),roll(vec2(own*37.,turn+5.)))*span-span*.5+centre.xz;
	vec3 look = vec3(at.x,0.,at.y)-CAMERA_POSITION_WORLD;
	vec3 side = normalize(cross(vec3(0.,1.,0.),look));
	vec2 corner = UV-vec2(.5,1.);
	float size = .035+.075*t;
	VERTEX = vec3(at.x,.004,at.y)+side*corner.x*size*2.+vec3(0.,1.,0.)*-corner.y*size*(1.1-t*.9);
	seen = (1.-t)*(1.-smoothstep(9.,17.,length(look)));
}

void fragment() {
	vec2 p = vec2(UV.x*2.-1.,1.-UV.y);
	float arc = 1.-smoothstep(.0,.30,abs(length(vec2(p.x,p.y*1.1))-.72));
	ALBEDO = tone;
	ALPHA = arc*seen*.42;
}

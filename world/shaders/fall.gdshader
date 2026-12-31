shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
// Rain and snow in a box of air in front of the lens. Whatever leaves it on one side comes in
// on the other, so a few thousand of them are enough everywhere.
uniform vec3 centre;
uniform vec3 box = vec3(56.,26.,56.);
uniform vec3 speed = vec3(0.,-9.,0.);
uniform float clock = 0.;
uniform bool flakes = false;
uniform vec3 tone : source_color = vec3(1.);
uniform float strength = 1.;
varying float seen;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec2 corner = UV-vec2(.5);
	float own = INSTANCE_CUSTOM.x;
	vec3 way = speed*(.82+.36*own);
	if (flakes) home.xz += vec2(sin(clock*(1.1+own)+own*40.),cos(clock*(.9+own)+own*63.))*.34;
	vec3 point = mod(home+way*clock-centre+box*.5,box)-box*.5+centre;
	vec3 look = point-CAMERA_POSITION_WORLD;
	float far = length(look);
	if (flakes) {
		// Some are close enough to be out of focus.
		float big = step(.86,INSTANCE_CUSTOM.w)*smoothstep(14.,4.,far);
		float size = max(.020+.030*INSTANCE_CUSTOM.y,far*(.0021+.0015*INSTANCE_CUSTOM.y))*(1.+2.4*big);
		// Driven by the wind they draw out a little.
		VERTEX = point+(INV_VIEW_MATRIX[0].xyz*corner.x+INV_VIEW_MATRIX[1].xyz*corner.y)*size*2.+way*corner.x*size*.34;
		seen = smoothstep(.5,1.8,far)*(1.-smoothstep(box.x*.36,box.x*.5,far))*(.55+.45*INSTANCE_CUSTOM.z)*(1.-.5*big);
	} else {
		vec3 along = normalize(way);
		vec3 side = normalize(cross(along,look));
		VERTEX = point+along*corner.y*(.42+.34*own)+side*corner.x*max(.006,far*.00100);
		seen = smoothstep(.8,2.6,far)*(1.-smoothstep(box.x*.34,box.x*.5,far))*(.45+.55*INSTANCE_CUSTOM.z);
	}
	seen *= step(.03,point.y)*strength;
}

void fragment() {
	vec2 p = UV*2.-1.;
	float a = flakes ? 1.-smoothstep(.25,1.,length(p)) : (1.-abs(p.x))*(1.-p.y*p.y);
	ALBEDO = tone;
	ALPHA = a*seen;
}

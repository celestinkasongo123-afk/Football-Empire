shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// INSTANCE_CUSTOM: phase, size, spike strength, 1 for a cloud of light.
uniform float power = 1.;
varying flat vec3 spec;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 gap = CAMERA_POSITION_WORLD-at;
	float distance_to = length(gap);
	float size = INSTANCE_CUSTOM.y*10.*clamp(distance_to/70.,.35,1.7);
	spec = vec3(INSTANCE_CUSTOM.x,INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w);
	vec3 world = at+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*size+normalize(gap)*.6;
	VERTEX = (inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
}
void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	if (spec.z > .5) {
		float soft = max(0.,1.-r);
		ALBEDO = vec3(.50,.66,1.)*soft*soft*.17*power;
	} else {
	float halo = pow(max(0.,1.-r),3.2)*.42;
	float core = pow(max(0.,1.-r*3.4),2.);
	float rays = 0.;
	for (int i = 0; i < 3; i++) {
		float a = .26+float(i)*1.0472;
		vec2 q = vec2(p.x*cos(a)+p.y*sin(a),p.y*cos(a)-p.x*sin(a));
		rays += pow(max(0.,1.-abs(q.y)*26.),2.)*pow(max(0.,1.-abs(q.x)),2.6);
	}
	ALBEDO = (vec3(.52,.70,1.)*halo+vec3(.9,.96,1.)*(core+rays*.55*spec.y))*power;
	}
}

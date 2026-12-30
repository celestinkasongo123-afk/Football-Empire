// Rest-space displacements in metres. Each head and its attached hairs use
// the same field. Keep the eye line anchored while the inner brow tilts.
uniform vec4 reaction = vec4(0.);

float muscle_weight(vec2 at, vec2 centre, vec2 radius) {
	vec2 d = (at-centre)/radius;
	float w = max(0.,1.-dot(d,d));
	return w*w*(3.-2.*w);
}

vec3 expression_shift(vec2 point) {
	vec2 p = vec2(abs(point.x),point.y)*1000.;
	float s = sign(point.x);
	vec3 delta = vec3(0.);
	if (p.y > 31.) {
		float inner = muscle_weight(p,vec2(16.,54.),vec2(26.,17.));
		float arch = muscle_weight(p,vec2(40.,57.),vec2(24.,17.));
		delta.y += 3.4*inner*reaction.y + 2.2*arch*(max(reaction.y,0.)-reaction.x);
		delta.x -= s*inner*(1.15*max(-reaction.y,0.)+reaction.x);
		delta.z -= inner*max(-reaction.y,0.);
	} else if (p.y < 27.) {
		float corner = muscle_weight(p,vec2(29.,-32.),vec2(35.,23.));
		float lip = muscle_weight(p,vec2(0.,-32.),vec2(33.,22.));
		float upper = muscle_weight(p,vec2(9.,-20.),vec2(17.,14.));
		float chin = muscle_weight(p,vec2(0.,-53.),vec2(24.,21.));
		float nose = muscle_weight(p,vec2(13.,-4.),vec2(13.,15.));
		float cheek = muscle_weight(p,vec2(38.,6.),vec2(24.,20.));
		delta.x = s*(nose*1.15*reaction.w - corner*(3.9*reaction.z+.8*reaction.x));
		delta.y = reaction.x*(chin*1.1-3.45*corner) + (upper*1.35+nose*1.1+cheek*2.)*reaction.w;
		delta.z = -lip*(reaction.z*4.7+reaction.x*.65)-chin*reaction.x*1.3-cheek*reaction.w*1.3;
	}
	return delta*.001;
}

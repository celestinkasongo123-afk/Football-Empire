extends RefCounted

const NAMES := ["Balanced","Upright","Power","Compact","Wide"]

const FORMS := [
	[.18,.76,1.49,.21,.2],
	[.065,.68,1.34,.16,.16],
	[.335,.94,1.59,.24,.26],
	[.225,.57,1.79,.13,.125],
	[.145,.82,1.28,.395,.275],
]
const Look := preload("res://world/athlete_look.gd")

static func resolve(profile: Dictionary,fallback: int) -> int:
	var key := Look.identity(profile,fallback)
	var preferred: int = [0,2,1,0,3,4,2,0,1,3][posmod(hash("run%d"%key),10)]
	return clampi(int(profile.get("run_style",preferred)),0,NAMES.size()-1)

static func pose(p,run: float) -> void:

	var mix: float = smoothstep(.18,.67,run)*smoothstep(.25,.92,-p.direction.y)*(1.0-p.guard_weight)
	if mix < .001: return
	var form: Array = FORMS[p.run_style]
	var sprint := smoothstep(.36,1.0,run)
	var worn: float = p.tired*run
	var hips: Basis = p.pelvis.basis
	var chest: Basis = (hips*p.torso.basis).orthonormalized()

	var lead := clampf(((hips*p.thighs[0].basis.y).z-(hips*p.thighs[1].basis.y).z)*.86,-1.0,1.0)
	var angles := chest.get_euler()
	var pitch: float = form[0]*(.6+.4*sprint)+.045*p.dribble+.07*worn+.035*p.lean
	pitch += clampf((.2-p.posture)*.24,-.05,.05)
	var rotation: float = form[4]*lead*(.8+.2*p.twist)+.075*p.turn

	var target := Vector3(-pitch+.11*clampf(angles.x+.2,-.4,.4),rotation,.58*angles.z-.09*p.turn)
	var result := chest.slerp(Basis.from_euler(target),mix*.88)
	p.torso.quaternion = (hips.inverse()*result).get_rotation_quaternion()

	var facing: Basis = result*Basis(p.head.quaternion)
	var level := facing.get_euler()
	level.x = lerpf(level.x,-.025+p.posture*.35*run+.025*worn,mix*.83)
	level.y = lerpf(level.y,.13*p.turn+.06*lead,mix*.71)
	level.z *= 1.0-.72*mix
	p.head.quaternion = (result.inverse()*Basis.from_euler(level)).get_rotation_quaternion()
	for i in 2:
		var side := i*2-1
		var beat := lead*side
		var spread: float = form[3]+.32*p.flare+.115*p.dribble
		spread += .15*maxf(0.0,-side*p.turn)
		var swing: float = form[1]*(.73+.27*sprint)*clampf(.77+.22*p.swing+.17*side*p.uneven,.8,1.2)
		var lift: float = -.205+beat*swing*(1.0-.18*worn-.13*p.dribble)
		var bend: float = form[2]+.19*beat+.19*p.elbow-.12*worn
		var upper := Vector3(spread-.075*beat,-cos(lift),-sin(lift))
		var lower := Vector3(-.1-.21*beat-.24*p.inward,-cos(lift+bend),-sin(lift+bend))
		p._aim(i,upper,lower,mix*(.83+.1*sprint))

extends "res://body_rig.gd"

# One forearm solver, two sockets. The barrel translates back on a short rail
# before the scythe sweeps past it. No independent hand sprite is drawn.
const SHOTS:=[.67,.88,1.09]
const PORTS:=[Vector2(462,218),Vector2(477,259),Vector2(462,303)]
const SICKLE_TIP:=Vector2(1464,946)
const SICKLE_CENTER:=Vector2(1060,611)
const GUN_ROOT:=Vector2(73,256)
const SLICE:=2.02
var t:=0.
var aim:=0.
var kick:=0.
var tucked:=0.
var slash:=0.
var edge:=Vector2.ZERO
var muzzle:=Vector2.ZERO
var receiver:=Vector2.ZERO
var wrist_world:=Vector2.ZERO

func prepare():
	load_body()
	spec=4
	graft_ids=[-1,-1,-1,-1,-1,-1]

static func pulse(x:float,attack:float,release:float)->float:
	return smoothstep(0.,attack,x)*(1.-smoothstep(attack,release,x))

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	aim=smoothstep(.22,.60,t)-smoothstep(1.26,1.52,t)
	tucked=smoothstep(1.28,1.61,t)-smoothstep(2.68,3.07,t)
	slash=smoothstep(1.84,2.14,t)-smoothstep(2.30,2.91,t)
	kick=0.
	for at in SHOTS:kick+=pulse(t-at,.043,.182)
	super.knife_pose(ap,swing,seconds,raised)
	var fold:=smoothstep(1.4,1.82,t)-smoothstep(1.88,2.05,t)
	var goal:=Vector2(90,58).lerp(Vector2(110,30),aim)
	goal+=Vector2(-14,-8)*kick+Vector2(-31,4)*fold+Vector2(24,-43)*slash
	goal+=Vector2(0,cos(seconds*2.)*2.)
	var d:=clampf(goal.length(),14.,114.6)
	var along:=(d*d+51.*51.-64.*64.)/(2.*d)
	var dir:=goal.normalized()
	ap.elbow=ap.shoulder+dir*along-dir.orthogonal()*sqrt(51.*51.-along*along)
	ap.wrist=ap.shoulder+dir*d
	ap.upper=Vector2.DOWN.angle_to(ap.elbow-ap.shoulder)
	ap.lower=Vector2.DOWN.angle_to(ap.wrist-ap.elbow)
	ap.grip=ap.wrist
	ap.grip_angle=.12+.34*aim+.62*fold-1.19*slash+.023*sin(seconds*3.)

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	var upper:=(elbow-p).rotated(-.74*aim+.55*slash)
	var fore:=(wrist-elbow).rotated(-1.15*aim-.36*tucked+.90*slash)
	super.arm(r,p,p+upper,p+upper+fore,near,hand,skip)

# Both firing effects and drawing use the exact same projected barrel.
func gun_frame(w:Vector2)->Transform2D:
	var anchor:=w+Vector2(-13.+aim*34.-tucked*78.-kick*21.,-54.-23.*aim+14.*tucked)
	var a:=lerpf(.10,.147,aim)-.26*kick+.08*tucked
	return Transform2D(a,Vector2.ONE*(.45-.065*tucked),0.,anchor)

func blade_frame(ap:Dictionary,xf:Transform2D)->Transform2D:
	return Transform2D(ap.grip_angle,Vector2.ONE*(.54+.092*slash),0.,xf*ap.wrist)

func knife(r,ap:Dictionary):
	var c=r.canvas
	var base:Transform2D=r.root
	var w:Vector2=base*ap.wrist
	var e:Vector2=base*ap.elbow
	var axle:=gun_frame(w)
	var jaw:=blade_frame(ap,base)
	wrist_world=w
	receiver=axle.origin
	edge=jaw*(SICKLE_TIP-SICKLE_CENTER)
	var slot:=0
	for i in SHOTS.size():
		if t>=SHOTS[i]:slot=i
	muzzle=axle*(PORTS[slot]-GUN_ROOT)
	graft_arm(r,ap.shoulder,ap.elbow,ap.wrist,false,Color.WHITE,0)
	# A pinned carriage runs above the forearm. Two tendons wrap the housing.
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var mount:=axle*Vector2(92,20)
	c.piston(e.lerp(w,.44),receiver,14.)
	c.piston(w,mount,17.)
	graft.root(r,Transform2D.IDENTITY,e,e+Vector2(7,-56),receiver+Vector2(-25,-34),mount,11.)
	c.draw_set_transform_matrix(axle)
	c.draw_texture(gun.weapon,-GUN_ROOT)
	for j in 2:
		var start:Vector2=e.lerp(w,.55+.30*j)
		var end:=axle*Vector2(36.+107.*j,-43.)
		graft.root(r,Transform2D.IDENTITY,start,start+Vector2(8,-32),end+Vector2(-34,-20),end,10.)
		graft.stud(r,Transform2D.IDENTITY,end,8.)
	c.draw_set_transform_matrix(jaw)
	var box:Rect2=r.PIECES[1][1]
	c.draw_texture_rect_region(r.sheets[1],Rect2(box.position-SICKLE_CENTER,box.size),box)
	c.glow(Vector2(210,10),67.,Color(1.,.085,.045,.20+.42*tucked))
	graft.stud(r,Transform2D.IDENTITY,w,19.)
	r.at()
	r.joints[0]=ap.wrist

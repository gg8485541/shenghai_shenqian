extends "res://body_rig.gd"

const TAU_TURNS:=4.*TAU
const AXIAL:=.52
const SCALE_BLADE:=.67
const GRIP:=Vector2(115.,235.)
var clock_s:=0.
var launch:=0.
var pull:=0.
var tension:=0.
var beat:=0.
var blade:Texture2D
var hub:=Vector2.ZERO
var tip:=Vector2.ZERO
var joint:=Vector2.ZERO
var phase:=0.
var loaded:=0.
var spread:=0.
var split:=0.
var rpm_ratio:=0.
var ram:=0.
var angle:=0.

# Identity in the showcase. Combat maps stage units to the live actor scale.
var projection:=Transform2D.IDENTITY
var combat_target:=Vector2.INF

func prepare():
	load_body()
	spec=4
	graft_ids=[-1,-1,-1,-1,-1,-1]
	blade=GripArt.new(0).weapon

# Integral of a smooth velocity ramp. Four complete turns bring the key
# back to the same notch even on paused, skipped or backward frames.
static func ramp(t:float,a:float,b:float)->float:
	var u:=clampf((t-a)/(b-a),0.,1.)
	return (b-a)*u*u*u*(1.-u*.5)+maxf(0.,t-b)

static func spin_angle(t:float)->float:
	return TAU_TURNS*(ramp(t,.27,.68)-ramp(t,1.10,1.75))/.95

static func power(t:float)->float:
	return smoothstep(.27,.68,t)-smoothstep(1.10,1.75,t)

static func stroke(t:float)->float:
	return smoothstep(.61,.79,t)*(1.-smoothstep(1.105,1.41,t))

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	super.knife_pose(ap,swing,seconds,raised)
	var t:=clock_s
	loaded=smoothstep(-.75,-.52,t)-smoothstep(2.29,2.48,t)
	split=smoothstep(-.43,.016,t)-smoothstep(1.99,2.31,t)
	spread=smoothstep(-.045,.24,t)-smoothstep(1.73,2.03,t)
	phase=spin_angle(t)
	rpm_ratio=power(t)
	ram=stroke(t)
	var rest:float=-.09+.032*sin(3.*seconds)
	angle=lerpf(rest,-.045,spread)+.12*tension+.11*pull
	ap.grip_angle=angle
	ap.grip=ap.wrist+Vector2.from_angle(angle)*70.

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	# Brace the engine during ignition, counterbalance the hydraulic lunge.
	var brace:=loaded*(1.-ram)
	var upper:=(elbow-p).rotated(-.50*brace+.20*ram)
	var fore:=(wrist-elbow).rotated(-1.04*brace+.46*ram-.18*pull)
	super.arm(r,p,p+upper,p+upper+fore,near,hand,skip)

func knife(r,ap:Dictionary):
	var c=r.canvas
	joint=r.root*ap.wrist
	var rest:Vector2=r.root*ap.grip
	var grind:=ram*sin(clock_s*103.)
	# Follow through as the sentinel recoils, keeping the drill seated.
	var follow:=52.*smoothstep(.74,.90,clock_s)
	hub=rest.lerp(Vector2(914.+follow+6.*grind,415.+4.*sin(clock_s*70.)),ram)
	if combat_target.is_finite():
		var axis:Vector2=joint.direction_to(combat_target)
		hub=rest.lerp(combat_target-axis*(175.-follow-5.*grind),ram)
	angle=joint.angle_to_point(hub)
	var base:=Transform2D(angle,hub)
	tip=base*Vector2(212.,0.)
	if not combat_target.is_finite():graft_arm(r,ap.shoulder,ap.elbow,ap.wrist,true,Color.WHITE,0)
	base=projection*base
	draw_barrel(r,base,joint.distance_to(hub))
	# The second leaf indexes round the back of the chuck before opening.
	for front in [false,true]:
		if front:
			draw_bit(r,base)
		for j in [1,0]:
			var theta:float=phase-j*PI*split
			if (sin(theta)>.0001 or (j==0 and absf(sin(theta))<=.0001))!=front:continue
			draw_leaf(r,base,theta,j)
	r.joints[0]=r.root.affine_inverse()*hub
	r.at()

func draw_barrel(r,base:Transform2D,distance:float):
	var c=r.canvas
	c.draw_set_transform_matrix(base)
	var a:=Vector2(-distance,0.)
	# Nested steel tubes. Each section emerges from the lip of the one behind.
	var sleeve:Texture2D=r.v3_layers.get("forearm")
	c.piston(a,Vector2.ZERO,31.)
	if sleeve:
		for i in range(2,-1,-1):
			var anchor:=a.lerp(Vector2.ZERO,i*.31)
			var width:=71.-11.*i
			var length0:=.36*distance
			c.draw_set_transform_matrix(base*Transform2D(-PI*.5,anchor))
			c.draw_texture_rect_region(sleeve,Rect2(-width*.5,-7.,width,length0+12.),Rect2(19.,183.,113.,179.))
	c.draw_set_transform_matrix(base)
	for side in [-1,1]:
		c.piston(a+Vector2(0,side*27.),Vector2(-23.,side*23.),7.)
		var ends:=PackedVector2Array()
		for i in 21:
			var u:=i/20.
			ends.append(a.lerp(Vector2(-20,0),u)+Vector2(0,side*(19.+sin(PI*u)*(28.+6.*ram))))
		for band in [[11.,"160f13"],[8.,"55342c"],[3.,"b67a48"]]:
			c.draw_polyline(ends,Color(band[1]),band[0],true)
	for u in [.0,.31,.62]:
		var point:=a.lerp(Vector2.ZERO,u)
		graft.seat(r,base,point,PI,Vector2(34.,75.-u*24.),true)
		graft.stud(r,base,point+Vector2(0,14),10.)
	graft.seat(r,base,Vector2(-32.,0.),PI,Vector2(72.,118.),true)
	c.draw_set_transform_matrix(base)
	for i in 3:
		var x:float=-distance+13.+i*11.
		c.ln(Vector2(x,-20),Vector2(x,20),Color("37201c"),7.)
		c.ln(Vector2(x,-16),Vector2(x,16),Color("ffae49"),3.)

func draw_bit(r,base:Transform2D):
	var c=r.canvas
	c.draw_set_transform_matrix(base)
	# The Atlas drill points left. Its brass collar occupies x=600..743.
	var box:Rect2=r.PIECES[0][1]
	c.draw_set_transform_matrix(base*Transform2D(PI,Vector2(.357,.405),0.,Vector2(-33,0)))
	c.draw_texture_rect_region(r.sheets[2],Rect2(box.position-Vector2(707,752),box.size),box)
	c.draw_set_transform_matrix(base)
	# Moving spiral highlights travel along the teeth, locked to rotor speed.
	if rpm_ratio>.01:
		for j in 6:
			var u:=fposmod(j/6.+phase/TAU/6.,1.)
			var rr:=35.*(1.-u)+2.
			var p:=Vector2(38.+u*169.,-7.*u)
			var stripe:=PackedVector2Array()
			for k in 15:
				var f:=k/14.
				stripe.append(p+Vector2(rr*(f-.5)*.58+5.*sin(f*PI),rr*(2.*f-1.)))
			c.draw_polyline(stripe,Color(1.,.42,.04,.55*rpm_ratio),7.*(1.-u)+1.,true)
			c.draw_polyline(stripe,Color(1.,.94,.60,.86*rpm_ratio),2.,true)
		c.glow(Vector2(200.,-7.),52.,Color(1.,.34,.035,rpm_ratio*.68))
	# Steel bearing, with indexed lights on the near half of the ring.
	for i in 12:
		var a:=phase+i*TAU/12.
		if sin(a)<0.:continue
		var p:=Vector2(25.*sin(a)-6.,-43.*cos(a))
		c.rivet(p,4.5)
		c.glow(p,11.,Color(1.,.46,.04,.72*loaded))

# Project a rotating radial plane onto the side-on camera. The thickness
# axis and cutting edge are kept separate so a blade never vanishes edge-on.
func plane(theta:float,leaf:int)->Transform2D:
	var radial:=Vector2(sin(theta)*AXIAL,-cos(theta))
	var hinge:=Vector2(-3.+13.*loaded,0.)+radial*(52.+leaf*6.+11.*spread)
	var open:=.255+spread*.82+.04*sin(PI*spread)
	var x:=Vector2.RIGHT*cos(open)+radial*sin(open)
	var y:=Vector2.RIGHT*sin(open)-radial*cos(open)
	return Transform2D(x*SCALE_BLADE,y*SCALE_BLADE,hinge-x*(loaded*28.))

# Connect the two outer corners at consecutive angles. The hot rim tapers
# off towards the oldest sample; trails follow the same phase as the hinge.
func draw_wake(c,base:Transform2D,j:int):
	var path:=PackedVector2Array()
	var colors:=PackedColorArray()
	var faces:=PackedInt32Array()
	c.draw_set_transform_matrix(base)
	var n:=30
	for k in n+1:
		var u:=float(k)/n
		var past:=clock_s-u*.069*rpm_ratio
		var pose:=plane(spin_angle(past)-j*PI,j)
		var offset:=Vector2((stroke(past)-ram)*334.,0.)
		var sharp:=pose*Vector2(365.,60.)+offset
		var back:=pose*Vector2(340.,-44.)+offset
		var alpha:float=(1.-u)*(1.-u)*rpm_ratio
		var bands:=[0.,.07*(1.-u),.24,.87,1.]
		var shades:=[Color(1.,.94,.64,.95),Color(1.,.61,.15,.91),Color(1.,.25,.01,.37),Color(.88,.20,.03,.08),Color(1.,.76,.38,.34)]
		for m in bands.size():
			var id:=path.size()
			path.append(sharp.lerp(back,bands[m]))
			colors.append(Color(shades[m],shades[m].a*alpha))
			if m>0 and k>0:
				var prev:=id-bands.size()
				faces.append_array(PackedInt32Array([prev-1,prev,id,id,id-1,prev-1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),faces,path,colors)

func draw_leaf(r,base:Transform2D,theta:float,j:int):
	var c=r.canvas
	var local:=plane(theta,j)
	var radial:=Vector2(sin(theta)*AXIAL,-cos(theta))
	var pivot:=local*Vector2(28.*loaded/SCALE_BLADE,0.)
	var gain:=clampf(.80+.34*sin(theta)+.18*cos(theta),.56,1.08)
	if rpm_ratio>.02:draw_wake(c,base,j)
	c.draw_set_transform_matrix(base)
	c.piston(radial*22.,pivot,18.)
	# Forged back, then the sharpened blade face.
	var edge:=Vector2(AXIAL*cos(theta),sin(theta))*6.
	var xy:=Rect2(-GRIP,Vector2(512.,512.))
	if absf(cos(theta))>.024:
		var back:=local
		back.origin-=edge
		c.draw_set_transform_matrix(base*back)
		c.draw_texture_rect(blade,xy,false,Color("3b2321"))
		c.draw_set_transform_matrix(base*local)
		c.draw_texture_rect(blade,xy,false,Color(gain*1.08,gain,gain*.94))
	else:
		c.ln(pivot,local*Vector2(370.,22.),Color("ae7849"),7.)
	c.draw_set_transform_matrix(base)
	var edge_a:=local*Vector2(94.,78.)
	var edge_b:=local*Vector2(367.,61.)
	if rpm_ratio>.01:
		c.ln(edge_a,edge_b,Color(1.,.62,.16,.52*rpm_ratio),4.)
		c.glow(edge_b,27.,Color(1.,.45,.06,.58*rpm_ratio))
	# Two knuckles clamp the tang around the indexed hinge pin.
	graft.stud(r,base,pivot,23.)
	graft.stud(r,base,local*Vector2(69.,-6.),11.)
	c.draw_set_transform_matrix(base)
	c.glow(pivot,27.,Color(1.,.37,.035,.77*loaded))
	c.disk(pivot,4.,Color("ffec92") if loaded>.84 else Color("67432e"))

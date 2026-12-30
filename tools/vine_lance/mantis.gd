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

# Identity in the showcase. Combat maps stage units to the live actor scale.
var projection:=Transform2D.IDENTITY
var combat_target:=Vector2.INF

func prepare():
	load_body()
	spec=4
	graft_ids=[-1,-1,-1,-1,-1,-1]

static func pulse(x:float,attack:float,release:float)->float:
	return smoothstep(0.,attack,x)*(1.-smoothstep(attack,release,x))

# The hips lead the elbow. The wrist stays cocked until the last part of the cut.
static func body_age(at:float)->float:
	if at<1.32 or at>=2.89:return -1.
	return .043*smoothstep(1.32,1.76,at)+.101*smoothstep(1.84,2.03,at)+.336*smoothstep(2.13,2.89,at)

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	aim=smoothstep(.22,.60,t)-smoothstep(1.26,1.52,t)
	tucked=smoothstep(1.28,1.61,t)-smoothstep(2.68,3.07,t)
	slash=smoothstep(1.89,2.036,t)-smoothstep(2.32,2.94,t)
	kick=0.
	for at in SHOTS:kick+=pulse(t-at,.043,.182)
	super.knife_pose(ap,swing,seconds,raised)
	var fold:=smoothstep(1.36,1.79,t)-smoothstep(1.86,2.018,t)
	var cock:=smoothstep(1.39,1.81,t)-smoothstep(1.918,2.085,t)
	var follow:=smoothstep(1.99,2.105,t)-smoothstep(2.17,2.54,t)
	var spring:=pulse(t-2.12,.115,.39)
	var goal:=Vector2(90,58).lerp(Vector2(110,30),aim)
	goal+=Vector2(-14,-8)*kick+Vector2(-46,-60)*fold+Vector2(29,-48)*slash+Vector2(-16,24)*follow+Vector2(5,-9)*spring
	goal+=Vector2(0,cos(seconds*2.)*2.)
	var d:=clampf(goal.length(),14.,114.6)
	var along:=(d*d+51.*51.-64.*64.)/(2.*d)
	var dir:=goal.normalized()
	ap.elbow=ap.shoulder+dir*along-dir.orthogonal()*sqrt(51.*51.-along*along)
	ap.wrist=ap.shoulder+dir*d
	ap.upper=Vector2.DOWN.angle_to(ap.elbow-ap.shoulder)
	ap.lower=Vector2.DOWN.angle_to(ap.wrist-ap.elbow)
	ap.grip=ap.wrist
	ap.grip_angle=.12+.34*aim-1.91*cock-.275*slash+.48*follow-.125*spring+.023*sin(seconds*3.)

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
	return Transform2D(ap.grip_angle,Vector2.ONE*(.54+.119*slash),0.,xf*ap.wrist)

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
	if not combat_target.is_finite():graft_arm(r,ap.shoulder,ap.elbow,ap.wrist,false,Color.WHITE,0)
	# A pinned carriage runs above the forearm. Two tendons wrap the housing.
	c.draw_set_transform_matrix(projection)
	var mount:=axle*Vector2(92,20)
	c.piston(e.lerp(w,.44),receiver,14.)
	c.piston(w,mount,17.)
	graft.root(r,projection,e,e+Vector2(7,-56),receiver+Vector2(-25,-34),mount,11.)
	c.draw_set_transform_matrix(projection*axle)
	c.draw_texture(gun.weapon,-GUN_ROOT)
	for j in 2:
		var start:Vector2=e.lerp(w,.55+.30*j)
		var end:=axle*Vector2(36.+107.*j,-43.)
		graft.root(r,projection,start,start+Vector2(8,-32),end+Vector2(-34,-20),end,10.)
		graft.stud(r,projection,end,8.)
	c.draw_set_transform_matrix(projection*jaw)
	var box:Rect2=r.PIECES[1][1]
	c.draw_texture_rect_region(r.sheets[1],Rect2(box.position-SICKLE_CENTER,box.size),box)
	charge(c)
	graft.stud(r,projection,w,19.)
	r.at()
	r.joints[0]=ap.wrist


static func sweep(canvas,t_now:float,trail:PackedVector2Array,anchor:Vector2):
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var faces:=PackedInt32Array()
	for j in trail.size():
		var age:=t_now-(1.78+j/240.)
		if age<0. or age>.195:continue
		var strength:=sin(PI*pow(age/.195,.62))*smoothstep(1.885,1.97,t_now-age)*smoothstep(1.92,2.00,t_now)*(1.-smoothstep(2.092,2.26,t_now))
		var taper:=smoothstep(1.91,2.016,t_now-age)*(1.-smoothstep(2.068,2.115,t_now-age))
		var k:=points.size()
		var ray:=trail[j]-anchor
		points.append_array(PackedVector2Array([trail[j],trail[j]-ray*(.009+.026*taper),trail[j]-ray*(.12+.31*taper)]))
		colors.append_array(PackedColorArray([Color(1.,.94,.63,strength),Color(1.,.16,.045,.89*strength),Color(.72,.005,.03,0.)]))
		if k>=3:faces.append_array(PackedInt32Array([k-3,k-2,k,k,k-2,k+1,k-2,k-1,k+1,k+1,k-1,k+2]))
	if not faces.is_empty():RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),faces,points,colors)

# The lit edge and the detached wave use the same curve in blade atlas units.
const ARRIVAL:=2.44
var release_frame:=Transform2D.IDENTITY
var wave_tip:=Vector2.ZERO
var light_enabled:=true

static func inner(u:float)->Vector2:
	return Vector2(108,47).bezier_interpolate(Vector2(174,-48),Vector2(461,85),SICKLE_TIP-SICKLE_CENTER,u)

func charge(c):
	var power:=smoothstep(1.42,1.93,t)*(1.-smoothstep(SLICE,SLICE+.085,t))
	if power<=.001:return
	var line:=PackedVector2Array()
	for i in 41:line.append(inner(i/40.))
	if light_enabled:c.draw_polyline(line,Color(.99,.025,.02,.42*power),24.,true)
	c.draw_polyline(line,Color(1.,.28,.055,.93*power),9.,true)
	c.draw_polyline(line,Color(1.,.9,.56,power),3.5,true)

# Sampled analytically so a skipped release frame still produces a full arc.
func wave(c,target:Vector2,scale0:float,detail:bool,lift:=0.):
	var age:=t-SLICE
	if age<0. or t>ARRIVAL+.24:return
	var u:=clampf(age/(ARRIVAL-SLICE),0.,1.)
	var unfold:=smoothstep(0.,.26,u)
	var fade:=1.-smoothstep(ARRIVAL,ARRIVAL+.105,t)
	var start:=release_frame*inner(.5)
	var dir:=start.direction_to(target)
	var normal:=dir.orthogonal()
	# Rotate the cutting edge before stretching it. Blending the projected
	# endpoints directly collapses the crescent when the wrist is horizontal.
	var chord:Vector2=release_frame*inner(1.)-release_frame*inner(0.)
	var turn:=chord.angle_to(normal)
	var facing:=dir.rotated(-turn*(1.-unfold))
	wave_tip=start.lerp(target,u*(1.18-.18*u))+Vector2.UP*lift*sin(PI*u)
	var center:=wave_tip+dir*smoothstep(ARRIVAL,ARRIVAL+.11,t)*70.*scale0
	var height:=scale0*(138.+29.*sin(PI*u)+33.*smoothstep(.87,1.,u))
	var verts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var palette:=[Color("49081800"),Color("820623eb"),Color("dc1c29ed"),Color("ff642b"),Color("fff1a6"),Color("ff4718cc")]
	var bands:=[1.6,1.,.55,.2,.065,0.]
	for i in 65:
		var v:=i/64.
		var y:=2.*v-1.
		var bell:=1.-y*y
		var rim:=center+normal*y*height-dir*height*(.54*y*y+.17*y)
		var curved:=center+(release_frame*inner(v)-start).rotated(turn*unfold)
		var p:=curved.lerp(rim,unfold)
		var width:=height*(.04+.20*unfold)*pow(bell,.82)
		for j in bands.size():
			var k:=verts.size()
			var amount:float=bands[j]
			if j<3:
				var tooth:=pow(fposmod(v*9.,1.),3.)*unfold
				amount*=1.+.13*sin(27.*v+age*17.)+.042*sin(89.*v)+tooth*.38
			verts.append(p-facing*width*amount)
			var color:Color=palette[j]
			color.a*=fade
			colors.append(color)
			if i>0 and j>0:indices.append_array(PackedInt32Array([k-7,k-6,k,k-7,k,k-1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,verts,colors)
	if light_enabled:c.glow(center,height*.48,Color(1.,.08,.01,.31*fade))
	if t>=ARRIVAL:
		cut_mark(c,target,dir,scale0,t-ARRIVAL,detail)
	if not detail:return
	for j in 5:
		var y:float=[-.71,-.41,-.17,.28,.63][j]
		var head:=center+normal*y*height-dir*height*(.54*y*y+.17*y+.11)
		var line:=PackedVector2Array()
		var tint:=PackedColorArray()
		for i in 19:
			var v:=i/18.
			line.append(head-dir*height*v*(.42+.17*(j%3))*unfold+normal*height*v*(.07*sin(9.*v+j+age*21.)-.16*y))
			tint.append(Color(1.,.09+.08*(j%2),.09,.86*fade*unfold*(1.-v)))
		if unfold>.01:c.draw_polyline_colors(line,tint,2.4*scale0,true)
	if t<ARRIVAL or t>=ARRIVAL+.22:return
	for j in 12:
		var a:=(t-ARRIVAL)/.24
		var ray:=dir.rotated(1.38*sin(j*14.42))
		var p:=target+ray*height*(.12+sqrt(a)*(.52+.20*(j%4)))
		var d:=ray*scale0*(16.+j)*(1.-a)
		c.draw_colored_polygon(PackedVector2Array([p-d,p+d,p+d.orthogonal()*.26]),Color(1.,.18+.18*(j%3),.06,1.-a))

# A tapering incision aligned to the downward stroke. No second damage event.
func cut_mark(c,target:Vector2,dir:Vector2,scale0:float,age:float,detail:bool):
	var force:=1.-smoothstep(.015,.19,age)
	if force<.04:return
	var slash_dir:=dir.rotated(1.14)
	var normal:=slash_dir.orthogonal()
	var radius:=(156.+58.*smoothstep(0.,.095,age))*scale0
	var p:=target+slash_dir*scale0*(44.-44.*force)
	var a:=p-slash_dir*radius
	var b:=p+slash_dir*radius
	for layer in 3:
		var w:Vector2=normal*scale0*[18.,8.,2.8][layer]*force
		var tint:Color=[Color("8a0918"),Color("ff5326"),Color("fff3b6")][layer]
		c.draw_colored_polygon(PackedVector2Array([a,p+w,b,p-w]),Color(tint,force))
	if not light_enabled:return
	c.glow(p,100.*scale0,Color(1.,.32,.04,.72*force))
	if not detail:return
	for i in 7:
		var v:=dir.rotated(.29*(i-3)+.085*sin(i*4.))
		var root_p:=p+v*scale0*(12.+(1.-force)*111.)
		var width:=v.orthogonal()*force*scale0*4.
		var tip:=root_p+v*scale0*(78.+51.*cos(i*2.5))*force
		c.draw_colored_polygon(PackedVector2Array([root_p-width,tip,root_p+width]),Color(1.,.77,.3,force*.94))

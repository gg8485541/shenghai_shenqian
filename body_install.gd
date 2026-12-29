extends RefCounted
# F9 only. Slot clocks use simulation seconds. Negative progress is the
# stagger before a preset reaches this slot. 1 means the exact static pose.
const Fx=preload("res://part_vfx.gd")
const Graft=preload("res://body_graft.gd")
const DURATION=1.05
const APPROACH=[Vector2(29,-12),Vector2(-31,22),Vector2(28,-12),
	Vector2(0,-10),Vector2(-32,-18),Vector2.ZERO]
var progress:=[1.,1.,1.,1.,1.,1.]
var metal:=[false,false,false,false,false,false]
var running:=false

func start(slot:int,id:int,play:bool,delay:float,combat_mode:bool=false):
	metal[slot]=Graft.is_metal_organ(slot,id,combat_mode)
	progress[slot]=-delay/DURATION if play else 1.
	running=progress.min()<1.

func advance(dt:float):
	if not running:return
	for slot in 6:progress[slot]=minf(1.,progress[slot]+dt/DURATION)
	running=progress.min()<1.

# Applied to the organ art alone. Restore the owner's root before resolving
# any other layer or reporting world joints. Legs always stay on the floor.
func layer(base:Transform2D,slot:int,pivot:Vector2)->Transform2D:
	var t:float=progress[slot]
	if t>=.86:return base
	var size:Vector2
	var turn:=0.
	var shift:=Vector2.ZERO
	var kick:=sin(PI*clampf((t-.58)/.24,0.,1.))
	if metal[slot]:
		var travel:=1.-smoothstep(.10,.58,t)
		shift=APPROACH[slot]*(travel-.105*kick)
		turn=-.19*travel+.035*kick
		# The helmet must clear the full human face all the way down.
		size=Vector2.ONE*(1.-(.02 if slot==3 else .32)*travel+.025*kick)
	else:
		var grow:=smoothstep(.08,.74,t)
		var swell:=sin(PI*clampf((t-.4)/.46,0.,1.))
		var seed:=.79 if slot==3 else .12
		size=Vector2.ONE*lerpf(seed,1.,grow)+Vector2(.16,.11)*swell
		if slot==0:size=Vector2(.34,.72).lerp(Vector2.ONE,grow)+Vector2(.05,.12)*swell
		turn=.13*sin(grow*TAU)*(1.-grow)
	return base*Transform2D(turn,size,0.,pivot+shift)*Transform2D(0.,-pivot)

func effects(c,r,rig):
	var xf:Transform2D=r.root
	for slot in 6:
		var t:float=progress[slot]
		if t<=0. or t>=1.:continue
		var pos:Vector2=xf.affine_inverse()*r.joints[slot]
		if slot==0:
			if rig.last.has("elbow") and rig.last.has("wrist"):
				var elbow:Vector2=rig.last.elbow
				if rig.coat and rig.textures.has(4):shreds(c,xf,elbow,t,rig.textures[4])
				pos=rig.last.wrist
		elif slot==1:
			if rig.near_chain.size()>=2:
				var elbow:Vector2=rig.near_chain[1]
				if rig.coat and rig.textures.has(4):shreds(c,xf,elbow,t,rig.textures[4])
				pos=elbow.lerp(pos,.22)
		elif slot==5:
			if rig.torso_bind.size()>=1:pos=rig.torso_bind[0]+Vector2(-20,-6)
		elif slot==3:
			if rig.torso_bind.size()>=2:pos=rig.torso_bind[1]+Vector2(-15,0)
		elif slot==2:pos+=Vector2(-30,12)
		elif slot==4:pos+=Vector2(-16,-13)
		if metal[slot]:
			var flash:=smoothstep(.55,.6,t)*(1.-smoothstep(.60,.83,t))
			Fx.draw_clank_spark(c,xf,pos,flash,-.59 if slot==0 else -2.42,.68)
			var f:=clampf((t-.58)/.42,0.,1.)
			if f<=0.:continue
			c.draw_set_transform_matrix(xf)
			for i in 8:
				var v:=Vector2.from_angle(i*2.4+slot)*(32.+6*i)
				var point:=pos+v*f+Vector2(0,43*f*f)
				c.ln(point-v*.135*(1.-f),point,Color(1.,.73,.29,1.-f),1.7)
		else:
			var pulse:=sin(PI*smoothstep(.04,.96,t))
			c.draw_set_transform_matrix(xf)
			c.glow(pos,46.*pulse,Color(.97,.13,.07,.52*pulse))
	c.draw_set_transform(Vector2.ZERO)

# Chips use the sleeve's own cloth. The deterministic arcs scrub and mirror
# with the figure without introducing particles that outlive a slot swap.
func shreds(c,xf:Transform2D,elbow:Vector2,t:float,tex:Texture2D):
	for i in 7:
		var f:float=(t-.10-.027*i)/.59
		if f<=0. or f>=1.:continue
		var speed:=Vector2.from_angle(i*2.4-2.)*(52.+i*6.)
		var p:=elbow+speed*f+Vector2(0,72*f*f-29*f)
		var sc:float=(1.-f*f)*(.8+.17*(i%3))
		c.draw_set_transform_matrix(xf*Transform2D(i+f*8.,Vector2.ONE*sc,0.,p))
		var tri:=PackedVector2Array([Vector2(-5,-3),Vector2(7,-1),Vector2(-3,5)])
		c.draw_colored_polygon(tri,Color.WHITE,PackedVector2Array([Vector2(.32,.2),Vector2(.53,.21),Vector2(.38,.41)]),tex)
		c.ln(tri[0],tri[1],Color("b59867"),1.1)

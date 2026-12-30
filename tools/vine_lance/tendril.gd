extends "res://body_rig.gd"

# World-space trajectory. The arm still uses the hunter's two-bone solver.
var clock_s:=0.0
var launch:=0.0
var tension:=0.0
var pull:=0.0
var beat:=0.0
var tip:=Vector2.ZERO
var flesh:Texture2D
var spine:Texture2D

# Identity in the showcase. Combat maps stage units to the live actor scale.
var strain:=3
var projection:=Transform2D.IDENTITY
var combat_target:=Vector2.INF

func prepare():
	load_body()
	spec=4
	graft_ids=[-1,-1,-1,-1,-1,-1]
	Tendon._ensure_loaded()
	flesh=Tendon._ribbons["flesh"]
	spine=Tendon._ribbons["spine"]

func knife_pose(ap:Dictionary,swing:float,seconds:float,raised:bool):
	super.knife_pose(ap,swing,seconds,raised)
	# Forearm folds into the chest during wind-up. Grip follows the final tangent.
	ap.grip_angle=lerpf(-.25+.055*sin(seconds*4.)+.25*tension,-.085,launch)+.19*pull
	ap.grip=ap.wrist+Vector2(68.-20.*tension,0.).rotated(ap.grip_angle)

# One indexed strip per surface. Mirrored UVs keep the muscle fibers continuous.
func skin(c,tex:Texture2D,path:PackedVector2Array,widths:PackedFloat32Array,repeats:float,tint:Color,lo:=.0,hi:=1.):
	if tex==flesh:
		if strain==14:tint=Color(.91,.97,.48) if tint.r>1. else Color(.75,.88,.38)
		if strain==19:tint=Color(.45,.93,1.14)
	var verts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var colors:=PackedColorArray()
	var n:=path.size()-1
	for i in n+1:
		var u:=float(i)/n
		var tangent:Vector2=(path[mini(n,i+1)]-path[maxi(0,i-1)]).normalized()
		var normal:=Vector2(-tangent.y,tangent.x)*widths[i]
		var x:=.07+.86*pingpong(u*repeats,1.)
		verts.append(path[i]-normal)
		verts.append(path[i]+normal)
		uv.append(Vector2(x,lo))
		uv.append(Vector2(x,hi))
		colors.append(tint)
		colors.append(tint.darkened(.19))
		if i>0:
			var k:=i*2
			idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,verts,colors,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

func arm(r,p:Vector2,elbow:Vector2,wrist:Vector2,near:bool,hand:bool,skip:bool):
	# Counterbalance the thrust with the free arm, then bring it forward to brake.
	var upper:=(elbow-p).rotated(-.32*tension+.28*launch-.33*pull)
	var fore:=(wrist-elbow).rotated(-.97*tension+.59*launch-.60*pull)
	super.arm(r,p,p+upper,p+upper+fore,near,hand,skip)

func knife(r,ap:Dictionary):
	var c=r.canvas
	var w:Vector2=r.root*ap.wrist
	var e:Vector2=r.root*ap.elbow
	w=w.lerp(e,.32+.53*smoothstep(.0,.45,launch))
	if not combat_target.is_finite():graft_arm(r,ap.shoulder,ap.elbow,ap.wrist,false,Color.WHITE,0)
	var base:Vector2=r.root*ap.grip
	var angle:float=ap.grip_angle
	var sc:=.51+.24*launch
	tip=(base+Vector2.from_angle(angle)*383.*sc).lerp(combat_target if combat_target.is_finite() else Vector2(1521.,386.),launch)
	var grip_pos:=tip-Vector2.from_angle(angle)*383.*sc
	var axis:=Transform2D(angle,grip_pos)
	var span:=grip_pos-w
	var length0:=span.length()
	var side:=Vector2(-span.y,span.x).normalized()
	var mid:=PackedVector2Array()
	var widths:=PackedFloat32Array()
	var twig:=PackedVector2Array()
	var count:=80
	var swell:=smoothstep(.0,.52,launch)
	var strength:=.45*tension+swell
	var phase:float=r.t*5.+launch*2.
	var wave:=sin(launch*PI)
	for i in count+1:
		var u:=float(i)/count
		var bell:=sin(u*PI)
		var cuff:=smoothstep(-.025,.175,u)
		var curve:float=(6.+20.*swell+14.*pull)*sin(TAU*u-phase*.65)+wave*29.*sin(TAU*u+1.3)+pull*48.*swell+tension*11.
		var p:=w+span*u+side*bell*curve*cuff
		mid.append(p)
		var bulge:=exp(-pow((u-beat)*6.,2.))
		widths.append(13.+5.*swell+cuff*(5.+bell*(4.+strength*32.+bulge*19.)+strength*(7.+16.*(1.-u))+4.*sin(12.*u-phase)*bell))
	c.draw_set_transform_matrix(projection)
	var accent:=Color("57dfff") if strain==19 else (Color("d3e34c") if strain==14 else Color("ff4321"))
	c.glow(mid[40],length0*.57,Color(accent,.22*swell),.34)
	# Two loose trailing feelers, dragged behind the accelerating core.
	for sign_ in [-1,1]:
		twig.clear()
		var thin:=PackedFloat32Array()
		for i in 41:
			var u:=float(i)/40.
			var origin:=mid[53 if sign_==1 else 39]
			var flick:=sin(PI*u*.87)*(.81+.18*sin(phase+u*7.+sign_))
			twig.append(origin+side*sign_*flick*(12.+108.*swell+35.*wave)-span*u*.44)
			thin.append((7.+12.*swell)*(1.-u)+.4)
		skin(c,flesh,twig,thin,1.4,Color("bf4749"))
	skin(c,flesh,mid,widths,1.+1.45*swell,Color(1.08,.64,.65))
	if beat>0. and beat<1.:
		var pulse_pos:=mid[roundi(beat*count)]
		c.glow(pulse_pos,134.,Color(accent,.44*sin(beat*PI)),.72)
	# A ridge of exposed vertebrae unfolds only when loaded.
	var ridge:=PackedVector2Array()
	var bone_width:=PackedFloat32Array()
	for i in count+1:
		ridge.append(mid[i]-side*widths[i]*(.53+.21*swell))
		bone_width.append(widths[i]*.56*swell)
	if swell>.01:skin(c,spine,ridge,bone_width,2.65,Color("96eaff") if strain==19 else (Color("c6b063") if strain==14 else Color("fcb789")),.5,.99)
	for band in 3:
		var coil:=PackedVector2Array()
		var vein:=PackedFloat32Array()
		var shine:=PackedVector2Array()
		for i in count+1:
			var u:=float(i)/count
			var theta:=u*(3.+5.1*swell+band*.83)+band*TAU/3.-phase*.57+sin(5.*u+band)*.54
			var p:=mid[i]+side*widths[i]*sin(theta)*.83
			coil.append(p)
			vein.append(widths[i]*(.08+.09*(.5+.5*cos(theta))))
			shine.append(p-side*vein[i]*.53)
		skin(c,flesh,coil,vein,2.+3.*swell,Color("ff9f83") if band==0 else Color("de6561"))
		c.draw_polyline(shine,Color(accent.lightened(.22),.55*strength),1.6,true)
	if strain==14:
		# Swollen venom sacs follow the rotating outside edge of the whip.
		for i in range(10,77,7):
			var p:=mid[i]+side*widths[i]*(.78 if i%2 else -.78)
			var size0:=4.+swell*(4.+2.*sin(phase+i))
			c.disk(p,size0,Color("424525"))
			c.disk(p,size0*.68,Color("accc43"))
			c.disk(p-Vector2.ONE*size0*.22,size0*.25,Color("efffb2"))
	elif strain==19:
		for j in [-1,1]:
			var nerve:=PackedVector2Array()
			for i in count+1:
				nerve.append(mid[i]+side*widths[i]*(.45*j+.14*sin(i*2.7+phase*4.)))
			c.draw_polyline(nerve,Color(.28,.95,1.,.58+.4*swell),2.5,true)
	draw_tip(c,projection*axis,sc,swell)
	r.joints[0]=r.root.affine_inverse()*grip_pos
	r.at()

func draw_tip(c,axis:Transform2D,sc:float,swell:float):
	c.draw_set_transform_matrix(axis)
	c.draw_texture_rect(lance.weapon,Rect2(-GripArt.GRIPS[2]*sc,Vector2(512,512)*sc),false)
	draw_grip(c,swell)
	var strength:=.45*tension+swell
	c.glow(Vector2(374.*sc,0),38.*strength,Color(1.,.48,.18,.62*strength))

func draw_grip(c,swell:float):
	# Clasp the shaft, drawing the wrapping over the weapon only at its grip.
	for i in 4:
		var coil:=PackedVector2Array()
		var size0:=PackedFloat32Array()
		for j in 17:
			var t:=float(j)/16.
			coil.append(Vector2(-32.+i*13.+t*17.-6.*sin(t*PI),(-1.+2.*t)*(23.+swell*6.-i*2.)))
			size0.append(4.+5.*sin(t*PI)+swell*2.)
		skin(c,flesh,coil,size0,1.,Color("ffb5aa"))

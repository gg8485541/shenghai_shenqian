extends RefCounted
# Presentation only. Slot age owns the limb, weapon age owns the attachment.
const DiverRig=preload("res://diver.gd")
const Parts=preload("res://part_vfx.gd")
static var piston_tex:Texture2D
const Art=preload("res://weapon_art.gd")
const Ribbon=preload("res://ribbon_draw.gd")
const Brush=preload("res://combat_brush.gd")
const Bone=preload("res://organ_draw.gd")
const MECHANICAL=[0,2,10,11,12,13,15,16,21,39,40,44]
const BIOLOGICAL=[1,17,18,20,22,38,41,42,43]
const VINE=[3,14,19]
const VINE_PIERCE=["lance","twin","hook"]
const AUGER_COLS:=48
const AUGER_ROWS:=14
const Catalog=preload("res://arm_mount_catalog.gd")
const CoupledVfx=preload("res://arm_fusion_vfx.gd")
const COUPLED=["bore","torch","press","carapace","volt","porcelain","optic","briar"]
static var _auger_idx:=PackedInt32Array()

static func mode(part:int)->String:
	if part in MECHANICAL:return "metal"
	if part in BIOLOGICAL:return "bio"
	if part in VINE:return "vine"
	return ""

static func _ensure_auger_idx()->PackedInt32Array:
	if _auger_idx.is_empty():
		for i in range(1,AUGER_COLS+1):
			for j in range(1,AUGER_ROWS+1):
				var k:=i*(AUGER_ROWS+1)+j
				var prev:=k-AUGER_ROWS-1
				_auger_idx.append_array(PackedInt32Array([prev-1,prev,k-1,k-1,prev,k]))
	return _auger_idx

static func profile(slot:int,part:int,id:String,family:String,age:float,elapsed:int,rig:bool=true,disabled:String="")->Dictionary:
	var binding:=Catalog.resolve(slot,part,id,rig,disabled)
	if binding.is_empty():return {}
	var system:=mode(part)
	var side:=slot==1
	var back:=slot==4
	var life:=.44 if side else .48
	var active:=smoothstep(0.,.075,age)*(1.-smoothstep(.22,life,age))
	var stroke:=smoothstep(.045,.145,age)*(1.-smoothstep(.19,.37,age))
	var wt:=elapsed*.01
	var punch:=smoothstep(0.,.11,wt)*(1.-smoothstep(.14,.36,wt))
	var kick:=0.
	for j in (3 if id=="gun" else 1):
		var t:=wt-.09*j
		kick=maxf(kick,smoothstep(0.,.024,t)*(1.-smoothstep(.024,.087,t)))
	var rotor:bool=binding.visual=="rotor"
	var split:=smoothstep(0.,.095,age)*(1.-smoothstep(.51,.64,age))
	var phase:=TAU*4.*smoothstep(.055,.57,age)
	var thrown:=id=="disc" and elapsed>=0 and elapsed<82
	var length:=88. if family=="冷兵器" else 78.
	var offset:=Vector2(14.,-31.) if not side else Vector2(26.,16.)
	var turn:=-.12 if not side else .11
	var stow:=0.
	var scale:=1.
	var tuck:=0.
	var aim:=0.
	var pierce:=system=="vine" and id in VINE_PIERCE
	var launch:=0.
	var pull:=0.
	var tension:=0.
	var beat:=-1.
	var cover:=0.
	var growth:=0.
	var flare:=0.
	var independent:=punch*(1.-active)
	if system=="bio":
		tuck=smoothstep(0.,.075,age)*(1.-smoothstep(.24,life,age))
		aim=clampf(punch*(1.-tuck),0.,1.)
		stow=tuck
		independent=punch*(1.-tuck)
		scale=lerpf(1.,.84,tuck)
		if back:
			offset=Vector2(8.+aim*12.-tuck*18.-kick*8.,-16.+tuck*6.)
		elif side:
			offset=Vector2(14.+aim*14.-tuck*26.-kick*9.,14.+tuck*6.)
		else:
			offset=Vector2(-10.+aim*18.-tuck*34.-kick*10.,-24.-aim*8.+tuck*10.)
		match family:
			"冷兵器":
				if id in ["lance","hook"]:
					offset.x+=independent*22.
					turn=-.08+.18*tuck
				else:
					turn=-.28+independent*1.05+.22*tuck
					offset.x+=14.*independent
			"热武器":
				turn=lerpf(-.06,.04,aim)-.18*kick+.18*tuck
			"弓弩":
				turn=lerpf(-.08,.02,aim)-.11*kick+.16*tuck
			"魔法":
				turn=-.10-independent*.24+.16*tuck
				offset+=Vector2(6.,-8.)*independent
			"飞剑":
				turn=-.26+.38*independent+.16*tuck
				offset.y-=9.*independent
			"盾牌":
				length=61.
				turn=.08*independent+.12*tuck
				offset.x+=12.*independent
	elif system=="vine":
		tension=smoothstep(0.,.075,age)*(1.-smoothstep(.11,.21,age))
		pull=smoothstep(.24,.44,age)*(1.-smoothstep(.46,.66,age))
		beat=clampf((age-.07)/.30,0.,1.) if (age>=.07 and age<=.42) else -1.
		if pierce:
			launch=smoothstep(.045,.17,age)*(1.-smoothstep(.30,.54,age))
		elif binding.visual=="auger":
			cover=smoothstep(0.,.10,age)*(1.-smoothstep(.48,.66,age))
			growth=smoothstep(.09,.15,age)*(1.-smoothstep(.39,.50,age))
			flare=smoothstep(.10,.18,age)*(1.-smoothstep(.34,.46,age))
			launch=smoothstep(.085,.20,age)*(1.-smoothstep(.32,.56,age))
			stow=cover
		else:
			stow=active
			scale=1.-.16*stow
		independent=punch*(1.-maxf(launch,cover))
		offset=Vector2(14.,-18.) if back else (Vector2(24.,12.) if side else Vector2(24.,-10.))
		turn=-.14 if not side else .06
		match family:
			"冷兵器":
				if id in ["lance","hook"]:
					offset.x+=independent*20.
				else:
					turn+=-.26+independent*.95
					offset.x+=12.*independent
			"热武器":
				turn=.0-.12*kick
				offset.x-=9.*kick
			"弓弩":
				turn=-.04-.08*kick
				offset.x+=independent*8.-5.*kick
			"魔法":
				turn-=independent*.22
				offset+=Vector2(6.,-8.)*independent
			"飞剑":
				turn+=-.24+.36*independent
				offset.y-=9.*independent
			"盾牌":
				length=61.
				turn=.06*independent
				offset.x+=12.*independent
	else:
		var guard:=part in [2,21]
		if guard:offset=Vector2(40.,15.)
		if back:offset=Vector2(6.,-21.)
		# A skill owns the pivot during contact. A coincident shot may still kick
		# on the rail, but a second full swing cannot fight the joint.
		match family:
			"冷兵器":
				if id in ["lance","hook"]:
					offset.x+=independent*27.+13.*stroke
				else:
					turn+=-.36+independent*1.13-.22*active
					offset.x+=17.*independent
			"热武器":
				turn=.02-.12*kick
				offset.x-=11.*kick
			"弓弩":
				turn=-.04-.085*kick
				offset.x+=punch*9.-6.*kick
			"魔法":
				turn-=punch*.26
				offset+=Vector2(7.,-10.)*punch
			"飞剑":
				turn+=-.32+.41*punch
				offset.y-=11.*punch
			"盾牌":
				length=61.
				turn=.08*independent
				offset.x+=15.*punch
				if guard:offset=Vector2(3.+5.*punch,0.)
		if part in [11,15]:offset.x+=stroke*29.
		if part==0 and not rotor:offset.y-=11.+19.*stroke
		if part in [10,39]:offset.y-=10.*stroke
		if part in [12,13,16,44]:offset.x-=stroke*12.
	if back:length*=.81
	if binding.socket=="levitate":
		offset=Vector2(8.,-68.) if not side else Vector2(34.,46.)
		offset.y-=punch*11.
		turn=-.12+.18*punch
		scale=1.
		stow=0.
	elif binding.socket=="grip":
		offset+=Vector2(12.,10.+9.*tuck)
	elif system=="vine" and not pierce and binding.visual!="auger":
		offset+=Vector2(-14.,12.)*stow
	# Keep the receiver outside the organ silhouette. Solve before the muzzle,
	# so the weapon sprite, fingers, flight origin and clamp use one transform.
	if binding.socket!="levitate" and binding.visual=="":
		var pad:=18. if family=="盾牌" else (10. if family=="弓弩" or id in ["maul","scythe","evo_magma_axe"] else 0.)
		if back:
			offset.y=minf(offset.y,-38.-pad*.65)
			offset.x+=12.
		elif side:
			match part:
				2,21:
					offset=Vector2(57.+punch*7.-kick*4.,30.+pad*.5)
					if family=="盾牌":offset=Vector2(72.+punch*6.,46.)
				3,19:
					offset+=Vector2(9.+8.*stow,27.+pad)
					if part==3:
						offset.y+=7.-7.*stow
						offset.x+=6.+7.*stow
						turn-=.22*stow
				22,18:
					offset+=Vector2(16.+18.*tuck,36.+pad)
				40,44:
					offset.y+=28.+pad
				20,41,42,43:
					offset+=Vector2(11.+17.*tuck,18.+pad)
		else:
			var drive:=DiverRig._attack_curve_static(age,.48).y
			match part:
				10:
					# Track the steep upward rotation of the saw on the power stroke.
					offset=Vector2(offset.x,-36.-pad).rotated(-.93*drive)
					turn-=(.75 if family=="冷兵器" else .94)*drive
				1:
					var lift:=maxf(drive,tuck*.72)
					offset=Vector2(12.-9.*tuck,-39.-pad).rotated(-1.23*lift)
					turn-=1.24*lift
				12,13:
					offset.y-=18.+pad+12.*drive
					turn-=.23*drive
				14:
					offset+=Vector2(-16.*drive,-32.-pad-10.*stow)
					turn-=.73*drive
				17:
					offset=Vector2(21.-10.*tuck,28.+pad)
					turn+=.16
				39:
					offset.y-=28.+pad
					turn-=.12
				38:
					offset+=Vector2(6.+16.*tuck,-20.-pad)
				_:
					offset.y-=pad
	var grip:Vector2=binding.grip
	return {"part":part,"slot":slot,"id":id,"system":system,"family":family,"age":age,
		"elapsed":elapsed,"active":active,"stroke":stroke,"kick":kick,"swing":independent,
		"rotor":rotor,"phase":phase,"split":split,"thrown":thrown,"grip":grip,"binding":binding,
		"offset":offset,"angle":turn,"length":length,"stow":stow,"scale":scale,
		"tuck":tuck,"aim":aim,"pierce":pierce,"launch":launch,"pull":pull,
		"tension":tension,"beat":beat,"cover":cover,"growth":growth,"flare":flare,
		"time":0.,"target":Vector2(1050.,440.),"mild":false}

static func prepare(room,pose:Dictionary,weapons)->Dictionary:
	var frames:={}
	var target:=Vector2(1050.,440.)
	var rear_target:=target
	if room.d!=null and room.d.targets.size()>0:
		var vi:int=room.d.victim()
		if vi>=0 and vi<room.d.targets.size():target=room.point(vi)
		var ri:int=room.d.rear()
		if ri>=0 and ri<room.d.targets.size():rear_target=room.point(ri)
	for slot in [0,1,4]:
		var part:int=room.parts[slot]
		var fx:Dictionary=room.d.effects.get(slot,{})
		var id:=str(fx.get("weapon",""))
		if id=="" or not weapons.valid(id,slot,room.d.Registry.slot_of(part)):continue
		if slot==4 and room.parts[2]!=32:continue
		if slot==0 and pose.arm_detached:continue
		if room.d.locked_slots.get(slot,false):continue
		if mode(part)=="":continue
		var age:float=pose["slot"+str(slot)+"_age"]
		var cast_tick:int=room.events.get("arm_cast_tick"+str(slot),-1)
		if cast_tick>=0:age=(room.d.clock-cast_tick)*.01
		var elapsed:int=room.d.clock-room.events.get("weapon_start"+str(slot),-1000)
		var f:=profile(slot,part,id,weapons.family_of(id),age,elapsed,pose.has("hunter"),str(fx.get("visual_off","")))
		if f.is_empty():continue
		f.time=float(room.time)
		f.cast_time=cast_tick
		f.target=rear_target if id in ["repeater","rail"] else target
		f.mild=bool(pose.get("mild_gore",false))
		if pose.has("install"):
			f.scale*=smoothstep(.52,.86,pose.install.progress[slot])
		if part==0 and slot==0:
			# Match the actuator and its chuck to the same stroke. Limit travel
			# to the processed character viewport, including crawler zoom.
			pose.thrust=f.stroke
			pose.extension=495. if pose.skeleton=="crawler" else 610.
			pose.chuck_angle=lerpf(-.19,-.034,f.stroke)
		f.coupled=f.binding.visual in COUPLED and (not pose.has("install") or pose.install.progress[slot]>=.86)
		if f.coupled:
			var w:=elapsed*.01
			var drive:=maxf(f.stroke,smoothstep(.06,.16,w)*(1.-smoothstep(.2,.4,w)))
			f.drive=drive
			f.ward_active=room.d!=null and float(room.d.ward)>0.0
			f.block_flash=maxf(room.flash("guard",.36),room.flash("ward_break",.36))
			f.guard_live=room.d!=null and room.d.thorn_guards.has(slot)
			f.counter=bool(room.events.get("weapon_counter"+str(slot),false))
			if f.binding.visual=="bore":
				pose.bore=true
				pose.thrust=drive
				f.app=fx.get("appearance",{})
			elif f.binding.visual=="torch":pose.torch=true
			elif f.binding.visual=="porcelain":pose.porcelain=true
			elif f.binding.visual=="optic":pose.optic=true
		frames[slot]=f
	return frames

static func image_frame(f:Dictionary,p:Vector2)->Transform2D:
	var a:float=f.angle
	return Transform2D(a,Vector2.ONE*maxf(.001,f.scale),0.,p)

static func dimensions(f:Dictionary)->Vector2:
	var tex:=Art.texture(f.id)
	if not tex:return Vector2.ONE
	var size:=tex.get_size()
	return size*(f.length/maxf(size.x,size.y))

static func draw_sprite(c,f:Dictionary,xf:Transform2D,dims:Vector2,tint:=Color.WHITE):
	var tex:=Art.texture(f.id)
	if tex:
		c.draw_set_transform_matrix(xf)
		c.draw_texture_rect(tex,Rect2(-f.grip*dims,dims),false,tint)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_clipped_sprite(c,f:Dictionary,xf:Transform2D,dims:Vector2,cover:float,pull_in:float,tint:=Color.WHITE):
	var clip_frac:=clampf(cover*1.08,0.,1.)
	if clip_frac>=.99:return
	var tex:=Art.texture(f.id)
	if tex==null:return
	var ts:=tex.get_size()
	var src:=Rect2(ts.x*clip_frac,0.,ts.x*(1.-clip_frac),ts.y)
	var dst:=Rect2((clip_frac-f.grip.x)*dims.x-pull_in,-f.grip.y*dims.y,(1.-clip_frac)*dims.x,dims.y)
	c.draw_set_transform_matrix(xf)
	c.draw_texture_rect_region(tex,dst,src,tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func skin(c,tex:Texture2D,path:PackedVector2Array,widths:PackedFloat32Array,repeats:float,tint:Color,lo:=.0,hi:=1.):
	if tex==null or path.size()<2:return
	var verts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	var colors:=PackedColorArray()
	var n:=path.size()-1
	for i in n+1:
		var u:=float(i)/n
		var seg:Vector2=path[mini(n,i+1)]-path[maxi(0,i-1)]
		var tangent:=seg.normalized() if seg.length_squared()>1e-6 else Vector2.RIGHT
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

static func _bezier_path(a:Vector2,b:Vector2,d:Vector2,end:Vector2,steps:int=8)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in steps+1:
		pts.append(a.bezier_interpolate(b,d,end,float(i)/steps))
	return pts

static func _bio_tendon(c,a:Vector2,b:Vector2,d:Vector2,end:Vector2,radius:float,style:String,t_sec:float,idx:int):
	var path:=_bezier_path(a,b,d,end,8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.draw_polyline(path,Color("150b0ac0"),radius*2.1,true)
	Ribbon.draw_ribbon(c,Transform2D.IDENTITY,path,radius,style,t_sec,idx)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func outlet(f:Dictionary,xf:Transform2D,dims:Vector2)->Vector2:
	if Catalog.PORTS.has(f.id):
		var ports:=PackedVector2Array()
		for tip in Catalog.PORTS[f.id]:ports.append(xf*((tip-f.grip)*dims))
		f.ports=ports
	return xf*((f.binding.tip-f.grip)*dims)

static func floating(c,f:Dictionary,origin:Vector2,dims:Vector2)->bool:
	if f.binding.socket!="levitate":return false
	var p:Vector2=origin+f.offset+Vector2(0.,3.*sin(f.time*3.+f.slot))
	var xf:=image_frame(f,p)
	f.anchor=origin
	f.mount=p
	f.port=outlet(f,xf,dims)
	if f.scale>.01:draw_sprite(c,f,xf,dims)
	return true

# The barrel and cable share a texture. Keep the end caps round when the arm recoils.
static func ram(c,a:Vector2,b:Vector2,width:float,tint:=Color.WHITE):
	var length:=a.distance_to(b)
	if length<2.:return
	if not piston_tex:piston_tex=Parts._load_png("res://art/rigs/spider/piston.png")
	if not piston_tex:
		c.piston(a,b,width*.6)
		return
	var h:=minf(width,length*.72)
	var k:=h/300.
	var head:=416.*k
	var tail:=160.*k
	var barrel:=length-head-tail
	c.draw_set_transform_matrix(Transform2D(a.angle_to_point(b),a))
	# Source pivots (84,202), (1160,202). Only the straight rail telescopes.
	if barrel<1.:
		c.draw_texture_rect(piston_tex,Rect2(-length*.078,-202.*k,length*1.165,390.*k),false,tint)
	else:
		c.draw_texture_rect_region(piston_tex,Rect2(-84.*k,-202.*k,500.*k,390.*k),Rect2(0,0,500,390),tint)
		c.draw_texture_rect_region(piston_tex,Rect2(head-.35,-202.*k,barrel+.7,390.*k),Rect2(500,0,500,390),tint)
		c.draw_texture_rect_region(piston_tex,Rect2(length-tail,-202.*k,254.*k,390.*k),Rect2(1000,0,254,390),tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func bracket(c,origin:Vector2,xf:Transform2D):
	var p:=xf.origin
	var reach:=origin.distance_to(p)
	if reach>16.:
		var normal:=(p-origin).orthogonal().normalized()
		var brace:=normal*minf(11.,reach*.27)
		ram(c,origin+brace,p+brace*.44,10.,Color(1.27,1.21,1.1))
	ram(c,origin,p,18.,Color(1.38,1.31,1.25))
	# Short saddle sits behind the weapon handle and follows its rotation.
	ram(c,xf*Vector2(-10.,0.),xf*Vector2(10.,0.),14.,Color("c6afa3"))

static func jaws(c,f:Dictionary,xf:Transform2D,dims:Vector2):
	var large:bool=f.binding.socket=="clamp"
	var reach:=.049 if large else .034
	var gap:float=clampf(dims.y*.18,3.,6.)-f.kick*.75
	var base:=Vector2(-9.,0.) if large else Vector2(-6.,0.)
	var close:=.15*float(f.active)
	Parts._blit_claw(c,xf,"claw_upper",base+Vector2.UP*gap,-.12+close,Vector2.ONE*reach,Vector2(.14,.56),Color(1.28,1.21,1.10))
	Parts._blit_claw(c,xf,"claw_lower",base+Vector2.DOWN*gap,.12-close,Vector2.ONE*reach,Vector2(.14,.42),Color(1.09,1.01,.92))
	# Cover both hinge roots with the painted bearing from the actuator cap.
	if not piston_tex:piston_tex=Parts._load_png("res://art/rigs/spider/piston.png")
	if piston_tex:
		c.draw_set_transform_matrix(xf)
		c.draw_texture_rect_region(piston_tex,Rect2(base-Vector2(5.,5.),Vector2(10.,10.)),Rect2(1076.,116.,168.,168.),Color(1.3,1.3,1.22))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_bio(c,f:Dictionary,origin:Vector2,_opts:Dictionary,dims:Vector2):
	var style:="biomech" if f.mild else ("sacred" if f.part in [17,42] else ("insect" if f.part in [1,22] else "flesh"))
	var t_sec:float=f.time
	if f.slot==4:
		var socket:=origin+Vector2(-38.,-78.)
		var wrist:=socket+Vector2(30.+24.*f.stroke,-20.-6.*f.active)
		_bio_tendon(c,origin,origin+Vector2(-18.,-32.),socket+Vector2(-14.,14.),socket,6.5,style,t_sec,1)
		_bio_tendon(c,socket,socket+Vector2(14.,-22.),wrist+Vector2(-12.,-6.),wrist,7.2,style,t_sec,2)
		c.rivet(socket,4.5)
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			var turn:float=-.46-.52*f.stroke
			c.diver.projectile(c,f.part,wrist,66./maxf(box.size.x,box.size.y),turn,f.time,f.age)
		origin=wrist
	if floating(c,f,origin,dims):return
	var p:Vector2=origin+f.offset
	var xf:=image_frame(f,p)
	f.anchor=origin
	f.mount=p
	f.port=p if f.thrown else outlet(f,xf,dims)
	if f.scale<.01 or f.thrown:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var fore_anchor:=origin+Vector2(-3.,1.)
	var mount_fwd:Vector2=xf*Vector2(dims.x*.22,4.)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Seat the receiver between two curved, textured tendons.
	var curve:=(p-origin).orthogonal().normalized()
	_bio_tendon(c,fore_anchor,fore_anchor.lerp(p,.32)+curve*7.,p+curve*5.,p,7.,style,t_sec,2)
	_bio_tendon(c,origin,origin.lerp(mount_fwd,.4)-curve*8.,p-curve*6.,mount_fwd,5.4,style,t_sec,3)
	draw_sprite(c,f,xf,dims)
	if f.binding.socket=="clamp":
		jaws(c,f,xf,dims)
		return
	var fingers:=3 if f.binding.socket=="grip" else 2
	for j in fingers:
		var x:float=-6.+j*(5. if fingers==3 else 10.)
		var h:=clampf(dims.y*.27,4.,9.)
		var a:=xf*Vector2(x-2.,h)
		var b:=xf*Vector2(x+2.,-h)
		_bio_tendon(c,a,xf*Vector2(x+4.,h*.63),xf*Vector2(x+6.,-h*.6),b,3.6,style,t_sec,4+j)

# Send individual tendrils around the back of the handle, then across the front.
# The two halves meet at the same edge under any weapon transform.
static func draw_branches(c,f:Dictionary,axis:Transform2D,dims:Vector2,flesh:Texture2D,front:bool):
	if not flesh:return
	var root:Vector2=f.anchor
	var grip:=axis.origin
	if root.distance_to(grip)>54.:root=grip+grip.direction_to(root)*46.
	var col:=Color(1.16,.82,.76)
	if f.part==14:col=Color(.97,1.20,.58)
	if f.part==19:col=Color(.53,1.05,1.32)
	if f.mild:col=Color("99dad1")
	var h:=clampf(dims.y*.23,3.8,8.5)
	if f.family=="盾牌":h=12.
	for i in 3:
		var sign_y:=-1. if i==1 else 1.
		var x:=float(i-1)*8.5
		var flex:=sin(float(f.time)*3.6+float(i)*2.1)*(1.-.8*float(f.active))
		var lip:=axis*Vector2(x,sign_y*(h+1.5))
		var path:PackedVector2Array
		var radii:=PackedFloat32Array()
		if front:
			path=_bezier_path(lip,axis*Vector2(x+5.+flex,sign_y*h*.7),axis*Vector2(x+6.,-sign_y*h*.85),axis*Vector2(x+1.,-sign_y*(h+.8)),12)
		else:
			var bend:=sign_y*(h+3.+i*2.+flex*1.4)
			var branch_root:=root.lerp(grip,.18*i)
			path=_bezier_path(branch_root,branch_root.lerp(grip,.38)+axis.y*bend*.64,axis*Vector2(x-6.,bend),lip,12)
		for j in 13:
			var u:=j/12.
			radii.append((lerpf(2.85,.95,u)+sin(PI*u)*.65 if front else lerpf(4.3,2.85,u))*minf(f.scale,1.))
		skin(c,flesh,path,radii,1.,col if front else col.darkened(.12))

static func draw_mantle(c,axis:Transform2D,mantle_len:float,cover:float,growth:float,swell:float,t_sec:float,flesh:Texture2D,mild:bool):
	if flesh==null:return
	c.draw_set_transform_matrix(axis)
	var fill:=smoothstep(0.,.45,cover)
	var width:=7.5+fill*(20.-10.*growth+3.5*swell)
	var center:=Vector2(mantle_len,4.5*fill*(1.-growth))
	var path:=PackedVector2Array()
	var radii:=PackedFloat32Array()
	var steps:=20
	for j in steps+1:
		var u:=float(j)/steps
		var p:=Vector2(-14.,0.).lerp(center,u)
		p.y+=sin(PI*u)*sin(5.*u-9.*t_sec)*3.*fill
		path.append(p)
		radii.append(5.5+(width-5.5)*smoothstep(0.,.72,u))
	var base_col:=Color("7ab8b0") if mild else Color("fe9a91")
	var ring_a:=Color("98d8cf") if mild else Color("ffb39d")
	var ring_b:=Color("5d8f8a") if mild else Color("cd7979")
	var lip_col:=Color("8ed0c7") if mild else Color("fe9d82")
	skin(c,flesh,path,radii,1.15,base_col)
	for band in 3:
		var u0:float=.30+.28*band
		var idx:=clampi(roundi(u0*steps),0,steps)
		var w:=radii[idx]
		var org:=path[idx]
		var ring0:=PackedVector2Array()
		var roll:=PackedFloat32Array()
		for j in 13:
			var u:=float(j)/12.
			var x:=w*(-.34*sin(PI*u)+.21*(u-.5)) if band<2 else w*.20*sin(PI*u)
			ring0.append(org+Vector2(x,(2.*u-1.)*w*.91))
			roll.append((.14+.16*sin(PI*u))*w)
		skin(c,flesh,ring0,roll,1.,ring_a if band==2 else ring_b)
	for sign_ in [-1,1]:
		var lash:=PackedVector2Array()
		var thin:=PackedFloat32Array()
		var reach:=32.*sin(PI*cover)
		for j in 17:
			var u:=float(j)/16.
			var a:=lerpf(.42,1.,u)
			var pos:=path[clampi(roundi(a*steps),0,steps)]
			pos.x+=u*u*reach
			pos.y+=sign_*width*(.48+.41*sin(PI*u)-.39*pow(u,6.))
			lash.append(pos)
			thin.append(.4+width*.21*(1.-pow(u,3.)))
		skin(c,flesh,lash,thin,1.2,lip_col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_auger(c,axis:Transform2D,reach:float,f:Dictionary):
	if reach<3.:return
	var teeth:Texture2D=Bone._get_atlas()
	if teeth==null:return
	var idx:=_ensure_auger_idx()
	var launch:float=f.launch
	var growth:float=f.growth
	var flare:float=f.flare
	var t_sec:float=f.time
	var radius:=minf(1.,reach/52.)*(19.+5.*launch)
	var spin:=t_sec*13.+launch*3.
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tint:=PackedColorArray()
	var atlas_size:Vector2=teeth.get_size()
	var rims:=[PackedVector2Array(),PackedVector2Array()]
	for i in AUGER_COLS+1:
		var u:=float(i)/AUGER_COLS
		var x:=reach*u
		var taper:=pow(1.-u,.80)
		var r:=radius*taper*(.18+.82*smoothstep(0.,18.,x))
		var tx:=510.+u*235.
		var ty:=166.-60.*pow(u,2.35)
		var half_height:float=27.*pow(1.-u,.75)+2.
		for j in AUGER_ROWS+1:
			var ang:=PI*(float(j)/AUGER_ROWS-.5)
			var y:=sin(ang)
			var phase:=u*TAU*3.65+ang*1.82+spin
			var spiral:=sin(phase)
			var groove:=smoothstep(.32,.92,spiral)
			var crest:=smoothstep(.28,.99,cos(phase))
			var edge:=smoothstep(.92,.999,absf(y))
			var sc:=1.+.13*crest-.12*groove
			var point:=Vector2(x,y*r*sc)
			xy.append(point)
			if j==0:rims[0].append(point)
			if j==AUGER_ROWS:rims[1].append(point)
			uv.append(Vector2(tx,ty+y*half_height*.76)/atlas_size)
			var shine:=smoothstep(.91,.99,cos(phase-.17))
			var shade:float=(.82-.16*y+.14*crest+.23*shine-.51*groove)*(1.-.69*edge)
			tint.append(Color(shade*1.08,shade*(1.01-.34*groove),shade*(.93-.27*groove)))
	c.draw_set_transform_matrix(axis)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,tint,uv,PackedInt32Array(),PackedFloat32Array(),teeth.get_rid())
	for rim in rims:c.draw_polyline(rim,Color("3e1a18"),1.3,true)
	for j in 3:
		for sign_ in [-1,1]:
			var u:float=.32+j*.21+sign_*.022
			var h:float=radius*pow(1.-u,.80)
			var exposed:=smoothstep(.58,.96,growth)
			var size0:float=h/82.*exposed*(.73+.27*flare)
			if size0<.006:continue
			var ang_b:float=sign_*(.91-.39*flare+.075*sin(spin+j))
			var mount:=Vector2(reach*u,sign_*h*(.58+.17*flare))
			Bone._blit(c,teeth,"tooth_barbed",axis,mount,ang_b,Vector2(size0,sign_*size0),Vector2(.64,.12),Color("ffe7ca"))
	c.draw_set_transform_matrix(axis)
	c.glow(Vector2(reach-3.,0.),18.,Color(1.,.53,.15,.52*growth))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_vine(c,f:Dictionary,origin:Vector2,_opts:Dictionary,dims:Vector2):
	Ribbon._ensure_loaded()
	var flesh:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
	var spine:Texture2D=Ribbon._ribbons.get("spine",null)
	var t_sec:float=f.time
	var launch:float=f.launch
	var swell:=smoothstep(0.,.52,launch)
	var cover:float=f.cover
	var growth:float=f.growth
	var pull:float=f.pull
	var tension:float=f.tension
	var beat:float=f.beat
	var trunk_col:=Color("7cc2bc") if f.mild else Color(1.06,.64,.65)
	var feeler_col:=Color("5f9b95") if f.mild else Color("bf4749")
	var coil_a:=Color("a6e8e0") if f.mild else (Color("8cf0ff") if f.part==19 else Color("ff9f83"))
	var coil_b:=Color("67aba5") if f.mild else Color("de6561")
	if not f.mild and f.part in [14,19]:
		trunk_col=Color(.91,.97,.48) if f.part==14 else Color(.45,.93,1.14)
		feeler_col=Color("948a38") if f.part==14 else Color("4390ba")
		coil_a=Color("d3e34c") if f.part==14 else Color("8cf0ff")
		coil_b=feeler_col
	var shine_col:=Color(.56,.96,.94,.55) if (f.mild or f.part==19) else Color(1.,.44,.24,.55)
	if f.slot==4:
		var socket:=origin+Vector2(-36.,-76.)
		var wrist:=socket+Vector2(28.+22.*launch,-18.-6.*swell)
		if flesh!=null:
			var stalk:=_bezier_path(origin,origin+Vector2(-24.,-30.),socket+Vector2(8.,-18.),wrist,14)
			var sw:=PackedFloat32Array()
			for i in stalk.size():sw.append(lerpf(7.5,5.2,float(i)/maxf(1.,stalk.size()-1)))
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			skin(c,flesh,stalk,sw,1.4,trunk_col)
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			c.diver.projectile(c,f.part,wrist,62./maxf(box.size.x,box.size.y),-.45-.38*launch)
		origin=wrist
	if floating(c,f,origin,dims):return
	var grip_rest:Vector2=origin+f.offset
	var fan:=Vector2(28.,-14.) if f.slot==0 else (Vector2(18.,18.) if f.slot==1 else Vector2(8.,-36.))
	var goal_tip:=Vector2(clampf(f.target.x+fan.x,origin.x+120.,1480.),f.target.y+fan.y)
	var tip_len:float=(1.-f.grip.x)*dims.x*(1.+.28*launch) if f.pierce else 118.*maxf(.22,growth)
	var dir_ang:=origin.angle_to_point(goal_tip)
	var aim_blend:=smoothstep(0.,.25,maxf(launch,cover))
	var angle:=lerpf(f.angle,dir_ang,aim_blend)
	var grip_pos:Vector2=grip_rest.lerp(goal_tip-Vector2.from_angle(angle)*tip_len,launch)
	var axis:=Transform2D(angle,Vector2.ONE*maxf(.001,f.scale),0.,grip_pos)
	f.anchor=origin
	f.mount=grip_pos
	f.port=grip_pos if f.thrown else (axis*Vector2(tip_len,0.) if growth>.1 else outlet(f,axis,dims))
	if f.scale<.01:
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var span:=grip_pos-origin
	var length0:=span.length()
	var side:=Vector2(-span.y,span.x).normalized() if length0>1e-3 else Vector2.UP
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if launch>.01 and flesh!=null:
		var count:=40
		var mid:=PackedVector2Array()
		var widths:=PackedFloat32Array()
		var strength:=.45*tension+swell
		var phase:=t_sec*5.+launch*2.+float(f.slot)*1.3
		var wave:=sin(launch*PI)
		for i in count+1:
			var u:=float(i)/count
			var bell:=sin(u*PI)
			var cuff:=smoothstep(-.025,.175,u)
			var curve:float=(3.5+11.*swell+8.*pull)*sin(TAU*u-phase*.65)+wave*15.*sin(TAU*u+1.3)+pull*22.*swell+tension*6.
			mid.append(origin+span*u+side*bell*curve*cuff)
			var bulge:=exp(-pow((u-beat)*6.,2.)) if (beat>=0. and beat<=1.) else 0.
			widths.append(6.5+2.5*swell+cuff*(2.5+bell*(2.5+strength*15.+bulge*9.)+strength*(3.5+7.*(1.-u))+2.*sin(12.*u-phase)*bell))
		var aura_col:=Color(.32,.86,.84,.18*swell) if f.mild else Color(.95,.06,.035,.20*swell)
		c.glow(mid[count/2],length0*.45,aura_col,.34)
		for sign_ in [-1,1]:
			var twig:=PackedVector2Array()
			var thin:=PackedFloat32Array()
			var root_i:=roundi((.66 if sign_==1 else .48)*count)
			for i in 21:
				var u:=float(i)/20.
				var flick:=sin(PI*u*.87)*(.81+.18*sin(phase+u*7.+sign_))
				twig.append(mid[root_i]+side*sign_*flick*(6.+52.*swell+18.*wave)-span*u*.40)
				thin.append((3.5+6.*swell)*(1.-u)+.4)
			skin(c,flesh,twig,thin,1.4,feeler_col)
		skin(c,flesh,mid,widths,1.+1.45*swell,trunk_col)
		if beat>0. and beat<1.:
			var pulse_pos:=mid[clampi(roundi(beat*count),0,count)]
			c.glow(pulse_pos,68.,Color(1.,.2,.075,.40*sin(beat*PI)) if not f.mild else Color(.45,.95,.9,.35*sin(beat*PI)),.72)
		if swell>.01 and spine!=null:
			var ridge:=PackedVector2Array()
			var bone_w:=PackedFloat32Array()
			for i in count+1:
				ridge.append(mid[i]-side*widths[i]*(.53+.21*swell))
				bone_w.append(widths[i]*.56*swell)
			skin(c,spine,ridge,bone_w,2.65,Color("fcb789") if not f.mild else Color("c8e2dc"),.5,.99)
		for band in 2:
			var coil:=PackedVector2Array()
			var vein:=PackedFloat32Array()
			var shine:=PackedVector2Array()
			for i in count+1:
				var u:=float(i)/count
				var theta:=u*(3.+5.*swell+band*1.1)+band*PI-phase*.57+sin(5.*u+band)*.5
				var pt:=mid[i]+side*widths[i]*sin(theta)*.82
				coil.append(pt)
				vein.append(widths[i]*(.09+.09*(.5+.5*cos(theta))))
				shine.append(pt-side*vein[i]*.5)
			skin(c,flesh,coil,vein,2.+3.*swell,coil_a if band==0 else coil_b)
			c.draw_polyline(shine,Color(shine_col.r,shine_col.g,shine_col.b,shine_col.a*strength),1.3,true)
	elif flesh!=null and length0>2.:
		var tether:=PackedVector2Array()
		var tw:=PackedFloat32Array()
		for i in 13:
			var u:=float(i)/12.
			var bend:=sin(PI*u)*(3.5+3.*sin(t_sec*4.2+u*4.+float(f.slot)))
			tether.append(origin+span*u+side*bend)
			tw.append(lerpf(6.5,4.8,u)+sin(PI*u)*1.4)
		skin(c,flesh,tether,tw,1.1,trunk_col)
	if f.pierce:
		if not f.thrown:
			var p_xf:=Transform2D(angle,Vector2.ONE*maxf(.001,f.scale)*(1.+.28*launch),0.,grip_pos)
			f.port=outlet(f,p_xf,dims)
			draw_branches(c,f,p_xf,dims,flesh,false)
			draw_sprite(c,f,p_xf,dims)
			draw_branches(c,f,p_xf,dims,flesh,true)
			var strength:=.45*tension+swell
			if strength>.02:
				c.draw_set_transform_matrix(p_xf)
				c.glow(Vector2((1.-f.grip.x)*dims.x,0.),24.*strength,Color(1.,.48,.18,.60*strength) if not f.mild else Color(.45,.95,.9,.55*strength))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		var pull_in:=smoothstep(.04,1.,cover)*dims.x*.48
		var front:float=cover*(dims.x*.86)-pull_in
		var mantle_len:=front*(1.-growth)+growth*22.
		if cover<.30 and not f.thrown:draw_branches(c,f,axis,dims,flesh,false)
		if cover<.99 and not f.thrown:
			draw_clipped_sprite(c,f,axis,dims,cover,pull_in)
		if growth>.005:
			draw_auger(c,axis,118.*growth,f)
		if cover>.005:
			draw_mantle(c,axis,mantle_len,cover,growth,swell,t_sec,flesh,f.mild)
		if cover<.30 and not f.thrown:
			draw_branches(c,f,axis,dims,flesh,true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_rotor(c,f:Dictionary,p:Vector2,axis:float,dims:Vector2):
	var base:=Transform2D(axis,p)
	var spread:float=f.split
	var open:=.24+spread*.83
	for front in [false,true]:
		if front:
			c.piston(p,base*Vector2(20.,0.),12.)
			c.rivet(p,7.)
		for j in [1,0]:
			if j==1 and spread<.01:continue
			var theta:float=f.phase-j*PI*spread
			if (sin(theta)>.0001 or (absf(sin(theta))<=.0001 and j==0))!=front:continue
			var radial:=Vector2(.49*sin(theta),-cos(theta))
			var hinge:Vector2=radial*(22.+9.*spread)*f.scale
			var x:=Vector2.RIGHT*cos(open)+radial*sin(open)
			var y:=Vector2.RIGHT*sin(open)-radial*cos(open)
			var leaf:=base*Transform2D(x*f.scale,y*f.scale,hinge)
			var tip:=leaf*Vector2(dims.x*.79,0.)
			c.piston(p,leaf.origin,5.)
			if absf(cos(theta))>.035:
				var shade:=.8+.22*sin(theta)
				draw_sprite(c,f,leaf,dims,Color(shade*1.09,shade,shade*.95))
			else:c.ln(leaf.origin,tip,Color("b3804f"),3.)
			c.rivet(leaf.origin,3.8)
			if spread>.02:
				c.ln(leaf*Vector2(dims.x*.23,dims.y*.32),tip,Color(1.,.68,.17,.7*spread),1.8)
				c.glow(tip,15.,Color(1.,.42,.04,.42*spread))

static func draw_mount(c,f:Dictionary,origin:Vector2,opts:Dictionary):
	var dims:=dimensions(f)
	if f.get("coupled",false):
		draw_coupled(c,f,origin,opts,dims)
		return
	if f.system=="bio":
		draw_bio(c,f,origin,opts,dims)
		return
	if f.system=="vine":
		draw_vine(c,f,origin,opts,dims)
		return
	if f.slot==4:
		var socket:=origin+Vector2(-40.,-84.)
		var wrist:=socket+Vector2(31.+28.*f.stroke,-23.-6.*f.active)
		ram(c,origin,socket,21.)
		ram(c,socket,wrist,18.)
		# The spine socket has no native arm sprite in the six-slot rig.
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			var turn:float=PI-.16 if f.part==0 else -.51-.54*f.stroke
			c.diver.projectile(c,f.part,wrist,68./maxf(box.size.x,box.size.y),turn,f.time,f.age)
		origin=wrist
	if floating(c,f,origin,dims):return
	var p:Vector2=origin+f.offset
	var axis:float=opts.get("chuck_angle",-.16) if f.slot==0 else -.16
	if f.part==0 and f.slot==0:
		origin+=Vector2.from_angle(axis)*maxf(8.,f.stroke*opts.extension)*opts.zoom
		p=origin+f.offset
	f.anchor=origin
	f.mount=p
	f.port=p
	if f.scale<.01:return
	if f.rotor:
		draw_rotor(c,f,origin,axis,dims)
		f.mount=origin
		f.port=origin
		return
	var xf:=image_frame(f,p)
	f.port=outlet(f,xf,dims)
	if f.thrown:
		f.port=p
		return
	# A shield carries its attachment from the reinforced rim, leaving the boss exposed.
	var seat:=origin
	if f.part in [2,21]:seat+=origin.direction_to(p)*(34. if f.part==2 else 28.)
	bracket(c,seat,xf)
	draw_sprite(c,f,xf,dims)
	if f.family!="盾牌":jaws(c,f,xf,dims)

# Batch 2 (F05-F08) and Batch 3 (F09-F12) keep the native wrist solve. Long strokes render in room space.
static func draw_coupled(c,f:Dictionary,root:Vector2,opts:Dictionary,dims:Vector2):
	var w:float=f.elapsed*.01
	var d:float=f.drive
	var quiet:bool=opts.get("warning",false) or not opts.get("flash_on",true)
	var debris:bool=bool(opts.get("debris_on",true))
	var seat:=root
	var p:=root
	var tint:=Color.WHITE
	var vis:String=f.binding.visual
	f.anchor=root
	match vis:
		"bore":
			var axis:=lerpf(-.17,root.angle_to_point(f.target),d)
			var dir:=Vector2.from_angle(axis)
			var slide:=smoothstep(.08,.18,w)*(1.-smoothstep(.23,.38,w))
			var size:=.154+.086*d
			dims*=1.32+.56*slide
			var reach:=size*683.+dims.x*.73+14.*slide
			var base:=root+dir*lerpf(6.,maxf(6.,root.distance_to(f.target)-reach+23.),d)
			ram(c,root,base,26.+10.*d)
			if f.app is Dictionary and not f.app.is_empty():
				Bone.draw_drill_hybrid(c,f.app,f.time,.22+.75*d,true,Transform2D(axis,Vector2.ONE*size*3.1,0.,base+dir*size*225.))
				c.draw_set_transform_matrix(Transform2D.IDENTITY)
			else:
				c.diver.projectile(c,0,base,size,axis-PI)
				if d>.05 and not quiet:Parts.draw_drill_rev(c,Transform2D.IDENTITY,base,axis,size*680.,.38*d,f.time,.3,size*2.4)
			seat=base+dir*size*502.
			p=base+dir*(size*683.+14.*slide)
			f.angle=axis
			f.mount=p
			var xf_b:=image_frame(f,p)
			f.port=outlet(f,xf_b,dims)
			bracket(c,seat,xf_b)
			draw_sprite(c,f,xf_b,dims,tint)
			jaws(c,f,xf_b,dims)
			CoupledVfx.draw_bore_vfx(c,f,base,dir,axis,slide,quiet,debris)
			return
		"torch":
			var aim:=smoothstep(.025,.12,w)*(1.-smoothstep(.26,.44,w))
			seat+=Vector2(12.,4.)
			p+=Vector2(24.+13.*aim,-32.-12.*d)
			f.angle=lerpf(-.14,p.angle_to_point(f.target)+.1,aim)
			dims*=1.19
			tint=Color.WHITE.lerp(Color(1.65,1.12,.76),aim)
			f.mount=p
			var xf_t:=image_frame(f,p)
			f.port=outlet(f,xf_t,dims)
			bracket(c,seat,xf_t)
			draw_sprite(c,f,xf_t,dims,tint)
			jaws(c,f,xf_t,dims)
			CoupledVfx.draw_torch_vfx(c,f,seat,aim,w,quiet,debris)
			return
		"press":
			var rise:=smoothstep(0.,.12,w)*(1.-smoothstep(.125,.25,w))
			var slam:=smoothstep(.125,.26,w)*(1.-smoothstep(.29,.48,w))
			var kick:=sin(PI*smoothstep(.27,.39,w))
			f.angle=-.19-1.03*rise+.84*slam-.31*kick
			seat+=Vector2(29.+32.*d,10.)
			p=seat+Vector2(18.+69.*slam-14.*kick,-42.-12.*rise-8.*kick)
			dims*=1.45+.33*slam
			ram(c,seat+Vector2(12.,-3.),p+Vector2.from_angle(f.angle)*30.,12.)
			f.mount=p
			var xf_p:=image_frame(f,p)
			f.port=outlet(f,xf_p,dims)
			bracket(c,seat,xf_p)
			draw_sprite(c,f,xf_p,dims,tint)
			jaws(c,f,xf_p,dims)
			CoupledVfx.draw_press_vfx(c,f,seat,p,rise,slam,kick,w,quiet,debris)
			return
		"carapace":
			var snap:=smoothstep(.035,.15,w)*(1.-smoothstep(.19,.38,w))
			seat+=Vector2(28.,17.-15.*d)
			p=seat+Vector2(62.+33.*snap,15.-28.*snap)
			f.angle=.23-.49*snap
			dims*=1.12+.18*snap
			var shell:float=c.flash("molt",.32)
			f.mount=p
			var xf_c:=image_frame(f,p)
			f.port=outlet(f,xf_c,dims)
			var skin_type:="biomech" if f.mild else "insect"
			for i in [-1,1]:
				var end:=xf_c*Vector2(-dims.x*.22,i*6.)
				_bio_tendon(c,seat,seat+Vector2(16.,i*16.),end+Vector2(-15.,i*11.),end,7.,skin_type,f.time,i+1)
			draw_sprite(c,f,xf_c,dims,tint)
			CoupledVfx.draw_carapace_vfx(c,f,p,dims,snap,shell,w,quiet,debris)
			return
		"volt":
			Ribbon._ensure_loaded()
			var flesh_v:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
			var whip:=smoothstep(0.,.08,f.age)*(1.-smoothstep(.24,.44,f.age))
			var aim:=smoothstep(0.,.08,w)*(1.-smoothstep(.38,.52,w))
			var k0:=smoothstep(0.,.025,w)*(1.-smoothstep(.025,.10,w))
			var k1:=smoothstep(.14,.165,w)*(1.-smoothstep(.165,.24,w))
			var recoil:=maxf(k0,k1)
			seat=root+Vector2(16.,4.)
			p=seat+Vector2(36.+12.*aim-10.*recoil-14.*whip,4.-10.*aim+12.*whip)
			var aim_ang:=p.angle_to_point(f.target)
			f.angle=lerpf(.08+.26*whip,aim_ang-.08*recoil,aim*(1.-.65*whip))
			dims*=1.16
			f.mount=p
			var xf_v:=image_frame(f,p)
			f.port=outlet(f,xf_v,dims)
			draw_branches(c,f,xf_v,dims,flesh_v,false)
			draw_sprite(c,f,xf_v,dims,tint)
			draw_branches(c,f,xf_v,dims,flesh_v,true)
			CoupledVfx.draw_volt_vfx(c,f,root,xf_v,dims,whip,aim,w,quiet,debris)
			return
		"porcelain":
			var cast_w:=smoothstep(0.,.12,w)*(1.-smoothstep(.45,.72,w))
			var cast_o:=smoothstep(0.,.10,f.age)*(1.-smoothstep(.32,.52,f.age))
			var block_f:float=float(f.get("block_flash",0.0))
			var expand:=clampf(maxf(maxf(cast_w,cast_o),block_f*.72),0.,1.)
			seat=root+Vector2(16.,8.)
			p=seat+Vector2(38.+20.*expand,6.-10.*expand)
			f.angle=.04-.10*expand
			dims*=1.06+.14*expand
			f.mount=p
			var xf_po:=image_frame(f,p)
			f.port=outlet(f,xf_po,dims)+Vector2(18.,0.)
			ram(c,root,p+Vector2(-10.,0.),14.,Color("d8d2c6"))
			# Interlocking auxiliary plates part smoothly around the porcelain organ core.
			if expand>.04:
				for sgn in [-1.,1.]:
					var wing_p:=p+Vector2(-5.*expand,sgn*14.*expand)
					var wing_xf:=Transform2D(f.angle+sgn*.14*expand,Vector2.ONE*(.88+.06*expand),0.,wing_p)
					draw_sprite(c,f,wing_xf,dims,Color(1.06,1.04,.98,.92))
			if c.diver.has_piece(21):
				var p_sc:=.145+.025*expand
				c.diver.projectile(c,21,p+Vector2(-4.*expand,0.),p_sc,f.angle-.12)
			draw_sprite(c,f,xf_po,dims,Color(1.05,1.03,.99))
			CoupledVfx.draw_porcelain_vfx(c,f,p,expand,w,quiet,debris)
			return
		"optic":
			var fire:=smoothstep(.09,.13,w)*(1.-smoothstep(.24,.38,w))
			var kick:=smoothstep(.10,.14,w)*(1.-smoothstep(.18,.34,w))
			var aim_o:=smoothstep(0.,.09,w)*(1.-smoothstep(.32,.48,w))
			seat=root+Vector2(12.,-4.)
			p=seat+Vector2(24.+8.*aim_o-13.*kick,-28.-5.*fire)
			f.angle=lerpf(-.12,p.angle_to_point(f.target),aim_o)
			dims*=1.22
			f.mount=p
			var xf_op:=image_frame(f,p)
			f.port=outlet(f,xf_op,dims)
			bracket(c,seat,xf_op)
			draw_sprite(c,f,xf_op,dims,tint)
			jaws(c,f,xf_op,dims)
			var eye_ports:=PackedVector2Array([
				seat+Vector2(26.,10.),
				seat+Vector2(42.,18.),
				seat+Vector2(56.,12.)
			])
			CoupledVfx.draw_optic_vfx(c,f,eye_ports,w,quiet,debris)
			return
		"briar":
			Ribbon._ensure_loaded()
			var flesh_b:Texture2D=Ribbon._ribbons.get("biomech" if f.mild else "flesh",Ribbon._ribbons.get("flesh",null))
			var grab:=smoothstep(0.,.09,f.age)*(1.-smoothstep(.24,.44,f.age))
			var is_cnt:bool=bool(f.get("counter",false))
			var counter_t:=(smoothstep(0.,.07,w)*(1.-smoothstep(.24,.44,w))) if is_cnt else 0.0
			var stance_t:=(smoothstep(0.,.08,w)*(1.-smoothstep(.28,.48,w))) if not is_cnt else 0.0
			seat=root+Vector2(16.,14.)
			p=seat+Vector2(42.-20.*grab+20.*maxf(stance_t,counter_t),12.+12.*grab-10.*counter_t)
			f.angle=.12+.22*grab-.20*counter_t
			dims*=1.08+.16*counter_t+.08*stance_t
			f.mount=p
			var xf_br:=image_frame(f,p)
			f.port=outlet(f,xf_br,dims)+Vector2(16.,0.)
			draw_branches(c,f,xf_br,dims,flesh_b,false)
			draw_sprite(c,f,xf_br,dims,tint)
			CoupledVfx.draw_briar_vfx(c,f,p,dims,counter_t,stance_t,w,quiet,debris)
			return

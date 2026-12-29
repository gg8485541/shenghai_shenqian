extends RefCounted
# Presentation only. Slot age owns the limb, weapon age owns the attachment.
const Art=preload("res://weapon_art.gd")
const MECHANICAL=[0,2,10,11,12,13,15,16,21,39,44]
const GRIPS={
	"cleaver":Vector2(.18,.44),"lance":Vector2(.18,.5),"scythe":Vector2(.16,.39),
	"maul":Vector2(.17,.51),"hook":Vector2(.30,.5),"gun":Vector2(.11,.50),
	"scatter":Vector2(.26,.59),"coil":Vector2(.18,.56),"rail":Vector2(.20,.53),
	"markbow":Vector2(.56,.5),"leech":Vector2(.55,.5),"volley":Vector2(.52,.5),
	"viper":Vector2(.32,.56),"harpoon":Vector2(.27,.59),"repeater":Vector2(.29,.55)
}

static func mode(part:int)->String:
	if part in MECHANICAL:return "metal"
	return ""

static func profile(slot:int,part:int,id:String,family:String,age:float,elapsed:int)->Dictionary:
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
	var rotor:=part==0 and family=="冷兵器" and id!="lance"
	var split:=smoothstep(0.,.095,age)*(1.-smoothstep(.51,.64,age))
	var phase:=TAU*4.*smoothstep(.055,.57,age)
	var thrown:=id=="disc" and elapsed>=0 and elapsed<82
	var length:=88. if family=="冷兵器" else 78.
	var offset:=Vector2(14.,-31.) if not side else Vector2(26.,16.)
	var turn:=-.12 if not side else .11
	var guard:=part in [2,21]
	if guard:offset=Vector2(40.,15.)
	if back:offset=Vector2(6.,-21.)
	# A skill owns the pivot during contact. A coincident shot may still kick
	# on the rail, but a second full swing cannot fight the joint.
	var independent:=punch*(1.-active)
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
	var grip:Vector2=GRIPS.get(id,Vector2(.5,.5) if family=="盾牌" else Vector2(.19,.5))
	return {"part":part,"slot":slot,"id":id,"system":system,"family":family,"age":age,
		"elapsed":elapsed,"active":active,"stroke":stroke,"kick":kick,"swing":independent,
		"rotor":rotor,"phase":phase,"split":split,"thrown":thrown,"grip":grip,
		"offset":offset,"angle":turn,"length":length,"stow":0.,"scale":1.}

static func prepare(room,pose:Dictionary,weapons)->Dictionary:
	var frames:={}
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
		var elapsed:int=room.d.clock-room.events.get("weapon_start"+str(slot),-1000)
		var f:=profile(slot,part,id,weapons.family_of(id),age,elapsed)
		if pose.has("install"):
			f.scale=smoothstep(.52,.86,pose.install.progress[slot])
		if part==0 and slot==0:
			# Match the actuator and its chuck to the same stroke. Limit travel
			# to the processed character viewport, including crawler zoom.
			pose.thrust=f.stroke
			pose.extension=495. if pose.skeleton=="crawler" else 610.
			pose.chuck_angle=lerpf(-.19,-.034,f.stroke)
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
	if f.slot==4:
		var socket:=origin+Vector2(-40.,-84.)
		var wrist:=socket+Vector2(31.+28.*f.stroke,-23.-6.*f.active)
		c.piston(origin,socket,8.)
		c.piston(socket,wrist,10.)
		c.rivet(socket,5.)
		# The spine socket has no native arm sprite in the six-slot rig.
		if c.diver.has_piece(f.part):
			var box:Rect2=c.diver.PIECES[f.part][1]
			var turn:float=PI-.16 if f.part==0 else -.51-.54*f.stroke
			c.diver.projectile(c,f.part,wrist,68./maxf(box.size.x,box.size.y),turn)
		origin=wrist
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
	if f.family!="盾牌":f.port=xf*Vector2((1.-f.grip.x)*dims.x,0.)
	if f.thrown:
		f.port=p
		return
	if origin.distance_to(p)>5.:c.piston(origin,p,6.)
	draw_sprite(c,f,xf,dims)
	c.rivet(p,4.)

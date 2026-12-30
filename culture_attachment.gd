extends RefCounted
# Slot-local donor organs. Only ReefFight can commit a cue. Rendering never hits a target.
const Mount=preload("res://arm_fusion.gd")
const Art=preload("res://organ_draw.gd")
const KEY="culture_cues"

static func record(c,action:String,slot:int,target:int,segments:int):
	var cues:Array=c.events.get(KEY,[])
	var tick:int=c.d.clock
	var dst:Vector2=c.point(target) if target>=0 else Vector2.ZERO
	cues.append({"action":action,"slot":slot,"tick":tick,"dst":dst,"count":segments,
		"fight":c.d.get_instance_id(),"origins":{}})
	c.events[KEY]=cues

static func sprite(c,id:String,p:Vector2,a:float,size:Vector2,tint:Color,pivot:=Vector2(.5,.5)):
	var tex:=Art._get_atlas()
	if tex:
		var region:Rect2=Art.SPRITES[id]
		Art._blit(c,tex,id,Transform2D.IDENTITY,p,a,size/region.size,pivot,tint)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:c.ln(p,p+Vector2.from_angle(a)*size.x*.6,tint,5.)

static func draw(c,pose:Dictionary,opts:Dictionary):
	var cues:Array=c.events.get(KEY,[])
	for i in range(cues.size()-1,-1,-1):
		var e:Dictionary=cues[i]
		if e.fight!=c.d.get_instance_id() or c.d.clock-e.tick>68:cues.remove_at(i)
	var quiet:bool=opts.warning or opts.crowded or not opts.flash_on
	for slot in [0,1]:
		var fx:Dictionary=c.d.effects.get(slot,{})
		var action:String=fx.get("sub_action","")
		var blocked:bool=c.d.locked_slots.get(slot,false) or (slot==0 and pose.arm_detached)
		var f:Dictionary=c.arm_frames.get(slot,{})
		var p:Vector2=f.get("anchor",c.diver.joints[slot])
		var age:=99.
		for e in cues:
			if e.slot==slot and e.action==action:age=(c.d.clock-e.tick)*.01
		if not blocked and (not pose.has("install") or pose.install.progress[slot]>=.86):
			var app:Dictionary=fx.appearance if fx.get("appearance") is Dictionary else {}
			if action=="devour_bone" and c.parts[slot]==0:
				if f.has("action"):jaw(c,f,app,age,quiet)
				elif age<.35:flare(c,p,age,Color("f6ba69"),quiet)
			elif action=="missile_vine" and c.parts[slot]==3:
				pods(c,p,f,app,age,quiet)
			elif action=="molt_shell" and c.parts[slot]==2:
				shell(c,c.diver.joints[1],f,app,age,quiet)
		for e in cues:
			if e.slot!=slot:continue
			var t:float=(c.d.clock-e.tick)*.01
			if e.action=="missile_vine":
				for j in e.count:
					var at:float=t-.065*j
					if at<0. or at>.41:continue
					if not e.origins.has(j):
						if blocked or not f.has("pods"):continue
						e.origins[j]=f.pods[j]
					missile(c,e.origins[j],e.dst,at,j,quiet)
			elif e.action=="vine_empower" and t<.30:
				flare(c,e.dst,t,Color("93ffb5"),quiet)
			elif e.action=="devour_bone" and t>=.14 and t<.36:
				flare(c,e.dst,t-.14,Color("ffb85b"),quiet)
	if c.d.get("vine_empower")==true and not pose.arm_detached:
		var root:Vector2=c.diver.joints[0]+Vector2(-8.,-14.)
		c.glow(root,15.,Color(.38,1.,.53,.42))
		sprite(c,"tooth_needle",root,PI*.5,Vector2(7.,21.),Color("a2ffb3"))

static func jaw(c,f:Dictionary,app:Dictionary,t:float,quiet:bool):
	var dir:Vector2=f.mount.direction_to(f.port)
	var hinge:Vector2=f.mount-dir*5.
	var open:=smoothstep(.01,.125,t)*(1.-smoothstep(.17,.255,t))
	var bite:=sin(PI*smoothstep(.175,.285,t))
	var kind:String=app.get("jaw","thick_pair")
	if kind not in ["thick_pair","slender_tri","porcelain_bloom","hooked_asym"]:kind="thick_pair"
	var tint:=Color("91d6d6") if c.mild_gore else Color("ffebcb")
	var a:=dir.angle()
	var width:=52.+open*44.+bite*23.
	f.maw_hinge=hinge
	f.maw_mouth=hinge+dir*width
	sprite(c,"shaft_base",hinge,a,Vector2(38.,31.),tint)
	if open>.01:
		for side in [-1.,1.]:
			var flesh:=Color("87c7d5") if c.mild_gore else Color("b83b3c")
			var ridge:Vector2=hinge+dir.orthogonal()*side*6.
			sprite(c,"sac_base",ridge+dir*19.,a+side*open*.31,Vector2(51.,14.+open*11.),flesh)
	if kind=="slender_tri" and open>.03:
		sprite(c,kind,hinge,a-.45*open,Vector2(width*.83,13.),tint.darkened(.24),Vector2(.1,.5))
	for sign_y in [-1.,1.]:
		var pos:Vector2=hinge+dir.orthogonal()*sign_y*7.
		sprite(c,kind,pos,a+sign_y*(.105+.48*open-.17*bite),Vector2(width,-sign_y*(21.+15.*open)),tint,Vector2(.11,.50))
	if t>=.16 and t<.34:
		flare(c,f.maw_mouth,t-.16,Color("ffcc88"),quiet)

static func pods(c,p:Vector2,f:Dictionary,app:Dictionary,t:float,quiet:bool):
	var tint:=Color("97d9de") if c.mild_gore else Art.SAC_TINTS.get(app.get("palette","wine"),Color("d45a68")) as Color
	var mouths:=PackedVector2Array()
	var reach:=52. if app.get("jaw")=="coiled_launcher" else 41.
	for i in 2:
		var side:=float(2*i-1)
		var dt:=t-i*.065
		var kick:=sin(PI*smoothstep(0.,.15,dt))
		var a:=side*(.41+.08*sin(c.time*3.+i))
		var dir:=Vector2.from_angle(a)
		var sac:=p+Vector2(reach-9.*kick,side*(27.+kick*6.))
		var mouth:=sac+dir*16.
		mouths.append(mouth)
		var style:="biomech" if c.mild_gore else "flesh"
		Mount._bio_tendon(c,p,p+Vector2(11.,side*8.),sac-Vector2(24.,side*8.),sac,6.,style,c.time,i)
		Mount._bio_tendon(c,p,p+Vector2(12.,side*24.),sac-Vector2(10.,side*6.),sac,3.,style,c.time,i+2)
		sprite(c,"sac_base",sac,a,Vector2(38.,25.+kick*7.),tint)
		sprite(c,"toxic_veins",sac,a,Vector2(35.,19.),Color(.65,.32,.22,.72))
		sprite(c,"shaft_base",mouth,a,Vector2(25.,18.),Color("ffd1a0"))
		sprite(c,"crab_shell",sac+Vector2(1.,side*(7.+kick*5.)),a+side*kick*.4,Vector2(29.,side*11.),Color("ffdfb5"))
		if dt>=0. and dt<.12 and not quiet:c.glow(mouth,29.*(1.-dt/.12),Color("ffbb53"))
	f.pods=mouths

static func missile(c,start:Vector2,dst:Vector2,t:float,index:int,quiet:bool):
	var u:=clampf(t/.30,0.,1.)
	var bend:=(-122. if index==0 else 82.)*clampf(start.distance_to(dst)/490.,.2,1.)
	var point:=start.lerp(dst,u)+Vector2.UP*(-bend*sin(PI*u))
	var dir:=(dst-start+Vector2.DOWN*bend*PI*cos(PI*u)).normalized()
	var color:=Color("84f9db") if c.mild_gore else Color("ffb74d")
	if u<1.:
		var tail:=point-dir*minf(76.*u*4.,65.)
		if not quiet:
			var prev:=point
			for k in range(1,10):
				var v:=maxf(0.,u-.016*k)
				var q:=start.lerp(dst,v)+Vector2.DOWN*bend*sin(PI*v)
				c.ln(prev,q,Color(color,.80-.083*k),4.5-.4*k)
				prev=q
		else:c.ln(tail,point,Color(color,.48),3.)
		c.ln(point-dir*17.,point,Color("fff1ac"),4.)
		if not quiet:c.glow(point,25.,Color(color,.72))
		sprite(c,"tooth_barbed",point,dir.angle()+PI*.5,Vector2(16.,39.),Color.WHITE)
	else:flare(c,dst,t-.30,color,quiet)

static func shell(c,p:Vector2,f:Dictionary,app:Dictionary,t:float,quiet:bool):
	f.shell_center=p
	var peel:=smoothstep(0.,.32,t)
	var fade:=1.-smoothstep(.26,.54,t)
	var n:=4 if app.get("jaw")=="split_carapace" else 3
	if t<.54:
		for j in n:
			var a:float=-1.9+j*2.8/(n-1)
			var q:=p+Vector2.from_angle(a)*(32.+57.*peel)+Vector2.DOWN*86.*t*t
			sprite(c,"crab_shell",q,a+PI*.5+peel*(j-1.5),Vector2(43.,23.),Color(1.,.92,.75,fade))
		if not quiet:c.glow(p,64.*fade,Color(.44,.95,1.,.42))
	if c.d.molt_stacks>0:
		c.arc(p,41.,-1.35,.78,Color("9de9dd"),2.4)

static func flare(c,p:Vector2,t:float,color:Color,quiet:bool):
	var strength:=1.-smoothstep(.0,.20,t)
	if quiet or strength<=0.:return
	c.glow(p,58.*strength,Color(color,.58))
	for j in 5:
		var d:=Vector2.from_angle(j*TAU/5.+.35)
		c.ln(p+d*(1.-strength)*34.,p+d*(1.-strength)*51.,Color(color,strength),2.)

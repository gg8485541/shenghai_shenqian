extends RefCounted
# Shared cutout rig. World = feet transform * joint transform * local sprite.
# All coordinates below are in the 520-unit, right-facing fitting pose.
const PIECES={
	"helmet":[0,Rect2(105,3,320,459),Vector2(265,374)],
	"suit":[0,Rect2(590,19,350,445),Vector2(761,424)],
	"scarf":[0,Rect2(1018,92,509,376),Vector2(1485,188)],
	"boot":[0,Rect2(182,512,201,500),Vector2(248,990)],
	"sleeve":[0,Rect2(658,512,177,497),Vector2(760,577)],
	"claw":[0,Rect2(1059,602,435,282),Vector2(1102,742)],
	4:[1,Rect2(55,23,424,408),Vector2(268,236)],
	5:[1,Rect2(566,19,404,425),Vector2(764,236)],
	7:[1,Rect2(1092,16,385,426),Vector2(1306,283)],
	8:[1,Rect2(121,449,288,559),Vector2(211,987)],
	9:[1,Rect2(528,448,434,562),Vector2(662,985)],
	1:[1,Rect2(1005,506,502,462),Vector2(1060,611)],
	0:[2,Rect2(0,600,766,302),Vector2(707,752)],
	2:[2,Rect2(898,515,510,494),Vector2(1153,757)]
}
const DARK=Color("29151a")
const BRASS=Color("cc883f")
const LIGHT=Color("ffe0a1")
const OrganDraw=preload("res://organ_draw.gd")
const RibbonDraw=preload("res://ribbon_draw.gd")
var sheets=[]
var joints=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var canvas
var root:Transform2D
var t=0.0
var state={}
var look=Vector2.ZERO

func _init():
	for file in ["rig/base","rig/organs","gate/parts"]:
		var image=Image.new()
		var err=image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".png"))
		if err!=OK:
			push_error("Missing diver art: "+file)
			return
		image.generate_mipmaps()
		sheets.append(ImageTexture.create_from_image(image))

func icon(host,id,p,size):
	var data=PIECES[id]
	var r=data[1]
	var dim=r.size*size/maxf(r.size.x,r.size.y)
	host.draw_texture_rect_region(sheets[data[0]],Rect2(p-dim*.5,dim),r)

func projectile(host,id,p,size,angle):
	var data=PIECES[id]
	var r=data[1]
	host.draw_set_transform(p,angle,Vector2.ONE*size)
	host.draw_texture_rect_region(sheets[data[0]],Rect2(r.position-data[2],r.size),r)
	host.draw_set_transform(Vector2.ZERO)

func at(pos=Vector2.ZERO,angle=0.0,factor=Vector2.ONE):
	canvas.draw_set_transform_matrix(root*Transform2D(angle,factor,0,pos))

func piece(id,pos,scale,angle=0.0,tint=Color.WHITE):
	var data=PIECES[id]
	var r=data[1]
	at(pos,angle,Vector2.ONE*scale)
	canvas.draw_texture_rect_region(sheets[data[0]],Rect2(r.position-data[2],r.size),r,tint)
	at()

func socket(p,r):
	canvas.disk(p,r+2,DARK)
	canvas.disk(p,r,BRASS)
	canvas.ring(p,r-3,LIGHT,1.8)
	canvas.disk(p,r*.64,DARK)

func eye(p,r,phase):
	socket(p,r+2)
	var blink=clampf(absf(fposmod(t+phase,4.25)-2.1)*10,.06,1)
	var pupil=(look-p).limit_length(68)*r/208.
	at(p,0,Vector2(1,blink))
	canvas.disk(Vector2.ZERO,r,Color("092628"))
	canvas.disk(pupil,r*.68,Color("19827c"))
	canvas.ring(pupil,r*.53,Color("5ec4aa"),1.1)
	canvas.disk(pupil,r*.44,Color("041117"))
	canvas.disk(pupil-Vector2(r*.21,r*.3),r*.14,Color.WHITE)
	at()

func tendril(p,tip,index,radius,style=""):
	var phase=t*3.3+index*2.37
	var side=(tip-p).normalized().orthogonal()
	var path=PackedVector2Array([p])
	var span=clampf(p.distance_to(tip)*.18,20,109)
	for k in range(1,21):
		var f=k*.05
		path.append(p.lerp(tip,f)+side*(sin(phase+f*5)*span+14)*sin(PI*f))
	var use_style=style if style!="" else str(state.get("lineage","flesh"))
	var pressure=float(state.get("pressure",0.))
	RibbonDraw.draw_ribbon(canvas,root,path,radius,use_style,t,index,pressure)
	at()

func legs(id):
	var limb=id if id in [8,9] else "boot"
	var size=.376 if id==9 else (.39 if id==8 else .432)
	for side in [1,-1]:
		var foot=Vector2(side*38,(-6 if side==1 else 0)+(10 if id==8 else 0))
		var angle=-side*.06
		if id==9:angle+=.11
		if id==8:angle-=.02
		var spread=state.get("stride",0.)*23+state.get("thrust",0.)*30
		var pivot=foot+Vector2(side*spread,0)
		var hip=Vector2(24*side,-184)
		canvas.ln(hip,pivot+Vector2(0,-139),DARK,39)
		piece(limb,pivot,size,angle-side*spread*.005,Color("c0aaa0") if side==1 else Color.WHITE)
		if id==8 and state.get("stomp",0.)>.1:canvas.glow(pivot-Vector2(0,56),63,Color(1,.61,.1,.58))
	joints[5]=Vector2(38,-57)

func chest(id,waist):
	var mid=waist+Vector2(22,-84)
	if str(state.get("body","diver"))=="embryo":
		RibbonDraw.draw_forbidden(canvas,root,"pale_torso",waist+Vector2(6,-84),0.0,Vector2(.76,.76),Vector2(.5,.52))
		at()
		# 黄铜腰环接驳带，衔接苍白人骸躯干与下肢
		canvas.ln(waist+Vector2(-46,12),waist+Vector2(48,12),DARK,24)
		canvas.ln(waist+Vector2(-44,12),waist+Vector2(46,12),BRASS,14)
		canvas.ln(waist+Vector2(-42,10),waist+Vector2(44,10),LIGHT,3)
		for rx in [-32,0,32]:canvas.disk(waist+Vector2(rx,12),4.5,DARK)
	else:
		piece("suit",waist,.427)
	if id==4:
		piece(4,mid,.271)
		var heat=state.get("heat",0.)
		canvas.glow(mid+Vector2(0,13),52,Color(1,.56,.06,.36+.14*sin(t*6)+.45*heat))
		for j in [-1,1]:
			var pin=mid+Vector2(j*22,5+sin(t*5+j)*7)
			canvas.ln(pin,pin+Vector2(0,11),LIGHT,4)
	elif id==5:
		for j in 3:
			var base=mid+Vector2(26-j*16,18)
			tendril(base,base+Vector2(43+sin(t+j)*25,50+j*9),j,7.)
		piece(5,mid,.31)
		for j in 6:
			var p=mid+Vector2((1 if j%2 else -1)*(24-3*(j/2)),(j/2)*21-15)
			var amount=.38+.26*sin(4*t+j)
			canvas.glow(p,22,Color(1,.18,.27,amount))
			if j<state.get("eggs",0):eye(p,6,j*.23)
	joints[2]=mid

func side_arm(id,shoulder,fx):
	var guard=state.get("block",0.)
	var angle=.24+.035*sin(t*2.3)-guard*1.56
	piece("sleeve",shoulder,.38,angle)
	var wrist=shoulder+Vector2(-2,132).rotated(angle)
	if id==2:
		var center=wrist.lerp(Vector2(168,-240),guard)
		if guard>.01:canvas.piston(wrist,center,21)
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var s_xf=root*Transform2D(t*.095+state.get("counter",0.)*2.2,Vector2.ONE*(1.25+guard*.35),0,center)
			OrganDraw.draw_shield_hybrid(canvas,app,t,guard,s_xf)
			at()
		else:
			piece(2,center,.33+guard*.13,t*.095+state.get("counter",0.)*2.2)
		var branch=fx.get("branch","")
		if branch!="":
			var color=Color("69f5ea") if branch=="guard_push" else LIGHT
			var radius=76+guard*30
			for i in 6:
				var a=i*TAU/6+t*(1.5 if branch=="guard_saw" else .3)
				var edge=center+Vector2.from_angle(a)*radius
				if branch=="guard_saw":
					at(edge,a)
					canvas.shape([0,-7,14,-16,0,9],LIGHT,DARK,2)
					at()
				else:canvas.glow(edge,19,color)
		if guard>.01:canvas.ring(center,87+guard*32,Color(.4,1,.96,guard*.6),4)
		wrist=center
	elif id==3:
		var grab=state.get("grab",0.)
		var style=str(fx.get("lineage",state.get("lineage","flesh")))
		for j in 4:
			var tip=wrist+Vector2(-54+j*29+26*sin(t*1.9+j),88+18*cos(t*2+j))
			tendril(wrist,tip.lerp(look+Vector2(j*12,0),grab),j,16.,style)
		RibbonDraw.draw_wrist_organ(canvas,root,wrist,style,t,float(state.get("pressure",0.)))
		at()
	joints[1]=wrist

func weapon(id,shoulder,fx):
	var reach=state.get("thrust",0.)
	var slash=state.get("slash",0.)
	var speed=4.5 if fx.get("instinct","")=="irritable" else 2.1
	var arm_angle=(-.77 if state.get("combat",false) else -.28)-.62*maxf(reach,slash)+sin(t*speed)*.035
	piece("sleeve",shoulder,.36,arm_angle,Color("e7d4bd"))
	var hand=shoulder+Vector2(-5,116).rotated(arm_angle)
	var angle=lerpf(1.13 if not state.get("combat",false) else .28,-.065,reach)+.027*sin(t*speed)
	if id==0:
		var base=hand+Vector2.from_angle(angle)*reach*state.get("extension",0.)
		if reach>.001:canvas.piston(hand,base,41+reach*18)
		var size=(.32 if state.get("combat",false) else .296)+reach*.62
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var tip_anchor=base+Vector2.from_angle(angle)*size*225.
			var d_xf=root*Transform2D(angle,Vector2.ONE*(size*3.1),0,tip_anchor)
			OrganDraw.draw_drill_hybrid(canvas,app,t,clampf(.22+reach*.75,0.,1.),true,d_xf)
			at()
		else:
			piece(0,base,size,angle-PI)
		var branch=fx.get("branch","")
		for j in 3:
			var p=base+Vector2.from_angle(angle)*size*(205+100*j)
			if branch=="return_rend":
				for side in [-1,1]:
					at(p,angle,Vector2(1,side)*size)
					var y=77-j*15
					canvas.shape([0,y,-54,y+41,-15,y-8,19,y-21],LIGHT,DARK,4)
					at()
			if branch=="pierce_burn_3":
				canvas.glow(p,158*size,Color(1,.25,.015,.62+.23*sin(t*6+j)))
				canvas.arc(p,(78-j*16)*size,angle+1.87,angle+4.43,Color("ffab39"),4)
		if fx.get("instinct","")=="jealous":eye(base+Vector2.from_angle(angle)*36,11,.9)
	elif id==1:
		var rest=-.12 if state.get("combat",false) else .87
		var blade_size=.37 if state.get("combat",false) else .315
		piece(1,hand,blade_size+.15*slash,rest-slash*1.34+.04*sin(t*2))
	else:piece("claw",hand,.24,angle)
	joints[0]=hand

func draw(host,parts,feet,zoom,seconds,target,pose={},effects={}):
	if sheets.size()!=3:return
	canvas=host
	state=pose
	t=seconds
	root=Transform2D(0,Vector2(-zoom if pose.get("mirror",false) else zoom,zoom),0,feet)
	look=root.affine_inverse()*target
	at()
	canvas.glow(Vector2.ZERO,154,Color(0,.055,.05,.86),.115)
	legs(parts[5])
	var waist=Vector2(-pose.get("hurt",0.)*18,-186+sin(t*2.3)*3)
	var neck=waist+Vector2(3,-163)
	if str(pose.get("lineage",""))=="sacred":
		RibbonDraw.draw_sacred_halo(canvas,root,neck+Vector2(0,-48),t)
		at()
	if bool(pose.get("grafted",false)) or str(pose.get("lineage",""))=="spine":
		RibbonDraw.draw_grafted_back(canvas,root,waist+Vector2(-26,-112),t)
		at()
	if str(pose.get("body","diver"))!="embryo":
		piece("scarf",neck,.417,.31+.072*sin(t*2))
	var back=waist+Vector2(-87,-94)
	if parts[4]==7:
		var recoil=pose.get("rocket",0.)
		piece(7,back,.365,-.15+recoil*.18)
		if recoil>0:canvas.glow(back-Vector2(31,55),61,Color(1,.68,.13,recoil))
	joints[4]=back
	var shoulder=waist+Vector2(49,-123)
	weapon(parts[0],shoulder,effects.get(0,{}))
	chest(parts[2],waist)
	# The collar and notched fastener stay attached across torso swaps (hidden for relic heads with own brass collar).
	var head_kind=str(pose.get("head","helmet"))
	if head_kind not in ["servo","twin"] and str(pose.get("body","diver"))!="embryo":
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),DARK,32)
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),Color("a43323"),25)
	if head_kind in ["servo","twin"]:
		RibbonDraw.draw_forbidden_head(canvas,root,head_kind,neck,t)
		at()
	else:
		piece("helmet",neck,.445,.02*sin(t*1.6))
		if parts[3]==6:
			eye(neck+Vector2(36,-50),14,0.)
			eye(neck+Vector2(-9,-62),7,.23)
			eye(neck+Vector2(-3,-81),5,.15)
	joints[3]=neck+Vector2(38,-52)
	side_arm(parts[1],waist+Vector2(-45,-121),effects.get(1,{}))
	var buckle=neck+Vector2(-31,16)
	canvas.disk(buckle,13,DARK)
	canvas.arc(buckle,10,.28,5.93,LIGHT,4)
	for s in 6:joints[s]=root*joints[s]
	canvas.draw_set_transform(Vector2.ZERO)
	canvas=null

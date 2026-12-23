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
	2:[2,Rect2(898,515,510,494),Vector2(1153,757)],
	11:["batch1a",Rect2(46,68,328,289),Vector2(88,130)],
	24:["batch1a",Rect2(428,62,391,297),Vector2(624,195)],
	59:["batch1a",Rect2(903,61,279,309),Vector2(1010,215)],
	46:["batch1a",Rect2(43,470,327,314),Vector2(205,627)],
	51:["batch1a",Rect2(477,461,283,320),Vector2(618,668)],
	39:["batch1a",Rect2(866,488,346,285),Vector2(920,540)],
	"crawler_torso":["crawler",Rect2(71,194,598,344),Vector2(370,366)],
	"crawler_leg":["crawler",Rect2(735,183,550,422),Vector2(818,255)],
	22:["batch1b_a",Rect2(72,81,684,688),Vector2(215,175)],
	40:["batch1b_a",Rect2(876,90,750,690),Vector2(1015,185)],
	45:["batch1b_a",Rect2(1725,74,709,714),Vector2(2080,430)],
	47:["batch1b_a",Rect2(121,898,558,708),Vector2(400,1252)],
	33:["batch1b_a",Rect2(936,895,632,712),Vector2(1252,1460)],
	52:["batch1b_a",Rect2(1775,911,605,692),Vector2(2030,1440)],
	60:["batch1b_b",Rect2(82,310,823,941),Vector2(494,780)],
	64:["batch1b_b",Rect2(905,107,878,1353),Vector2(1280,1410)],
	65:["batch1b_b",Rect2(1966,101,579,1354),Vector2(2260,1420)],
	14:["batch1b_bp",Rect2(67,91,714,686),Vector2(185,180)],
	57:["batch1b_bp",Rect2(894,67,700,687),Vector2(1180,580)],
	16:["batch1b_bp",Rect2(1709,88,741,639),Vector2(1825,185)],
	23:["batch1b_bp",Rect2(69,947,694,615),Vector2(416,1254)],
	37:["batch1b_bp",Rect2(1018,846,488,781),Vector2(1250,1590)]
}
const DARK=Color("29151a")
const BRASS=Color("cc883f")
const LIGHT=Color("ffe0a1")
const OrganDraw=preload("res://organ_draw.gd")
const RibbonDraw=preload("res://ribbon_draw.gd")
const Registry=preload("res://organ_registry.gd")
const GRAFT_REGIONS={
	"seed_pustule_sac": Rect2(57,18,540,548),
	"seed_black_carapace": Rect2(650,8,555,578),
	"seed_ossmodula": Rect2(24,586,594,663),
	"seed_chitin_limb": Rect2(712,588,534,665)
}
var grafts:Texture2D
# 同一游戏进程内复用四张图集，换场时无需重新处理透明边缘或生成缩略层。
static var cached_sheets=[]
static var cached_extra_sheets={}
static var cached_grafts:Texture2D
var sheets=[]
var extra_sheets={}
var joints=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var canvas
var root:Transform2D
var t=0.0
var state={}
var look=Vector2.ZERO

func _init():
	if not cached_sheets.is_empty():
		sheets=cached_sheets
		extra_sheets=cached_extra_sheets
		grafts=cached_grafts
		return
	var graft_image=Image.new()
	if graft_image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/lab/grafts.png"))==OK:
		graft_image.fix_alpha_edges()
		graft_image.generate_mipmaps()
		grafts=ImageTexture.create_from_image(graft_image)
	for file in ["rig/base","rig/organs","gate/parts"]:
		var image=Image.new()
		var err=image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".png"))
		if err!=OK:
			push_error("Missing diver art: "+file)
			return
		# 旧图集透明区域残留的低透明度底色会在缩小时显出矩形边界。
		if file=="rig/base" and image.get_format()==Image.FORMAT_RGBA8:
			var pixels=image.get_data()
			for i in range(3,pixels.size(),4):
				if pixels[i]<24:pixels[i]=0
			image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		sheets.append(ImageTexture.create_from_image(image))
	var extra_files={
		"batch1a":"rig/batch1a_organs",
		"crawler":"rig/crawler_body",
		"batch1b_a":"rig/batch1b_organs_a",
		"batch1b_b":"rig/batch1b_organs_b",
		"batch1b_bp":"rig/batch1b_blueprints",
	}
	for ek in extra_files:
		var epath="res://art/"+str(extra_files[ek])+".png"
		if FileAccess.file_exists(epath):
			var eimg=Image.new()
			if eimg.load_png_from_buffer(FileAccess.get_file_as_bytes(epath))==OK:
				eimg.fix_alpha_edges()
				eimg.generate_mipmaps()
				extra_sheets[ek]=ImageTexture.create_from_image(eimg)
	cached_sheets=sheets
	cached_extra_sheets=extra_sheets
	cached_grafts=grafts

func _sheet_of(key)->Texture2D:
	if key is String:
		return extra_sheets.get(key,null)
	var idx:=int(key)
	return sheets[idx] if idx>=0 and idx<sheets.size() else null

func has_piece(id)->bool:
	return PIECES.has(id) and _sheet_of(PIECES[id][0])!=null

func icon(host,id,p,size):
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	var dim=r.size*size/maxf(r.size.x,r.size.y)
	host.draw_texture_rect_region(tex,Rect2(p-dim*.5,dim),r)

func projectile(host,id,p,size,angle):
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	host.draw_set_transform(p,angle,Vector2.ONE*size)
	host.draw_texture_rect_region(tex,Rect2(r.position-data[2],r.size),r)
	host.draw_set_transform(Vector2.ZERO)

func at(pos=Vector2.ZERO,angle=0.0,factor=Vector2.ONE):
	canvas.draw_set_transform_matrix(root*Transform2D(angle,factor,0,pos))

func piece(id,pos,scale,angle=0.0,tint=Color.WHITE):
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	at(pos,angle,Vector2.ONE*scale)
	canvas.draw_texture_rect_region(tex,Rect2(r.position-data[2],r.size),r,tint)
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

func graft_icon(host,seed_id,p,size,tint=Color.WHITE):
	if not grafts:return
	var src:Rect2=GRAFT_REGIONS[seed_id]
	var dim=src.size*(size/maxf(src.size.x,src.size.y))
	host.draw_texture_rect_region(grafts,Rect2(p-dim*.5,dim),src,tint)

func _graft(seed_id,p,size,angle=0.0,flip=false,tint=Color.WHITE):
	at(p,angle,Vector2(-1 if flip else 1,1))
	graft_icon(canvas,seed_id,Vector2.ZERO,size,tint)
	at()

func _draw_pustules(anchors:Array, count:int, mild:bool=false):
	for idx in anchors.size():
		var p:Vector2=anchors[idx].p
		var phase=t*3.9+idx*1.45
		var r=anchors[idx].r*(1.0+.065*sin(phase))
		if idx>=count:
			socket(p,r*.33)
			continue
		if mild:
			socket(p,r*.86)
			canvas.glow(p,r*1.6,Color("65e6e2",.8))
			canvas.disk(p,r*.29,LIGHT)
		else:
			_graft("seed_pustule_sac",p,r*2.25,idx*.72+.04*sin(phase))
			canvas.glow(p,r*.86,Color("ffd949",.24+.13*sin(phase)))

func _shoulder_plates(waist,bulk_sc,len_sc,side):
	var seeds=state.get("gene_seeds",{})
	var joint=waist+Vector2(side*55*bulk_sc,-123*len_sc)
	if seeds.get("frame")=="seed_ossmodula":
		_graft("seed_ossmodula",joint+Vector2(side*11,-10),87*bulk_sc,side*.32,side>0)
	if seeds.get("dermal")=="seed_black_carapace":
		_graft("seed_black_carapace",joint+Vector2(side*6,3),86*bulk_sc,side*.12,side<0)

func legs(id, len_sc=1.0, bulk_sc=1.0):
	var limb=id if (id in [8,9,64,65,37] and has_piece(id)) else "boot"
	var data=PIECES[limb]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var src:Rect2=data[1]
	# 素材脚底到髋关节的实际向量，倾角随步幅变化，髋部始终接在腰带下。
	var axis=Vector2(-33,-476) if id==9 else (Vector2(9,-485) if id==8 else (Vector2(0,-src.size.y*0.88) if id in [64,65,37] else Vector2(18,-445)))
	var width_scale=(.376 if id==9 else (.39 if id==8 else (160.0/maxf(1.0,src.size.x) if id in [64,65,37] else .432)))*sqrt(bulk_sc)
	var walk=float(state.get("walk",0.0))
	var wp=float(state.get("walk_phase",0.0))
	for side in [1,-1]:
		var stride_x=sin(wp)*42.0*walk*side
		var lift_y=maxf(0.0,cos(wp)*side)*18.0*walk
		var foot=Vector2(side*38*bulk_sc+stride_x,(-6 if side==1 else 0)+(10 if id==8 else 0)-lift_y)
		var spread=state.get("stride",0.)*23+state.get("thrust",0.)*30
		var pivot=foot+Vector2(side*spread,0)
		var hip=Vector2((side*26+4)*bulk_sc,-190*len_sc-absf(sin(wp))*7*walk)
		var stretch=(hip-pivot).length()/axis.length()
		var scale_xy=Vector2(width_scale,stretch)
		# 行走时顺着髋部到脚底的向量转动。
		var angle=(axis*scale_xy).angle_to(hip-pivot)
		at(pivot,angle,scale_xy)
		canvas.draw_texture_rect_region(tex,Rect2(src.position-data[2],src.size),src,Color("bea999") if side==1 else Color.WHITE)
		at()
		if state.get("gene_seeds",{}).get("frame")=="seed_chitin_limb":
			_graft("seed_chitin_limb",hip.lerp(pivot,.25),108,angle-.33)
		if id==8 and state.get("stomp",0.)>.1:canvas.glow(pivot-Vector2(0,56),63,Color(1,.61,.1,.58))
	joints[5]=Vector2(38*bulk_sc,-57*len_sc)

func chest(id,waist,len_sc=1.0,bulk_sc=1.0):
	var mid=waist+Vector2(22*bulk_sc,-84*len_sc)
	if str(state.get("body","diver"))=="embryo":
		RibbonDraw.draw_forbidden(canvas,root,"pale_torso",waist+Vector2(6,-84*len_sc),0.0,Vector2(.76*bulk_sc,.76*len_sc),Vector2(.5,.52))
		at()
		canvas.ln(waist+Vector2(-46*bulk_sc,12),waist+Vector2(48*bulk_sc,12),DARK,24)
		canvas.ln(waist+Vector2(-44*bulk_sc,12),waist+Vector2(46*bulk_sc,12),BRASS,14)
		canvas.ln(waist+Vector2(-42*bulk_sc,10),waist+Vector2(44*bulk_sc,10),LIGHT,3)
		for rx in [-32,0,32]:canvas.disk(waist+Vector2(rx*bulk_sc,12),4.5,DARK)
	else:
		piece("suit",waist,.427*maxf(bulk_sc,lerpf(1.0,len_sc,.55)))
	_shoulder_plates(waist,bulk_sc,len_sc,1)
	if id==4:
		piece(4,mid,.271*bulk_sc)
		var heat=state.get("heat",0.)
		canvas.glow(mid+Vector2(0,13),52,Color(1,.56,.06,.36+.14*sin(t*6)+.45*heat))
		for j in [-1,1]:
			var pin=mid+Vector2(j*22,5+sin(t*5+j)*7)
			canvas.ln(pin,pin+Vector2(0,11),LIGHT,4)
	elif id==5:
		for j in 3:
			var base=mid+Vector2(26-j*16,18)
			tendril(base,base+Vector2(43+sin(t+j)*25,50+j*9),j,7.)
		piece(5,mid,.31*bulk_sc)
		for j in 6:
			var p=mid+Vector2((1 if j%2 else -1)*(24-3*(j/2)),(j/2)*21-15)
			var amount=.38+.26*sin(4*t+j)
			canvas.glow(p,22,Color(1,.18,.27,amount))
			if j<state.get("eggs",0):eye(p,6,j*.23)
	elif id in [46,45,47] and has_piece(id):
		var t_sc:=.36 if id==46 else .20
		piece(id,mid,t_sc*bulk_sc)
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
					canvas.shape([-8,-6,10,-12,1,6,-6,8],BRASS,DARK,1.25)
					canvas.ln(Vector2(-6,-5),Vector2(8,-11),LIGHT,1.5)
					canvas.rivet(Vector2(-3,0),2.4)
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
	elif id in [22,40] and has_piece(id):
		piece(id,wrist,.22,angle-.35)
	joints[1]=wrist

# 伸缩轴在局部空间随主臂变长。高光、管箍和铆钉保持原宽。
func _drill_shaft(arm,tip,width):
	var length=arm.distance_to(tip)
	if length<1:return
	at(arm,(tip-arm).angle())
	var axis=Vector2.RIGHT*length
	canvas.ln(Vector2.ZERO,axis,DARK,width+5)
	for layer in [[1.0,"384045"],[.8,"626063"],[.57,"a28e71"],[.25,"dfc69b"]]:
		var off=Vector2.UP*width*(1.0-layer[0])*.26
		canvas.ln(off,axis+off,Color(layer[1]),width*layer[0])
	for ratio in [.0,.46,.95]:
		var point=axis*ratio
		var half=Vector2.DOWN*width*.55
		for band in [[22,DARK],[17,BRASS],[12,Color("80502d")],[6,LIGHT]]:
			canvas.ln(point-half,point+half,band[1],minf(length,band[0]))
		if length>45:canvas.rivet(point,6)
	at()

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
		if reach>.001:_drill_shaft(hand,base,36+reach*14)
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
					canvas.shape([0,y,-44,y+26,-15,y-8,19,y-21],BRASS,DARK,2)
					canvas.ln(Vector2(-39,y+23),Vector2(0,y-1),LIGHT,3)
					at()
			if branch=="pierce_burn_3":
				canvas.glow(p,158*size,Color(1,.25,.015,.62+.23*sin(t*6+j)))
				canvas.arc(p,(78-j*16)*size,angle+1.87,angle+4.43,Color("ffab39"),4)
		if fx.get("instinct","")=="jealous":eye(base+Vector2.from_angle(angle)*36,11,.9)
	elif id==1:
		var rest=-.12 if state.get("combat",false) else .87
		var blade_size=.37 if state.get("combat",false) else .315
		piece(1,hand,blade_size+.15*slash,rest-slash*1.34+.04*sin(t*2))
	elif id==11 and has_piece(11):
		var ram_base=hand+Vector2.from_angle(angle)*reach*88.0
		piece(11,ram_base,.46+reach*.16,angle-.26)
	elif id==39 and has_piece(39):
		piece(39,hand,.42,angle-.22+.08*sin(t*5.0))
	elif id in [14,16] and has_piece(id):
		piece(id,hand,.24+reach*.08,angle-.28)
	else:piece("claw",hand,.24,angle)
	joints[0]=hand

# 独立实例沿用玩家主臂的袖管、器官外观和词缀。只改变根变换。
func draw_transferred_arm(host,id:int,xf:Transform2D,seconds:float,fx:Dictionary,strike:float):
	canvas=host
	t=seconds
	root=xf
	look=Vector2(400,0)
	state={"combat":true,"thrust":strike*.42,"slash":strike*.45,"extension":135.0}
	weapon(id,Vector2.ZERO,fx)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas=null

static func mount_points(skeleton:String="humanoid")->Dictionary:
	var sk:=skeleton if Registry.SKELETON_MOUNTS.has(skeleton) else "humanoid"
	return Registry.SKELETON_MOUNTS[sk]

func _draw_crawler(parts,len_sc,bulk_sc,pose,effects):
	var walk=float(pose.get("walk",0.0))
	var wp=float(pose.get("walk_phase",0.0))
	var hurt=float(pose.get("hurt",0.0))
	var bob=sin(t*2.8)*4.0-absf(sin(wp))*5.0*walk
	var body_pos=Vector2(-hurt*16.0,-172.0*len_sc+bob)
	# 低伏虫兽：手绘步足 + 蛙足/撞桩腿挂点
	var leg_id=parts[5]
	for k in 3:
		var sx=(-92.0+k*74.0)*bulk_sc
		var stride=sin(wp+k*1.7)*22.0*walk
		var foot=Vector2(sx+stride,(-4.0 if k%2==0 else 4.0))
		var hip=body_pos+Vector2(sx*0.68,30.0*len_sc)
		if leg_id in [8,9] and k==2:
			var ldata=PIECES[leg_id]
			var lsrc:Rect2=ldata[1]
			var laxis=Vector2(-33,-476) if leg_id==9 else Vector2(9,-485)
			var lscale=Vector2(0.32*sqrt(bulk_sc),maxf(0.28,(hip-foot).length()/laxis.length()))
			var lang=(laxis*lscale).angle_to(hip-foot)
			at(foot,lang,lscale)
			canvas.draw_texture_rect_region(sheets[ldata[0]],Rect2(lsrc.position-ldata[2],lsrc.size),lsrc,Color.WHITE)
			at()
		elif has_piece("crawler_leg"):
			var leg_ang=sin(wp+k*1.7)*0.18*walk+(0.22 if k==0 else (-0.12 if k==2 else 0.04))
			piece("crawler_leg",hip,0.39*bulk_sc,leg_ang,Color("c8b6a2") if k==1 else Color.WHITE)
		else:
			var knee=hip.lerp(foot,0.5)+Vector2(18.0*bulk_sc,-26.0*len_sc)
			canvas.ln(hip,knee,DARK,13.0*bulk_sc)
			canvas.ln(hip,knee,Color("7a503a"),7.0*bulk_sc)
			canvas.ln(knee,foot,DARK,10.0*bulk_sc)
			canvas.ln(knee,foot,Color("b68c64"),5.0*bulk_sc)
			canvas.disk(knee,6.0*bulk_sc,BRASS)
	joints[5]=Vector2(-12.0*bulk_sc,-42.0*len_sc)
	# 背部挂点（07 蜂巢 / 24 腐翼 / 59 翻壳蟹背）
	var back_pos=body_pos+Vector2(-46.0*bulk_sc,-66.0*len_sc)
	if parts[4]==7:
		var recoil=float(pose.get("rocket",0.0))
		piece(7,back_pos,0.34*bulk_sc,-0.22+recoil*0.18)
		if recoil>0:canvas.glow(back_pos-Vector2(24,48),56,Color(1,.68,.13,recoil))
	elif parts[4] in [24,59,23,60] and has_piece(parts[4]):
		var cb_sc:=0.44 if parts[4] in [24,59] else 0.21
		piece(parts[4],back_pos,cb_sc*bulk_sc,-0.10+0.04*sin(t*3.2))
	joints[4]=back_pos
	# 虫兽低伏胸腹甲（Nano Banana 手绘底盘）+ 躯干器官
	if has_piece("crawler_torso"):
		piece("crawler_torso",body_pos,0.42*bulk_sc,0.02*sin(t*2.2))
	else:
		canvas.ln(body_pos+Vector2(-94*bulk_sc,8),body_pos+Vector2(92*bulk_sc,-6),DARK,76*bulk_sc)
		canvas.ln(body_pos+Vector2(-90*bulk_sc,8),body_pos+Vector2(88*bulk_sc,-6),Color("5c3b34"),62*bulk_sc)
	if parts[2]==4:
		piece(4,body_pos+Vector2(-4*bulk_sc,-6*len_sc),0.26*bulk_sc,0.12)
	elif parts[2]==5:
		piece(5,body_pos+Vector2(-10*bulk_sc,-4*len_sc),0.29*bulk_sc,0.12)
	elif parts[2] in [46,45,47] and has_piece(parts[2]):
		var ct_sc:=0.32 if parts[2]==46 else 0.18
		piece(parts[2],body_pos+Vector2(6*bulk_sc,-8*len_sc),ct_sc*bulk_sc,0.12)
	joints[2]=body_pos
	# 头部复眼/面具/听潮耳冠挂点
	var head_pos=body_pos+Vector2(118*bulk_sc,-34*len_sc)
	if parts[3] in [51,33,52,57] and has_piece(parts[3]):
		var ch_sc:=0.44 if parts[3]==51 else 0.20
		piece(parts[3],head_pos,ch_sc*bulk_sc,0.12+0.02*sin(t*2.0))
	else:
		piece("helmet",head_pos,0.36*bulk_sc,0.22+0.02*sin(t*2.0))
		if parts[3]==6:
			eye(head_pos+Vector2(26,-34),12,0.0)
			eye(head_pos+Vector2(-6,-46),6,0.23)
	joints[3]=head_pos+Vector2(24,-34)
	# 副臂（颚下捕食肢）与主臂（前探镰肢/肉钻/撞锤，保持在地面之上前伸）
	var saved_combat=state.get("combat",false)
	state["combat"]=true
	side_arm(parts[1],body_pos+Vector2(36*bulk_sc,-18*len_sc),effects.get(1,{}))
	if pose.get("arm_detached",false):
		joints[0]=body_pos+Vector2(102*bulk_sc,-34*len_sc)
		socket(joints[0],28)
	else:
		weapon(parts[0],body_pos+Vector2(102*bulk_sc,-34*len_sc),effects.get(0,{}))
	state["combat"]=saved_combat

func _draw_hover(parts,len_sc,bulk_sc,pose,effects):
	var hurt=float(pose.get("hurt",0.0))
	var float_y=sin(t*2.4)*14.0
	var core=Vector2(-hurt*16.0,-296.0*len_sc+float_y)
	# 悬浮圣骸底部光环
	canvas.glow(Vector2(0,-24),132*bulk_sc,Color(0.38,0.88,0.82,0.22+0.08*sin(t*3.0)),0.16)
	canvas.ring(Vector2(0,-28),68*bulk_sc,Color(0.86,0.78,0.52,0.45),2.5)
	# 悬垂下肢/尾节（09 蛙足 / 08 撞桩腿）
	var leg_anchor=core+Vector2(6*bulk_sc,124*len_sc)
	if parts[5] in [8,9]:
		piece(parts[5],leg_anchor,0.28*bulk_sc,0.14+0.06*sin(t*2.2))
	else:
		for s in [-1,1]:
			var p1=core+Vector2(s*24*bulk_sc,64*len_sc)
			var p2=leg_anchor+Vector2(s*18*bulk_sc,48*len_sc+sin(t*2.6+s)*8.0)
			canvas.ln(p1,p2,DARK,12*bulk_sc)
			canvas.ln(p1,p2,Color("d8cbb4"),6*bulk_sc)
	joints[5]=leg_anchor
	# 环背挂点（07 蜂巢等）
	var back_pos=core+Vector2(-80*bulk_sc,-42*len_sc)
	if parts[4]==7:
		var recoil=float(pose.get("rocket",0.0))
		piece(7,back_pos,0.35*bulk_sc,-0.12+recoil*0.18)
		if recoil>0:canvas.glow(back_pos-Vector2(26,48),58,Color(1,.68,.13,recoil))
	elif parts[4] in [24,59,23,60] and has_piece(parts[4]):
		var hb_sc:=0.45 if parts[4] in [24,59] else 0.21
		piece(parts[4],back_pos,hb_sc*bulk_sc,-0.08+0.04*sin(t*3.0))
	joints[4]=back_pos
	# 垂直圣骸核心/躯干
	canvas.ring(core,64*bulk_sc,Color("d4b672"),3.0)
	chest(parts[2],core+Vector2(0,96*len_sc),len_sc*0.92,bulk_sc*0.95)
	joints[2]=core
	# 悬浮主臂与副臂
	if pose.get("arm_detached",false):
		joints[0]=core+Vector2(62*bulk_sc,-32*len_sc)
		socket(joints[0],28)
	else:
		weapon(parts[0],core+Vector2(62*bulk_sc,-32*len_sc),effects.get(0,{}))
	side_arm(parts[1],core+Vector2(-62*bulk_sc,-22*len_sc),effects.get(1,{}))
	# 悬浮头冠
	var head_pos=core+Vector2(12*bulk_sc,-128*len_sc)
	piece("helmet",head_pos,0.42*bulk_sc,0.03*sin(t*1.8))
	if parts[3]==6:
		eye(head_pos+Vector2(34,-48),13,0.0)
		eye(head_pos+Vector2(-8,-60),7,0.23)
	joints[3]=head_pos+Vector2(34,-48)

func draw(host,parts,feet,zoom,seconds,target,pose={},effects={}):
	if sheets.size()<3:return
	canvas=host
	state=pose
	t=seconds
	var seeds=pose.get("gene_seeds",{})
	var frame_seed=str(seeds.get("frame",""))
	var dermal_seed=str(seeds.get("dermal",""))
	var gland_seed=str(seeds.get("gland",""))
	var len_sc=1.22 if frame_seed=="seed_ossmodula" else (1.15 if frame_seed=="seed_chitin_limb" else (0.86 if frame_seed=="seed_fetal_coil" else 1.0))
	var bulk_sc=1.18 if frame_seed=="seed_ossmodula" else (0.86 if frame_seed=="seed_chitin_limb" else (1.06 if frame_seed=="seed_fetal_coil" else 1.0))
	root=Transform2D(0,Vector2(-zoom if pose.get("mirror",false) else zoom,zoom),0,feet)
	look=root.affine_inverse()*target
	at()
	canvas.glow(Vector2.ZERO,154*bulk_sc,Color(0,.055,.05,.86),.115)
	var skel=str(pose.get("skeleton","humanoid"))
	if skel=="crawler":
		_draw_crawler(parts,len_sc,bulk_sc,pose,effects)
		for s in 6:joints[s]=root*joints[s]
		canvas.draw_set_transform(Vector2.ZERO)
		canvas=null
		return
	elif skel=="hover":
		_draw_hover(parts,len_sc,bulk_sc,pose,effects)
		for s in 6:joints[s]=root*joints[s]
		canvas.draw_set_transform(Vector2.ZERO)
		canvas=null
		return
	legs(parts[5],len_sc,bulk_sc)
	var walk_bob=absf(sin(float(pose.get("walk_phase",0.0))))*7.0*float(pose.get("walk",0.0))
	var waist=Vector2(-pose.get("hurt",0.)*18,-186*len_sc+sin(t*2.3)*3-walk_bob)
	var neck=waist+Vector2(3,-163*len_sc)
	if str(pose.get("lineage",""))=="sacred":
		RibbonDraw.draw_sacred_halo(canvas,root,neck+Vector2(0,-48),t)
		at()
	if bool(pose.get("grafted",false)) or str(pose.get("lineage",""))=="spine":
		RibbonDraw.draw_grafted_back(canvas,root,waist+Vector2(-26*bulk_sc,-112*len_sc),t)
		at()
	# 背脊表皮基因种子：腐殖脓球囊（沿背脊与肩胛外缘隆起的 4 颗搏动肉球，即使装备蜂巢也清晰外凸！）
	if dermal_seed=="seed_pustule_sac":
		var dorsal_anchors=[
			{"p":waist+Vector2(-123*bulk_sc,-190*len_sc),"r":38.0*bulk_sc},
			{"p":waist+Vector2(-144*bulk_sc,-126*len_sc),"r":44.0*bulk_sc},
			{"p":waist+Vector2(-135*bulk_sc,-64*len_sc),"r":36.0*bulk_sc},
			{"p":waist+Vector2(-72*bulk_sc,-218*len_sc),"r":28.0*bulk_sc},
		]
		var p_cnt=int(pose.get("pustules",4))
		_draw_pustules(dorsal_anchors,p_cnt,bool(pose.get("mild_gore",false)))
	if str(pose.get("body","diver"))!="embryo":
		piece("scarf",neck,.417,.31+.072*sin(t*2))
	var back=waist+Vector2(-87*bulk_sc,-94*len_sc)
	if parts[4]==7:
		var recoil=pose.get("rocket",0.)
		piece(7,back,.365,-.15+recoil*.18)
		if recoil>0:canvas.glow(back-Vector2(31,55),61,Color(1,.68,.13,recoil))
	elif parts[4] in [24,59,23,60] and has_piece(parts[4]):
		var b_sc:=.48 if parts[4] in [24,59] else .22
		piece(parts[4],back+Vector2(18,-18),b_sc*bulk_sc,-.06+.04*sin(t*3.0))
	joints[4]=back
	var shoulder=waist+Vector2(49*bulk_sc,-123*len_sc)
	if pose.get("arm_detached",false):
		joints[0]=shoulder
		socket(shoulder,31)
	else:
		weapon(parts[0],shoulder,effects.get(0,{}))
	chest(parts[2],waist,len_sc,bulk_sc)
	# The collar and notched fastener stay attached across torso swaps (hidden for relic heads with own brass collar).
	var head_kind=str(pose.get("head","helmet"))
	if head_kind not in ["servo","twin"] and str(pose.get("body","diver"))!="embryo":
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),DARK,32)
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),Color("a43323"),25)
	if head_kind in ["servo","twin"]:
		RibbonDraw.draw_forbidden_head(canvas,root,head_kind,neck,t)
		at()
	elif parts[3] in [51,33,52,57] and has_piece(parts[3]):
		var h_sc:=.46 if parts[3]==51 else .22
		piece(parts[3],neck+Vector2(4,-8),h_sc*bulk_sc,.02*sin(t*1.6))
	else:
		piece("helmet",neck,.445,.02*sin(t*1.6))
		if parts[3]==6:
			eye(neck+Vector2(36,-50),14,0.)
			eye(neck+Vector2(-9,-62),7,.23)
			eye(neck+Vector2(-3,-81),5,.15)
	joints[3]=neck+Vector2(38,-52)
	side_arm(parts[1],waist+Vector2(-45*bulk_sc,-121*len_sc),effects.get(1,{}))
	_shoulder_plates(waist,bulk_sc,len_sc,-1)
	# Phase C2 & C3 新增：熔岩裂皮、泄压骨刺、圣瓷表皮、炉腺、肩嘴、多瞳视神经结、血蛭巢腺活体演出
	if dermal_seed=="seed_magma_hide":
		var glow_a=0.45+0.35*clampf(float(pose.get("pressure",40.0))/100.0,0.0,1.0)+0.15*sin(t*5.2)
		for k in 3:
			var p1=waist+Vector2((-26+k*22)*bulk_sc,(-128+k*24)*len_sc)
			var p2=p1+Vector2(18*bulk_sc,34*len_sc)
			canvas.ln(p1,p2,DARK,6.0)
			canvas.ln(p1,p2,Color(1.0,0.34,0.06,glow_a),3.0)
			canvas.glow(p1.lerp(p2,0.5),28*bulk_sc,Color(1.0,0.42,0.08,glow_a*0.55))
	elif dermal_seed=="seed_vent_spines":
		for k in 4:
			var sp_base=waist+Vector2((-92-k*6)*bulk_sc,(-175+k*36)*len_sc)
			var sp_tip=sp_base+Vector2(-42*bulk_sc,-24*len_sc)
			canvas.ln(sp_base,sp_tip,DARK,10.0)
			canvas.ln(sp_base,sp_tip,Color("d9caa6"),5.0)
			canvas.disk(sp_base,6.5,BRASS)
			canvas.glow(sp_tip,18,Color(1.0,0.62,0.22,0.35+0.2*sin(t*5.0+k)))
	elif dermal_seed=="seed_sacred_porcelain":
		for k in 3:
			var pc=waist+Vector2((-28+k*26)*bulk_sc,(-118+k*22)*len_sc)
			canvas.ln(pc,pc+Vector2(16*bulk_sc,28*len_sc),Color("f4f1e6"),7.0)
			canvas.ln(pc,pc+Vector2(16*bulk_sc,28*len_sc),Color("e5c16c"),2.2)
			canvas.glow(pc+Vector2(8,14),22,Color("f3d98b55"))
	if gland_seed=="seed_furnace_gland":
		var gp=waist+Vector2(34*bulk_sc,-58*len_sc)
		var g_pulse=1.0+0.12*sin(t*6.5)
		canvas.glow(gp,42*g_pulse,Color(1.0,0.44,0.10,0.45))
		canvas.disk(gp,17*g_pulse,DARK)
		canvas.disk(gp,13*g_pulse,Color("c83e1d"))
		canvas.disk(gp+Vector2(2,-2),7*g_pulse,Color("ffd86b"))
		canvas.ring(gp,15*g_pulse,BRASS,2.2)
	elif gland_seed=="seed_shoulder_maw":
		var mp=neck+Vector2(38*bulk_sc,22*len_sc)
		var bite=absf(sin(t*4.4))*8.0
		canvas.disk(mp,18,DARK)
		canvas.disk(mp,14,Color("8d2630"))
		canvas.disk(mp,8+bite*0.35,Color("26090d"))
		for ti in 4:
			var tx=mp.x-9+ti*6
			canvas.disk(Vector2(tx,mp.y-5-bite*0.25),2.4,Color("f3e5c8"))
			canvas.disk(Vector2(tx,mp.y+5+bite*0.25),2.4,Color("f3e5c8"))
	elif gland_seed=="seed_ocular_node":
		for ei in 3:
			var ep=neck+Vector2((-44+ei*42)*bulk_sc,(14+abs(ei-1)*10)*len_sc)
			canvas.glow(ep,22,Color("6cf2d666"))
			eye(ep,9.0,ei*0.3)
	elif gland_seed=="seed_leech_nest":
		for li in 3:
			var lp=waist+Vector2((-18+li*22)*bulk_sc,(-88+li*18)*len_sc)
			var wrig=sin(t*5.5+li*1.8)*8.0
			canvas.ln(lp,lp+Vector2(24*bulk_sc,wrig),DARK,6.5)
			canvas.ln(lp,lp+Vector2(24*bulk_sc,wrig),Color("d4b6a4"),3.5)
	canvas.rivet(neck+Vector2(-31,16),9)
	for s in 6:joints[s]=root*joints[s]
	canvas.draw_set_transform(Vector2.ZERO)
	canvas=null

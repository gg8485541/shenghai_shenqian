extends RefCounted
const PartVfx = preload("res://part_vfx.gd")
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
	"crawler_leg_front":["crawler2",Rect2(0,0,600,538),Vector2(76,70)],
	"crawler_leg_rear":["crawler2",Rect2(616,0,600,567),Vector2(682,55)],
	"crawler_waist":["crawler2",Rect2(1232,0,560,371),Vector2(1512,130)],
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
	37:["batch1b_bp",Rect2(1018,846,488,781),Vector2(1250,1590)],
	10:["batch2_a",Rect2(51,89,730,695),Vector2(180,210)],
	38:["batch2_a",Rect2(882,64,722,679),Vector2(1010,200)],
	18:["batch2_a",Rect2(1720,87,702,691),Vector2(1880,260)],
	20:["batch2_a",Rect2(58,937,733,646),Vector2(180,1080)],
	29:["batch2_a",Rect2(885,892,725,729),Vector2(1248,1256)],
	53:["batch2_a",Rect2(1729,905,659,692),Vector2(2040,1450)],
	54:["batch2_b",Rect2(155,63,536,714),Vector2(420,660)],
	61:["batch2_b",Rect2(946,53,593,737),Vector2(1242,420)],
	63:["batch2_b",Rect2(1702,59,756,734),Vector2(2080,420)],
	36:["batch2_b",Rect2(245,878,373,758),Vector2(430,1590)],
	66:["batch2_b",Rect2(1075,877,333,750),Vector2(1240,1580)],
	43:["batch2_bp",Rect2(82,233,869,566),Vector2(210,390)],
	44:["batch2_bp",Rect2(1078,300,895,449),Vector2(1210,480)],
	50:["batch2_bp",Rect2(180,1135,651,816),Vector2(505,1540)],
	71:["batch2_bp",Rect2(1292,1095,467,904),Vector2(1525,1940)],
	13:["batch3_a",Rect2(46,158,740,551),Vector2(175,390)],
	15:["batch3_a",Rect2(870,206,763,455),Vector2(990,415)],
	19:["batch3_a",Rect2(1708,206,741,513),Vector2(1830,410)],
	41:["batch3_a",Rect2(48,977,752,603),Vector2(170,1270)],
	30:["batch3_a",Rect2(900,901,696,709),Vector2(1248,1255)],
	48:["batch3_a",Rect2(1735,917,691,650),Vector2(2080,1240)],
	34:["batch3_b",Rect2(183,71,478,709),Vector2(422,660)],
	55:["batch3_b",Rect2(915,55,674,733),Vector2(1252,660)],
	25:["batch3_b",Rect2(1748,67,634,713),Vector2(2065,420)],
	62:["batch3_b",Rect2(113,873,606,749),Vector2(416,1245)],
	67:["batch3_b",Rect2(995,877,496,750),Vector2(1240,1590)],
	68:["batch3_b",Rect2(1849,871,477,758),Vector2(2085,1595)],
	26:["batch3_bp",Rect2(125,156,780,1285),Vector2(515,795)],
	58:["batch3_bp",Rect2(905,108,874,1308),Vector2(1340,1220)],
	"hover_chassis":["batch3_bp",Rect2(1949,114,568,1354),Vector2(2233,790)],
	12:["batch4_a",Rect2(61,178,714,487),Vector2(180,415)],
	17:["batch4_a",Rect2(873,60,751,721),Vector2(990,410)],
	21:["batch4_a",Rect2(1719,130,697,607),Vector2(2065,430)],
	42:["batch4_a",Rect2(71,1004,731,511),Vector2(180,1250)],
	31:["batch4_a",Rect2(888,878,742,741),Vector2(1260,1248)],
	32:["batch4_a",Rect2(1708,954,744,628),Vector2(2080,1268)],
	35:["batch4_b",Rect2(85,32,640,763),Vector2(405,690)],
	56:["batch4_b",Rect2(993,74,515,722),Vector2(1250,680)],
	27:["batch4_b",Rect2(1747,47,667,745),Vector2(2080,420)],
	28:["batch4_b",Rect2(109,899,617,694),Vector2(417,1245)],
	69:["batch4_b",Rect2(990,877,489,755),Vector2(1235,1590)],
	49:["batch4_c",Rect2(101,121,1158,1286),Vector2(680,764)],
	70:["batch4_c",Rect2(1756,78,563,1403),Vector2(2035,1430)]
}
const DARK=Color("29151a")
const BRASS=Color("cc883f")
const LIGHT=Color("ffe0a1")
const OrganDraw=preload("res://organ_draw.gd")
const RibbonDraw=preload("res://ribbon_draw.gd")
const AberrationDraw=preload("res://aberration_draw.gd")
const UiChrome=preload("res://ui_chrome.gd")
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
		"crawler2":"rig/crawler_parts",
		"batch1b_a":"rig/batch1b_organs_a",
		"batch1b_b":"rig/batch1b_organs_b",
		"batch1b_bp":"rig/batch1b_blueprints",
		"batch2_a":"rig/batch2_organs_a",
		"batch2_b":"rig/batch2_organs_b",
		"batch2_bp":"rig/batch2_blueprints",
		"batch3_a":"rig/batch3_organs_a",
		"batch3_b":"rig/batch3_organs_b",
		"batch3_bp":"rig/batch3_blueprints_hover",
		"batch4_a":"rig/batch4_organs_a",
		"batch4_b":"rig/batch4_organs_b",
		"batch4_c":"rig/batch4_organs_c",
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
	if not PIECES.has(id):return
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	var dim=r.size*size/maxf(r.size.x,r.size.y)
	host.draw_texture_rect_region(tex,Rect2(p-dim*.5,dim),r)

func projectile(host,id,p,size,angle):
	if not PIECES.has(id):return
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
	if not PIECES.has(id):return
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

func _shoulder_plates(waist,bulk_sc,len_sc,side,is_hover:bool=false):
	var seeds=state.get("gene_seeds",{})
	var sh_y:=-134.0 if is_hover else -123.0
	var joint=waist+Vector2(side*55*bulk_sc,sh_y*len_sc)
	if seeds.get("frame")=="seed_ossmodula":
		_graft("seed_ossmodula",joint+Vector2(side*11,-10),87*bulk_sc,side*.32,side>0)
	if seeds.get("dermal")=="seed_black_carapace":
		_graft("seed_black_carapace",joint+Vector2(side*6,3),86*bulk_sc,side*.12,side<0)

func legs(id, len_sc=1.0, bulk_sc=1.0, is_hover:bool=false, hip_shift:Vector2=Vector2.ZERO, fx5:Dictionary={}):
	var frame_seed=str(state.get("gene_seeds",{}).get("frame",""))
	var has_custom_leg=(id in [8,9,64,65,37,36,66,71,67,68,69,70] and has_piece(id))
	if not has_custom_leg and AberrationDraw.has_assets():
		if frame_seed=="seed_fetal_coil":
			joints[5]=AberrationDraw.draw_fetal_legs(canvas,root,len_sc,bulk_sc,t,state)
			at()
			return
		elif frame_seed=="seed_chitin_limb":
			joints[5]=AberrationDraw.draw_chitin_legs(canvas,root,len_sc,bulk_sc,t,state)
			at()
			return
	var limb=id if has_custom_leg else "boot"
	var data=PIECES[limb]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var src:Rect2=data[1]
	# 素材脚底到髋关节的实际向量，倾角随步幅变化，髋部始终接在腰带下。
	var axis=Vector2(-33,-476) if id==9 else (Vector2(9,-485) if id==8 else (Vector2(0,-src.size.y*0.88) if id in [64,65,37,36,66,71,67,68,69,70] else Vector2(18,-445)))
	var width_scale=(.376 if id==9 else (.39 if id==8 else (155.0/maxf(1.0,src.size.x) if id in [64,65,37,36,66,71,67,68,69,70] else .432)))*sqrt(bulk_sc)
	var walk=float(state.get("walk",0.0))
	var wp=float(state.get("walk_phase",0.0))
	var hover_move:=clampf(maxf(walk,maxf(float(state.get("stride",0.0)),float(state.get("thrust",0.0))*0.7)),0.0,1.0)
	var trail_x:=hover_move*34.0
	for side in [1,-1]:
		var pivot:Vector2
		var hip:Vector2
		if is_hover:
			hip=Vector2((side*24.0+4.0)*bulk_sc,-184.0*len_sc)+hip_shift
			if side==1:
				pivot=Vector2(26.0*bulk_sc-trail_x+sin(t*2.4+0.6)*6.0,-24.0*len_sc+sin(t*2.4+1.0)*5.0+(6.0 if id==8 else 0.0))+hip_shift*0.6
			else:
				pivot=Vector2(-30.0*bulk_sc-trail_x*1.25+sin(t*2.4-0.6)*7.0,6.0*len_sc+cos(t*2.4)*5.0+(6.0 if id==8 else 0.0))+hip_shift*0.6
		else:
			var stride_x=sin(wp)*42.0*walk*side
			var lift_y=maxf(0.0,cos(wp)*side)*18.0*walk
			var foot=Vector2(side*38*bulk_sc+stride_x,(-6 if side==1 else 0)+(10 if id==8 else 0)-lift_y)
			var spread=state.get("stride",0.)*23+state.get("thrust",0.)*30
			pivot=foot+Vector2(side*spread,0)
			hip=Vector2((side*26+4)*bulk_sc,-190*len_sc-absf(sin(wp))*7*walk)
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
	if id>=0:
		PartVfx.draw_player_organ_ambient(canvas,root,5,id,Vector2(36.0*bulk_sc,-64.0*len_sc)+hip_shift*0.6,-PI*0.75,t,0.92,bool(state.get("mild_gore",false)))
		at()
	joints[5]=Vector2(24.0*bulk_sc,-68.0*len_sc)+hip_shift*0.7 if is_hover else Vector2(38*bulk_sc,-57*len_sc)
	if id==9:
		var app5=fx5.get("appearance",{})
		if app5 is Dictionary and not app5.is_empty():
			var l_xf=root*Transform2D(0.0,Vector2.ONE*(0.72*bulk_sc),0.0,joints[5])
			OrganDraw.draw_leg_hybrid(canvas,app5,t,clampf(float(state.get("stride",0.0)),0.0,1.0),l_xf)
			at()

func _attack_curve(age: float, dur := 0.46) -> Vector3:
	# 三段式攻击动力学曲线：x=蓄力反拉(anticipation), y=爆发过冲(strike), z=惯性回弹(recoil)
	if age < 0.0 or age >= dur:
		return Vector3.ZERO
	var u := clampf(age / dur, 0.0, 1.0)
	var ant := sin(clampf(u / 0.18, 0.0, 1.0) * PI) if u < 0.18 else 0.0
	var stk := sin(clampf((u - 0.12) / 0.36, 0.0, 1.0) * PI) if (u >= 0.12 and u < 0.48) else 0.0
	var rec := sin(clampf((u - 0.44) / 0.56, 0.0, 1.0) * PI) * 0.45 if u >= 0.44 else 0.0
	return Vector3(ant, stk, rec)

func _live_boost() -> float:
	var p_n: float = clampf(float(state.get("pressure", 0.0)) / 100.0, 0.0, 1.0)
	return 1.0 + p_n * 0.55 + (0.28 if bool(state.get("combat", false)) else 0.0)

func chest(id,waist,len_sc=1.0,bulk_sc=1.0,is_hover:bool=false):
	var c2 := _attack_curve(float(state.get("slot2_age", -1.0)), 0.42)
	var swell := 1.0 + c2.y * 0.12 - c2.x * 0.05
	var mid=waist+Vector2((14.0 if is_hover else 22.0)*bulk_sc + c2.y * 8.0,(-98.0 if is_hover else -84.0)*len_sc)
	var frame_seed=str(state.get("gene_seeds",{}).get("frame",""))
	if is_hover and has_piece("hover_chassis"):
		piece("hover_chassis",waist+Vector2(2.0*bulk_sc,-94.0*len_sc),0.205*maxf(bulk_sc,lerpf(1.0,len_sc,.55)))
	elif str(state.get("body","diver"))=="embryo":
		RibbonDraw.draw_forbidden(canvas,root,"pale_torso",waist+Vector2(6,-84*len_sc),0.0,Vector2(.76*bulk_sc,.76*len_sc),Vector2(.5,.52))
		at()
		canvas.ln(waist+Vector2(-46*bulk_sc,12),waist+Vector2(48*bulk_sc,12),DARK,24)
		canvas.ln(waist+Vector2(-44*bulk_sc,12),waist+Vector2(46*bulk_sc,12),BRASS,14)
		canvas.ln(waist+Vector2(-42*bulk_sc,10),waist+Vector2(44*bulk_sc,10),LIGHT,3)
		for rx in [-32,0,32]:canvas.disk(waist+Vector2(rx*bulk_sc,12),4.5,DARK)
	elif frame_seed=="seed_fetal_coil" and AberrationDraw.has_assets():
		AberrationDraw.draw_fetal_torso(canvas,root,waist,len_sc,bulk_sc,t)
		at()
	elif frame_seed=="seed_chitin_limb" and AberrationDraw.has_assets():
		AberrationDraw.draw_chitin_torso(canvas,root,waist,len_sc,bulk_sc,t)
		at()
	else:
		piece("suit",waist,.427*maxf(bulk_sc,lerpf(1.0,len_sc,.55)))
	_shoulder_plates(waist,bulk_sc,len_sc,1,is_hover)
	var organ_sc:=0.88 if is_hover else 1.0
	if id==4:
		piece(4,mid,.271*bulk_sc*organ_sc)
		var heat=state.get("heat",0.)
		canvas.glow(mid+Vector2(0,13),52*organ_sc,Color(1,.56,.06,.36+.14*sin(t*6)+.45*heat))
		for j in [-1,1]:
			var pin=mid+Vector2(j*22*organ_sc,5+sin(t*5+j)*7)
			canvas.ln(pin,pin+Vector2(0,11),LIGHT,4)
		PartVfx.draw_steam_vent(canvas,root,mid+Vector2(-34*organ_sc,-36*organ_sc),-PI*0.62,float(t),0.12,(1.05+float(heat)*0.55)*_live_boost(),organ_sc*0.92)
		PartVfx.draw_steam_vent(canvas,root,mid+Vector2(34*organ_sc,-36*organ_sc),-PI*0.38,float(t),0.62,(1.05+float(heat)*0.55)*_live_boost(),organ_sc*0.92)
		PartVfx.draw_embers(canvas,root,mid+Vector2(0,12*organ_sc),float(t),0.28,(0.9+float(heat)*0.6)*_live_boost(),organ_sc*0.85)
		at()
	elif id==5:
		for j in 3:
			var base=mid+Vector2((26-j*16)*organ_sc,18)
			tendril(base,base+Vector2(43+sin(t+j)*25,50+j*9),j,7.)
		piece(5,mid,.31*bulk_sc*organ_sc)
		for j in 6:
			var p=mid+Vector2((1 if j%2 else -1)*(24-3*(j/2))*organ_sc,((j/2)*21-15)*organ_sc)
			var amount=.38+.26*sin(4*t+j)
			canvas.glow(p,22,Color(1,.18,.27,amount))
			if j<state.get("eggs",0):eye(p,6,j*.23)
		PartVfx.draw_player_organ_ambient(canvas,root,2,id,mid+Vector2(0,-14*organ_sc),-PI*0.5,t,0.95+c2.y*0.5,bool(state.get("mild_gore",false)))
		at()
	elif id in [46,45,47,29,50,30,48,31,32,49] and has_piece(id):
		var t_sc:=.36 if id==46 else (.12 if id==49 else .20)
		piece(id,mid,t_sc*bulk_sc*swell*organ_sc)
		if c2.y>0.1:canvas.glow(mid,64*bulk_sc,Color(1,.58,.24,c2.y*.45))
		PartVfx.draw_player_organ_ambient(canvas,root,2,id,mid+Vector2(0,-10*organ_sc),-PI*0.5,t,1.0+c2.y*0.5,bool(state.get("mild_gore",false)))
		at()
	joints[2]=mid

func side_arm(id,shoulder,fx):
	var guard=state.get("block",0.)
	var c1 := _attack_curve(float(state.get("slot1_age", -1.0)), 0.44)
	var angle=.24+.035*sin(t*2.3)-guard*1.56 + c1.x*0.35 - c1.y*0.88 + c1.z*0.18
	piece("sleeve",shoulder,.38,angle)
	var wrist=shoulder+Vector2(-2,132).rotated(angle) + Vector2(c1.y*22.0, -c1.y*10.0)
	if id==2:
		var center=wrist.lerp(Vector2(168,-240),guard)
		if guard>.01:canvas.piston(wrist,center,21)
		var saw_rev := PartVfx.rev_pulse(t, 3.1, 0.42)
		var spin_ang: float = t * .095 + state.get("counter", 0.) * 2.2 + float(saw_rev.rev) * 1.15
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var s_xf=root*Transform2D(spin_ang,Vector2.ONE*(1.25+guard*.35),0,center)
			OrganDraw.draw_shield_hybrid(canvas,app,t,guard,s_xf)
			at()
		else:
			piece(2,center+saw_rev.jitter*2.2,.33+guard*.13,spin_ang)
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
		if float(saw_rev.rev) > 0.08 or guard > 0.15:
			var spark_a: float = float(t) * 8.0
			PartVfx.draw_clank_spark(canvas,root,center+Vector2.from_angle(spark_a)*(66.0+guard*20.0),maxf(float(saw_rev.rev)*0.88,guard*0.65),spark_a+PI*0.5,0.74)
			at()
		wrist=center
	elif id==3:
		var grab=state.get("grab",0.)
		var style=str(fx.get("lineage",state.get("lineage","flesh")))
		for j in 4:
			var tip=wrist+Vector2(-54+j*29+26*sin(t*1.9+j),88+18*cos(t*2+j))
			tendril(wrist,tip.lerp(look+Vector2(j*12,0),grab),j,16.,style)
		RibbonDraw.draw_wrist_organ(canvas,root,wrist,style,t,float(state.get("pressure",0.)))
		var app3=fx.get("appearance",{})
		if app3 is Dictionary and not app3.is_empty():
			var t_xf=root*Transform2D(angle-.18,Vector2.ONE*0.78,0.0,wrist)
			OrganDraw.draw_tentacle_hybrid(canvas,app3,t,clampf(grab,0.0,1.0),t_xf)
			at()
		var t_col := Color("76f5a4") if style in ["fungi","insect"] else Color("ff6c82")
		PartVfx.draw_spores(canvas,root,wrist+Vector2(6.0,42.0),float(t),0.31,t_col,0.85*_live_boost(),0.86,bool(state.get("mild_gore",false)))
		at()
	elif id==22:
		if not PartVfx.draw_animated_pincer(canvas,root,wrist,.26*(1.0+c1.y*0.18),angle-.35-c1.y*0.42,float(t),0.55,c1.y):
			if has_piece(22):piece(22,wrist,.22*(1.0+c1.y*0.18),angle-.35-c1.y*0.42)
		at()
	elif id==18:
		if not PartVfx.draw_animated_maw(canvas,root,wrist,.24*(1.0+c1.y*0.18),angle-.32-c1.y*0.42,float(t),0.48,c1.y,bool(state.get("mild_gore",false))):
			if has_piece(18):piece(18,wrist,.22*(1.0+c1.y*0.18),angle-.35-c1.y*0.42)
		at()
	elif id==43:
		if not PartVfx.draw_animated_pliers(canvas,root,wrist,.23*(1.0+c1.y*0.18),angle-.32-c1.y*0.42,float(t),0.36,c1.y,_live_boost()):
			if has_piece(43):piece(43,wrist,.22*(1.0+c1.y*0.18),angle-.35-c1.y*0.42)
		at()
	elif id in [40,20,44,19,41,21,42] and has_piece(id):
		piece(id,wrist,.22*(1.0+c1.y*0.18),angle-.35-c1.y*0.42)
		if id==44:
			PartVfx.draw_muzzle_smoke(canvas,root,wrist+Vector2.from_angle(angle-.35)*96.0,angle-.35,float(t),0.62,c1.y,0.92*_live_boost())
		else:
			PartVfx.draw_player_organ_ambient(canvas,root,1,id,wrist+Vector2.from_angle(angle-.35)*36.0,angle-.35,float(t),(1.0+c1.y*0.6)*_live_boost(),bool(state.get("mild_gore",false)))
		at()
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
	var c0 := _attack_curve(float(state.get("slot0_age", -1.0)), 0.48)
	var speed=4.5 if fx.get("instinct","")=="irritable" else 2.1
	# 6 类主臂通用三段攻击动作：蓄力反拉(c0.x) → 爆发过冲(c0.y) → 惯性回弹(c0.z)
	var is_thrust: bool = id in [0, 11, 15]
	var is_slash: bool = id in [1, 10, 17, 39]
	var is_whip: bool = id == 14
	var is_cannon: bool = id in [12, 13, 16]
	var is_stitch: bool = id == 38
	var arm_delta: float = -0.62 * maxf(reach, slash)
	if is_slash:
		arm_delta = minf(arm_delta, -0.78 * c0.y) + 0.42 * c0.x + 0.14 * c0.z
	elif is_thrust:
		arm_delta = minf(arm_delta, -0.54 * c0.y) + 0.34 * c0.x
	elif is_whip:
		arm_delta = 0.55 * c0.x - 0.95 * c0.y + 0.25 * c0.z
	elif is_cannon:
		arm_delta = -0.35 * c0.y + 0.18 * c0.z
	elif is_stitch:
		arm_delta = sin(t * 24.0) * 0.28 * c0.y
	else:
		arm_delta += 0.28 * c0.x - 0.65 * c0.y
	var arm_angle=(-.77 if state.get("combat",false) else -.28) + arm_delta + sin(t*speed)*.035
	var sh_shift := Vector2(-14.0 * c0.x + 22.0 * c0.y - 6.0 * c0.z, -6.0 * c0.y) if state.get("combat", false) else Vector2.ZERO
	if is_cannon:
		sh_shift = Vector2(-18.0 * c0.y + 6.0 * c0.z, -8.0 * c0.y)
	piece("sleeve",shoulder + sh_shift,.36,arm_angle,Color("e7d4bd"))
	var hand=shoulder + sh_shift + Vector2(-5,116).rotated(arm_angle)
	var angle=lerpf(1.13 if not state.get("combat",false) else .28,-.065,maxf(reach, c0.y if is_thrust else 0.0))+.027*sin(t*speed)
	if id==0:
		var eff_reach := maxf(reach, c0.y * 0.72)
		var lb: float = _live_boost()
		var rev_info := PartVfx.rev_pulse(float(t), clampf(2.8 / sqrt(lb), 1.6, 2.9), 0.3)
		var eff_rev := clampf(maxf(0.20 * lb, maxf(float(rev_info.rev), maxf(eff_reach, c0.y))), 0.0, 1.0)
		var base=hand+Vector2.from_angle(angle)*(eff_reach*state.get("extension",0.) - 26.0*c0.x)
		if eff_reach>.001:_drill_shaft(hand,base,36+eff_reach*14)
		var size=(.32 if state.get("combat",false) else .296)+eff_reach*.62
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var tip_anchor=base+Vector2.from_angle(angle)*size*225.
			var d_xf=root*Transform2D(angle,Vector2.ONE*(size*3.1),0,tip_anchor)
			OrganDraw.draw_drill_hybrid(canvas,app,t,clampf(.22+eff_reach*.75,0.,1.),true,d_xf)
			at()
		else:
			var rev_off: Vector2 = rev_info.jitter * (3.5 * eff_rev) + Vector2.from_angle(angle) * (float(rev_info.surge) * 7.5 * eff_rev)
			piece(0,base + rev_off,size,angle-PI)
			PartVfx.draw_drill_rev(canvas,root,base + rev_off,angle,size*680.0,eff_rev,float(t),0.3,size*2.4,fx.get("branch","")=="pierce_burn_3")
			at()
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
		var eff_slash := maxf(slash, c0.y)
		piece(1,hand,blade_size+.18*eff_slash,rest + 0.52*c0.x - eff_slash*1.42 + 0.16*c0.z + .04*sin(t*2))
		PartVfx.draw_player_organ_ambient(canvas,root,0,1,hand+Vector2.from_angle(angle)*56.0,angle,t,0.95+eff_slash*0.5,bool(state.get("mild_gore",false)))
		at()
	elif id==11 and has_piece(11):
		var ram_base=hand+Vector2.from_angle(angle)*(maxf(reach, c0.y)*96.0 - 22.0*c0.x)
		piece(11,ram_base,.46+maxf(reach,c0.y)*.20,angle-.26-c0.y*0.18)
		PartVfx.draw_player_organ_ambient(canvas,root,0,11,ram_base+Vector2.from_angle(angle)*52.0,angle,t,1.0+c0.y*0.6,bool(state.get("mild_gore",false)))
		at()
	elif id==39 and has_piece(39):
		var lb39: float = _live_boost()
		var saw_ang: float = angle - .22 + 0.42 * c0.x - c0.y * 1.15 + .06 * sin(float(t) * 4.0)
		piece(39,hand,.40+c0.y*.10,saw_ang)
		PartVfx.draw_animated_gear_saw(canvas,root,hand,.42+c0.y*.12,saw_ang,float(t),0.45,c0.y,lb39)
		at()
	elif id in [14,16,10,38,13,15,12,17] and has_piece(id):
		var extra_off := Vector2.ZERO
		var extra_rot := 0.0
		var extra_sc := 1.0
		var cs_rev := 0.0
		var lbw: float = _live_boost()
		if id == 10:
			var cr := PartVfx.rev_pulse(float(t), clampf(2.7 / sqrt(lbw), 1.5, 2.8), 0.18)
			cs_rev = clampf(maxf(0.26 * lbw, maxf(float(cr.rev), c0.y)), 0.0, 1.0)
			extra_off += cr.jitter * (3.2 * cs_rev)
		if is_slash:
			extra_rot = 0.48 * c0.x - 1.12 * c0.y + 0.15 * c0.z + (sin(t * 48.0) * 0.08 * maxf(c0.y, cs_rev * 0.6) if id == 10 else 0.0)
			extra_sc = 1.0 + 0.24 * c0.y
		elif is_thrust:
			extra_off += Vector2.from_angle(angle) * (68.0 * c0.y - 18.0 * c0.x)
			extra_sc = 1.0 + 0.20 * c0.y
		elif is_whip:
			extra_off += Vector2.from_angle(angle) * (54.0 * c0.y - 24.0 * c0.x)
			extra_rot = 0.65 * c0.x - 0.85 * c0.y
			extra_sc = 1.0 + 0.28 * c0.y
		elif is_cannon:
			extra_off += -Vector2.from_angle(angle) * (24.0 * c0.y)
			extra_rot = -0.32 * c0.y + 0.10 * c0.z
			extra_sc = 1.0 + 0.16 * c0.y
			if c0.y > 0.15:
				canvas.glow(hand + Vector2.from_angle(angle) * 65.0, 58.0 * c0.y, Color(0.55, 0.92, 1.0, c0.y * 0.72) if id == 13 else Color(1.0, 0.74, 0.34, c0.y * 0.72))
		elif is_stitch:
			extra_off += Vector2(sin(t * 28.0) * 14.0 * c0.y, -10.0 * c0.y)
			if c0.y > 0.1:
				canvas.glow(hand, 48.0 * c0.y, Color(0.55, 0.95, 0.78, c0.y * 0.55))
		piece(id, hand + extra_off, (.24 + reach * .08) * extra_sc, angle - .28 + extra_rot)
		if id == 10:
			var cs_ang: float = angle - 0.28 + extra_rot + 0.42
			PartVfx.draw_chainsaw_blur(canvas,root,hand+extra_off+Vector2.from_angle(cs_ang)*12.0,cs_ang,156.0,cs_rev,float(t),0.18,0.92*lbw)
		elif id in [12, 16]:
			PartVfx.draw_muzzle_smoke(canvas,root,hand+extra_off+Vector2.from_angle(angle-.28+extra_rot)*92.0,angle-.28+extra_rot,float(t),0.44,c0.y,0.96*lbw)
			PartVfx.draw_player_organ_ambient(canvas,root,0,id,hand+extra_off+Vector2.from_angle(angle)*58.0,angle,float(t),(0.85+c0.y*0.6)*lbw,bool(state.get("mild_gore",false)))
		else:
			PartVfx.draw_player_organ_ambient(canvas,root,0,id,hand+extra_off+Vector2.from_angle(angle)*58.0,angle,float(t),(1.0+c0.y*0.6)*lbw,bool(state.get("mild_gore",false)))
		at()
	else:
		var claw_pos: Vector2 = hand + Vector2(22.0 * c0.y - 10.0 * c0.x, -4.0 * c0.y)
		var claw_ang: float = angle + 0.36 * c0.x - 0.88 * c0.y
		if not PartVfx.draw_animated_claw(canvas, root, claw_pos, .25 + 0.08 * c0.y, claw_ang, t, 0.15, c0.x, c0.y):
			piece("claw", claw_pos, .24 + 0.08 * c0.y, claw_ang)
		at()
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

# 虫兽体型：直立上身 + 多足虫腹下身（半人马/蛛人式）。
# 腰部以上完全复用人形挂点与原画角度，72 器官零旋转；下身为手绘虫腹 + 腰环 + 4 对异形步足。
const LEG_AXIS={
	"crawler_leg":Vector2(447,330),
	"crawler_leg_front":Vector2(511,468),
	"crawler_leg_rear":Vector2(521,511),
}
const ORGAN_LEGS=[8,9,64,65,37,36,66,71,67,68,69,70]

func _leg_stretch(key:String,hip:Vector2,foot:Vector2,thick:float,mirror:bool,tint:Color):
	if not has_piece(key):return
	var data=PIECES[key]
	var tex:=_sheet_of(data[0])
	var src:Rect2=data[1]
	var axis:Vector2=LEG_AXIS[key]
	if mirror:axis.x=-axis.x
	var want:=foot-hip
	var s:=clampf(want.length()/axis.length(),0.16,0.6)
	at(hip,axis.angle_to(want),Vector2(-s if mirror else s,s)*Vector2(1.0,thick))
	canvas.draw_texture_rect_region(tex,Rect2(src.position-data[2],src.size),src,tint)
	at()

func _draw_drider_lower(parts,len_sc,bulk_sc,pose)->Vector2:
	var walk:=float(pose.get("walk",0.0))
	var wp:=float(pose.get("walk_phase",0.0))
	var hurt:=float(pose.get("hurt",0.0))
	# 多足步态：身体起伏频率为步频两倍，幅度比双足小，显得沉稳贴地
	var bob:=sin(t*2.4)*2.5-absf(sin(wp*2.0))*5.0*walk
	var waist:=Vector2(-hurt*16.0+14.0*bulk_sc,-178.0*len_sc+bob)
	var ab_sc:float=0.50*bulk_sc
	var breathe:=1.0+0.018*sin(t*2.2)
	var ab_rot:float=-0.12+0.025*sin(t*2.2)-0.05*walk*sin(wp*2.0)
	# 虫腹前端铜环（素材坐标约 +262px）对准腰环
	var ab_pos:Vector2=waist+Vector2(-250.0*ab_sc,24.0*len_sc)
	var mild:=bool(pose.get("mild_gore",false))
	var press:=float(pose.get("pressure",0.0))
	var hips_x:Array[float]=[-6.0,-62.0,-118.0,-170.0]
	var feet_dx:Array[float]=[96.0,34.0,-30.0,-92.0]
	var keys:Array[String]=["crawler_leg_front","crawler_leg","crawler_leg_rear","crawler_leg_rear"]
	var thick:Array[float]=[1.32,1.3,1.22,1.12]
	for pass_i in 2:
		var far:=pass_i==0
		if not far:
			if has_piece("crawler_torso"):
				var xf_sc:=Vector2(ab_sc,ab_sc*breathe)
				at(ab_pos,ab_rot,xf_sc)
				var d=PIECES["crawler_torso"]
				canvas.draw_texture_rect_region(_sheet_of(d[0]),Rect2(d[1].position-d[2],d[1].size),d[1])
				at()
		for k in 4:
			# 交替三角步态：近侧 0/2 与远侧 1/3 同相
			var ph:float=wp+(PI if (k%2==1)!=far else 0.0)+k*0.35
			var stride:float=sin(ph)*26.0*walk
			var lift:float=maxf(0.0,cos(ph))*18.0*walk
			var idle:float=sin(t*1.7+k*1.3)*2.5*(1.0-walk)
			var hip:Vector2=waist+Vector2(hips_x[k]*bulk_sc+(12.0 if far else 0.0),(26.0+k*5.0)*len_sc-(10.0 if far else 0.0))
			var foot:Vector2=Vector2(waist.x+(hips_x[k]+feet_dx[k])*bulk_sc+stride+(18.0 if far else 0.0)+idle,(-12.0 if far else 0.0)-lift)
			var tint:Color=Color("8a7a72") if far else Color(1.16,1.1,1.04)
			_leg_stretch(keys[k],hip,foot,thick[k]*sqrt(bulk_sc),k>0,tint)
	# 下肢器官不再硬当腿：作为嵌在虫腹侧甲上的改造模块显示（保留识别度）
	var leg_id=parts[5]
	if leg_id in ORGAN_LEGS and has_piece(leg_id):
		var src:Rect2=PIECES[leg_id][1]
		var m_sc:float=96.0/maxf(src.size.x,src.size.y)*bulk_sc
		var mp:=ab_pos+Vector2(-30.0*bulk_sc,4.0*len_sc)
		canvas.glow(mp,30.0*bulk_sc,Color(1.0,0.7,0.35,0.35))
		at(mp,-0.55,Vector2.ONE*m_sc)
		canvas.draw_texture_rect_region(_sheet_of(PIECES[leg_id][0]),Rect2(-src.size*0.5,src.size),src)
		at()
		PartVfx.draw_player_organ_ambient(canvas,root,5,leg_id,mp+Vector2(0,-14.0*len_sc),-PI*0.65,float(t),0.95*_live_boost(),mild)
		at()
	# 腰环：手绘铜环 + 甲裙，开口朝后接虫腹（水平镜像）
	if has_piece("crawler_waist"):
		var wd=PIECES["crawler_waist"]
		at(waist+Vector2(-4.0*bulk_sc,14.0*len_sc),0.02*sin(t*2.2),Vector2(-0.25,0.25)*bulk_sc)
		canvas.draw_texture_rect_region(_sheet_of(wd[0]),Rect2(wd[1].position-wd[2],wd[1].size),wd[1])
		at()
	elif AberrationDraw.has_assets():
		AberrationDraw.draw_seam_bridge(canvas,root,waist+Vector2(-6*bulk_sc,4),"chitin",0.30*bulk_sc,0.0,t,mild,press)
		at()
	joints[5]=waist+Vector2(hips_x[0]*bulk_sc,40.0*len_sc)
	return waist

func draw(host,parts,feet,zoom,seconds,target,pose={},effects={}):
	if sheets.size()<3:return
	canvas=host
	state=pose
	t=seconds
	PartVfx.mild_gore=bool(pose.get("mild_gore",false))
	var seeds=pose.get("gene_seeds",{})
	var frame_seed=str(seeds.get("frame",""))
	var dermal_seed=str(seeds.get("dermal",""))
	var gland_seed=str(seeds.get("gland",""))
	var len_sc=1.22 if frame_seed=="seed_ossmodula" else (1.15 if frame_seed=="seed_chitin_limb" else (0.86 if frame_seed=="seed_fetal_coil" else 1.0))
	var bulk_sc=1.18 if frame_seed=="seed_ossmodula" else (0.86 if frame_seed=="seed_chitin_limb" else (1.06 if frame_seed=="seed_fetal_coil" else 1.0))
	root=Transform2D(0,Vector2(-zoom if pose.get("mirror",false) else zoom,zoom),0,feet)
	look=root.affine_inverse()*target
	at()
	var skel=str(pose.get("skeleton","humanoid"))
	var drider:bool=skel=="crawler"
	var is_hover:bool=skel=="hover"
	if is_hover:
		canvas.glow(Vector2.ZERO,(132.0-sin(t*2.4)*10.0)*bulk_sc,Color(0,.055,.05,.65),.11)
		at(Vector2(0,-4),0.0,Vector2(1.0,0.22))
		canvas.glow(Vector2.ZERO,136.0*bulk_sc,Color(0.38,0.88,0.82,0.34+0.08*sin(t*3.0)),0.76)
		canvas.ring(Vector2.ZERO,88.0*bulk_sc,Color(0.88,0.80,0.54,0.62+0.10*sin(t*2.4)),3.8)
		canvas.ring(Vector2.ZERO,56.0*bulk_sc,Color(0.45,0.95,0.88,0.54+0.10*sin(t*3.0)),2.6)
		at()
		PartVfx.draw_hover_aura(canvas,root,Vector2(0.0,-10.0),bulk_sc,float(t))
		at()
		var hover_lift:float=76.0*float(len_sc)+sin(t*2.4)*10.0
		var hover_move:float=clampf(maxf(float(pose.get("walk",0.0)),maxf(float(pose.get("stride",0.0)),float(pose.get("thrust",0.0))*0.7)),0.0,1.0)
		var hover_lean:float=0.025*sin(t*1.9)+hover_move*0.11-float(pose.get("hurt",0.0))*0.12
		var pivot_local:Vector2=Vector2(0.0,-190.0*float(len_sc))
		root=root*Transform2D(0.0,Vector2(0.0,-hover_lift))*Transform2D(0.0,pivot_local)*Transform2D(hover_lean,Vector2.ZERO)*Transform2D(0.0,-pivot_local)
		look=root.affine_inverse()*target
		at()
	else:
		canvas.glow(Vector2.ZERO,154*bulk_sc,Color(0,.055,.05,.86),.115)
	var body_atk := _attack_curve(float(pose.get("slot0_age", -1.0)), 0.48)
	var atk_shift := Vector2(-14.0 * body_atk.x + 26.0 * body_atk.y - 7.0 * body_atk.z, 6.0 * body_atk.x - 5.0 * body_atk.y) if bool(pose.get("combat", false)) else Vector2.ZERO
	var drider_waist:=Vector2.ZERO
	var waist_y: float = -186.0 * len_sc if is_hover else (-146.0 * len_sc if (frame_seed=="seed_fetal_coil" and not (parts[5] in [8,9,64,65,37,36,66,71,67,68,69,70] and has_piece(parts[5]))) else (-212.0 * len_sc if (frame_seed=="seed_chitin_limb" and not (parts[5] in [8,9,64,65,37,36,66,71,67,68,69,70] and has_piece(parts[5]))) else -186.0 * len_sc))
	var waist:Vector2
	if is_hover:
		waist=Vector2(-pose.get("hurt",0.)*18,waist_y)+atk_shift
		legs(parts[5],len_sc,bulk_sc,true,Vector2(waist.x,waist.y-waist_y),effects.get(5,{}))
	elif drider:
		drider_waist=_draw_drider_lower(parts,len_sc,bulk_sc,pose)
		waist=drider_waist+atk_shift*0.6
	else:
		legs(parts[5],len_sc,bulk_sc,false,Vector2.ZERO,effects.get(5,{}))
		var walk_bob=absf(sin(float(pose.get("walk_phase",0.0))))*7.0*float(pose.get("walk",0.0))
		waist=Vector2(-pose.get("hurt",0.)*18,waist_y+sin(t*2.3)*3-walk_bob)+atk_shift
	var neck=waist+(Vector2(8.0*bulk_sc,-198.0*len_sc) if is_hover else (Vector2(42*bulk_sc,-142*len_sc) if frame_seed=="seed_fetal_coil" else (Vector2(44*bulk_sc,-166*len_sc) if frame_seed=="seed_chitin_limb" else Vector2(3,-163*len_sc))))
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
	if not is_hover and str(pose.get("body","diver"))!="embryo":
		piece("scarf",neck,.417,.31+.072*sin(t*2))
	var back=waist+(Vector2(-78.0*bulk_sc,-106.0*len_sc) if is_hover else Vector2(-87*bulk_sc,-94*len_sc))
	var c4 := _attack_curve(float(pose.get("slot4_age", -1.0)), 0.42)
	if parts[4]==7:
		var recoil=maxf(float(pose.get("rocket",0.)), c4.y)
		piece(7,back-Vector2(10*recoil,0),.365*(1.0+recoil*.09),-.15+recoil*.22)
		if recoil>0:canvas.glow(back-Vector2(31,55),61,Color(1,.68,.13,recoil))
		PartVfx.draw_steam_vent(canvas,root,back+Vector2(-24,-46),-PI*0.64,float(t),0.41,(0.72+recoil*0.7)*_live_boost(),0.78)
		at()
	elif parts[4] in [24,59,23,60,61,63,25,26,62,27,28] and has_piece(parts[4]):
		var b_sc:=.48 if parts[4] in [24,59] else (.14 if parts[4]==26 else .22)
		piece(parts[4],back+Vector2(18-10*c4.y,-18-6*c4.y),b_sc*bulk_sc*(1.0+c4.y*0.14),-.06+.04*sin(t*3.0)-c4.y*0.24)
	if parts[4]>=0:
		PartVfx.draw_player_organ_ambient(canvas,root,4,parts[4],back+Vector2(-10,-32),-PI*0.65,t,1.0+c4.y*0.6,bool(pose.get("mild_gore",false)))
		at()
	joints[4]=back
	var shoulder=waist+(Vector2(54.0*bulk_sc,-134.0*len_sc) if is_hover else Vector2(49*bulk_sc,-123*len_sc))
	var off_shoulder=waist+(Vector2(-46.0*bulk_sc,-130.0*len_sc) if is_hover else Vector2(-45*bulk_sc,-121*len_sc))
	if pose.get("arm_detached",false):
		joints[0]=shoulder
		socket(shoulder,31)
	else:
		weapon(parts[0],shoulder,effects.get(0,{}))
	chest(parts[2],waist,len_sc,bulk_sc,is_hover)
	# The collar and notched fastener stay attached across torso swaps (hidden for relic heads with own brass collar).
	var head_kind=str(pose.get("head","helmet"))
	var has_mutant_collar=(frame_seed in ["seed_fetal_coil","seed_chitin_limb"] and AberrationDraw.has_assets())
	if not is_hover and head_kind not in ["servo","twin"] and str(pose.get("body","diver"))!="embryo" and not has_mutant_collar:
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),DARK,32)
		canvas.ln(neck-Vector2(50,-5),neck+Vector2(44,6),Color("a43323"),25)
	if head_kind in ["servo","twin"]:
		RibbonDraw.draw_forbidden_head(canvas,root,head_kind,neck,t)
		at()
	elif parts[3] in [51,33,52,57,53,54,34,55,58,35,56] and has_piece(parts[3]):
		var h_sc:=.46 if parts[3]==51 else (.14 if parts[3]==58 else .22)
		piece(parts[3],neck+Vector2(4,-8),h_sc*bulk_sc,.02*sin(t*1.6))
		PartVfx.draw_player_organ_ambient(canvas,root,3,parts[3],neck+Vector2(12,-54),-PI*0.45,t,0.9,bool(pose.get("mild_gore",false)))
		at()
	else:
		piece("helmet",neck,.445,.02*sin(t*1.6))
		if parts[3]==6:
			eye(neck+Vector2(36,-50),14,0.)
			eye(neck+Vector2(-9,-62),7,.23)
			eye(neck+Vector2(-3,-81),5,.15)
			var eye_p: Vector2 = neck + Vector2(36,-50)
			PartVfx.draw_sniper_glint(canvas,root,eye_p,(look-eye_p).angle(),float(t),0.28,_live_boost())
			at()
	joints[3]=neck+Vector2(38,-52)
	side_arm(parts[1],off_shoulder,effects.get(1,{}))
	_shoulder_plates(waist,bulk_sc,len_sc,-1,is_hover)
	# Phase C2 & C3 基因种子活体演出（12/12 全面升级为原生透明手绘厚涂切片）
	if dermal_seed=="seed_magma_hide":
		var press_n:=clampf(float(pose.get("pressure",40.0))/100.0,0.0,1.0)
		var glow_a:=0.38+0.36*press_n+0.14*sin(t*5.2)
		var mp: Vector2 = waist+Vector2(6*bulk_sc,-94*len_sc)
		canvas.glow(mp,74*bulk_sc,Color(1.0,0.36,0.06,glow_a*0.58))
		if UiChrome.draw_seed_on_diver(canvas,root,"seed_magma_hide",mp,118*bulk_sc,0.04,Color(1.0+0.25*press_n,0.96,0.92)):
			at()
		else:
			for k in 3:
				var p1=waist+Vector2((-26+k*22)*bulk_sc,(-128+k*24)*len_sc)
				var p2=p1+Vector2(18*bulk_sc,34*len_sc)
				canvas.ln(p1,p2,DARK,6.0)
				canvas.ln(p1,p2,Color(1.0,0.34,0.06,glow_a),3.0)
	elif dermal_seed=="seed_vent_spines":
		var sp_p: Vector2 = waist+Vector2(-86*bulk_sc,-126*len_sc)
		canvas.glow(sp_p+Vector2(-24,-28),52*bulk_sc,Color(1.0,0.58,0.18,0.32+0.16*sin(t*5.0)))
		if UiChrome.draw_seed_on_diver(canvas,root,"seed_vent_spines",sp_p,154*bulk_sc,-0.16+0.03*sin(t*3.8),Color.WHITE):
			at()
		else:
			for k in 4:
				var sp_base=waist+Vector2((-92-k*6)*bulk_sc,(-175+k*36)*len_sc)
				var sp_tip=sp_base+Vector2(-42*bulk_sc,-24*len_sc)
				canvas.ln(sp_base,sp_tip,DARK,10.0)
				canvas.ln(sp_base,sp_tip,Color("d9caa6"),5.0)
	elif dermal_seed=="seed_sacred_porcelain":
		var pc_p: Vector2 = waist+Vector2(8*bulk_sc,-96*len_sc)
		canvas.glow(pc_p,68*bulk_sc,Color("f3d98b44"))
		if UiChrome.draw_seed_on_diver(canvas,root,"seed_sacred_porcelain",pc_p,122*bulk_sc,0.03,Color.WHITE):
			at()
		else:
			for k in 3:
				var pc=waist+Vector2((-28+k*26)*bulk_sc,(-118+k*22)*len_sc)
				canvas.ln(pc,pc+Vector2(16*bulk_sc,28*len_sc),Color("f4f1e6"),7.0)
	if gland_seed=="seed_furnace_gland":
		var gp=waist+Vector2(30*bulk_sc,-56*len_sc)
		var g_pulse=1.0+0.09*sin(t*6.5)
		canvas.glow(gp,52*g_pulse,Color(1.0,0.44,0.10,0.48))
		if UiChrome.draw_seed_on_diver(canvas,root,"seed_furnace_gland",gp,74*bulk_sc*g_pulse,0.0,Color.WHITE):
			at()
		else:
			canvas.disk(gp,17*g_pulse,DARK)
			canvas.disk(gp,13*g_pulse,Color("c83e1d"))
	elif gland_seed=="seed_shoulder_maw":
		var mp=neck+Vector2(28*bulk_sc,28*len_sc)
		if AberrationDraw.has_assets():
			AberrationDraw.draw_shoulder_maw(canvas,root,mp,0.29*bulk_sc,t,float(pose.get("pressure",0.0)),bool(pose.get("mild_gore",false)),0.08)
			at()
		else:
			var bite=absf(sin(t*4.4))*8.0
			canvas.disk(mp,18,DARK)
			canvas.disk(mp,14,Color("8d2630"))
	elif gland_seed=="seed_ocular_node":
		if AberrationDraw.has_assets():
			var press=float(pose.get("pressure",0.0))
			var mild=bool(pose.get("mild_gore",false))
			AberrationDraw.draw_crimson_eye(canvas,root,neck+Vector2(-38*bulk_sc,16*len_sc),0.15*bulk_sc,look,t,0.0,"large",press,mild)
			AberrationDraw.draw_crimson_eye(canvas,root,neck+Vector2(6*bulk_sc,24*len_sc),0.16*bulk_sc,look,t,0.9,"cluster",press,mild)
			AberrationDraw.draw_crimson_eye(canvas,root,neck+Vector2(42*bulk_sc,14*len_sc),0.14*bulk_sc,look,t,1.8,"slit",press,mild)
			at()
		else:
			for ei in 3:
				var ep=neck+Vector2((-44+ei*42)*bulk_sc,(14+abs(ei-1)*10)*len_sc)
				canvas.glow(ep,22,Color("6cf2d666"))
				eye(ep,9.0,ei*0.3)
	elif gland_seed=="seed_leech_nest":
		var lp=waist+Vector2(-8*bulk_sc,-78*len_sc)
		if UiChrome.draw_seed_on_diver(canvas,root,"seed_leech_nest",lp,88*bulk_sc,0.08*sin(t*4.2),Color.WHITE):
			at()
		else:
			for li in 3:
				var p0=waist+Vector2((-18+li*22)*bulk_sc,(-88+li*18)*len_sc)
				var wrig=sin(t*5.5+li*1.8)*8.0
				canvas.ln(p0,p0+Vector2(24*bulk_sc,wrig),DARK,6.5)
	if not is_hover:
		canvas.rivet(neck+Vector2(-31,16),9)
	var ab_tier:=int(pose.get("aberration_tier",0))
	var want_seam:=bool(pose.get("seam_bridge",false))
	if AberrationDraw.has_assets() and (ab_tier>0 or want_seam):
		var seam_style:="sacred" if is_hover else ("chitin" if frame_seed=="seed_chitin_limb" else "flesh")
		var mild=bool(pose.get("mild_gore",false))
		var press=float(pose.get("pressure",0.0))
		if ab_tier>0:
			var h_anchors={
				"waist":waist,
				"neck":neck,
				"shoulder":shoulder,
				"off_shoulder":off_shoulder,
				"chest":joints[2],
				"back":back,
			}
			AberrationDraw.draw_aberration_overlay(canvas,root,h_anchors,ab_tier,t,look,press,mild,seam_style)
		else:
			AberrationDraw.draw_seam_bridge(canvas,root,shoulder,seam_style,0.23*bulk_sc,-0.32,t,mild,press)
			AberrationDraw.draw_seam_bridge(canvas,root,off_shoulder,seam_style,0.21*bulk_sc,0.38,t,mild,press)
		at()
	for s in 6:
		var fx_s: Dictionary = effects.get(s, {})
		if int(fx_s.get("tier", 0)) >= 8 and str(fx_s.get("branch8", "")) != "" and int(parts[s]) >= 0:
			PartVfx.draw_branch8_organ_crown(canvas, root, s, int(parts[s]), joints[s], str(fx_s.get("branch8", "")), float(t), bool(pose.get("mild_gore", false)))
			at()
	for s in 6:joints[s]=root*joints[s]
	canvas.draw_set_transform(Vector2.ZERO)
	canvas=null

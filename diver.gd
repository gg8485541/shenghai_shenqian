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
var yaw:float=0.0
const SCARF_GX:=10
const SCARF_GY:=4
const DEFORM_GX:=8
const DEFORM_GY:=4
const LEG_MESH_GX:=2
const LEG_MESH_GY:=6
const V3_DIR:="res://art/rig/diver_layers/"
const V3_GROUPS:={
	"arm":[Vector2i(177,497),"hand","upper_arm","forearm","shoulder_cap"],
	"leg":[Vector2i(288,559),"thigh","shin","boot"],
	"head":[Vector2i(320,459),"shell","side_cap","visor"],
	"torso":[Vector2i(350,445),"suit_clean"],
}
const V3_SHOULDER:=Vector2(102,65)
const V3_ELBOW:=Vector2(71,230)
const V3_WRIST:=Vector2(94,348)
# The far glove shows the inside of the hand. Both thumbs point forward.
const V3_PALM_PATH:=V3_DIR+"arm/palm.png"
const V3_PALM_WRIST:=Vector2(316,699)
static var _palm_texture:Texture2D
static var _palm_checked:=false
const V3_HIP:=Vector2(66,55)
const V3_KNEE:=Vector2(63,300)
const V3_ANKLE:=Vector2(66,437)
const V3_SOLE:=Vector2(90,538)
const V3_NECK:=Vector2(160,371)
const V3_WAIST:=Vector2(171,405)
static var cached_v3_layers:={}
static var _v3_loaded:=false
var v3_layers:={}
var v3_disabled_groups:={}
var v3_max_seam:=0.0
var _scarf_uv:=PackedVector2Array()
var _scarf_indices:=PackedInt32Array()
var _deform_uv:=PackedVector2Array()
var _deform_indices:=PackedInt32Array()
var _leg_uv:=PackedVector2Array()
var _leg_indices:=PackedInt32Array()

static func _attack_curve_static(age: float, dur := 0.46) -> Vector3:
	# 三段式攻击动力学曲线：x=蓄力反拉(anticipation), y=爆发过冲(strike), z=惯性回弹(recoil)
	if age < 0.0 or age >= dur:
		return Vector3.ZERO
	var u := clampf(age / dur, 0.0, 1.0)
	var ant := sin(clampf(u / 0.18, 0.0, 1.0) * PI) if u < 0.18 else 0.0
	var stk := sin(clampf((u - 0.12) / 0.36, 0.0, 1.0) * PI) if (u >= 0.12 and u < 0.48) else 0.0
	var rec := sin(clampf((u - 0.44) / 0.56, 0.0, 1.0) * PI) * 0.45 if u >= 0.44 else 0.0
	return Vector3(ant, stk, rec)

static func compute_yaw(t_sec: float, look_local: Vector2, pose: Dictionary) -> float:
	if not bool(pose.get("depth_25d", true)):
		return 0.0
	var skel := str(pose.get("skeleton", "humanoid"))
	if skel != "humanoid" or str(pose.get("body", "diver")) == "embryo":
		return 0.0
	var atk := _attack_curve_static(float(pose.get("slot0_age", -1.0)), 0.48)
	var guard := float(pose.get("block", 0.0))
	var hurt := float(pose.get("hurt", 0.0))
	var idle := 0.20 * sin(t_sec * 1.45)
	var gaze := clampf((look_local.x - 160.0) / 520.0, -0.35, 0.35) * 0.42
	var action := 0.24 * atk.y - 0.16 * atk.x - 0.26 * guard - 0.20 * hurt
	return clampf(idle + gaze + action, -0.46, 0.46)

static func z_off_for(yaw_val: float, z: float) -> Vector2:
	return Vector2(sin(yaw_val) * z, -absf(sin(yaw_val)) * z * 0.08)

func _z_off(z: float) -> Vector2:
	return z_off_for(yaw, z)

func _load_v3_layers():
	if not _v3_loaded:
		_v3_loaded=true
		for group in V3_GROUPS:
			var spec:Array=V3_GROUPS[group]
			var expected_size:Vector2i=spec[0]
			var ok:=true
			var group_tex:={}
			for key in spec.slice(1):
				var path:=V3_DIR+str(group)+"/"+str(key)+".png"
				if not FileAccess.file_exists(path):
					ok=false
					break
				var img:=Image.new()
				if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
					ok=false
					break
				if img.get_size()!=expected_size or img.detect_alpha()==Image.ALPHA_NONE:
					ok=false
					break
				img.fix_alpha_edges()
				img.generate_mipmaps()
				group_tex[key]=ImageTexture.create_from_image(img)
			if ok:
				for k in group_tex:
					cached_v3_layers[k]=group_tex[k]
	v3_layers=cached_v3_layers

func has_v3_group(group_name:String)->bool:
	if v3_disabled_groups.get(group_name,false):
		return false
	if not V3_GROUPS.has(group_name):
		return false
	for key in V3_GROUPS[group_name].slice(1):
		if not v3_layers.has(key) or v3_layers[key]==null:
			return false
	return true

func _init():
	_load_v3_layers()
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

# Local pixels of batch2_a piece 10. Keep the housing, trim baked teeth off
# the bar, and feed a riveted cutter sampled from the same sheet around it.
const SAW_AXIS:=Vector2(.905,.425)
const SAW_NOSE:=Vector2(636,551)
const SAW_RADIUS:=59.
const SAW_PITCH:=PI*SAW_RADIUS/5.

static func _saw_path(distance:float,depth:float)->Vector2:
	var theta:=clampf(distance/SAW_RADIUS,0.,PI)
	var along:=distance-theta*SAW_RADIUS
	return SAW_NOSE+Vector2(along,depth-SAW_RADIUS).rotated(SAW_AXIS.angle()+theta)

static func _draw_saw(host:CanvasItem,tex:Texture2D,offset:Vector2,seconds:float,age:float):
	var atlas:Vector2=PIECES[10][1].position
	var dims:=tex.get_size()
	var core:=PackedVector2Array([Vector2.ZERO,Vector2(730,0),Vector2(730,338),Vector2(392,338),Vector2(349,344),Vector2(346,366)])
	for k in 13:core.append(_saw_path(PI*SAW_RADIUS*k/12.,8.))
	core.append_array(PackedVector2Array([Vector2(305,444),Vector2(320,476),Vector2(315,510),Vector2(346,543),Vector2(0,543)]))
	var uv:=PackedVector2Array()
	for i in core.size():
		uv.append((atlas+core[i])/dims)
		core[i]+=offset
	var body_uv:=uv.duplicate()
	# Advance two complete groups of four links per attack. Returning to idle
	# keeps the master link in phase, including during slow motion.
	var travel:=fposmod(seconds*3.4+8.*smoothstep(.015,.42,age),4.)
	for i in range(-14,16):
		var d:float=(i+travel)*SAW_PITCH
		if d <= -370.5 or d >= PI*SAW_RADIUS+370.5:continue
		var points:=PackedVector2Array()
		uv.clear()
		for corner in [Vector2(-19,-34),Vector2(19,-34),Vector2(19,10),Vector2(-19,10)]:
			var dist:=clampf(d+corner.x,-352.,PI*SAW_RADIUS+352.)
			points.append(offset+_saw_path(dist,corner.y))
			uv.append((atlas+Vector2(421,386)+Vector2(dist-d,corner.y).rotated(SAW_AXIS.angle()))/dims)
		var shade:=Color(1.,.84,.55) if i%4==0 else (Color(.66,.61,.6) if i%2 else Color.WHITE)
		host.draw_colored_polygon(points,shade,uv,tex)
	# Hide both ends under the gearbox lip.
	host.draw_colored_polygon(core,Color.WHITE,body_uv,tex)

func projectile(host,id,p,size,angle,seconds:=0.,age:=-1.):
	if not PIECES.has(id):return
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	host.draw_set_transform(p,angle,Vector2.ONE*size)
	if id==10:
		_draw_saw(host,tex,r.position-data[2],seconds,age)
	else:
		host.draw_texture_rect_region(tex,Rect2(r.position-data[2],r.size),r)
	host.draw_set_transform(Vector2.ZERO)

func at(pos=Vector2.ZERO,angle=0.0,factor=Vector2.ONE):
	canvas.draw_set_transform_matrix(root*Transform2D(angle,factor,0,pos))

func piece(id,pos,scale,angle=0.0,tint=Color.WHITE):
	piece_xy(id,pos,Vector2.ONE*scale,angle,tint)

func piece_xy(id,pos,scale_xy:Vector2,angle=0.0,tint=Color.WHITE):
	if not PIECES.has(id):return
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var r=data[1]
	at(pos,angle,scale_xy)
	canvas.draw_texture_rect_region(tex,Rect2(r.position-data[2],r.size),r,tint)
	at()

func _v3_paint(key:String,origin:Vector2,p:Vector2,r:float,scale_xy:Vector2,tint:=Color.WHITE):
	var tex:Texture2D=v3_layers.get(key,null)
	if tex==null:return
	at(p,r,scale_xy)
	canvas.draw_texture(tex,-origin,tint)
	at()

func _v3_segment(key:String,a:Vector2,b:Vector2,u:Vector2,v:Vector2,width:float,tint:=Color.WHITE):
	var tex:Texture2D=v3_layers.get(key,null)
	if tex==null:return
	var axis:=v-u
	var axis_len:=maxf(0.001,axis.length())
	var seg_len:=maxf(0.001,a.distance_to(b))
	var xf:=Transform2D((b-a).angle(),Vector2(seg_len/axis_len,width),0.0,a)*Transform2D(-axis.angle(),Vector2.ZERO)
	v3_max_seam=maxf(v3_max_seam,(xf*axis).distance_to(b))
	canvas.draw_set_transform_matrix(root*xf)
	canvas.draw_texture(tex,-u,tint)
	at()

static func _far_palm()->Texture2D:
	if not _palm_checked:
		_palm_checked=true
		if FileAccess.file_exists(V3_PALM_PATH):
			var img:=Image.new()
			if img.load_png_from_buffer(FileAccess.get_file_as_bytes(V3_PALM_PATH))==OK and img.detect_alpha()!=Image.ALPHA_NONE:
				img.resize(187,525,Image.INTERPOLATE_LANCZOS)
				img.fix_alpha_edges()
				img.generate_mipmaps()
				_palm_texture=ImageTexture.create_from_image(img)
	return _palm_texture

func _v3_arm(p:Vector2,upper:float,lower:float,show_hand:bool,near:bool,hand_flex:float=0.0,scale_mul:float=1.0,skip_forearm:bool=false)->Vector2:
	var tint:=Color.WHITE if near else Color("ccbeb3")
	var elbow:=p+Vector2.DOWN.rotated(upper)*(65.0*scale_mul)
	var wrist:=elbow+Vector2.DOWN.rotated(lower)*(49.0*scale_mul)
	if state.get("hunter") != null:
		state.hunter.arm(self,p,elbow,wrist,near,show_hand,skip_forearm)
		return elbow if skip_forearm else wrist
	if has_v3_group("arm"):
		var upper_r:=(V3_ELBOW-V3_SHOULDER).angle_to(elbow-p)
		var lower_r:=(V3_WRIST-V3_ELBOW).angle_to(wrist-elbow)
		if show_hand and not skip_forearm:
			var hand_angle:=lower_r+0.09+0.16*hand_flex
			var palm:Texture2D=null if near else _far_palm()
			if palm!=null:
				at(wrist,hand_angle,Vector2.ONE*(0.398*scale_mul*0.62))
				canvas.draw_texture(palm,-V3_PALM_WRIST*0.25,tint)
				at()
			else:
				_v3_paint("hand",V3_WRIST,wrist,hand_angle,Vector2.ONE*(0.398*scale_mul),tint)
		_v3_segment("upper_arm",p,elbow,V3_SHOULDER,V3_ELBOW,0.391*scale_mul,tint)
		if not skip_forearm:
			_v3_segment("forearm",elbow,wrist,V3_ELBOW,V3_WRIST,0.40*scale_mul,tint)
		_v3_paint("shoulder_cap",V3_SHOULDER,p,upper_r*0.64,Vector2.ONE*(0.399*scale_mul),tint)
		return elbow if skip_forearm else wrist
	var fallback_angle:=(wrist-p).angle()-PI*0.5
	piece("sleeve",p,0.38*scale_mul,fallback_angle,tint)
	return elbow if skip_forearm else wrist

static func _v3_step_at(phase:float,w:float,near:bool,bulk_sc:float=1.0)->Vector3:
	var f:=fposmod(phase+(0.5 if near else 0.0),1.0)
	var travel:=1.0-2.0*f/0.56
	var lift:=0.0
	var angle:=0.0
	if f>0.56:
		var u:=(f-0.56)/0.44
		travel=-1.0+2.0*smoothstep(0.0,1.0,u)
		lift=sin(PI*u)*sin(PI*u)
		angle=0.27*sin(TAU*u)*lift
	var base:=(-52.0 if near else 50.0)*bulk_sc
	var stride_x:=travel*54.0*bulk_sc+(-7.0 if near else 7.0)*bulk_sc
	var base_y:=6.0 if near else -2.0
	return Vector3(lerpf(base,stride_x,w),base_y-28.0*lift*w,angle*w)

func _v3_leg(hip:Vector2,foot:Vector2,pitch:float,near:bool,bulk_sc:float=1.0,len_sc:float=1.0):
	var tint:=Color.WHITE if near else Color("aba7a0")
	var w_sc:=sqrt(bulk_sc)
	var ankle:=foot+((V3_ANKLE-V3_SOLE)*0.394*Vector2(w_sc,len_sc)).rotated(pitch)
	var delta:=ankle-hip
	var d:=maxf(0.01,delta.length())
	var shin:=54.0*len_sc
	var min_d:=maxf(8.0,absf(97.0*len_sc-shin)+4.0)
	if d<min_d:
		delta=delta.normalized()*min_d
		d=min_d
	var thigh:=maxf(97.0*len_sc,d-shin+0.6)
	var along:=(thigh*thigh-shin*shin+d*d)/(2.0*d)
	var bend:=sqrt(maxf(0.0,thigh*thigh-along*along))
	var knee:=hip+(delta*along+Vector2(delta.y,-delta.x)*bend)/d
	_v3_segment("thigh",hip,knee,V3_HIP,V3_KNEE,0.396*w_sc,tint)
	_v3_segment("shin",knee,ankle,V3_KNEE,V3_ANKLE,0.394*w_sc,tint)
	_v3_paint("boot",V3_SOLE,foot,pitch,Vector2(0.394*w_sc,0.394*len_sc),tint)

func _v3_head(neck:Vector2,angle:float,gaze:float,pitch:float,has_eyes:bool,bulk_sc:float=1.0):
	var old_root:=root
	var old_look:Vector2=look
	var sx:=(1.0-0.035*absf(gaze))*bulk_sc
	var xf:=Transform2D(angle,Vector2(sx,bulk_sc),0.0,neck)
	root=root*xf
	look=xf.affine_inverse()*look
	var shift:=Vector2(3.55*gaze,2.4*pitch)
	_v3_paint("shell",V3_NECK,Vector2.ZERO,0.0,Vector2.ONE*0.445)
	_v3_paint("side_cap",V3_NECK,Vector2(2.85*gaze,1.5*pitch),0.0,Vector2.ONE*0.445)
	_v3_paint("visor",V3_NECK,shift,0.0,Vector2.ONE*0.445)
	if has_eyes:
		var eye_p:=Vector2(36.0,-50.0)+shift
		eye(eye_p,14.0,0.0)
		eye(Vector2(-9.0,-62.0)+shift*0.46,7.0,0.23)
		eye(Vector2(-3.0,-81.0)+shift*0.36,5.0,0.15)
		canvas.glow(eye_p,25.0,Color(0.18,0.98,0.91,0.16))
		PartVfx.draw_sniper_glint(canvas,root,eye_p,(look-eye_p).angle(),float(t),0.28,_live_boost())
	root=old_root
	look=old_look
	at()

func _v3_telescopic_shaft(a:Vector2,b:Vector2,width:float=23.0):
	var distance:=a.distance_to(b)
	if distance<1.0:return
	if not has_v3_group("arm"):
		_drill_shaft(a,b,width)
		return
	var forearm_tex:Texture2D=v3_layers["forearm"]
	at(a,(b-a).angle()-PI*0.5)
	var w_ratio:=clampf(width/23.0,0.95,1.55)
	canvas.ln(Vector2.ZERO,Vector2.DOWN*distance,Color("281b1b"),23.0*w_ratio)
	for band in [[19.0,"514341"],[16.0,"a17a53"],[10.0,"dcb782"],[3.0,"ffe9c1"]]:
		var x:float=(float(band[0])-19.0)*0.27*w_ratio
		canvas.ln(Vector2(x,0.0),Vector2(x,distance),Color(band[1]),float(band[0])*w_ratio)
	var barrel:=minf(44.0*w_ratio,distance*0.46)
	var half_b:=13.0*w_ratio
	var half_s:=10.0*w_ratio
	canvas.draw_texture_rect_region(forearm_tex,Rect2(-half_b,0.0,half_b*2.0,barrel),Rect2(57,287,56,39))
	canvas.draw_texture_rect_region(forearm_tex,Rect2(-half_s,distance-barrel*0.65,half_s*2.0,barrel*0.65),Rect2(57,287,56,39))
	var rings:Array=[barrel,distance-barrel*0.65]
	if distance>140.0:
		rings.append(distance*0.5)
	for y in rings:
		for ring in [[6.0,"2e1d17"],[4.0,"a66b37"],[1.3,"f5ce81"]]:
			canvas.ln(Vector2(-half_b,float(y)),Vector2(half_b,float(y)),Color(ring[1]),float(ring[0]))
	at()

func _ensure_scarf_grid():
	if not _scarf_uv.is_empty():return
	for gy in SCARF_GY+1:
		for gx in SCARF_GX+1:
			var idx:=_scarf_uv.size()
			_scarf_uv.append(Vector2(float(gx)/SCARF_GX,float(gy)/SCARF_GY))
			if gx<SCARF_GX and gy<SCARF_GY:
				var j:=idx+SCARF_GX+1
				_scarf_indices.append_array(PackedInt32Array([idx,idx+1,j,j,idx+1,j+1]))

func _ensure_deform_grid():
	if not _deform_uv.is_empty():return
	for gy in DEFORM_GY+1:
		for gx in DEFORM_GX+1:
			var idx:=_deform_uv.size()
			_deform_uv.append(Vector2(float(gx)/DEFORM_GX,float(gy)/DEFORM_GY))
			if gx<DEFORM_GX and gy<DEFORM_GY:
				var j:=idx+DEFORM_GX+1
				_deform_indices.append_array(PackedInt32Array([idx,idx+1,j,j,idx+1,j+1]))

func _ensure_leg_grid():
	if not _leg_uv.is_empty():return
	for gy in LEG_MESH_GY+1:
		for gx in LEG_MESH_GX+1:
			var idx:=_leg_uv.size()
			_leg_uv.append(Vector2(float(gx)/LEG_MESH_GX,float(gy)/LEG_MESH_GY))
			if gx<LEG_MESH_GX and gy<LEG_MESH_GY:
				var j:=idx+LEG_MESH_GX+1
				_leg_indices.append_array(PackedInt32Array([idx,idx+1,j,j,idx+1,j+1]))

# 通用单图网格变形器：锁死根部顶点，远端按二次权重做柔韧波浪与甩动惯性（触手/鞭/翼/浮伞复用）
func _draw_mesh_deform_piece(id,pos:Vector2,scale_xy:Vector2,angle:float,bend_amp:float,wave_freq:float,wave_len:float,root_side:int=0,whip_bias:float=0.0,tint:Color=Color.WHITE):
	if not PIECES.has(id):return
	var data=PIECES[id]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	_ensure_deform_grid()
	var r:Rect2=data[1]
	var piv:Vector2=data[2]
	var tsz:Vector2=tex.get_size()
	at(pos,angle,scale_xy)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var cols:=PackedColorArray()
	pts.resize(_deform_uv.size())
	uvs.resize(_deform_uv.size())
	cols.resize(_deform_uv.size())
	for i in _deform_uv.size():
		var guv:Vector2=_deform_uv[i]
		var px:Vector2=r.position+guv*r.size
		var p:Vector2=px-piv
		var dist:float
		if root_side==1:
			dist=clampf(1.0-guv.x,0.0,1.0)
		elif root_side==2:
			dist=clampf(guv.y*0.85+(1.0-guv.x)*0.25,0.0,1.0)
		else:
			dist=clampf(guv.x,0.0,1.0)
		var w:float=pow(dist,1.45)
		var ph:float=float(t)*wave_freq-dist*wave_len+guv.y*1.6
		if root_side==2:
			p.x+=w*(bend_amp*sin(ph)+whip_bias)
			p.y+=w*(bend_amp*0.24*cos(ph))
		else:
			p.y+=w*(bend_amp*sin(ph)+whip_bias)
			p.x+=w*(bend_amp*0.18*cos(ph))
		pts[i]=p
		uvs[i]=px/tsz
		var shade:float=1.0+w*0.09*cos(ph)
		cols[i]=Color(tint.r*shade,tint.g*shade,tint.b*shade,tint.a)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_deform_indices,pts,cols,uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	at()

# 非 V3 单图腿部 2x6 柔韧屈膝网格：上端锁髋、下端锁脚底，中段沿膝盖方向平滑拱出
func _draw_leg_mesh_bend(tex:Texture2D,src:Rect2,piv:Vector2,pivot:Vector2,angle:float,scale_xy:Vector2,knee_bulge:float,tint:Color):
	_ensure_leg_grid()
	var tsz:Vector2=tex.get_size()
	at(pivot,angle,scale_xy)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var cols:=PackedColorArray()
	pts.resize(_leg_uv.size())
	uvs.resize(_leg_uv.size())
	cols.resize(_leg_uv.size())
	for i in _leg_uv.size():
		var guv:Vector2=_leg_uv[i]
		var px:Vector2=src.position+guv*src.size
		var p:Vector2=px-piv
		# v=0(髋) 与 v=1(脚底) 偏移为 0；中段(v≈0.48) 沿解剖膝前方向平滑拱弯
		var arch:float=sin(PI*guv.y)
		p.x+=arch*knee_bulge
		pts[i]=p
		uvs[i]=px/tsz
		cols[i]=tint
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_leg_indices,pts,cols,uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	at()

func _draw_scarf_mesh(neck:Vector2,torso_tilt:float=0.0):
	var data=PIECES["scarf"]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	_ensure_scarf_grid()
	var r:Rect2=data[1]
	var piv:Vector2=data[2]
	var tsz:Vector2=tex.get_size()
	var move:float=clampf(maxf(float(state.get("walk",0.0)),maxf(float(state.get("thrust",0.0)),float(state.get("block",0.0))*0.6)),0.0,1.0)
	var base_rot:float=0.26+torso_tilt*0.45+0.045*sin(float(t)*2.0)-yaw*0.12
	at(neck+_z_off(-26.0),base_rot,Vector2.ONE*0.417)
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var cols:=PackedColorArray()
	pts.resize(_scarf_uv.size())
	uvs.resize(_scarf_uv.size())
	cols.resize(_scarf_uv.size())
	for i in _scarf_uv.size():
		var guv:Vector2=_scarf_uv[i]
		var px:Vector2=r.position+guv*r.size
		var p:Vector2=px-piv
		var tail:float=clampf(1.0-guv.x,0.0,1.0)
		var amp:float=pow(tail,1.35)*(1.0+move*0.85)
		# 保持恒定基频避免速度变化时跳相，仅调幅与惯性后曳
		var phase:float=float(t)*4.4-tail*6.5+guv.y*2.2
		p.y+=amp*(34.0*sin(phase)+10.0*sin(phase*1.85+guv.y*3.0))
		p.x+=amp*(12.0*cos(phase)-28.0*move+18.0*sin(yaw))
		pts[i]=p
		uvs[i]=px/tsz
		var shade:float=1.0+amp*0.12*cos(phase)
		cols[i]=Color(shade,shade*0.98,shade*0.96,1.0)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_scarf_indices,pts,cols,uvs,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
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

func _compute_main_arm_pose(id:int,shoulder:Vector2,fx:Dictionary,pose_state:Dictionary,t_sec:float,walk_swing:float=0.0)->Dictionary:
	if pose_state.get("unarmed",false) or pose_state.get("grip_preview") != null:
		id=-1
	var reach:=float(pose_state.get("thrust",0.0))
	var slash:=float(pose_state.get("slash",0.0))
	var guard:=float(pose_state.get("block",0.0))
	var hurt:=float(pose_state.get("hurt",0.0))
	var combat:=bool(pose_state.get("combat",false))
	var c0:=_attack_curve_static(float(pose_state.get("slot0_age",-1.0)),0.48)
	var speed:=4.5 if str(fx.get("instinct",""))=="irritable" else 2.1
	var breath:=sin(t_sec*speed)
	var is_thrust:bool=id in [0,11,15]
	var is_slash:bool=id in [1,10,17,39]
	var is_whip:bool=id==14
	var is_cannon:bool=id in [12,13,16]
	var is_stitch:bool=id==38
	var wind:=c0.x
	var drive:=maxf(reach,c0.y if is_thrust else 0.0)
	var eff_slash:=maxf(slash,c0.y if is_slash else 0.0)
	var upper:float
	var lower:float
	if combat:
		upper=-0.46-0.95*drive+0.36*wind+0.26*guard+0.18*hurt+0.26*walk_swing+0.03*breath
		lower=-1.24-0.30*drive+0.64*guard+0.16*hurt+0.045*breath+0.18*walk_swing-0.44*wind
		if is_slash:
			upper+=0.42*wind-0.76*eff_slash+0.14*c0.z
			lower+=0.34*wind-0.68*eff_slash+0.18*c0.z
		elif is_whip:
			upper+=0.52*wind-0.88*c0.y+0.22*c0.z
			lower+=0.48*wind-0.95*c0.y+0.26*c0.z
		elif is_cannon:
			upper+=-0.32*c0.y+0.16*c0.z
			lower+=-0.28*c0.y+0.14*c0.z
		elif is_stitch:
			upper+=sin(t_sec*24.0)*0.22*c0.y
			lower+=cos(t_sec*24.0)*0.26*c0.y
		elif not is_thrust:
			upper+=0.26*wind-0.58*c0.y+0.12*c0.z
			lower+=0.22*wind-0.52*c0.y+0.14*c0.z
	else:
		var flex:=float(pose_state.get("arm_flex",0.0))
		upper=-0.22+0.24*walk_swing+0.03*breath-0.46*flex
		lower=-0.48+0.18*walk_swing+0.04*breath-0.88*flex
	var sh_shift:=Vector2(-12.0*wind+18.0*maxf(drive,c0.y)-5.0*c0.z,-5.0*maxf(drive,c0.y)) if combat else Vector2.ZERO
	if is_cannon and combat:
		sh_shift=Vector2(-16.0*c0.y+5.0*c0.z,-6.0*c0.y)
	var sh:=shoulder+sh_shift
	var elbow:=sh+Vector2.DOWN.rotated(upper)*65.0
	var wrist:=elbow+Vector2.DOWN.rotated(lower)*49.0
	var weapon_angle:=lerpf(0.96 if not combat else -0.24,-0.065,maxf(reach,c0.y if is_thrust else 0.0))+0.027*breath+0.22*drive+0.28*guard-0.14*wind-0.28*hurt+0.05*walk_swing
	return {
		"shoulder":sh,"elbow":elbow,"wrist":wrist,"upper":upper,"lower":lower,
		"weapon_angle":weapon_angle,"c0":c0,"reach":reach,"slash":slash,"drive":drive,"wind":wind,
		"hurt":hurt,"guard":guard,
		"is_thrust":is_thrust,"is_slash":is_slash,"is_whip":is_whip,"is_cannon":is_cannon,"is_stitch":is_stitch,
	}

func _compute_off_arm_pose(id:int,off_shoulder:Vector2,pose_state:Dictionary,t_sec:float,walk_swing:float=0.0)->Dictionary:
	var guard:=float(pose_state.get("block",0.0))
	var hurt:=float(pose_state.get("hurt",0.0))
	var drive:=maxf(float(pose_state.get("thrust",0.0)),_attack_curve_static(float(pose_state.get("slot0_age",-1.0)),0.48).y*0.6)
	var wind:=_attack_curve_static(float(pose_state.get("slot0_age",-1.0)),0.48).x
	var c1:=_attack_curve_static(float(pose_state.get("slot1_age",-1.0)),0.44)
	var flex:=float(pose_state.get("arm_flex",0.0))
	var breath:=sin(t_sec*2.3)
	var upper:float
	var lower:float
	if id==2:
		upper=0.42+0.48*drive-0.42*wind-1.12*guard-0.20*hurt+0.026*breath-0.30*walk_swing+0.12*c1.x-0.16*c1.y+0.06*c1.z-0.34*flex
		lower=-0.24+0.46*drive-0.36*wind-1.08*guard-0.42*hurt-0.30*walk_swing+0.10*c1.x-0.18*c1.y+0.06*c1.z-1.14*flex
	elif id==21:
		# 圣瓷圆盾：举盾前顶与受击承力
		var shield_raise:=maxf(guard,c1.y*0.85)
		upper=0.38+0.42*drive-0.38*wind-1.02*shield_raise-0.20*hurt+0.024*breath-0.28*walk_swing+0.18*c1.x+0.08*c1.z-0.34*flex
		lower=-0.28+0.40*drive-0.32*wind-0.96*shield_raise-0.40*hurt-0.28*walk_swing+0.14*c1.x+0.08*c1.z-1.14*flex
	elif id==44:
		# 双管血铳：架枪瞄准 + 射击后坐抬肘
		upper=0.18+0.36*drive-0.30*wind-0.95*guard-0.20*hurt+0.024*breath-0.24*walk_swing+0.12*c1.x+0.26*c1.y-0.08*c1.z-0.34*flex
		lower=-0.76+0.32*drive-0.28*wind-0.82*guard-0.38*hurt-0.24*walk_swing+0.10*c1.x+0.34*c1.y-0.10*c1.z-1.14*flex
	elif id in [19,40]:
		# 神经鞭 / 棘轮绞索：胸腹高度蓄力后拉 + 甩腕前抽（不遮头盔）
		upper=0.40+0.42*drive-0.36*wind-1.02*guard-0.20*hurt+0.028*breath-0.28*walk_swing+0.34*c1.x-0.32*c1.y+0.12*c1.z-0.34*flex
		lower=-0.22+0.40*drive-0.32*wind-0.96*guard-0.40*hurt-0.28*walk_swing+0.26*c1.x-0.66*c1.y+0.16*c1.z-1.14*flex
	else:
		# 通用副臂触发：保持在胸腹高度前伸发力，避免遮挡头盔面罩
		upper=0.42+0.44*drive-0.38*wind-1.08*guard-0.20*hurt+0.026*breath-0.30*walk_swing+0.26*c1.x-0.22*c1.y+0.10*c1.z-0.34*flex
		lower=-0.20+0.42*drive-0.34*wind-1.02*guard-0.42*hurt-0.30*walk_swing+0.20*c1.x-0.58*c1.y+0.14*c1.z-1.14*flex
	var wrist_lunge:=Vector2.ZERO if id==2 else (Vector2(-14.0*c1.y,-4.0*c1.y) if id==44 else Vector2(22.0*c1.y,12.0*c1.y))
	var elbow:=off_shoulder+Vector2.DOWN.rotated(upper)*65.0
	var wrist:=elbow+Vector2.DOWN.rotated(lower)*49.0+wrist_lunge
	var center:=wrist
	if id==2:
		var impact:=float(pose_state.get("counter",0.0))*0.45
		center=wrist+Vector2(3.0+80.0*guard-14.0*impact,12.0*guard)
	return {
		"shoulder":off_shoulder,"elbow":elbow,"wrist":wrist,"center":center,
		"upper":upper,"lower":lower,"guard":guard,"c1":c1,"flex":flex,
	}

func compute_pose(parts:Array,feet:Vector2,zoom:float,seconds:float,target:Vector2,pose:Dictionary={},effects:Dictionary={})->Dictionary:
	var seeds:Dictionary=pose.get("gene_seeds",{})
	var frame_seed:=str(seeds.get("frame",""))
	var len_sc:=1.22 if frame_seed=="seed_ossmodula" else (1.15 if frame_seed=="seed_chitin_limb" else (0.86 if frame_seed=="seed_fetal_coil" else 1.0))
	var bulk_sc:=1.18 if frame_seed=="seed_ossmodula" else (0.86 if frame_seed=="seed_chitin_limb" else (1.06 if frame_seed=="seed_fetal_coil" else 1.0))
	var base_root:=Transform2D(0.0,Vector2(-zoom if bool(pose.get("mirror",false)) else zoom,zoom),0.0,feet)
	var look_local:=base_root.affine_inverse()*target
	var depth_on:=bool(pose.get("depth_25d",true))
	var yaw_val:=compute_yaw(seconds,look_local,pose)
	var skel:=str(pose.get("skeleton","humanoid"))
	var drider:=skel=="crawler"
	var is_hover:=skel=="hover"
	var body_kind:=str(pose.get("body","diver"))
	var cur_root:=base_root
	if is_hover:
		var hover_lift:=76.0*len_sc+sin(seconds*2.4)*10.0
		var hover_move:=clampf(maxf(float(pose.get("walk",0.0)),maxf(float(pose.get("stride",0.0)),float(pose.get("thrust",0.0))*0.7)),0.0,1.0)
		var hover_lean:=0.025*sin(seconds*1.9)+hover_move*0.11-float(pose.get("hurt",0.0))*0.12
		var pivot_local:=Vector2(0.0,-190.0*len_sc)
		cur_root=cur_root*Transform2D(0.0,Vector2(0.0,-hover_lift))*Transform2D(0.0,pivot_local)*Transform2D(hover_lean,Vector2.ZERO)*Transform2D(0.0,-pivot_local)
		look_local=cur_root.affine_inverse()*target
	var combat:=bool(pose.get("combat",false))
	var walk:=float(pose.get("walk",0.0))
	var wp:=float(pose.get("walk_phase",0.0))
	var hurt:=float(pose.get("hurt",0.0))
	var guard:=float(pose.get("block",0.0))
	var thrust:=float(pose.get("thrust",0.0))
	var stomp:=float(pose.get("stomp",0.0))
	var body_atk:=_attack_curve_static(float(pose.get("slot0_age",-1.0)),0.48)
	var wep_w:=float(pose.get("wep_wind",0.0))
	var wep_d:=float(pose.get("wep_drive",0.0))
	var wep_r:=float(pose.get("wep_recoil",0.0))
	var wep_h:=float(pose.get("wep_heavy",0.0))
	var wind:=maxf(body_atk.x,wep_w*(0.65+0.45*wep_h))
	var drive:=maxf(maxf(body_atk.y,thrust*0.85),wep_d*(0.60+0.45*wep_h))
	var recoil:=maxf(body_atk.z,wep_r*(0.60+0.40*wep_h))
	var walk_swing:=cos(wp)*walk
	var breath:=sin(seconds*2.3)
	var leg_id:int=int(parts[5]) if parts.size()>5 else -1
	var has_custom_leg:bool=leg_id in [8,9,64,65,37,36,66,71,67,68,69,70] and has_piece(leg_id)
	var waist_y:float=-186.0*len_sc if is_hover else (-146.0*len_sc if (frame_seed=="seed_fetal_coil" and not has_custom_leg) else (-212.0*len_sc if (frame_seed=="seed_chitin_limb" and not has_custom_leg) else -184.0*len_sc))
	var atk_shift:=Vector2(-15.0*wind+28.0*drive-6.0*recoil,10.0*wind+7.0*drive-3.0*recoil+6.0*wep_h*wep_w) if combat else Vector2.ZERO
	var hip:Vector2
	var tilt:=0.0
	var j5:Vector2
	var drider_waist:=Vector2.ZERO
	if is_hover:
		hip=Vector2(-hurt*18.0,waist_y)+atk_shift
		var hip_shift:=Vector2(hip.x,hip.y-waist_y)
		if not has_custom_leg and AberrationDraw.has_assets() and frame_seed=="seed_fetal_coil":
			j5=Vector2(26.0*bulk_sc,-44.0*len_sc)
		elif not has_custom_leg and AberrationDraw.has_assets() and frame_seed=="seed_chitin_limb":
			j5=Vector2(44.0*bulk_sc,-62.0*len_sc)
		else:
			j5=Vector2(24.0*bulk_sc,-68.0*len_sc)+hip_shift*0.7
	elif drider:
		var bob:=sin(seconds*2.4)*2.5-absf(sin(wp*2.0))*5.0*walk
		drider_waist=Vector2(-hurt*16.0+14.0*bulk_sc,-178.0*len_sc+bob)
		j5=drider_waist+Vector2(-6.0*bulk_sc,40.0*len_sc)
		hip=drider_waist+atk_shift*0.6
	else:
		var walk_bob:=absf(sin(wp))*6.0*walk
		var guard_drop:=14.0*guard+8.0*stomp
		var guard_back:=-8.0*guard
		hip=Vector2(-hurt*16.0+guard_back+3.0*walk_swing,waist_y+2.4*breath-walk_bob+guard_drop)+atk_shift
		if depth_on and body_kind!="embryo":
			tilt=0.032-0.12*wind+0.17*drive+0.068*guard-0.20*hurt-0.038*recoil+0.042*walk
		if not has_custom_leg and AberrationDraw.has_assets() and frame_seed=="seed_fetal_coil":
			j5=Vector2(26.0*bulk_sc,-44.0*len_sc)
		elif not has_custom_leg and AberrationDraw.has_assets() and frame_seed=="seed_chitin_limb":
			j5=Vector2(44.0*bulk_sc,-62.0*len_sc)
		else:
			j5=Vector2(38.0*bulk_sc,-57.0*len_sc)
	var body:=Transform2D(tilt,hip)
	var gaze:=clampf(yaw_val/0.46,-1.0,1.0) if depth_on else 0.0
	var head_pitch:=clampf(wind+guard-hurt,-1.0,1.0) if depth_on else 0.0
	var neck_local:=Vector2(8.0*bulk_sc,-198.0*len_sc) if is_hover else (Vector2(42.0*bulk_sc,-142.0*len_sc) if frame_seed=="seed_fetal_coil" else (Vector2(44.0*bulk_sc,-166.0*len_sc) if frame_seed=="seed_chitin_limb" else Vector2(3.0,-159.0*len_sc+4.0*hurt)+(z_off_for(yaw_val,6.0) if depth_on else Vector2.ZERO)))
	var neck:=body*neck_local
	var back_local:=Vector2(-78.0*bulk_sc,-106.0*len_sc) if is_hover else Vector2(-84.0*bulk_sc,-92.0*len_sc)+(z_off_for(yaw_val,-22.0) if depth_on else Vector2.ZERO)
	var back:=body*back_local
	var c2:=_attack_curve_static(float(pose.get("slot2_age",-1.0)),0.42)
	var chest_local:=Vector2((14.0 if is_hover else 20.0)*bulk_sc+c2.y*8.0,(-98.0 if is_hover else -83.0)*len_sc)+(z_off_for(yaw_val,14.0) if (not is_hover and depth_on) else Vector2.ZERO)
	var chest_mid:=body*chest_local
	var sh_local:=Vector2(54.0*bulk_sc,-134.0*len_sc) if is_hover else Vector2(49.0*bulk_sc,-122.0*len_sc)+(z_off_for(yaw_val,-14.0) if depth_on else Vector2.ZERO)
	var off_sh_local:=Vector2(-46.0*bulk_sc,-130.0*len_sc) if is_hover else Vector2(-44.0*bulk_sc,-120.0*len_sc)+(z_off_for(yaw_val,22.0) if depth_on else Vector2.ZERO)
	var shoulder:=body*sh_local
	var off_shoulder:=body*off_sh_local
	var hunter=pose.get("hunter")
	if hunter != null:
		neck=body*hunter.local("neck",bulk_sc,len_sc)
		back=body*hunter.local("back",bulk_sc,len_sc)
		# The source chest mark is the respirator. Seat replacement organs below the collar.
		chest_mid=body*(hunter.local("chest",bulk_sc,len_sc)+Vector2(c2.y*6,34*len_sc))
		shoulder=body*hunter.local("far_shoulder",bulk_sc,len_sc)
		off_shoulder=body*hunter.local("near_shoulder",bulk_sc,len_sc)
	var head_tilt:=(0.025*breath+0.11*gaze+0.10*wind+0.055*drive-0.14*hurt+0.08*guard) if depth_on else (0.02*sin(seconds*1.6))
	var back_lag_rot:=tilt-0.13-0.08*drive+0.10*wind+0.09*hurt+0.03*sin(seconds*2.1-0.65)
	var id0:int=int(parts[0]) if parts.size()>0 else -1
	var id1:int=int(parts[1]) if parts.size()>1 else -1
	var main_arm:=_compute_main_arm_pose(id0,shoulder,effects.get(0,{}),pose,seconds,walk_swing)
	var off_arm:=_compute_off_arm_pose(id1,off_shoulder,pose,seconds,walk_swing)
	var j0:Vector2=shoulder if bool(pose.get("arm_detached",false)) else (main_arm.elbow if main_arm.is_stitch else main_arm.wrist)
	if hunter != null and pose.hunter_knife:
		hunter.knife_pose(main_arm,walk_swing,seconds,pose.grip_preview != null)
		j0=main_arm.grip
	elif pose.get("grip_preview") != null:
		pose.grip_preview.pose(main_arm,seconds)
		j0=main_arm.grip
	var j1:Vector2=off_arm.center
	var actions:Dictionary=pose.get("arm_actions",{})
	for slot in actions:
		var arm:Dictionary=main_arm if slot==0 else off_arm
		if slot==1:arm.c0=arm.c1
		actions[slot].knife_pose(arm,walk_swing,seconds,false)
		if slot==0:j0=arm.wrist
		else:j1=arm.wrist
	var j2:Vector2=chest_mid
	var head_xf:=Transform2D(head_tilt,Vector2((1.0-0.035*absf(gaze))*bulk_sc,bulk_sc),0.0,neck)
	var j3:Vector2=head_xf*(Vector2(36.0,-50.0)+Vector2(3.55*gaze,2.4*head_pitch))
	if hunter != null and pose.human_head:
		j3=head_xf*((hunter.points.eye-hunter.points.neck)*hunter.S)
	var j4:Vector2=back
	var local_joints:Array[Vector2]=[j0,j1,j2,j3,j4,j5]
	var world_joints:Array[Vector2]=[]
	for jp in local_joints:
		world_joints.append(cur_root*jp)
	return {
		"base_root":base_root,"root":cur_root,"look":look_local,"yaw":yaw_val,"gaze":gaze,"head_pitch":head_pitch,
		"depth_on":depth_on,"skel":skel,"drider":drider,"is_hover":is_hover,"body_kind":body_kind,
		"frame_seed":frame_seed,"len_sc":len_sc,"bulk_sc":bulk_sc,"hip":hip,"waist_y":waist_y,"tilt":tilt,"body":body,
		"drider_waist":drider_waist,"neck":neck,"back":back,"chest_mid":chest_mid,"shoulder":shoulder,"off_shoulder":off_shoulder,
		"head_tilt":head_tilt,"back_lag_rot":back_lag_rot,"breath":breath,"walk":walk,"wp":wp,"walk_swing":walk_swing,
		"wind":wind,"drive":drive,"recoil":recoil,"guard":guard,"hurt":hurt,"stomp":stomp,"c2":c2,
		"main_arm":main_arm,"off_arm":off_arm,"local_joints":local_joints,"world_joints":world_joints,
	}

func predict_joints(parts:Array,feet:Vector2,zoom:float,seconds:float,target:Vector2,pose:Dictionary={},effects:Dictionary={})->Array[Vector2]:
	if sheets.size()<3:
		return []
	var solved:=compute_pose(parts,feet,zoom,seconds,target,pose,effects)
	return solved.world_joints

func legs(id, len_sc=1.0, bulk_sc=1.0, is_hover:bool=false, hip_shift:Vector2=Vector2.ZERO, fx5:Dictionary={}, solved:Dictionary={}):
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
	var walk:=float(state.get("walk",0.0))
	var wp:=float(state.get("walk_phase",0.0))
	var hover_move:=clampf(maxf(walk,maxf(float(state.get("stride",0.0)),float(state.get("thrust",0.0))*0.7)),0.0,1.0)
	var trail_x:=hover_move*34.0
	var body_xf:Transform2D=solved.get("body",Transform2D(0.0,Vector2(0.0,-184.0*len_sc)))
	var gaze:=float(solved.get("gaze",0.0))
	if id==8 and has_v3_group("leg"):
		var spread:=float(state.get("stride",0.0))*22.0+float(state.get("thrust",0.0))*28.0
		var phase:=wp/TAU
		if is_hover:
			var f_hip:=Vector2(24.0*bulk_sc,-184.0*len_sc)+hip_shift
			var b_hip:=Vector2(-24.0*bulk_sc,-184.0*len_sc)+hip_shift
			var f_foot:=Vector2(26.0*bulk_sc-trail_x+sin(t*2.4+0.6)*6.0,-18.0*len_sc+sin(t*2.4+1.0)*5.0)+hip_shift*0.6
			var b_foot:=Vector2(-30.0*bulk_sc-trail_x*1.25+sin(t*2.4-0.6)*7.0,10.0*len_sc+cos(t*2.4)*5.0)+hip_shift*0.6
			_v3_leg(f_hip,f_foot,0.18+0.12*hover_move,false,bulk_sc,len_sc)
			_v3_leg(b_hip,b_foot,0.22+0.14*hover_move,true,bulk_sc,len_sc)
		else:
			var front:=_v3_step_at(phase,walk,false,bulk_sc)
			var back:=_v3_step_at(phase,walk,true,bulk_sc)
			front.x+=spread
			back.x-=spread
			for ft in [front,back]:
				var ground_y:=6.0 if ft==back else -2.0
				var lift_h:=maxf(0.0,ground_y-ft.y)
				var shadow_a:=clampf(0.88-lift_h*0.022,0.18,0.88)
				canvas.glow(Vector2(ft.x+16.0*bulk_sc,ground_y),72.0*bulk_sc,Color(0.0,0.0,0.0,shadow_a),0.128)
			var f_hip:=body_xf*Vector2((27.0-5.0*gaze)*bulk_sc,-4.0)
			var b_hip:=body_xf*Vector2((-27.0+5.0*gaze)*bulk_sc,-4.0)
			_v3_leg(f_hip,Vector2(front.x,front.y),front.z,false,bulk_sc,len_sc)
			_v3_leg(b_hip,Vector2(back.x,back.y),back.z,true,bulk_sc,len_sc)
			if float(state.get("stomp",0.0))>0.1:
				canvas.glow(Vector2(front.x,front.y-56.0),63.0,Color(1.0,0.61,0.1,0.58))
		PartVfx.draw_player_organ_ambient(canvas,root,5,id,Vector2(36.0*bulk_sc,-64.0*len_sc)+hip_shift*0.6,-PI*0.75,t,0.92,bool(state.get("mild_gore",false)))
		at()
		joints[5]=Vector2(24.0*bulk_sc,-68.0*len_sc)+hip_shift*0.7 if is_hover else Vector2(38.0*bulk_sc,-57.0*len_sc)
		return
	var limb=id if has_custom_leg else "boot"
	var data=PIECES[limb]
	var tex:=_sheet_of(data[0])
	if tex==null:return
	var src:Rect2=data[1]
	# 素材脚底到髋关节的实际向量，倾角随步幅变化，髋部始终接在腰带下。
	var axis=Vector2(-33,-476) if id==9 else (Vector2(9,-485) if id==8 else (Vector2(0,-src.size.y*0.88) if id in [64,65,37,36,66,71,67,68,69,70] else Vector2(18,-445)))
	var width_scale=(.376 if id==9 else (.39 if id==8 else (155.0/maxf(1.0,src.size.x) if id in [64,65,37,36,66,71,67,68,69,70] else .432)))*sqrt(bulk_sc)
	var spread:=float(state.get("stride",0.0))*22.0+float(state.get("thrust",0.0))*28.0
	var leg_phase:=wp/TAU
	for side in [1,-1]:
		var pivot:Vector2
		var hip:Vector2
		var lift_h:=0.0
		var near_leg:bool=(side==-1)
		if is_hover:
			hip=Vector2((side*24.0+4.0)*bulk_sc,-184.0*len_sc)+hip_shift
			if side==1:
				pivot=Vector2(26.0*bulk_sc-trail_x+sin(t*2.4+0.6)*6.0,-24.0*len_sc+sin(t*2.4+1.0)*5.0+(6.0 if id==8 else 0.0))+hip_shift*0.6
			else:
				pivot=Vector2(-30.0*bulk_sc-trail_x*1.25+sin(t*2.4-0.6)*7.0,6.0*len_sc+cos(t*2.4)*5.0+(6.0 if id==8 else 0.0))+hip_shift*0.6
			lift_h=16.0
		else:
			var step_v:=_v3_step_at(leg_phase,walk,near_leg,bulk_sc)
			var base_y:=6.0 if near_leg else -2.0
			lift_h=maxf(0.0,base_y-step_v.y)
			var shadow_a:=clampf(0.84-lift_h*0.022,0.16,0.84)
			canvas.glow(Vector2(step_v.x+side*spread+12.0*bulk_sc,base_y),64.0*bulk_sc,Color(0.0,0.0,0.0,shadow_a),0.128)
			pivot=Vector2(step_v.x+side*spread,step_v.y+(8.0 if id==8 else 0.0))
			var hip_z:=_z_off(-16.0 if side==1 else 8.0) if (id in [-1,8]) else Vector2.ZERO
			hip=body_xf*Vector2((side*26+4)*bulk_sc,-6.0)+hip_z
		var stretch=(hip-pivot).length()/axis.length()
		var scale_xy=Vector2(width_scale,stretch)
		# 行走时顺着髋部到脚底的向量转动，并叠加 2x6 柔韧屈膝拱弯
		var angle=(axis*scale_xy).angle_to(hip-pivot)
		var leg_tint:=Color("bea999") if side==1 else Color.WHITE
		var lift_ratio:=clampf(lift_h/28.0,0.0,1.0)
		var knee_bulge:float
		if id==65:
			# 履带机械腿为硬表面刚体，不做软体折弯
			knee_bulge=0.0
		elif id in [9,36,37,64,66,68,70]:
			# 原画已带反关节/弯曲造型，仅施加轻度柔韧微弯避免二次 Z 字死折
			knee_bulge=(3.5+6.5*lift_ratio+4.0*walk)*(1.0 if not is_hover else 0.65)
		else:
			knee_bulge=(9.0+13.0*lift_ratio+8.0*walk)*(1.0 if not is_hover else 0.7)
		if bool(state.get("depth_25d",true)) and knee_bulge>0.5:
			_draw_leg_mesh_bend(tex,src,data[2],pivot,angle,scale_xy,knee_bulge,leg_tint)
		else:
			at(pivot,angle,scale_xy)
			canvas.draw_texture_rect_region(tex,Rect2(src.position-data[2],src.size),src,leg_tint)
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
	return _attack_curve_static(age, dur)

func _live_boost() -> float:
	var p_n: float = clampf(float(state.get("pressure", 0.0)) / 100.0, 0.0, 1.0)
	return 1.0 + p_n * 0.55 + (0.28 if bool(state.get("combat", false)) else 0.0)

func chest(id,waist,len_sc=1.0,bulk_sc=1.0,is_hover:bool=false,solved:Dictionary={}):
	var c2:Vector3=solved.get("c2",_attack_curve(float(state.get("slot2_age",-1.0)),0.42))
	var swell:=1.0+c2.y*0.12-c2.x*0.05
	var tilt:=float(solved.get("tilt",0.0))
	var mid:Vector2=solved.get("chest_mid",waist+Vector2((14.0 if is_hover else 22.0)*bulk_sc+c2.y*8.0,(-98.0 if is_hover else -84.0)*len_sc)+(_z_off(14.0) if (not is_hover and id==4) else Vector2.ZERO))
	var frame_seed=str(state.get("gene_seeds",{}).get("frame",""))
	if state.get("hunter") != null:
		state.hunter.torso(self,solved,id)
	elif is_hover and has_piece("hover_chassis"):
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
		var suit_sc:float=.427*maxf(bulk_sc,lerpf(1.0,len_sc,.55))
		var suit_scale:=Vector2(suit_sc*(0.96+0.04*cos(yaw*1.3)),suit_sc*(1.0+0.012*sin(t*2.3)))
		if has_v3_group("torso") and has_v3_group("arm"):
			_v3_paint("suit_clean",V3_WAIST,waist,tilt+yaw*0.03,suit_scale)
		else:
			piece_xy("suit",waist,suit_scale,tilt+yaw*0.04)
	_shoulder_plates(waist,bulk_sc,len_sc,1,is_hover)
	var torso_root:=root
	if state.has("install"):
		root=state.install.layer(root,2,mid)
		at()
	var organ_sc:float=.79 if state.get("hunter") != null else (0.88 if is_hover else 1.0)
	if id>=0:
		# 胸腔器官与躯干之间的接触阴影
		canvas.glow(mid+Vector2(-4.0,10.0),54.0*bulk_sc*organ_sc,Color(0.0,0.0,0.0,0.42),1.1)
	if id==4:
		var c4_sc:float=.262*bulk_sc*organ_sc
		piece_xy(4,mid,Vector2(c4_sc*(0.93+0.07*cos(yaw*1.5)),c4_sc*(1.0+0.015*sin(t*3.0))),tilt+yaw*0.05)
		var heat=state.get("heat",0.)
		canvas.glow(mid+Vector2(0,13),52*organ_sc,Color(1,.56,.06,.36+.14*sin(t*6)+.45*heat))
		for j in [-1,1]:
			var pin=mid+Vector2(j*22*organ_sc,5+sin(t*5+j)*7).rotated(tilt)
			canvas.ln(pin,pin+Vector2(0,11).rotated(tilt),LIGHT,4)
		PartVfx.draw_steam_vent(canvas,root,mid+Vector2(-34*organ_sc,-36*organ_sc).rotated(tilt),-PI*0.62+tilt,float(t),0.12,(1.05+float(heat)*0.55)*_live_boost(),organ_sc*0.92)
		PartVfx.draw_steam_vent(canvas,root,mid+Vector2(34*organ_sc,-36*organ_sc).rotated(tilt),-PI*0.38+tilt,float(t),0.62,(1.05+float(heat)*0.55)*_live_boost(),organ_sc*0.92)
		PartVfx.draw_embers(canvas,root,mid+Vector2(0,12*organ_sc).rotated(tilt),float(t),0.28,(0.9+float(heat)*0.6)*_live_boost(),organ_sc*0.85)
		at()
	elif id==5:
		var pulse5:float=1.0+0.032*sin(t*3.2)+0.05*c2.y
		var sc5:float=.31*float(bulk_sc)*organ_sc
		for j in 3:
			var base=mid+Vector2((26-j*16)*organ_sc,18).rotated(tilt)
			tendril(base,base+Vector2(43+sin(t+j)*25,50+j*9),j,7.)
		piece_xy(5,mid,Vector2(sc5*(0.93+0.07*cos(yaw*1.4))*pulse5,sc5*(2.0-pulse5)),tilt+yaw*0.04)
		for j in 6:
			var p=mid+Vector2((1 if j%2 else -1)*(24-3*(j/2))*organ_sc,((j/2)*21-15)*organ_sc).rotated(tilt)
			var amount=.38+.26*sin(4*t+j)
			canvas.glow(p,22,Color(1,.18,.27,amount))
			if j<state.get("eggs",0):eye(p,6,j*.23)
		PartVfx.draw_player_organ_ambient(canvas,root,2,id,mid+Vector2(0,-14*organ_sc).rotated(tilt),-PI*0.5+tilt,t,0.95+c2.y*0.5,bool(state.get("mild_gore",false)))
		at()
	elif id in [46,45,47,29,50,30,48,31,32,49] and has_piece(id):
		var t_sc:=.36 if id==46 else (.12 if id==49 else .20)
		var is_organic_chest:bool=id in [29,45,48,49,50,32]
		var beat:=0.035*sin(t*(4.2 if is_organic_chest else 2.6))+0.02*sin(t*8.4 if is_organic_chest else t*5.2)
		var base_sc:float=t_sc*float(bulk_sc)*swell*organ_sc
		var chest_sx:=base_sc*(0.93+0.07*cos(yaw*1.5))*(1.0+beat)
		var chest_sy:=base_sc*(1.0-beat*0.65+0.025*c2.y)
		var chest_rot:=tilt+yaw*0.045+(0.022*sin(t*2.4) if is_organic_chest else 0.0)
		piece_xy(id,mid,Vector2(chest_sx,chest_sy),chest_rot)
		var press_glow:=clampf(float(state.get("pressure",0.0))*0.01,0.0,1.0)
		var glow_col:=Color(0.45,0.92,1.0,0.22+0.20*press_glow) if id==30 else (Color(1.0,0.82,0.36,0.24+0.20*press_glow) if id in [31,47] else (Color(0.58,0.95,0.52,0.22+0.18*press_glow) if id in [48,50] else Color(1.0,0.42,0.28,0.20+0.22*press_glow)))
		canvas.glow(mid,42.0*bulk_sc*organ_sc*(1.0+0.12*sin(t*3.6)),glow_col)
		if c2.y>0.1:canvas.glow(mid,64*bulk_sc,Color(1,.58,.24,c2.y*.45))
		PartVfx.draw_player_organ_ambient(canvas,root,2,id,mid+Vector2(0,-10*organ_sc).rotated(tilt),-PI*0.5+tilt,t,1.0+c2.y*0.5,bool(state.get("mild_gore",false)))
		at()
	if state.has("install"):
		root=torso_root
		at()
	joints[2]=mid

func _draw_twin_gun(wrist:Vector2,forearm_angle:float,attack:Vector3):
	# Local pixels in the 895 x 449 crop. Both barrel mouths share the collar transform.
	var collar:=Vector2(58,300)
	var size:=0.205*(1.0+0.045*attack.y-0.025*attack.x)
	var scale_xy:=Vector2(size*(0.94+0.06*cos(yaw)),size)
	var aim:=clampf(0.29+0.15*(forearm_angle+0.76)-0.18*attack.y+0.08*attack.z,-0.08,0.44)
	var xf:=Transform2D(aim,scale_xy,0,wrist)
	var crop:Rect2=PIECES[44][1]
	var pivot:Vector2=PIECES[44][2]-crop.position
	piece_xy(44,xf*(pivot-collar),scale_xy,aim)
	for mouth in [Vector2(845,74),Vector2(854,214)]:
		PartVfx.draw_muzzle_smoke(canvas,root,xf*(mouth-collar),aim-0.09,float(t),mouth.y*.01,attack.y,.54*_live_boost())
	at()

func side_arm(id,shoulder,fx,arm_pose:Dictionary={}):
	var ap:Dictionary=arm_pose if not arm_pose.is_empty() else _compute_off_arm_pose(id,shoulder,state,t)
	var guard:float=ap.guard
	var c1:Vector3=ap.c1
	var show_hand:bool=(id<0)
	if state.get("hunter") != null:
		state.hunter.arm(self,ap.shoulder,ap.elbow,ap.wrist,true,show_hand,false)
	else:
		_v3_arm(ap.shoulder,ap.upper,ap.lower,show_hand,true,float(ap.flex),1.0)
	var wrist:Vector2=ap.wrist
	var angle:float=ap.lower
	var arm_root:=root
	if state.has("install"):
		root=state.install.layer(root,1,wrist)
		at()
	if id>=0 and id!=2:
		canvas.glow(wrist+Vector2(-4.0,4.0),24.0,Color(0.0,0.0,0.0,0.34),1.0)
	if id==2:
		var center:Vector2=ap.center
		if guard>.035:canvas.piston(wrist,center,21)
		var saw_rev:=PartVfx.rev_pulse(t,3.1,0.42)
		var spin_ang:float=t*0.18+float(state.get("counter",0.0))*2.2+float(saw_rev.rev)*1.15
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var s_xf=root*Transform2D(spin_ang,Vector2.ONE*(1.25+guard*.35),0,center)
			OrganDraw.draw_shield_hybrid(canvas,app,t,guard,s_xf)
			at()
		else:
			var sh_sc:float=.33+guard*.07
			var saved_root:=root
			root=root*Transform2D(0.0,Vector2(0.955-0.14*guard+0.035*clampf(yaw/0.46,-1.0,1.0),1.0),0.0,center+saw_rev.jitter*2.2)
			piece(2,Vector2.ZERO,sh_sc,spin_ang)
			root=saved_root
			at()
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
		if float(saw_rev.rev)>0.08 or guard>0.15:
			var spark_a:float=float(t)*8.0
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
		var t_col:=Color("76f5a4") if style in ["fungi","insect"] else Color("ff6c82")
		PartVfx.draw_spores(canvas,root,wrist+Vector2(6.0,42.0),float(t),0.31,t_col,0.85*_live_boost(),0.86,bool(state.get("mild_gore",false)))
		at()
	elif id==22:
		var p22:=wrist+Vector2(10.0,12.0)
		if not PartVfx.draw_animated_pincer(canvas,root,p22,.23*(1.0+c1.y*0.14),angle-.22-c1.y*0.24,float(t),0.55,c1.y):
			if has_piece(22):piece(22,p22,.20*(1.0+c1.y*0.14),angle-.22-c1.y*0.24)
		at()
	elif id==18:
		var p18:=wrist+Vector2(14.0,16.0)
		if not PartVfx.draw_animated_maw(canvas,root,p18,.185*(1.0+c1.y*0.12),angle-.18-c1.y*0.22,float(t),0.48,c1.y,bool(state.get("mild_gore",false))):
			if has_piece(18):piece(18,p18,.17*(1.0+c1.y*0.12),angle-.18-c1.y*0.22)
		at()
	elif id==43:
		var p43:=wrist+Vector2(10.0,14.0)
		if not PartVfx.draw_animated_pliers(canvas,root,p43,.21*(1.0+c1.y*0.14),angle-.20-c1.y*0.24,float(t),0.36,c1.y,_live_boost()):
			if has_piece(43):piece(43,p43,.20*(1.0+c1.y*0.14),angle-.20-c1.y*0.24)
		at()
	elif id==44 and has_piece(id):
		_draw_twin_gun(wrist,angle,c1)
	elif id in [40,20,19,41,21,42] and has_piece(id):
		var off_sc:=.21*(1.0+c1.y*0.14-c1.x*0.05)
		var off_rot:=angle-.22+0.20*c1.x-c1.y*0.26+0.08*c1.z+0.03*sin(t*2.6)
		var off_pos:=wrist+Vector2(8.0,10.0 if id in [19,40,41] else 4.0)
		if id==21:
			if not state.get("porcelain",false):
				var sh_guard:=maxf(guard,c1.y*0.85)
				off_sc=.23*(1.0+sh_guard*0.14)
				off_rot=angle-.20+0.12*sin(t*2.1)
				piece_xy(id,wrist+Vector2(18.0*sh_guard,0.0),Vector2(off_sc*(0.92-0.10*sh_guard+0.06*cos(yaw*1.4)),off_sc),off_rot)
		elif id==19 and bool(state.get("depth_25d",true)):
			var sc19:=0.25*(1.0+c1.y*0.14-c1.x*0.05)
			var p19:=wrist+Vector2(18.0,6.0)
			_draw_mesh_deform_piece(19,p19,Vector2(sc19*(0.94+0.06*cos(yaw)),sc19),angle-0.05+0.18*c1.x-0.28*c1.y,20.0+c1.y*26.0,5.2,5.2,0,20.0*c1.x-32.0*c1.y)
		else:
			piece_xy(id,off_pos,Vector2(off_sc*(0.94+0.06*cos(yaw)),off_sc),off_rot)
		if not (id==21 and state.get("porcelain",false)):
			PartVfx.draw_player_organ_ambient(canvas,root,1,id,wrist+Vector2.from_angle(angle-.35)*36.0,angle-.35,float(t),(1.0+c1.y*0.6)*_live_boost(),bool(state.get("mild_gore",false)))
		at()
	if state.has("install"):
		root=arm_root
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

func weapon(id,shoulder,fx,arm_pose:Dictionary={}):
	var ap:Dictionary=arm_pose if not arm_pose.is_empty() else _compute_main_arm_pose(id,shoulder,fx,state,t)
	var reach:float=ap.reach
	var slash:float=ap.slash
	var c0:Vector3=ap.c0
	var is_thrust:bool=ap.is_thrust
	var is_slash:bool=ap.is_slash
	var is_whip:bool=ap.is_whip
	var is_cannon:bool=ap.is_cannon
	var is_stitch:bool=ap.is_stitch
	var bare_hand:bool=bool(state.get("unarmed",false))
	var skip_fore:bool=is_stitch
	var hand:Vector2=_v3_arm(ap.shoulder,ap.upper,ap.lower,bare_hand,false,float(state.get("arm_flex",0.0)),1.0,skip_fore)
	var angle:float=ap.weapon_angle
	if bare_hand or (id==0 and state.get("bore",false)):
		joints[0]=hand
		return
	var wep_root:=root
	if state.has("install"):
		root=state.install.layer(root,0,hand)
		at()
	if id==0:
		var eff_reach:=maxf(reach,c0.y*0.72)
		if state.has("chuck_angle"):
			angle=state.chuck_angle
			eff_reach=reach
		var lb:float=_live_boost()
		var rev_info:=PartVfx.rev_pulse(float(t),clampf(2.8/sqrt(lb),1.6,2.9),0.3)
		var eff_rev:=clampf(maxf(0.20*lb,maxf(float(rev_info.rev),maxf(eff_reach,c0.y))),0.0,1.0)
		var ext:float=eff_reach*float(state.get("extension",0.0))-26.0*c0.x
		if state.has("chuck_angle"):ext=eff_reach*float(state.extension)
		var base:=hand+Vector2.from_angle(angle)*maxf(8.0,ext)
		if eff_reach>0.001 or ext>8.5:_v3_telescopic_shaft(hand,base,24.0+eff_reach*14.0)
		var size:=(.33 if state.get("combat",false) else .305)+eff_reach*.54
		var app=fx.get("appearance",{})
		if app is Dictionary and not app.is_empty():
			var tip_anchor=base+Vector2.from_angle(angle)*size*225.
			var d_xf=root*Transform2D(angle,Vector2.ONE*(size*3.1),0,tip_anchor)
			OrganDraw.draw_drill_hybrid(canvas,app,t,clampf(.22+eff_reach*.75,0.,1.),true,d_xf)
			at()
		else:
			var rev_off:Vector2=rev_info.jitter*(3.5*eff_rev)+Vector2.from_angle(angle)*(float(rev_info.surge)*7.5*eff_rev)
			piece_xy(0,base+rev_off,Vector2(size*(0.96+0.06*cos(yaw)),size),angle-PI)
			PartVfx.draw_drill_rev(canvas,root,base+rev_off,angle,size*680.0,eff_rev,float(t),0.3,size*2.4,fx.get("branch","")=="pierce_burn_3")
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
		var eff_slash:=maxf(slash,c0.y)
		var b_sc:float=blade_size+.18*eff_slash
		piece_xy(1,hand,Vector2(b_sc*(0.95+0.05*cos(yaw)),b_sc),rest+0.52*c0.x-eff_slash*1.42+0.16*c0.z+.04*sin(t*2))
		PartVfx.draw_player_organ_ambient(canvas,root,0,1,hand+Vector2.from_angle(angle)*56.0,angle,t,0.95+eff_slash*0.5,bool(state.get("mild_gore",false)))
		at()
	elif id==11 and has_piece(11):
		var ram_base=hand+Vector2.from_angle(angle)*maxf(4.0,maxf(reach,c0.y)*86.0-18.0*c0.x)
		if hand.distance_to(ram_base)>4.5:
			_v3_telescopic_shaft(hand,ram_base,20.0)
		var r_sc:float=.46+maxf(reach,c0.y)*.20
		piece_xy(11,ram_base,Vector2(r_sc*(0.95+0.05*cos(yaw)),r_sc),angle-.26-c0.y*0.18)
		PartVfx.draw_player_organ_ambient(canvas,root,0,11,ram_base+Vector2.from_angle(angle)*52.0,angle,t,1.0+c0.y*0.6,bool(state.get("mild_gore",false)))
		at()
	elif id==39 and has_piece(39):
		var lb39:float=_live_boost()
		var saw_ang:float=angle-.22+0.42*c0.x-c0.y*1.15+.06*sin(float(t)*4.0)
		var s39_sc:=.40+c0.y*.10
		piece_xy(39,hand,Vector2(s39_sc*(0.94+0.06*cos(yaw)),s39_sc),saw_ang)
		PartVfx.draw_animated_gear_saw(canvas,root,hand,.42+c0.y*.12,saw_ang,float(t),0.45,c0.y,lb39)
		at()
	elif id in [14,16,10,38,13,15,12,17] and has_piece(id):
		var extra_off:=Vector2.ZERO
		var extra_rot:=0.0
		var extra_sc:=1.0
		var cs_rev:=0.0
		var lbw:float=_live_boost()
		if id==10:
			var cr:=PartVfx.rev_pulse(float(t),clampf(2.7/sqrt(lbw),1.5,2.8),0.18)
			cs_rev=clampf(maxf(0.26*lbw,maxf(float(cr.rev),c0.y)),0.0,1.0)
			extra_off+=cr.jitter*(3.2*cs_rev)
		if is_slash:
			extra_rot=0.48*c0.x-1.12*c0.y+0.15*c0.z+(sin(t*48.0)*0.08*maxf(c0.y,cs_rev*0.6) if id==10 else 0.0)
			extra_sc=1.0+0.24*c0.y
		elif is_thrust:
			extra_off+=Vector2.from_angle(angle)*maxf(4.0,58.0*c0.y-14.0*c0.x)
			if extra_off.length()>4.5:
				_v3_telescopic_shaft(hand,hand+extra_off,18.0)
			extra_sc=1.0+0.20*c0.y
		elif is_whip:
			# 腐肉鞭触底座牢锁腕口，不脱腕悬空
			extra_off+=Vector2.from_angle(angle)*(6.0*c0.y-4.0*c0.x)
			extra_rot=0.58*c0.x-0.78*c0.y
			extra_sc=1.0+0.18*c0.y
		elif is_cannon:
			extra_off+=-Vector2.from_angle(angle)*(18.0*c0.y)
			extra_rot=-0.30*c0.y+0.10*c0.z
			extra_sc=1.0+0.16*c0.y
			if c0.y>0.15:
				canvas.glow(hand+Vector2.from_angle(angle)*65.0,58.0*c0.y,Color(0.55,0.92,1.0,c0.y*0.72) if id==13 else Color(1.0,0.74,0.34,c0.y*0.72))
		elif is_stitch:
			extra_off+=Vector2(sin(t*28.0)*10.0*c0.y,-6.0*c0.y)
			extra_rot+=0.18
			if c0.y>0.1:
				canvas.glow(hand,48.0*c0.y,Color(0.55,0.95,0.78,c0.y*0.55))
		var w_sc:=(.24+reach*.08)*extra_sc
		if id==14 and bool(state.get("depth_25d",true)):
			_draw_mesh_deform_piece(14,hand+extra_off,Vector2(w_sc*(0.94+0.06*cos(yaw)),w_sc),angle-.28+extra_rot,42.0+c0.y*52.0,4.6,5.8,0,42.0*c0.x-58.0*c0.y)
		elif id==10:
			if state.get("torch",false):extra_rot=clampf(extra_rot,-.28,.18)
			at(hand+extra_off,angle-.28+extra_rot,Vector2(w_sc*(.94+.06*cos(yaw)),w_sc))
			var saw=PIECES[id]
			_draw_saw(canvas,_sheet_of(saw[0]),saw[1].position-saw[2],float(t),float(state.get("slot0_age",-1.)))
		else:
			if id==12 and state.get("optic",false):extra_rot=clampf(extra_rot,-.18,.12)
			piece_xy(id,hand+extra_off,Vector2(w_sc*(0.94+0.06*cos(yaw)),w_sc),angle-.28+extra_rot)
		if id in [12, 16]:
			PartVfx.draw_muzzle_smoke(canvas,root,hand+extra_off+Vector2.from_angle(angle-.28+extra_rot)*92.0,angle-.28+extra_rot,float(t),0.44,c0.y,0.96*lbw)
			PartVfx.draw_player_organ_ambient(canvas,root,0,id,hand+extra_off+Vector2.from_angle(angle)*58.0,angle,float(t),(0.85+c0.y*0.6)*lbw,bool(state.get("mild_gore",false)))
		elif id!=10:
			PartVfx.draw_player_organ_ambient(canvas,root,0,id,hand+extra_off+Vector2.from_angle(angle)*58.0,angle,float(t),(1.0+c0.y*0.6)*lbw,bool(state.get("mild_gore",false)))
		at()
	else:
		var claw_pos: Vector2 = hand + Vector2(22.0 * c0.y - 10.0 * c0.x, -4.0 * c0.y)
		var claw_ang: float = angle + 0.36 * c0.x - 0.88 * c0.y
		if not PartVfx.draw_animated_claw(canvas, root, claw_pos, .25 + 0.08 * c0.y, claw_ang, t, 0.15, c0.x, c0.y):
			piece("claw", claw_pos, .24 + 0.08 * c0.y, claw_ang)
		at()
	if state.has("install"):
		root=wep_root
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
	v3_max_seam=0.0
	PartVfx.mild_gore=bool(pose.get("mild_gore",false))
	var solved:=compute_pose(parts,feet,zoom,seconds,target,pose,effects)
	var seeds=pose.get("gene_seeds",{})
	var frame_seed:String=solved.frame_seed
	var dermal_seed=str(seeds.get("dermal",""))
	var gland_seed=str(seeds.get("gland",""))
	var len_sc:float=solved.len_sc
	var bulk_sc:float=solved.bulk_sc
	var skel:String=solved.skel
	var drider:bool=solved.drider
	var is_hover:bool=solved.is_hover
	var depth_on:bool=solved.depth_on
	root=solved.base_root
	look=solved.look
	yaw=solved.yaw
	at()
	if is_hover:
		canvas.glow(Vector2.ZERO,(132.0-sin(t*2.4)*10.0)*bulk_sc,Color(0,.055,.05,.65),.11)
		at(Vector2(0,-4),0.0,Vector2(1.0,0.22))
		canvas.glow(Vector2.ZERO,136.0*bulk_sc,Color(0.38,0.88,0.82,0.34+0.08*sin(t*3.0)),0.76)
		canvas.ring(Vector2.ZERO,88.0*bulk_sc,Color(0.88,0.80,0.54,0.62+0.10*sin(t*2.4)),3.8)
		canvas.ring(Vector2.ZERO,56.0*bulk_sc,Color(0.45,0.95,0.88,0.54+0.10*sin(t*3.0)),2.6)
		at()
		PartVfx.draw_hover_aura(canvas,root,Vector2(0.0,-10.0),bulk_sc,float(t))
		at()
		root=solved.root
		look=solved.look
		at()
	else:
		canvas.glow(Vector2(12.0,4.0),168.0*bulk_sc,Color(0.0,0.03,0.03,0.88),0.12)
	var waist:Vector2=solved.hip
	var tilt:float=solved.tilt
	var hunter=pose.get("hunter")
	if hunter != null and hunter.get("leg_bind") is Dictionary:
		hunter.leg_bind.clear()
	if hunter != null and pose.human_legs:
		hunter.lower(self,solved)
	elif is_hover:
		legs(parts[5],len_sc,bulk_sc,true,Vector2(waist.x,waist.y-float(solved.waist_y)),effects.get(5,{}),solved)
	elif drider:
		_draw_drider_lower(parts,len_sc,bulk_sc,pose)
	else:
		legs(parts[5],len_sc,bulk_sc,false,Vector2.ZERO,effects.get(5,{}),solved)
	var neck:Vector2=solved.neck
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
	if hunter != null:
		if parts[4]<0:hunter.body_layer(self,"tank",solved)
		hunter.body_layer(self,"spine",solved)
	elif not is_hover and str(pose.get("body","diver"))!="embryo":
		if depth_on and skel=="humanoid":
			_draw_scarf_mesh(neck,tilt)
		else:
			piece("scarf",neck,.417,.31+.072*sin(t*2))
	var back:Vector2=solved.back
	var c4:=_attack_curve(float(pose.get("slot4_age",-1.0)),0.42)
	var back_rot:float=solved.back_lag_rot
	# Optional F9 installation transforms affect art only, never solved joints.
	var actor_root:=root
	if pose.has("install"):
		root=pose.install.layer(root,4,back)
		at()
	if parts[4]>=0:
		canvas.glow(back+Vector2(14.0,6.0),52.0*bulk_sc,Color(0.0,0.0,0.0,0.38),1.05)
	if parts[4]==7:
		var recoil:float=maxf(float(pose.get("rocket",0.)),c4.y)
		var b7_sc:float=.365*(1.0+recoil*.09)
		piece_xy(7,back-Vector2(10*recoil,0),Vector2(b7_sc*(0.94+0.06*cos(yaw*1.4)),b7_sc),back_rot+recoil*.22)
		if recoil>0:canvas.glow(back-Vector2(31,55),61,Color(1,.68,.13,recoil))
		PartVfx.draw_steam_vent(canvas,root,back+Vector2(-24,-46),-PI*0.64,float(t),0.41,(0.72+recoil*0.7)*_live_boost(),0.78)
		at()
	elif parts[4] in [24,59,23,60,61,63,25,26,62,27,28] and has_piece(parts[4]):
		var b_id:int=int(parts[4])
		var b_sc:=.48 if b_id in [24,59] else (.14 if b_id==26 else .22)
		var yaw_sq:=0.93+0.07*cos(yaw*1.4)
		var b_pos:=back+Vector2(18.0-10.0*c4.y,-18.0-6.0*c4.y).rotated(tilt)
		var b_rot:=back_rot+0.07-c4.y*0.24
		var b_sx:=b_sc*bulk_sc*(1.0+c4.y*0.14)*yaw_sq
		var b_sy:=b_sc*bulk_sc*(1.0+c4.y*0.14)
		if b_id in [24,26,62,63]:
			# 翼 / 鳍 / 浮伞：周期扇动摆幅与柔韧伸展
			var flap:=sin(t*3.6-0.55)
			if b_id==62:
				b_pos+=Vector2(4.0,10.0)
				# 浮伞背脊连接软管，消除悬空贴片感
				canvas.ln(back+Vector2(10.0,0.0),b_pos,DARK,8.0)
				canvas.ln(back+Vector2(10.0,0.0),b_pos,Color("4ea8b0"),4.0)
			b_rot+=0.08*flap-0.14*c4.y
			b_sx*=1.0+0.025*flap
			b_sy*=1.0-0.02*flap
		elif b_id in [23,60,61]:
			# 飞弹荚 / 虹吸管 / 余烬烟囱：重物惯性滞后与齐射后坐
			b_pos+=Vector2(-8.0*c4.y,4.0*c4.x)
			b_rot+=0.03*sin(t*2.4-0.6)+0.16*c4.y
		elif b_id==27:
			# 圣光眼轮阵列：连续慢旋 + 呼吸脉动
			b_rot=t*0.35+c4.y*0.65
			var halo_p:=1.0+0.04*sin(t*3.0)
			b_sx*=halo_p
			b_sy*=halo_p
		else:
			# 囊 / 壳 / 育婴背囊（25,28,59）：呼吸搏动与惯性微摆
			var sac_p:=1.0+0.035*sin(t*3.2-0.4)
			b_rot+=0.04*sin(t*2.6-0.5)
			b_sx*=sac_p
			b_sy*=2.0-sac_p
		if b_id in [24,62,63] and depth_on:
			var r_side:=2 if b_id==62 else 1
			var b_amp:=(18.0+c4.y*16.0) if b_id==62 else (16.0+c4.y*16.0)
			var b_freq:=3.2 if b_id==62 else (3.6 if b_id==24 else 4.0)
			var b_bias:=(10.0*sin(t*2.1)) if b_id==62 else (-14.0*c4.y)
			_draw_mesh_deform_piece(b_id,b_pos,Vector2(b_sx,b_sy),b_rot,b_amp,b_freq,4.6,r_side,b_bias)
		else:
			piece_xy(b_id,b_pos,Vector2(b_sx,b_sy),b_rot)
	if parts[4]>=0:
		PartVfx.draw_player_organ_ambient(canvas,root,4,parts[4],back+Vector2(-10,-32),-PI*0.65,t,1.0+c4.y*0.6,bool(pose.get("mild_gore",false)))
		at()
	if pose.has("install"):
		root=actor_root
		at()
	joints[4]=back
	var shoulder:Vector2=solved.shoulder
	var off_shoulder:Vector2=solved.off_shoulder
	if pose.get("arm_detached",false):
		joints[0]=shoulder
		socket(shoulder,31)
	else:
		if pose.get("arm_actions",{}).has(0):
			var ap:Dictionary=solved.main_arm
			pose.arm_actions[0].graft_arm(self,shoulder,ap.elbow,ap.wrist,parts[0]==0,Color.WHITE,0)
			joints[0]=ap.wrist
			at()
		elif hunter != null and pose.hunter_knife:
			hunter.knife(self,solved.main_arm)
		elif pose.get("grip_preview") != null:
			pose.grip_preview.draw(self,solved.main_arm)
		else:
			weapon(parts[0],shoulder,effects.get(0,{}),solved.main_arm)
	chest(parts[2],waist,len_sc,bulk_sc,is_hover,solved)
	if pose.has("install"):
		root=pose.install.layer(root,3,neck)
		at()
	# The collar and notched fastener stay attached across torso swaps (hidden for relic heads with own brass collar).
	var head_kind=str(pose.get("head","helmet"))
	var has_mutant_collar=(frame_seed in ["seed_fetal_coil","seed_chitin_limb"] and AberrationDraw.has_assets())
	if hunter == null and not is_hover and head_kind not in ["servo","twin"] and str(pose.get("body","diver"))!="embryo" and not has_mutant_collar:
		var collar_rot:=lerpf(tilt,float(solved.head_tilt),0.35)
		for band in [[34,"301919",6],[27,"8d261b",6],[5,"c64729",2]]:
			canvas.ln(neck+Vector2(-42,band[2]).rotated(collar_rot),neck+Vector2(38,band[2]+1).rotated(collar_rot),Color(band[1]),band[0])
	if head_kind in ["servo","twin"]:
		var saved_hroot:=root
		root=root*Transform2D(float(solved.head_tilt)*0.65,Vector2.ONE,0.0,neck)
		RibbonDraw.draw_forbidden_head(canvas,root,head_kind,Vector2.ZERO,t)
		root=saved_hroot
		at()
	elif parts[3] in [51,33,52,57,53,54,34,55,58,35,56] and has_piece(parts[3]):
		var h_sc:=.46 if parts[3]==51 else (.14 if parts[3]==58 else .22)
		if hunter != null:h_sc*=.73
		var h_gaze:=float(solved.gaze)
		var h_pos:=neck+Vector2(4.0+3.0*h_gaze,-8.0).rotated(tilt)
		var h_scale:=Vector2(h_sc*bulk_sc*(0.94+0.06*cos(yaw*1.3)),h_sc*bulk_sc*(1.0+0.015*sin(t*2.4)))
		if parts[3]==51 and hunter!=null and pose.human_head:
			# Place the crown opening over the visible eye on the underlying hunter.
			var aperture:=Vector2(193,251)-(Vector2(PIECES[51][2])-PIECES[51][1].position)
			h_pos=solved.local_joints[3]-(aperture*h_scale).rotated(solved.head_tilt)
		canvas.glow(neck+Vector2(0.0,6.0),36.0*bulk_sc,Color(0.0,0.0,0.0,0.34),0.5)
		piece_xy(parts[3],h_pos,h_scale,float(solved.head_tilt))
		PartVfx.draw_player_organ_ambient(canvas,root,3,parts[3],h_pos+Vector2(8.0,-46.0).rotated(float(solved.head_tilt)),-PI*0.45+float(solved.head_tilt),t,0.9,bool(state.get("mild_gore",false)))
		at()
	elif hunter != null:
		if parts[3]==6:
			eye(solved.local_joints[3],7,0.)
	elif has_v3_group("head"):
		_v3_head(neck,float(solved.head_tilt),float(solved.gaze),float(solved.head_pitch),parts[3]==6,bulk_sc)
	else:
		var head_pos=neck+_z_off(16.0)
		piece_xy("helmet",head_pos,Vector2(0.445*(0.95+0.05*cos(yaw*1.3)),0.445),float(solved.head_tilt))
		if parts[3]==6:
			var visor_base=neck+_z_off(22.0)
			eye(visor_base+Vector2(36,-50),14,0.)
			eye(visor_base+Vector2(-9,-62),7,.23)
			eye(visor_base+Vector2(-3,-81),5,.15)
			var eye_p:Vector2=visor_base+Vector2(36,-50)
			PartVfx.draw_sniper_glint(canvas,root,eye_p,(look-eye_p).angle(),float(t),0.28,_live_boost())
			at()
	if pose.has("install"):
		root=actor_root
		at()
	joints[3]=solved.local_joints[3]
	if pose.get("arm_actions",{}).has(1):
		var ap:Dictionary=solved.off_arm
		pose.arm_actions[1].graft_arm(self,off_shoulder,ap.elbow,ap.wrist,false,Color.WHITE,1)
		joints[1]=ap.wrist
		at()
	else:
		side_arm(parts[1],off_shoulder,effects.get(1,{}),solved.off_arm)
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
		var mp=off_shoulder+Vector2(6.0*bulk_sc,-18.0*len_sc)
		var maw_press:=float(pose.get("pressure",0.0))
		if maw_press>1.5:maw_press*=0.01
		maw_press=clampf(maw_press,0.0,1.0)
		if AberrationDraw.has_assets():
			AberrationDraw.draw_shoulder_maw(canvas,root,mp,0.24*bulk_sc,t,maw_press,bool(pose.get("mild_gore",false)),-0.12)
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
	if hunter == null and not is_hover:
		canvas.rivet(neck+Vector2(-31,16),9)
	var ab_tier:=int(pose.get("aberration_tier",0))
	var want_seam:=bool(pose.get("seam_bridge",false))
	if AberrationDraw.has_assets() and (ab_tier>0 or want_seam):
		var seam_style:="sacred" if is_hover else ("chitin" if frame_seed=="seed_chitin_limb" else "flesh")
		var mild=bool(pose.get("mild_gore",false))
		var press=float(pose.get("pressure",0.0))
		if press>1.5:press*=0.01
		press=clampf(press,0.0,1.0)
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
	if pose.get("install") != null and hunter != null and bool(pose.get("install_in_draw",false)):
		pose.install.effects(canvas,self,hunter)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas=null

extends "res://ink.gd"

const Rig=preload("res://body_rig.gd")
const Diver=preload("res://diver.gd")
const HANDS=["空手","捕鲸斩刀","机械铆钉铳","触手长枪"]
const MINT=Color("93e8d7")
const GOLD=Color("dfbb82")
const PALE=Color("a3bcb9")
const EMPTY=[-1,-1,-1,-1,-1,-1]
const Registry=preload("res://organ_registry.gd")
# Slot zero is driven by the four hand samples. All other IDs are live organ art.
const SLOTS=[3,2,4,1,5]
const OPTIONS={
	3:[-1,33,51,52], 2:[-1,4,5,29], 4:[-1,7,24,27],
	1:[-1,2,22,19], 5:[-1,8,9,67]
}
const BASE_NAMES=["","人手","原装","人脸","原装","人腿"]
const PRESETS=[
	["初始猎人",1,EMPTY],
	["初次寄生",1,[-1,22,5,-1,-1,-1]],
	["蒸汽重装",2,[-1,2,4,33,7,8]],
	["深渊异化",3,[-1,19,29,52,24,9]]
]
const FIT_BUTTON=Rect2(1330,17,238,50)
const GRAFT_BUTTON=Rect2(792,17,210,50)
const REPLAY_BUTTON=Rect2(454,17,186,50)
const PANEL=Rect2(912,106,660,638)
var fitting:=false
var parts:Array=EMPTY.duplicate()
var hover_id:=-1
var rig=Rig.new()
var diver=Diver.new()
var font=SystemFont.new()
var layers=[]
var hand:=1
var coat:=true
var grafts:=true
var install=preload("res://body_install.gd").new()
var bones:=false
var mirrored:=false
var walking:=false
var paused:=false
var solo:=false
var seconds:=0.
var phase:=0.
var walk:=0.
var age:=-1.
var capture:=false
var playing:=false
var poses:=[]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	rig.load_body()
	for key in ["far","mid","front"]:
		var im:=Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/bell/depth/"+key+".png"))
		im.generate_mipmaps()
		layers.append(ImageTexture.create_from_image(im))

func _process(dt):
	if paused or capture:return
	seconds+=dt
	install.advance(dt)
	walk=move_toward(walk,1. if walking else 0.,dt*4.)
	phase=fposmod(phase+dt*5.8*walk,TAU)
	if playing:age=fposmod(age+dt,2.1)
	elif age>=0:
		age+=dt
		if age>.48:age=-1.
	queue_redraw()

func command(key):
	match key:
		KEY_ESCAPE:get_tree().change_scene_to_file("res://menu.tscn")
		KEY_TAB:
			fitting=not fitting
			hover_id=-1
		KEY_F1,KEY_F2,KEY_F3,KEY_F4:
			load_preset(key-KEY_F1)
		KEY_1,KEY_2,KEY_3,KEY_4:
			if hand!=key-KEY_1:
				hand=key-KEY_1
				change_slot(0)
		KEY_W:walking=not walking
		KEY_M:mirrored=not mirrored
		KEY_C:coat=not coat
		KEY_J:grafts=not grafts
		KEY_R:
			if has_implants():
				paused=false
				grafts=true
				replay()
		KEY_G:bones=not bones
		KEY_Z:
			solo=true if fitting else not solo
			fitting=false
		KEY_SPACE:paused=not paused
		KEY_ENTER:age=0.;paused=false
		KEY_A:
			playing=not playing
			age=0. if playing else -1.
			paused=false
	queue_redraw()

func has_implants()->bool:
	return hand>=2 or parts!=EMPTY

func change_slot(slot:int,delay:=0.):
	var id:int=hand if slot==0 else parts[slot]
	var active:=id>=2 if slot==0 else id>=0
	install.start(slot,id,active and grafts and not paused,delay)

func replay():
	var delay:=0.
	for slot in [2,4,5,1,0,3]:
		change_slot(slot,delay)
		if install.progress[slot]<1.:delay+=.095

func load_preset(index:int):
	var preset:Array=PRESETS[index]
	hand=preset[1]
	parts=preset[2].duplicate()
	coat=true
	replay()
	fitting=true
	hover_id=-1
	queue_redraw()

func preset_box(i:int)->Rect2:
	return Rect2(934+156*i,175,146,48)

func piece_box(row:int,col:int)->Rect2:
	return Rect2(1008+136*col,246+87*row,128,72)

func panel_input(p:Vector2,press:bool):
	hover_id=-1
	for i in PRESETS.size():
		if press and preset_box(i).has_point(p):
			load_preset(i)
			return
	for row in SLOTS.size():
		var slot:int=SLOTS[row]
		for col in OPTIONS[slot].size():
			if piece_box(row,col).has_point(p):
				hover_id=OPTIONS[slot][col]
				if press and parts[slot]!=hover_id:
					parts[slot]=hover_id
					change_slot(slot)
				queue_redraw()
				return
	queue_redraw()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		command(event.keycode)
	if event is InputEventMouseMotion and fitting:
		panel_input(event.position,false)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=event.position
		if FIT_BUTTON.has_point(p):
			command(KEY_TAB)
		elif GRAFT_BUTTON.has_point(p):
			command(KEY_J)
		elif REPLAY_BUTTON.has_point(p):
			command(KEY_R)
		elif fitting and PANEL.has_point(p):
			panel_input(p,true)
		elif p.y>=766:
			for i in 4:
				if button(i).has_point(p):command(KEY_1+i)
			for i in KEYS.size():
				if option(i).has_point(p):command(KEYS[i])
		else:command(KEY_ENTER)

func button(i:int)->Rect2:
	return Rect2(208+338*i,782,326,46)

const KEYS=[KEY_W,KEY_C,KEY_G,KEY_M,KEY_Z,KEY_A,KEY_SPACE,KEY_ESCAPE]
func option(i:int)->Rect2:
	return Rect2(36+i*192,841,182,44)

func text_at(x,y,txt,size,col,centered:=false):
	var width=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x if centered else 0.
	draw_string(font,Vector2(x-width*.5,y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func trace_chain(chain,xf:Transform2D,tint:Color):
	for i in chain.size():
		var p:Vector2=xf*chain[i]
		if i>0:
			ln(xf*chain[i-1],p,Color("08171b"),5.)
			ln(xf*chain[i-1],p,tint,2.)
	for point in chain:
		var p:Vector2=xf*point
		disk(p,6,Color("0c2326"))
		disk(p,3.5,tint)

func draw_actor(x:float,zoom:float,outer:bool,item:int,gear:Array=EMPTY):
	rig.coat=outer
	rig.graft_ids=gear if grafts else []
	var anim=install if grafts and is_same(gear,parts) and install.running else null
	rig.graft.install=anim
	rig.spec=item+1 if item>0 else int(outer)
	rig.leg_bind.clear()
	# Frog toes extend well past the sole marker as the rear leg leans forward.
	var ground:=739.
	if gear[5]==9:ground-=30.*zoom
	elif gear[5]==67:ground-=17.*zoom
	var origin:=Vector2(x,ground)
	var aim:=origin+Vector2(-530 if mirrored else 530,-290)*zoom
	# Helmets overlay the head. Only an anatomical replacement hides the face.
	var pose={"hunter":rig,"human_head":gear[3]!=52,"human_legs":gear[5]<0,"hunter_knife":true,
		"grip_preview":null,"combat":true,"unarmed":item==0,"slot0_age":age,
		"depth_25d":true,"walk":walk,"walk_phase":phase,"mirror":mirrored}
	if anim!=null:pose.install=anim
	diver.draw(self,gear,origin,zoom,seconds,aim,pose,{})
	if anim!=null:anim.effects(self,diver,rig)
	var ap:Dictionary=rig.last
	var xf:Transform2D=diver.root
	poses.append({"body":rig.torso_bind,"arm":ap,"near":rig.near_chain,"legs":rig.leg_bind.duplicate(),
		"root":xf,"grip":diver.joints[0],"off":diver.joints[1],"parts":gear.duplicate(),"human_head":pose.human_head})
	if bones:
		trace_chain(rig.torso_bind,xf,P)
		trace_chain([ap.shoulder,ap.elbow,ap.wrist,ap.grip],xf,GOLD)
		trace_chain(rig.near_chain,xf,MINT)
		for front in rig.leg_bind:
			trace_chain(rig.leg_bind[front],xf,MINT if front else GOLD)

func draw_panel():
	draw_rect(PANEL,Color("081619f5"))
	draw_rect(PANEL,Color("77674e"),false,1.)
	text_at(936,150,"全身试装",25,GOLD)
	var count:=5-parts.slice(1).count(-1)
	text_at(1376,148,"移植部位    %d / 5"%count,18,MINT)
	for i in PRESETS.size():
		var b:=preset_box(i)
		var active:bool=coat and hand==PRESETS[i][1] and parts==PRESETS[i][2]
		draw_rect(b,Color("caa873") if active else Color("223338"))
		text_at(b.get_center().x,b.position.y+31,"F%d  %s"%[i+1,PRESETS[i][0]],18,I if active else P,true)
	for row in SLOTS.size():
		var slot:int=SLOTS[row]
		var y:=piece_box(row,0).get_center().y
		text_at(934,y+6,Registry.SLOTS[slot],21,PALE)
		for col in OPTIONS[slot].size():
			var id:int=OPTIONS[slot][col]
			var box:=piece_box(row,col)
			var active:bool=parts[slot]==id
			var mid:=box.get_center()
			draw_rect(box,Color("193f3c") if active else Color("14262b"))
			if active:draw_rect(box,MINT,false,1.5)
			elif hover_id==id and id>=0:draw_rect(box,GOLD,false,1.)
			if id<0:
				text_at(mid.x,mid.y+7,BASE_NAMES[slot],19,MINT if active else PALE,true)
			else:
				diver.icon(self,id,mid-Vector2(0,12),42)
				text_at(mid.x,mid.y+27,Registry.DEFINITIONS[id].short,17,MINT if active else P,true)
	ln(Vector2(936,685),Vector2(1546,685),Color("40504d"),1.)
	var hint:String=Registry.DEFINITIONS[hover_id].name if hover_id>=0 else "点击器官替换，选第一列还原该部位"
	text_at(936,721,hint,18,PALE)

func _draw():
	poses.clear()
	for tex in layers:
		draw_texture_rect(tex,Rect2(0,0,1600,900),false,Color(.68,.73,.76))
	rect(0,0,1600,900,Color("03131766"))
	rect(0,0,1600,84,Color("071417f5"))
	rect(0,83,1600,1,Color("937546"))
	text_at(45,52,"圣 骸 深 潜    /    标准人体   V1",26,GOLD)
	var replay_color:=GOLD if has_implants() else Color("506464")
	draw_rect(REPLAY_BUTTON,replay_color,false,1.)
	text_at(REPLAY_BUTTON.get_center().x,50,"R   重播移植",20,replay_color,true)
	text_at(705,52,"步行" if walking else "站立",21,P,true)
	draw_rect(GRAFT_BUTTON,Color("193f3c") if grafts else Color("14262b"))
	draw_rect(GRAFT_BUTTON,MINT if grafts else PALE,false,1.)
	text_at(GRAFT_BUTTON.get_center().x,50,"J   移植细节   "+("开" if grafts else "关"),20,MINT if grafts else PALE,true)
	text_at(1043,50,"单击攻击   ·   回车重播",19,PALE)
	draw_rect(FIT_BUTTON,Color("193f3c"))
	draw_rect(FIT_BUTTON,MINT,false,1.)
	text_at(1449,50,"Tab    收起试装" if fitting else "Tab    全身试装",20,MINT,true)
	var dir:float=-1. if mirrored else 1.
	if fitting:
		draw_actor(456.-dir*112.,1.29,coat,hand,parts)
		draw_panel()
	elif solo:
		draw_actor(800.-dir*190.,1.58 if parts[3]<0 else 1.22,coat,hand,parts)
		text_at(800,126,("猎人外套" if coat else "基础体")+"   /   "+HANDS[hand],23,MINT,true)
	else:
		for x in [456,922]:ln(Vector2(x,108),Vector2(x,754),Color("dfcda25a"),1.5)
		text_at(228,129,"01    基础体",23,P,true)
		text_at(689,129,"02    猎人外套",23,P,true)
		text_at(1260,129,"03    "+("猎人" if coat else "基础体")+"   /   "+HANDS[hand],23,MINT,true)
		draw_actor(228.-dir*55.,1.2,false,0)
		draw_actor(689.-dir*55.,1.2,true,0)
		draw_actor(1260.-dir*(186. if hand>=2 else 104.),1.2 if parts[3]<0 else 1.14,coat,hand,parts)
	rect(0,766,1600,134,Color("071417fc"))
	rect(0,766,1600,1,Color("937546"))
	text_at(43,813,"改造主臂",21,GOLD)
	for i in 4:
		var box:=button(i)
		draw_rect(box,Color("d1af77") if i==hand else Color("203235"))
		text_at(box.get_center().x,813,str(i+1)+"    "+HANDS[i],20,Color("071417") if i==hand else P,true)
	var on:=[walking,coat,bones,mirrored,solo,playing,paused,false]
	var labels:=["W   步行","C   外套","G   骨架","M   镜像","Z   单人","A   连击","空格   暂停","Esc   返回"]
	for i in labels.size():
		var box:=option(i)
		if on[i]:draw_rect(box,Color("193834"))
		text_at(box.get_center().x,870,labels[i],18,MINT if on[i] else PALE,true)

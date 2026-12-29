extends "res://ink.gd"
const Diver=preload("res://diver.gd")
const Hunter=preload("res://showcase_hunter.gd")
const Modular=preload("res://modular_arm.gd")
const Grip=preload("res://showcase_grips.gd")
const NAMES=["裸臂","猎人衣袖","握持斩刀","机夹铆钉铳","触手长枪"]
var rig=Diver.new()
var old=Hunter.new()
var arm=Modular.new()
var grips=[null,null,null,Grip.new(1),Grip.new(2)]
var bg=[]
var face:=SystemFont.new()
var clock_time:=0.0
var age:=-1.0
var paused:=false
var bones:=false
var sync_knife:=false
var close:=false
var auto_play:=true
var cycle:=0.
var spec:=2
var capture:=false
var baseline:Dictionary
var left_arm:Dictionary
var ver:=Engine.get_version_info()
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.font_names=PackedStringArray(["Microsoft YaHei","SimHei"])
	arm.load_arm()
	for layer in ["far","mid","front"]:
		var im:=Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/bell/depth/"+layer+".png"))
		im.generate_mipmaps()
		bg.append(ImageTexture.create_from_image(im))
	DisplayServer.window_set_title("圣骸深潜   /   单臂试装   ·   Godot "+ver.string)

func _process(dt):
	if capture or paused:return
	clock_time+=dt
	if age>=0:age+=dt
	if auto_play:
		cycle+=dt
		if cycle>3.5:
			spec=(spec+1)%5
			cycle=0
		age=(cycle-1.35)*.55
	queue_redraw()

func select(i):
	spec=i
	sync_knife=false
	auto_play=false
	age=-1.
	cycle=0.
	queue_redraw()

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if event.position.y>780 and event.position.y<840:
			select(clampi(int((event.position.x-100)/280),0,4))
		else:
			auto_play=false
			paused=false
			age=0
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_SPACE:paused=not paused
			KEY_A:auto_play=not auto_play;cycle=0;age=-1;paused=false;sync_knife=false
			KEY_G:bones=not bones
			KEY_Z:close=not close
			KEY_T:arm.same_angles=not arm.same_angles
			KEY_B:
				if spec!=2:select(2)
				auto_play=false
				sync_knife=not sync_knife
				arm.same_angles=false
			KEY_ENTER:auto_play=false;paused=false;age=0
			KEY_RIGHT:select((spec+1)%5)
			KEY_LEFT:select((spec+4)%5)
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:select(event.keycode-KEY_1)
	queue_redraw()

func caption(x,y,content,size,col):
	draw_string(face,Vector2(x,y),content,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func center(x,y,content,size,col):
	caption(x-face.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,y,content,size,col)

func figure(second:bool):
	var idx:=1 if second else 0
	var zoom:=2.12 if close else 1.48
	var origin:=Vector2(326+800*idx,756)
	if close:origin=Vector2(227+800*idx,1024)
	if spec>=3:
		zoom=1.55 if close else 1.33
		origin=Vector2((160 if close else 231)+800*idx,(832 if close else 756))
	if close and spec==2:
		zoom=1.71
		origin=Vector2(213+800*idx,875)
	var pose={"hunter":arm if second else old,"human_head":true,"human_legs":true,"hunter_knife":second or spec==2,
		"grip_preview":null if second else grips[spec],"combat":true,"unarmed":spec<2,"slot0_age":age,"depth_25d":true}
	var look:=origin+Vector2(530,-290)*zoom
	if spec==4:
		zoom=1.16 if close else 1.08
		origin=Vector2((125 if close else 164)+800*idx,756)
		look=origin+Vector2(530,-290)*zoom
	var parts:=[-1,-1,-1,-1,-1,-1]
	if not second:
		var base_pose:=rig.compute_pose(parts,origin,zoom,clock_time,look,pose,{})
		baseline=base_pose.main_arm
		arm.shoulder_ref=base_pose.shoulder
	arm.spec=spec
	arm.match_arm=baseline
	arm.original_art=sync_knife and spec==2 and not second
	if arm.original_art:pose.hunter=arm
	rig.draw(self,parts,origin,zoom,clock_time,look,pose,{})
	var ap:Dictionary=arm.last if second or arm.original_art else baseline
	if not second:left_arm=ap
	if bones:
		var pts:=[ap.shoulder,ap.elbow,ap.wrist,ap.get("grip",ap.wrist)]
		for j in pts.size():
			var p:Vector2=origin+pts[j]*zoom
			if j>0:ln(origin+pts[j-1]*zoom,p,Color("9afbea"),2.5)
			disk(p,7,Color("122a29"))
			disk(p,4,Color("f3c985") if j==3 else Color("99fff3"))

func _draw():
	for tex in bg:draw_texture_rect(tex,Rect2(0,0,1600,900),false,Color(.71,.73,.73))
	rect(0,0,1600,900,Color(.015,.049,.054,.33))
	figure(false)
	figure(true)
	ln(Vector2(800,83),Vector2(800,780),Color("dfcda249"),1.5)
	rect(0,0,1600,82,Color("071114f5"))
	rect(0,81,1600,1,Color("887251"))
	caption(42,32,"圣 骸 深 潜     /     主 臂 试 装",18,Color("d9b781"))
	caption(42,61,"GODOT   %s.%s.%s" % [ver.major,ver.minor,ver.patch],15,Color("98a6a5"))
	center(405,50,"原素材   ·   同骨架斩刀" if sync_knife else "原猎人   ·   "+["空手","空手","斩刀","机夹","触手"][spec],25,P)
	center(1160,50,"模块化手臂   ·   "+NAMES[spec],25,Color("a5e8d7"))
	caption(1410,49,"同角度" if arm.same_angles else "腕部定位",18,Color("c6b897"))
	rect(0,780,1600,120,Color("091214fa"))
	for i in 5:
		var x:=100+280*i
		var active:=spec==i
		rect(x+3,793,274,47,Color("b99b6c") if active else Color("1c2b2e"))
		center(x+140,824,str(i+1)+"    "+NAMES[i],20,Color("091214") if active else P)
	var state:="暂停" if paused else ("轮播" if auto_play else "手动")
	if capture:
		center(800,877,"同骨架对照    /    两侧共用肩、肘、腕和刀柄位置，仅更换美术图层" if sync_knife else "左侧   原猎人     /     右侧   分段手臂与新握点",18,Color("acc1bf"))
	else:
		center(800,877,state+"   /   A  轮播     单击画面  攻击     空格  暂停     G  骨架     B  同骨架斩刀     T  同角度     Z  近景     Esc  退出",18,Color("acc1bf"))

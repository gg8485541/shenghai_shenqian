extends Node2D

const Lab=preload("res://lab_data.gd")
const Preferences=preload("res://preferences.gd")
const GOLD=Color("efbf73")
const PAPER=Color("fff1cf")
const MAIN=["继续深潜","新的实验","实验室","训练靶场","游戏设置","退出游戏"]
const OPTIONS=["主音量","全屏显示","战斗震屏","自动急接","低血腥模式","返回"]
const ZONE_RESUME={"reef":"继续泄压肉渠","bell":"继续骨钟工坊","furnace":"继续炼血熔炉","spire":"继续灵视菌塔","chamber":"继续造物主心室","endless":"继续无尽深渊"}
var path=Lab.SAVE
var prefs
var bg
var glow
var serif=SystemFont.new()
var font=SystemFont.new()
var sound=preload("res://sound.gd").new()
var page="main"
var selected=0
var resume_scene=""
var resume_zone=""
var unlocked_endings:Array=[]
var exists=false
var notice=""
var clock=0.0
var busy=false

func _ready():
	var testing="--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args()
	if testing and path==Lab.SAVE:path="user://menu_test.json"
	if prefs==null:prefs=Preferences.new("user://menu_test.cfg" if testing else "user://preferences.cfg")
	if not testing:
		prefs.apply_window()
		prefs.apply_audio()
	add_child(sound)
	serif.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun"])
	serif.font_weight=700
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC"])
	var img=Image.new()
	var bg_path="res://art/menu/bg.png" if FileAccess.file_exists("res://art/menu/bg.png") else "res://docs/art-v1/0.png"
	if FileAccess.file_exists(bg_path) and img.load_png_from_buffer(FileAccess.get_file_as_bytes(bg_path))==OK:
		bg=ImageTexture.create_from_image(img)
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,.18,.55,1])
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.55),Color(1,1,1,.12),Color.TRANSPARENT])
	glow=GradientTexture2D.new()
	glow.gradient=gradient
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1,.5)
	read_slot()
	selected=0 if enabled(0) else 1

func read_slot():
	exists=FileAccess.file_exists(path)
	resume_scene=""
	resume_zone=""
	unlocked_endings=[]
	if not exists:return
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or int(parsed.get("version",0)) not in [1,2] or not parsed.get("organs") is Array or not parsed.get("presets") is Array or parsed.presets.size()!=2:
		notice="存档无法读取，已保留原文件"
		return
	var raw_endings=parsed.get("endings_unlocked",[])
	if raw_endings is Array:
		unlocked_endings=raw_endings.duplicate()
	if not parsed.get("reef",{}).is_empty():
		resume_scene="reef"
		resume_zone=str(parsed.reef.get("zone","reef"))
		return
	resume_scene="lab" if int(parsed.get("boss_fights",0))>0 else "arena"

func create_slot():
	var temp=path+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if file==null:return false
	file.store_string(JSON.stringify(Lab.fresh(),"\t"))
	file.flush()
	var success=file.get_error()==OK
	file.close()
	if not success:return false
	var dir=DirAccess.open(path.get_base_dir())
	var name=path.get_file()
	var backup=name+"."+str(Time.get_unix_time_from_system())+".bak"
	if FileAccess.file_exists(path):
		if dir.file_exists(backup) or dir.rename(name,backup)!=OK:return false
	if dir.rename(name+".tmp",name)!=OK:
		if dir.file_exists(backup):dir.rename(backup,name)
		return false
	return true

func go(scene):
	busy=true
	if get_tree().change_scene_to_file("res://"+scene+".tscn")!=OK:
		busy=false
		notice="场景载入失败"

func enabled(i):
	if page!="main":return true
	if i==0:return resume_scene!=""
	return true

func rows():
	if page=="settings":return OPTIONS
	if page=="confirm":return ["取消","备份旧档并开始"]
	if resume_scene=="reef":return [str(ZONE_RESUME.get(resume_zone,"继续深潜")),"新的实验","返回下潜","训练靶场","游戏设置","退出游戏"]
	if resume_scene=="lab":return MAIN
	var entries=MAIN.duplicate()
	entries[2]="自由试穿"
	return entries

func change_setting(direction):
	match selected:
		0:
			prefs.volume=clampi(prefs.volume+direction*10,0,100)
			prefs.apply_audio()
		1:
			prefs.fullscreen=not prefs.fullscreen
			prefs.apply_window()
		2:prefs.shake=not prefs.shake
		3:prefs.auto_graft=not prefs.auto_graft
		4:prefs.mild_gore=not prefs.mild_gore
		_:return
	if prefs.save()!=OK:notice="设置保存失败"

func back():
	selected=4 if page=="settings" else 1
	page="main"

func activate(direction=1):
	if busy or not enabled(selected):return
	sound.play("click",-12)
	if page=="settings":
		if selected==OPTIONS.size()-1:back()
		else:change_setting(direction)
		return
	if page=="confirm" and selected==0:
		back()
		return
	match selected:
		0:go(resume_scene)
		1:
			if page=="main" and exists:
				page="confirm"
				selected=0
			elif create_slot():go("arena")
			else:
				back()
				notice="未能创建存档，请检查磁盘空间"
		2:
			if resume_scene=="reef":
				go("reef")
				return
			get_tree().set_meta("fitting_only",resume_scene!="lab")
			go("lab")
		3:
			get_tree().set_meta("practice",true)
			go("engine_room")
		4:
			page="settings"
			selected=0
		5:get_tree().quit()

func bounds(i):
	return Rect2(63,328+i*65,345,57)

func _input(event):
	if busy:return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var p=get_local_mouse_position()
		for i in rows().size():
			if enabled(i) and bounds(i).has_point(p):
				selected=i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					activate(-1 if page=="settings" and i==0 and p.x<318 else 1)
				return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		var step=-1 if event.is_action_pressed("ui_up") else 1
		selected=posmod(selected+step,rows().size())
		while not enabled(selected):selected=posmod(selected+step,rows().size())
	elif event.is_action_pressed("ui_accept"):activate()
	elif event.is_action_pressed("ui_cancel") and page!="main":back()
	elif page=="settings" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		change_setting(-1 if event.is_action_pressed("ui_left") else 1)

func _process(delta):
	clock+=delta
	queue_redraw()

func label(s,x,y,size,color,face):
	draw_string_outline(face,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("05191cc0"))
	draw_string(face,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func diamond(x,y,r,c):
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),c)

func _draw():
	if bg:draw_texture_rect(bg,Rect2(0,0,1600,900),false)
	var shade=Color("031f24")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(610,0),Vector2(610,900),Vector2(0,900)]),PackedColorArray([Color(shade,.82),Color(shade,0),Color(shade,0),Color(shade,.82)]))
	draw_texture_rect(glow,Rect2(695,-480,1200,1050),false,Color(1,.92,.62,.16+.09*sin(clock*.65)))
	draw_texture_rect(glow,Rect2(557,633,200,200),false,Color(1,.22,.06,.28+.21*sin(clock*3)))
	for i in 72:
		var x=435+fposmod(i*317.6+sin(clock*.42+i)*24,1165)
		var y=fposmod(i*127.8-clock*(5+i%13),920)-10
		var a=.45+.4*sin(i+clock*.91)
		var r=6+i%9
		draw_texture_rect(glow,Rect2(x-r,y-r,2*r,2*r),false,Color(1,.72,.25,a))
		draw_circle(Vector2(x,y),.85+i%3*.48,Color(1,.98,.69,a))
	label("圣骸深潜",55,205,88,PAPER,serif)
	for x in [75,304]:draw_line(Vector2(x,250),Vector2(x+79,250),GOLD,1.5)
	label("深 渊 之 上",171,258,21,GOLD,serif)
	if not unlocked_endings.is_empty():
		var e_names:Array=[]
		for eid in ["return","usurp","sever"]:
			if eid in unlocked_endings:
				e_names.append(str(Lab.ENDINGS[eid].title).replace(" ",""))
		label("终局收录 %d / 3 · %s"%[unlocked_endings.size()," / ".join(e_names)],76,292,16,Color("7ef2ec"),font)
	if page!="main":draw_rect(Rect2(46,275,387,470 if page=="settings" else 410),Color("082329e8"))
	if page=="confirm":label("新实验将重置当前进度",82,311,23,GOLD,font)
	if page=="settings":label("游 戏 设 置",82,311,22,GOLD,font)
	for i in rows().size():
		var box=bounds(i)
		var y=box.position.y+29
		var active=i==selected
		var c=PAPER if active else Color("ebdfc7") if enabled(i) else Color("859694")
		if active:
			draw_rect(box,Color("b9a06630"))
			draw_line(box.position,box.position+Vector2(0,57),GOLD,3)
			diamond(97,y,9,GOLD)
		else:diamond(97,y,4,c)
		label(rows()[i],127,y+10,29,c,serif)
		if page=="settings" and i<5:
			var value=["‹  %d  ›"%prefs.volume,prefs.fullscreen,prefs.shake,prefs.auto_graft,prefs.mild_gore][i]
			label(value if i==0 else ("开" if value else "关"),269 if i==0 else 329,y+8,23,GOLD,font)
	var hint=notice
	if hint=="" and page=="main":
		hint=["返回实验室" if resume_scene=="lab" else "挑战铆骨司闸官","从泄压肉渠启程","整理器官与接驳位","六槽单靶练习 · 不结算成长","音量、显示与战斗偏好","离开圣骸深潜"][selected]
	if page=="settings" and notice=="":hint="← → 调整     Esc 返回"
	if page=="confirm":hint="旧档将备份到存档目录"
	if selected==2 and page=="main" and resume_scene!="lab":hint="预览十件器官 · 不保存"
	if resume_scene=="reef" and page=="main" and selected in [0,2]:hint="从上次的房间或潜钟继续，返航后回到实验室"
	label(hint,76,791,19,GOLD,font)

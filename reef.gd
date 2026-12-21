extends "res://engine_room.gd"
const Run=preload("res://reef_run.gd")
const Fight=preload("res://reef_fight.gd")
const RibbonDraw=preload("res://ribbon_draw.gd")
const EnemyDraw=preload("res://enemy_draw.gd")
var enemy_draw:=EnemyDraw.new()
const INK_LINE=Color("241318")
const TRIALS=["血镰螺旋钻","换壳闸盾","雾囊跳足"]
const TRACK={"A":Vector2(155,345),"B":Vector2(397,240),"C":Vector2(397,450),"D":Vector2(640,345),"E":Vector2(876,240),"F":Vector2(876,450),"G":Vector2(1120,345),"H":Vector2(1405,345)}
const ENEMY_BODY=[
	Rect2(23,57,301,302),
	Rect2(345,139,318,207),
	Rect2(682,95,315,263),
	Rect2(1034,44,288,309),
]
const ENEMY_LIMB=[
	Rect2(29,453,286,256),
	Rect2(352,471,306,195),
	Rect2(711,454,260,240),
	Rect2(1071,433,221,282),
]
const WARDEN_BODY=Rect2(784,0,752,511)
const WARDEN_DRILL=Rect2(0,600,766,302)
const WARDEN_SHIELD=Rect2(898,515,510,494)
const BELL_ENEMY_RECTS=[
	Rect2(49,87,408,392),
	Rect2(543,67,433,412),
	Rect2(63,570,419,398),
	Rect2(563,600,390,364),
]
const OVERSEER_BODY=Rect2(103,30,593,706)
const OVERSEER_HAMMER=Rect2(717,65,548,281)
const OVERSEER_PLATE=Rect2(857,378,282,334)
var store=Lab.new(Lab.SAVE,lab_persist())
var journey
var trip
var page=""
var elapsed=0.0
var demo=-1
var chain=0
var timeout=-1.0
var log_offset=0
var locked=false
var back_page=""
var curtain
var bell_bg:Texture2D
var enemy_tex:Texture2D
var boss_tex:Texture2D
var bell_enemy_tex:Texture2D
var overseer_tex:Texture2D
var dispatch=""
var current_speed=0.6
var enemy_flash=[0.0,0.0,0.0,0.0,0.0,0.0]
var hitstop=0.0
# 多席房给每个角色留出独立的蓄力提示空间，少量敌人沿用较集中的站位。
const FORMATION_POS=[Vector2(934,535),Vector2(1190,508),Vector2(1440,525)]
const FULL_FORMATION=[Vector2(795,548),Vector2(1010,513),Vector2(1230,556),Vector2(1338,329),Vector2(1475,500),Vector2(981,347)]
var overhead_positions={}
var fx_particles=[]
var flying_limbs=[]
var last_torn_count=0

func _ready():
	setup_stage()
	sound.synth("link",.28,448,.01,1344,8)
	sound.synth("spore",.16,193,.28,286,352)
	sound.synth("bell",.38,220,.02,660,18)
	store.load_save()
	journey=Run.new(store)
	trip=journey.r
	demo=int(get_tree().get_meta("reef_demo",-1))
	get_tree().remove_meta("reef_demo")
	curtain=Image.new()
	if curtain.load("res://art/gate/canal.png")==OK:curtain=ImageTexture.create_from_image(curtain)
	else:curtain=null
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	enemy_tex=_load_tex("res://art/reef/enemies.png")
	boss_tex=_load_tex("res://art/gate/parts.png")
	bell_bg=_load_tex("res://art/bell/workshop_bg.png")
	bell_enemy_tex=_load_tex("res://art/bell/enemies.png")
	overseer_tex=_load_tex("res://art/bell/overseer.png")
	if demo>=0:
		trip=trip.duplicate(true)
		trip.room="H"
		fight()
	elif trip.phase=="fight":fight()
	else:show_page(trip.phase)

func show_page(key):
	page=key
	log_offset=0
	elapsed=0
	timeout=-1
	buttons.clear()
	paused=false
	if key in ["D","G","H"]:timeout=1.65
	if key in ["fork","rest"] and trip.route>0:timeout=3
	if key=="bell" and chain>0 and trip.depth==1:
		if trip.hp<50:trip.stop="生命不足 50%"
		if store.growth_active() and (chain<2 or "jealous" in store.species_instincts(store.organ(int(store.data.growth.uid)).part)):
			trip.stop="请确认活性槽风险"
		if trip.stop=="":timeout=5
		else:chain=0
	queue_redraw()

func enter_room(key):
	journey.start_room(key)
	fight()

func _load_tex(p:String)->Texture2D:
	if not FileAccess.file_exists(p):return null
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(p))!=OK:return null
	# 齿轮孔和导管内侧保留了图集的白色底。仅在这些区域做透明度过渡。
	var holes=[]
	if p=="res://art/bell/enemies.png":
		holes=[Rect2i(70,172,196,180),Rect2i(675,154,304,291),Rect2i(190,742,112,96),Rect2i(719,748,202,138)]
	elif p=="res://art/bell/overseer.png":
		holes=[Rect2i(395,58,190,221),Rect2i(490,263,127,136)]
	if not holes.is_empty() and img.get_format()==Image.FORMAT_RGBA8:
		var pixels=img.get_data()
		for region in holes:
			for y in range(region.position.y,region.end.y):
				var start=(y*img.get_width()+region.position.x)*4
				for i in range(start,start+region.size.x*4,4):
					var white=mini(pixels[i],mini(pixels[i+1],pixels[i+2]))
					if white>215:pixels[i+3]=mini(pixels[i+3],maxi(0,252-white)*7)
		img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,pixels)
		img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _spawn_burst(pos:Vector2,color:Color,count:=10,speed:=260.0):
	for _k in count:
		var ang=randf()*TAU
		var spd=randf_range(speed*.35,speed)
		fx_particles.append({"p":pos,"v":Vector2.from_angle(ang)*spd+Vector2(0,-60),"c":color,"r":randf_range(2.5,6.2),"life":randf_range(.28,.62),"max":.62})

func fight():
	parts=store.circuit_parts()
	loadout=store.combat_effects()
	enemy_flash=[0.0,0.0,0.0,0.0,0.0,0.0]
	hitstop=0.0
	fx_particles.clear()
	flying_limbs.clear()
	last_torn_count=0
	if demo>=0:
		parts=Circuit.FIRE.duplicate()
		if demo==2:parts[5]=9
		loadout={}
	lab_applied=true
	reset()
	d=Fight.new(parts,true,true,50 if parts[0]==0 else 0,0,true,loadout,store.data.get("gene_seeds",{}),str(store.data.get("heart","heart_embryo")))
	d.enter(trip)
	if d.room=="G" and trip.goal==3:d.focus=1
	if d.zone=="bell":
		dispatch={"A":"肋骨钟摆每 5 秒给机巧 -1.0s","B":"齿轮盾卫护后排 · 优先破盾","C":"撞锤与腐翼夹击 · 抢拆后排","D":"发条预压 · 机巧减半冷却" if trip.path=="B" else "骨片割裂 · 敌方开场流血","F":"共振腔 · 额外猎获","G":"先拆调律钟芯断加速","H":"拆钟槌停震荡 · 拆胸甲留槌白嫖加速"}[d.room]
	elif d.zone=="furnace":
		dispatch={"A":"沸血地池每 6 秒脉动 · 放压可引爆地池","B":"沸血猎犬与哨兵齐冲 · 优先拆后排","C":"蛛皇母机产卵 · 拆血电断弧","D":"血池预热 · 狂怒加速" if trip.path=="B" else "异端熔渣 · 敌方开场灼烧","F":"二连波 · 连续清理血池伏兵","G":"二连波精英 · 拆血泵司祭断修复","H":"泵房圣母 · 断肢长出再生芽，灼烧/放压焦封或孢蚀抑长"}[d.room]
	elif d.zone=="spire":
		dispatch={"A":"孢雾神经潮汐每 5.5 秒脉动 · 破拆可逆转潮汐清孢蚀","B":"白骨圣廊 · 优先破拆盾甲与骨祭","C":"深海菌池 · 警惕电母延迟冷却","D":"神经汇井 · 圣膏与麻痹联动","F":"二连波菌庭 · 连续清理异化特性敌群","G":"二连波精英 · 先拆神经菌母断腐雾","H":"盲眼司祭 · 千眼审判与灵视菌芽，麻痹/孢蚀抑长"}[d.room]
	elif d.zone=="chamber":
		dispatch={"A":"黄金齿廊前厅 · 钟摆与神经潮汐交替脉动","B":"裂变天使双连刃 · 优先破拆黄金枢轮","C":"圣骸拟态体 · 警惕脆化与腐雾","D":"心室汇轴 · 准备迎接三阶段造物主","F":"二连波拟态庭 · 连续清理三阶特性敌群","G":"造躯圣坛 · 击败律法执行官兑现契约","H":"半苏醒造物主 · 自断换装 → 反向嫁接 → 信号倒灌"}[d.room]
	elif d.zone=="endless":
		dispatch={"A":"无尽深渊第 %d 层 · 回响「%s」"%[d.run_depth,{"bell":"肋骨钟摆","furnace":"沸血地池","spire":"神经潮汐"}.get(d.echo_mode,"回响")],"B":"变体猎场 · 全员三阶特性词条","C":"异端裂隙 · 高压多技能编队","D":"回响汇井 · 准备面对契约精英","F":"双波深渊 · 连续清理强敌","G":"契约精英 · 击败即可兑现追猎契约","H":"深渊主宰 · 突破第 %d 层最高记录"%d.run_depth}[d.room]
	else:
		dispatch={"A":"破拆螳臂 · 可借逆斩","B":"蟹壳保护后排 · 优先破甲","C":"毒蟾藏在后排 · 拆囊抑毒","D":"护膜护送" if trip.path=="B" else "毒液侵蚀","F":"蜕壳巢 · 额外猎获","G":"拆腺阻止修复","H":"拆钻反打 · 拆盾得护膜"}[d.room]
	d.assisted=automatic
	d.sample=demo
	if demo>=0:
		d.targets[0].hp=100000
		d.targets[0].maximum=100000
		d.next_hit=490
		d.targets[0].shell=100000
		d.toughness[0]=100000
	d.pulse.connect(receive)
	show_page("fight")

func receive(kind,src,dst,value,label):
	if kind=="windup":
		var tr=d.warning_tier(dst) if (d!=null and dst>=0) else "boss"
		var hi_b=d!=null and d.has_boss_windup()
		var hi_e=d!=null and d.has_elite_windup()
		if tr=="boss":
			sound.play("reverse",-4.0,0.85)
		elif tr=="elite":
			sound.play("pin",-11.0 if hi_b else -6.0,1.0)
		else:
			sound.play("click",-18.0 if (hi_b or hi_e) else -11.0,1.1)
		return
	if kind=="bell":
		callout(label,3)
		sound.play("bell",-8)
		_spawn_burst(Vector2(648,316),H,14,260.0)
		return
	if kind=="graft":
		callout(label,5)
		sound.play("link",-9)
		if d!=null and d.torn.size()>last_torn_count:
			last_torn_count=d.torn.size()
			var broken_part=d.torn.back()
			var origin=point(0) if d.room=="H" or broken_part==d.creatures[0] else point(1)
			hitstop=0.045
			_spawn_burst(origin,ROSE,16,340.0)
			_spawn_burst(origin,H,10,280.0)
			flying_limbs.append({"part":broken_part,"p":origin,"v":Vector2(randf_range(-90,140),-340),"rot":0.0,"spin":randf_range(-9.0,9.0),"life":0.95})
	else:
		if kind in ["hit","blast","burn","bleed","guard","blight","stasis"] and dst>=0 and dst<enemy_flash.size():
			enemy_flash[dst]=1.0
			var col=EMBER if kind=="burn" else (ROSE if kind=="bleed" else (LIME if kind=="blight" else (H if kind=="blast" else Color("f6dfc0"))))
			_spawn_burst(point(dst)+Vector2(randf_range(-28,28),randf_range(-34,18)),col,7 if kind=="hit" else 12,240.0)
		super.receive(kind,src,dst,value,label)

func save_dive(_won):
	if demo<0:journey.settle(d)

func auto_room():
	if page=="fork":return "C" if (trip.route==2 and trip.goal==2) or ((trip.route==1 or trip.goal not in [1,2]) and 3 in store.circuit_parts()) else "B"
	if page=="rest":
		var sp=1 if trip.path=="B" else 2
		return "F" if trip.route==2 and trip.goal==sp and trip.hp>=50 and not store.data.genes.has(str(sp)) else "E"
	if page=="bell":return "deeper"
	return page

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		chain=0
		timeout=-1
		if page=="fight":paused=true

func _advance_visuals(delta):
	for i in enemy_flash.size():enemy_flash[i]=maxf(0.0,enemy_flash[i]-delta*6.2)
	var next_p=[]
	for pt in fx_particles:
		pt.life-=delta
		if pt.life>0:
			pt.v.y+=560.0*delta
			pt.p+=pt.v*delta
			next_p.append(pt)
	fx_particles=next_p
	var next_f=[]
	for fl in flying_limbs:
		fl.life-=delta
		if fl.life>0:
			fl.v.y+=920.0*delta
			fl.p+=fl.v*delta
			fl.rot+=fl.spin*delta
			next_f.append(fl)
	flying_limbs=next_f

func _process(delta):
	if locked:return
	mouse=get_global_mouse_position()
	elapsed+=delta
	if page=="fight":
		_advance_visuals(delta)
		if hitstop>0.0:
			hitstop=maxf(0.0,hitstop-delta)
			queue_redraw()
			return
		super._process(delta*current_speed)
		if demo>=0 and d.clock>=1200:show_page("demo")
		elif ended>=0 and time-ended>.78:show_page(trip.phase)
	else:
		if timeout>=0:
			timeout-=delta
			if timeout<=0:act(auto_room())
		queue_redraw()

func leave(scene):
	locked=true
	get_tree().change_scene_to_file("res://"+scene+".tscn")

func act(key):
	key=key.trim_prefix("pick")
	if locked:return
	buttons.clear()
	sound.play("click",-15)
	if key=="menu":
		leave("menu")
	elif key=="lab":
		if demo>=0:get_tree().set_meta("reef_back",true)
		leave("lab")
	elif key=="again":fight()
	elif key=="cancel":
		chain=0
		timeout=-1
	elif key=="route":trip.route=(int(trip.route)+1)%3
	elif key=="goal":trip.goal={-1:1,1:2,2:3,3:-1}[int(trip.goal)]
	elif key=="prev":log_offset=maxi(0,log_offset-7)
	elif key=="next":log_offset+=7
	elif key=="chain":chain=(chain+1)%3
	elif key=="side":trip.side=9-int(trip.side)
	elif key=="deeper":
		chain=0
		journey.deeper()
		fight()
	elif key=="cross_bell":
		chain=0
		journey.cross_to_bell()
		fight()
	elif key=="cross_furnace":
		chain=0
		journey.cross_to_furnace()
		fight()
	elif key=="cross_spire":
		chain=0
		journey.cross_to_spire()
		fight()
	elif key=="cross_chamber":
		chain=0
		journey.cross_to_chamber()
		fight()
	elif key=="cross_endless":
		chain=0
		journey.cross_to_endless()
		fight()
	elif key=="finish" or key.begins_with("take_"):
		journey.finish(key.trim_prefix("take_") if key!="finish" else "")
		leave("lab")
	elif key=="kit":
		back_page=page
		chain=0
		show_page("kit")
	elif key=="back":show_page(back_page)
	elif key.begins_with("wear"):
		store.wear_work(int(key.substr(4)))
		show_page(back_page)
	elif key.begins_with("slot"):
		var idx=int(key.substr(4))
		var uid=store.slot_uid(int(store.data.active_preset),idx)
		if uid>=0 and not store.growth_active():store.put_growth(uid)
	elif key=="abort":show_page("confirm")
	elif key=="resume":
		page="fight"
		paused=false
	elif key=="lose":
		d.hp=0
		journey.settle(d)
		show_page("lost")
	elif key in Run.ROOMS:enter_room(key)
	elif page=="fight" and ended<0:
		match key:
			"pause":paused=not paused
			"speed":current_speed=1.0 if current_speed<1 else .6
			"assist":
				automatic=not automatic
				d.assisted=automatic
			"target":
				if d.room=="H":
					if d.torn.is_empty():d.side=9-d.side
				else:
					var n_t=d.targets.size()
					if n_t>0:
						for step in range(1,n_t+1):
							var cand=(d.focus+step)%n_t
							if d.active(cand):
								d.lock_target(cand)
								break
			"borrow":d.borrow()
			"release":d.discharge()

func _input(event):
	if locked:return
	if event is InputEventMouseButton and event.button_index==1 and event.pressed:
		var pos=get_global_mouse_position()
		for key in buttons:
			if buttons[key].has_point(pos):
				act(key)
				return
		if page=="fight" and not paused and ended<0 and d.room=="H" and d.torn.is_empty():
			if pos.distance_to(point(0))<230:d.side=4 if pos.x<1030 else 5
		if page=="fight" and not paused and ended<0 and d.room!="H":
			var nearest=135.0
			var picked=-1
			for i in d.targets.size():
				var dist=pos.distance_to(point(i))
				if d.active(i) and dist<nearest:
					nearest=dist
					picked=i
			if picked>=0:
				d.lock_target(picked)
	if event is InputEventKey and event.pressed and not event.echo:
		if page=="fight":
			if paused:
				if event.keycode==KEY_ESCAPE:act("pause")
				return
			var keys={KEY_ESCAPE:"pause",KEY_SPACE:"release",KEY_TAB:"target",KEY_E:"borrow",KEY_T:"assist"}
			if event.keycode in keys:act(keys[event.keycode])
		elif event.keycode==KEY_ESCAPE and timeout>0:act("cancel")
		elif event.keycode in [KEY_1,KEY_2,KEY_ENTER]:
			var choices={"start":["A","A"],"fork":["B","C"],"rest":["E","F"],"D":["D","D"],"H":["H","H"],"G":["G","G"]}
			if choices.has(page):act(choices[page][1 if event.keycode==KEY_2 else 0])

func inspect():pass

func cut(x,y,w,h,fill,border=M,corner=10):
	var c=minf(corner,minf(w,h)*.32)
	var sh=PackedVector2Array([Vector2(x+c+2,y+4),Vector2(x+w-c+2,y+4),Vector2(x+w+2,y+c+4),Vector2(x+w+2,y+h-c+4),Vector2(x+w-c+2,y+h+4),Vector2(x+c+2,y+h+4),Vector2(x+2,y+h-c+4),Vector2(x+2,y+c+4)])
	draw_colored_polygon(sh,Color(0,0,0,.42))
	var pts=PackedVector2Array([Vector2(x+c,y),Vector2(x+w-c,y),Vector2(x+w,y+c),Vector2(x+w,y+h-c),Vector2(x+w-c,y+h),Vector2(x+c,y+h),Vector2(x,y+h-c),Vector2(x,y+c)])
	var top_c=fill.lightened(.09)
	var bot_c=fill.darkened(.16)
	draw_polygon(pts,PackedColorArray([top_c,top_c,top_c.lerp(bot_c,.22),bot_c,bot_c,bot_c,bot_c,top_c.lerp(bot_c,.22)]))
	var out=pts.duplicate()
	out.append(pts[0])
	draw_polyline(out,border,2.2,true)
	if w>90 and h>42:
		var m=3.5
		var ci=maxf(2.0,c-2.0)
		var inn=PackedVector2Array([Vector2(x+m+ci,y+m),Vector2(x+w-m-ci,y+m),Vector2(x+w-m,y+m+ci),Vector2(x+w-m,y+h-m-ci),Vector2(x+w-m-ci,y+h-m),Vector2(x+m+ci,y+h-m),Vector2(x+m,y+h-m-ci),Vector2(x+m,y+m+ci),Vector2(x+m+ci,y+m)])
		draw_polyline(inn,Color(border.r,border.g,border.b,.34),1.1,true)
		var rv=Color("c99858") if border==M else border
		for rp in [Vector2(x+10,y+10),Vector2(x+w-10,y+10),Vector2(x+10,y+h-10),Vector2(x+w-10,y+h-10)]:
			disk(rp,2.8,I)
			disk(rp,1.6,rv)

func meter(x,y,w,h,ratio,color):
	var r=clampf(ratio,0.0,1.0)
	rect(x-1,y-1,w+2,h+2,Color("050b0fd8"))
	rect(x,y,w,h,Color("111e26"))
	if r>0.002:
		var fw=w*r
		rect(x,y,fw,h,color)
		rect(x,y,fw,maxf(2.0,h*.36),color.lightened(.35))
		if fw>6:glow(Vector2(x+fw,y+h*.5),h*2.2,Color(color,.55))
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("7a5b3895"),false,1.2)

func creature(sp,p,scale_by,damaged=false,hit_f=0.0,wind=0.0):
	if enemy_tex==null or sp<0 or sp>3:
		return
	var tone=[Color("cf5362"),Color("c98950"),Color("b3c659"),A][sp]
	var wave=sin(time*3.6+p.x*.04)
	var sx=scale_by*(1.0+0.025*wave+wind*.09-hit_f*.10)
	var sy=scale_by*(1.0-0.024*wave-wind*.08+hit_f*.09)
	var rot=hit_f*.14-wind*.07+0.015*wave
	var tint=Color(1.0+hit_f*1.45,1.0+hit_f*.85-wind*.12,1.0+hit_f*.65-wind*.18,1.0)
	# 脚底柔和接触阴影与环境微光
	glow(p+Vector2(0,82*scale_by),142*scale_by,Color(0,.04,.04,.72),.16)
	if wind>0.05:glow(p,155*scale_by,Color(R,.42*wind),.7)

	# 1. 手绘怪物本体（全部朝左面向主角）
	var br:Rect2=ENEMY_BODY[sp]
	var b_sc=[0.84,0.88,0.86,0.82][sp]
	draw_set_transform(p,rot,Vector2(sx,sy)*b_sc)
	draw_texture_rect_region(enemy_tex,Rect2(-br.size*.5,br.size),br,tint)

	# 2. 手绘可破拆器官分层（完好时随呼吸微动，破拆后露出渗血缺口）
	var lr:Rect2=ENEMY_LIMB[sp]
	var mount=[Vector2(-62,14),Vector2(4,-62),Vector2(28,-58),Vector2(18,8)][sp]
	if not damaged:
		var l_sc=[0.56,0.78,0.62,0.56][sp]
		var l_rot=[-.18+wave*.12-wind*.28,wave*.03,wave*.05,-wave*.06][sp]
		var pulse=1.0+0.05*sin(time*5.0+sp) if sp in [2,3] else 1.0
		if sp in [2,3]:
			glow(mount,64,Color(tone,.32+.12*wave))
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,rot+l_rot,Vector2(sx,sy)*b_sc*l_sc*pulse)
		draw_texture_rect_region(enemy_tex,Rect2(-lr.size*.5,lr.size),lr,tint)
	else:
		draw_set_transform(p+mount.rotated(rot)*Vector2(sx,sy)*b_sc,0,Vector2(sx,sy)*b_sc)
		glow(Vector2.ZERO,36,Color(R,.65+.2*wave))
		disk(Vector2.ZERO,10,BLOOD)
	draw_set_transform(Vector2.ZERO)

func draw_warden_boss():
	var high=d.targets[0]
	var loss=smoothstep(0,.91,time-ended) if ended>=0 and d.hp>0 else 0.0
	var bosspos=Vector2(1140,655)+Vector2(80,380)*loss+camera
	var hit_f=enemy_flash[0]
	var rem=d.next_hit-d.clock
	var wind=clampf(1.0-rem/115.0,0.0,1.0)
	var lunge=flash("wound",.41)+flash("guard",.41)
	bosspos.x+=wind*24.0-lunge*118.0
	var angle=hit_f*.09+.015*sin(time*2.6)-wind*.05
	var tint=Color(1.0+hit_f*1.3,1.0+hit_f*.75-wind*.1,1.0+hit_f*.55-wind*.15,1.0)
	glow(bosspos+Vector2(0,-12),280,Color(0,.05,.05,.88),.13)
	if wind>0:glow(bosspos+Vector2(-40,-160),190,Color(R,.45*wind))
	if boss_tex:
		draw_set_transform(bosspos,angle,Vector2.ONE*.74)
		draw_texture_rect_region(boss_tex,Rect2(WARDEN_BODY.position-Vector2(1130,500),WARDEN_BODY.size),WARDEN_BODY,tint)
		# 左手：铆骨肉钻（未拆钻时绘制手绘巨钻）
		var drill_broken=4 in d.torn
		var drill_p=bosspos+Vector2(-155,-165).rotated(angle)
		if not drill_broken:
			var d_tint=tint*(1.15 if d.side==4 else 0.92)
			draw_set_transform(drill_p,angle+.04*sin(time*4),Vector2.ONE*(.44+wind*.06))
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_DRILL.position-Vector2(707,752),WARDEN_DRILL.size),WARDEN_DRILL,d_tint)
			if d.side==4:
				draw_set_transform(Vector2.ZERO)
				arc(drill_p+Vector2(-90,0),92,2.1,4.2,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(drill_p,52,Color(R,.7))
		# 右手：折跃锯齿盾（未拆盾时绘制手绘锯盾 + 3 颗亮钉）
		var shield_broken=5 in d.torn
		var shield_p=bosspos+Vector2(-115,-120).rotated(angle)
		if not shield_broken:
			var s_sc=.40
			draw_set_transform(shield_p,angle+time*.08,Vector2.ONE*s_sc)
			draw_texture_rect_region(boss_tex,Rect2(WARDEN_SHIELD.position-Vector2(1153,757),WARDEN_SHIELD.size),WARDEN_SHIELD,tint)
			var nails=ceili(float(high.shell)/maxf(1.0,float(d.toughness[0])/3.0))
			for ni in 3:
				var np=[Vector2(-119,-106),Vector2(127,-106),Vector2(0,148)][ni]
				if ni<nails:
					glow(np,54,Color(1,.72,.22,.78))
					disk(np,13,Color("fffac6"))
			if d.side==5:
				draw_set_transform(Vector2.ZERO)
				arc(shield_p,106,-.8,1.8,H,3.5)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(shield_p,48,Color(R,.65))
		draw_set_transform(Vector2.ZERO)
	else:
		super.draw_targets()
	# 状态粒子（灼烧/流血/锁定）
	var main=bosspos+Vector2(-40,-150)
	if high.marked>d.clock:
		for j in 4:arc(main,88,1.571*j+.24,1.571*j+.98,A,4)
	if high.burn>0:
		for j in mini(12,high.burn*2):
			var f=fposmod(time*1.33+j*.178,1.0)
			var pt=main+Vector2(150*sin(j*13.39),120-f*220)
			glow(pt,44,Color(EMBER,.48*(1-f)))
	if high.blood>0:
		for j in mini(8,high.blood):
			var pt=main+Vector2(140*sin(j*3.75),-10+fposmod(j*37+time*170,160))
			disk(pt,5,BLOOD)
	if lunge>0:
		ln(main,HERO-Vector2(0,125),Color(R,lunge),10*lunge)

func _row_slot(i:int)->Array:
	var row=int(d.targets[i].get("row",0)) if (d!=null and i>=0 and i<d.targets.size()) else 0
	var same=[]
	if d!=null:
		for j in d.targets.size():
			if int(d.targets[j].get("row",0))==row:
				same.append(j)
	var pos_in_row=same.find(i)
	if pos_in_row<0:pos_in_row=0
	return [row,pos_in_row,maxi(1,same.size())]

func point(i):
	if d==null or i<0 or i>=d.targets.size():
		return FORMATION_POS[0]
	if d.room=="H" and i==0:
		return Vector2(1140,485)
	if d.room=="H" and i>0:
		return Vector2(745,592) if d.targets[i].row==0 else Vector2(765,372)
	# 参考 docs/shared-kit-v1/squad.html 已拍板站位：前排踩实地面、后排抬高错开（适配 Godot 148px 顶栏）
	var rs=_row_slot(i)
	var row:int=rs[0]
	var k:int=rs[1]
	var n:int=rs[2]
	var base:Vector2
	if row==0:
		if n<=1:base=Vector2(1040,575)
		elif n==2:base=[Vector2(845,580),Vector2(1275,580)][k]
		else:base=[Vector2(770,584),Vector2(1080,580),Vector2(1385,584)][mini(k,2)]
	else:
		if n<=1:base=Vector2(1090,348)
		elif n==2:base=[Vector2(890,348),Vector2(1330,348)][k]
		else:base=[Vector2(755,348),Vector2(1090,348),Vector2(1425,348)][mini(k,2)]
	if d.active(i) and int(d.targets[i].get("drag",0))>d.clock:
		var pull=Vector2(660,429)
		return base.lerp(pull,smoothstep(0,22,d.targets[i].drag-d.clock)*smoothstep(0,.18,ago("drag")))
	return base

func _is_unit_grafted(i:int)->bool:
	if d==null or i<0 or i>=d.targets.size():return false
	for l in d.targets[i].get("limbs",[]):
		if bool(l.get("grafted",false)) and not bool(l.get("broken",false)):
			return true
	return false

func _unit_display_name(i:int)->String:
	var sp=d.creatures[i]
	var base_nm=d.species_name(sp)
	if d!=null and i>=0 and i<d.targets.size():
		var fv=str(d.targets[i].get("faction_variant","wild"))
		var fshort=str(journey.FACTION_SHORT.get(fv,"")) if journey!=null else ""
		for l in d.targets[i].get("limbs",[]):
			if bool(l.get("grafted",false)) and str(l.get("limb_part",""))=="back_hive":
				return (fshort+"·" if fshort!="" else "")+"蜂巢蟹"
		if fshort!="" and _is_unit_grafted(i):
			return fshort+"·"+base_nm
	return base_nm

func _shell_bar(t,x,y,w,segments):
	var col=Color("da9a40") if t.get("shell_stage",1)>=2 else G
	meter(x,y,w,5,float(t.shell)/maxf(1,float(t.get("max_shell",60))),col)
	for s in range(1,segments):
		rect(x+w*s/float(segments)-1,y,2,5,BLACK)

func draw_enemy_overhead(i:int, p:Vector2):
	var t=d.targets[i]
	var w=112.0
	var x=p.x-w*.5
	var y=p.y-(136 if t.row==0 else 108)
	if d.room!="H" and t.row==1:
		y=228 # 后排头顶条固定在顶栏 148px 之下、前排之上，保证 ≥24px 净空不重叠
	elif d.creatures.size()<4:
		y-=10
	var locked_on=d.victim()==i
	var color=H if locked_on else P
	var tier=d.warning_tier(i)
	var has_b=d.has_boss_windup()
	var has_e=d.has_elite_windup()
	var charging=t.windup>0 and t.windup_max>0 and str(t.get("windup_kind",""))!="combo_member"
	var label=t.windup_label if charging else _unit_display_name(i)
	var rim=G if locked_on else M
	if charging:
		rim=R if tier=="boss" else (EMBER if tier=="elite" else Color("d8a85c"))
	cut(x-7,y-26,w+14,46,Color("081215ee"),rim,6)
	txt(label,p.x,y-7,15,(R if tier=="boss" else (EMBER if tier=="elite" else Color("f2ca7e"))) if charging else color,1)
	meter(x,y,w,7,float(t.hp)/maxf(1,t.maximum),R)
	if t.get("shield",0)>0:
		meter(x,y+8,w,3,float(t.shield)/maxf(1,t.maximum*.4),A)
	_shell_bar(t,x,y+11,w,4 if d.creatures[i]==3 else 3)
	if charging:
		var prog=1.0-float(t.windup)/t.windup_max
		if tier=="boss":
			# 首领：独立猩红读条
			meter(x-6,y-36,w+12,8,prog,R)
			var edge=x-6+(w+12)*prog
			glow(Vector2(edge,y-32),24,Color("ff4444cc"))
		elif tier=="elite":
			# 精英：橙色局部进度条，首领读条时收回到怪物身边保持可读
			var bar_y=y-31 if has_b else y-35
			var bar_h=5 if has_b else 7
			meter(x,bar_y,w,bar_h,prog,EMBER)
			txt("%.1fs"%(t.windup*.01),x+w+8,bar_y+6,13,EMBER)
			if not has_b:
				var edge=x+w*prog
				glow(Vector2(edge,bar_y+3),19,Color("ffb038ab"))
		else:
			# 普通怪：保留方向和锁定轮廓，遇更高优先级压低亮度
			var dim=0.45 if (has_b or has_e) else 0.90
			meter(x+14,y-31,w-28,4,prog,Color(EMBER,dim))
			if not (has_b or has_e):
				glow(Vector2(x+14+(w-28)*prog,y-29),12,Color("ffb03888"))

func draw_bell_pendulum():
	var phase=float(d.clock)/maxf(1,d.bell_interval)
	var sway=sin(phase*TAU)*.34
	if d.room=="H" and 4 in d.torn:sway*=.12
	var pivot=Vector2(648,132)
	var bob=pivot+Vector2(sin(sway),cos(sway))*190
	var chime=clampf(1.0-float(d.clock-d.bell_pulse_tick)/48.0,0.0,1.0)
	if chime>.01:
		ring(bob,54+(1-chime)*190,Color(H,chime*.6),4*chime)
		glow(bob,128,Color(H,chime*.45))
	if overseer_tex:
		draw_set_transform(pivot,-PI*.5-sway,Vector2.ONE*.45)
		draw_texture_rect_region(overseer_tex,Rect2(-518,-138,548,281),OVERSEER_HAMMER,Color("d8c6b4"))
		draw_set_transform(Vector2.ZERO)

func draw_bell_creature(sp,p,scale_by,damaged=false,hit_f=0.0,wind=0.0):
	if bell_enemy_tex==null or sp<0 or sp>3:
		return
	var wave=sin(time*3.5+p.x*.035)
	var sx=scale_by*(1.0+0.024*wave+wind*.09-hit_f*.10)
	var sy=scale_by*(1.0-0.022*wave-wind*.08+hit_f*.09)
	var rot=hit_f*.13-wind*.07+0.015*wave
	var tint=Color(1.0+hit_f*.48,1.0+hit_f*.22-wind*.10,1.0+hit_f*.09-wind*.16,1.0)
	if damaged:tint=tint.darkened(.16)
	glow(Vector2(p.x,p.y+117*scale_by if sp<2 else 633),160*scale_by,Color(0,.03,.05,.94 if sp<2 else .48),.14)
	if wind>0.05:glow(p,155*scale_by,Color(R,.42*wind),.7)
	var br:Rect2=BELL_ENEMY_RECTS[sp]
	var b_sc=[0.62,0.60,0.62,0.58][sp]
	draw_set_transform(p,rot,Vector2(sx,sy)*b_sc)
	draw_texture_rect_region(bell_enemy_tex,Rect2(-br.size*.5,br.size),br,tint)
	if damaged:
		var scar=[Vector2(-110,8),Vector2(-105,18),Vector2(45,-40),Vector2(15,0)][sp]
		glow(scar,58,Color(R,.72+.18*wave))
		for j in 3:
			var mark=scar+Vector2(j*10,-j*5)
			ln(mark+Vector2(-8,-12),mark+Vector2(2,8),INK_LINE,4)
			ln(mark+Vector2(-8,-12),mark+Vector2(2,8),R,1.5)
	draw_set_transform(Vector2.ZERO)

func draw_bell_overseer():
	var high=d.targets[0]
	var loss=smoothstep(0,.91,time-ended) if ended>=0 and d.hp>0 else 0.0
	var bosspos=Vector2(1135,668)+Vector2(80,380)*loss+camera
	var hit_f=enemy_flash[0]
	var rem=d.next_hit-d.clock
	var wind=clampf(1.0-rem/115.0,0.0,1.0)
	var lunge=flash("wound",.41)+flash("guard",.41)
	bosspos.x+=wind*24.0-lunge*118.0
	var angle=hit_f*.08+.014*sin(time*2.5)-wind*.045
	var tint=Color(1.0+hit_f*1.3,1.0+hit_f*.78-wind*.10,1.0+hit_f*.58-wind*.15,1.0)
	glow(bosspos+Vector2(0,-10),295,Color(0,.04,.06,.88),.13)
	if wind>0:glow(bosspos+Vector2(-40,-180),210,Color(R,.46*wind))
	if overseer_tex:
		var body_sc=.66
		var body_pivot=Vector2(bosspos.x,bosspos.y-218.0)
		draw_set_transform(body_pivot,angle,Vector2.ONE*body_sc)
		draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_BODY.size*.5,OVERSEER_BODY.size),OVERSEER_BODY,tint)
		# 部位 5：发条胸甲（贴合胸腔，拆碎后露出赤红核心）
		var plate_broken=5 in d.torn
		var plate_p=body_pivot+Vector2(-24,-34).rotated(angle)
		if not plate_broken:
			var p_tint=tint*(1.16 if d.side==5 else 0.94)
			draw_set_transform(plate_p,angle,Vector2.ONE*.50)
			draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_PLATE.size*.5,OVERSEER_PLATE.size),OVERSEER_PLATE,p_tint)
			if d.side==5:
				draw_set_transform(Vector2.ZERO)
				arc(plate_p,84,-.7,2.1,H,3.6)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(plate_p,66,Color(EMBER,.76))
			disk(plate_p,14,BLOOD)
		# 部位 4：肋骨黄铜钟槌（左前手持握，随钟摆节拍挥动）
		var hammer_broken=4 in d.torn
		var hammer_p=body_pivot+Vector2(-148,18).rotated(angle)
		if not hammer_broken:
			var h_rot=angle-.12+sin(time*2.6)*.14-wind*.36
			var h_tint=tint*(1.16 if d.side==4 else 0.92)
			draw_set_transform(hammer_p,h_rot,Vector2.ONE*(.52+wind*.04))
			draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_HAMMER.size*Vector2(.78,.52),OVERSEER_HAMMER.size),OVERSEER_HAMMER,h_tint)
			if d.side==4:
				draw_set_transform(Vector2.ZERO)
				arc(hammer_p+Vector2(-120,-8),88,1.9,4.3,H,3.8)
		else:
			draw_set_transform(Vector2.ZERO)
			glow(hammer_p,54,Color(R,.74))
			disk(hammer_p,14,BLOOD)
		draw_set_transform(Vector2.ZERO)
	var main=bosspos+Vector2(-30,-195)
	if high.marked>d.clock:
		for j in 4:arc(main,88,1.571*j+.24,1.571*j+.98,A,4)
	if high.burn>0:
		for j in mini(12,high.burn*2):
			var f=fposmod(time*1.33+j*.178,1.0)
			var pt=main+Vector2(150*sin(j*13.39),120-f*220)
			glow(pt,44,Color(EMBER,.48*(1-f)))
	if high.blood>0:
		for j in mini(8,high.blood):
			var pt=main+Vector2(140*sin(j*3.75),-10+fposmod(j*37+time*170,160))
			disk(pt,5,BLOOD)
	if lunge>0:
		ln(main,HERO-Vector2(0,125),Color(R,lunge),10*lunge)

func draw_targets():
	overhead_positions.clear()
	var is_bell=d.zone=="bell"
	var is_furnace=d.zone=="furnace"
	var is_spire=d.zone=="spire"
	var is_chamber=d.zone=="chamber"
	var is_endless=d.zone=="endless"
	var stage_bg=bell_bg if ((is_bell or is_furnace or is_spire or is_chamber or is_endless) and bell_bg) else curtain
	if stage_bg:
		var bg_tint=Color(1.0,.91,.72,.96) if is_chamber else (Color(.74,.62,.92,.95) if is_endless else (Color(.62,.76,.96,.94) if is_spire else (Color(1.0,.62,.52,.94) if is_furnace else (Color(.86,.88,.90,.94) if is_bell else Color(.82,.81,.76,.88)))))
		draw_texture_rect(stage_bg,Rect2(0,-130 if (is_bell or is_furnace or is_spire or is_chamber or is_endless) else 0,1600,900),false,bg_tint)
		rect(0,0,1600,694,Color("24150a44") if is_chamber else (Color("12082064") if is_endless else (Color("0e0b2056") if is_spire else (Color("1c080954") if is_furnace else (Color("0a111738") if is_bell else Color("06141944"))))))
	var fog=(Color("f2cf84") if is_chamber else (Color("d46cff") if is_endless else ({"A":Color("7df2d6"),"B":Color("b28cff"),"C":Color("58e0c8"),"D":Color("a086ff"),"F":Color("72f0c4"),"G":Color("c78bff"),"H":Color("9e7cff")}[d.room] if is_spire else ({"A":EMBER,"B":ROSE,"C":Color("ff7c44"),"D":EMBER,"F":R,"G":ROSE,"H":R}[d.room] if is_furnace else ({"A":H,"B":Color("7ab2c4"),"C":ROSE,"D":H,"F":EMBER,"G":Color("c89246"),"H":R}[d.room] if is_bell else {"A":A,"B":EMBER,"C":LIME,"D":A,"F":ROSE,"G":LIME,"H":R}[d.room])))))
	if is_chamber:
		# 失重圣殿黄金光轮与同心齿轮背景
		glow(Vector2(1060,290),520,Color("f4ca7228"),.45)
		ring(Vector2(1060,290),215,Color("f0c86e55"),4.0)
		ring(Vector2(1060,290),245,Color("d8a34638"),2.0)
		for gi in 12:
			var ang=time*0.28+gi*TAU/12.0
			var gp=Vector2(1060,290)+Vector2.from_angle(ang)*230.0
			disk(gp,6.0,Color("f8d98b99"))
	elif is_endless:
		glow(Vector2(840,340),760,Color("b44cff26"),.38)
		for gi in 10:
			var rx=120+gi*150+sin(time*1.1+gi)*26
			var ry=660-fposmod(time*.48+gi*.17,1.0)*420
			disk(Vector2(rx,ry),3.0,Color("e29cffaa"))
	elif is_bell:
		glow(Vector2(760,90),680,Color(.78,.86,.94,.11+.03*sin(time*.8)),.55)
		draw_bell_pendulum()
	elif is_spire:
		glow(Vector2(820,210),760,Color("6be8cf26"),.32)
		rect(0,636,1600,58,Color("1a143266"))
		for bi in 14:
			var bx=85+bi*110+sin(time*1.4+bi)*22
			var bf=fposmod(time*.55+bi*.21,1.0)
			var by=676-bf*220
			glow(Vector2(bx,by),16,Color("7ef5d8",(1.0-bf)*.35))
			disk(Vector2(bx,by),3.2,Color("d8b8ff",(1.0-bf)*.7))
	elif is_furnace:
		glow(Vector2(820,665),780,Color(EMBER,.22+.06*sin(time*2.2)),.22)
		rect(0,632,1600,62,Color("3c0c1266"))
		for bi in 14:
			var bx=90+bi*108+sin(time*1.8+bi)*18
			var bf=fposmod(time*.7+bi*.19,1.0)
			var by=676-bf*42
			ring(Vector2(bx,by),5+bf*11,Color(EMBER,(1.0-bf)*.55),1.8)
	else:
		glow(Vector2(760,90),620,Color(1,.92,.72,.11+.04*sin(time*.8)),.55)
	glow(Vector2(1176,540),650,Color(fog,.20),.44)
	for i in 30:
		var a=fposmod(i*.37+time*.24,1.0)
		var air=Vector2(60+i*51+16*sin(time*1.6+i),670-a*460)
		glow(air,9+i%5,Color(fog,sin(a*PI)*.28))
		disk(air,1.8,Color(H,sin(a*PI)*.65))
	glow(Vector2(403,656),205,Color(BLACK,.9),.105)
	if d.room=="H":
		if is_furnace:
			var b0=d.targets[0]
			var b_wind=clampf(1.0-float(b0.get("windup",0))/maxf(1.0,float(b0.get("windup_max",1))),0.0,1.0) if int(b0.get("windup",0))>0 else 0.0
			var grab_p=clampf(1.0-float(d.matron_grab_tick)/200.0,0.0,1.0) if d.matron_fuse_state=="grabbing" else 0.0
			enemy_draw.draw_matron(self,b0,Vector2(1140,672)+camera,0.82,time,{
				"hit_f":enemy_flash[0],
				"wind":b_wind,
				"grab_prog":grab_p,
				"fused":d.matron_fuse_state=="fused" or d.matron_shoulder_jaw,
				"shoulder_broken":d.matron_shoulder_broken,
				"pump_broken":4 in d.torn,
				"shoulder_wind":b_wind if str(b0.get("windup_kind",""))=="matron_shoulder_bite" else 0.0,
			})
			if d.matron_fuse_state=="grabbing":
				var sock_w=Vector2(1140,665)+camera+Vector2(105,-360)
				cut(sock_w.x-120,sock_w.y-46,240,42,Color("1a0a06ee"),H,8)
				meter(sock_w.x-106,sock_w.y-18,212,7,grab_p,H)
				txt("抓取猎犬 %.1fs · 破韧/拆颚打断"%(d.matron_grab_tick*.01),sock_w.x,sock_w.y-26,14,H,1)
		elif is_bell or is_spire or is_chamber or is_endless:draw_bell_overseer()
		else:draw_warden_boss()
		# 五层造物主 · 反向嫁接锁链与管路接管视觉警示
		if is_chamber and d.grafted_active:
			var gp_from=Vector2(470,480)+camera
			var gp_to=Vector2(980,420)+camera
			cord(gp_from,gp_to,46,Color("f4ca72"),4.2,fposmod(time*1.2,1.0))
			glow(gp_to,82,Color("f4ca7255"))
			cut(gp_to.x-118,gp_to.y-108,236,46,Color("160e08dd"),Color("f4ca72"),8)
			meter(gp_to.x-104,gp_to.y-76,208,8,float(d.grafted_shell)/maxf(1.0,float(d.grafted_max_shell)),Color("f4ca72"))
			txt("反向嫁接 · 击破夺回主臂 (%d)"%d.grafted_shell,gp_to.x,gp_to.y-85,15,H,1)
		if is_chamber and d.hijack_active:
			var hp_from=Vector2(980,430)+camera
			var hp_to=Vector2(420,490)+camera
			ln(hp_from,hp_to,Color(ROSE,0.55+0.35*sin(time*10.0)),6.0)
			txt("管路接管 %.1fs · 放压/破韧/借招倒灌！"%maxf(0,d.hijack_wind*.01),700,320,21,ROSE,1)
		if (is_furnace or is_spire) and (d.boss_bud_active or d.boss_regen_tick>0 or d.boss_cauterize_end>d.clock):
			var bud_p=Vector2(1015,435)+camera
			var bud_col=Color("9c7cff") if is_spire else ROSE
			if d.boss_bud_active:
				glow(bud_p,78,Color(bud_col,.62+.2*sin(time*6)))
				disk(bud_p,28,Color("261442") if is_spire else Color("5c1220"))
				ring(bud_p,32,A if is_spire else EMBER,3.2)
				meter(bud_p.x-54,bud_p.y-46,108,8,float(d.boss_bud_shell)/maxf(1.0,45.0),bud_col)
				txt("灵视菌芽" if is_spire else "异化再生芽",bud_p.x,bud_p.y-54,15,H,1)
			elif d.boss_cauterize_end>d.clock:
				glow(bud_p,64,Color(EMBER,.52))
				txt("残肢焦封 %.1fs"%((d.boss_cauterize_end-d.clock)*.01),bud_p.x,bud_p.y-36,15,EMBER,1)
			elif d.boss_regen_tick>0:
				var prog=clampf(float(d.boss_regen_tick)/maxf(1.0,float(d.boss_regen_max)),0.0,1.0)
				glow(bud_p,36+prog*38,Color(bud_col,.35+prog*.35))
				meter(bud_p.x-54,bud_p.y-46,108,7,prog,bud_col)
				txt("再生芽 %d%%"%int(prog*100),bud_p.x,bud_p.y-54,14,bud_col,1)
		# 首领战二阶段召唤随从与头顶条
		for i in range(1,d.creatures.size()):
			if not d.active(i):continue
			var sp_pos=point(i)+camera+Vector2(0,6*sin(time*3+i))
			var sp_wind=clampf(1.0-float(d.targets[i].get("windup",0))/maxf(1.0,float(d.targets[i].get("windup_max",1))),0.0,1.0) if int(d.targets[i].get("windup",0))>0 else 0.0
			if is_furnace and d.creatures[i]==0:
				enemy_draw.draw_hound(self,d.targets[i],sp_pos+Vector2(0,22),0.66,time,enemy_flash[i],sp_wind,d.matron_fuse_state=="fused")
			elif is_furnace and d.creatures[i]==1:
				enemy_draw.draw_sentinel(self,d.targets[i],sp_pos,0.68,time,enemy_flash[i],sp_wind)
			elif is_bell or is_furnace or is_spire or is_chamber or is_endless:draw_bell_creature(d.creatures[i],sp_pos,0.78,d.targets[i].shell<=0,enemy_flash[i],sp_wind)
			else:creature(d.creatures[i],sp_pos,0.80,d.targets[i].shell<=0,enemy_flash[i],sp_wind)
			overhead_positions[i]=sp_pos
	else:
		# 精英修复/调律管路连线
		for i in d.creatures.size():
			if d.active(i) and d.creatures[i]==3 and d.targets[i].shell>0:
				for j in d.creatures.size():
					if j!=i and d.active(j) and int(d.targets[j].get("row",0))==0:
						cord(point(i),point(j),72,ROSE if is_furnace else (H if is_bell else LIME),2.2,(d.clock%400)/400.)
						break
		# 严格按 squad.html 景深：先画所有后排（row==1），再画所有前排（row==0）
		var draw_order=[]
		for i in d.targets.size():
			if d.active(i) and int(d.targets[i].get("row",0))==1:draw_order.append(i)
		for i in d.targets.size():
			if d.active(i) and int(d.targets[i].get("row",0))==0:draw_order.append(i)
		for i in draw_order:
			var p=point(i)+camera+Vector2(0,5*sin(time*3+i))
			var lunge=flash("wound",.4)+flash("guard",.4)
			var w_cur=int(d.targets[i].get("windup",0))
			var w_max=maxi(1,int(d.targets[i].get("windup_max",1)))
			var wind=(1.0-float(w_cur)/float(w_max)) if w_cur>0 else 0.0
			p.x+=wind*22-lunge*54+enemy_flash[i]*14.0
			var row_i=int(d.targets[i].get("row",0))
			var sc=0.90 if row_i==0 else 0.72
			if d.targets.size()>=4:sc*=.88
			overhead_positions[i]=p
			var foot=p+Vector2(0,92*sc)
			# squad.html 嫁接体紫环识别
			if _is_unit_grafted(i):
				draw_set_transform(foot,0,Vector2(1,.18))
				ring(Vector2.ZERO,90*sc,Color("ae91efcc"),2.6)
				draw_set_transform(Vector2.ZERO)
			# squad.html 锁定目标双层金环
			if d.victim()==i:
				glow(p,148*sc,Color("ffbb5248"))
				glow(foot,134*sc,Color("ffad3488"),.18)
				draw_set_transform(foot,0,Vector2(1,.18))
				ring(Vector2.ZERO,108*sc,H,3.0)
				ring(Vector2.ZERO,99*sc,Color(H,0.38),2.0)
				draw_set_transform(Vector2.ZERO)
			if is_furnace:glow(p,106*sc,Color(EMBER,.14))
			elif is_spire:glow(p,106*sc,Color("8d7eff28"))
			if d.zone=="reef" and d.creatures[i]==1:
				enemy_draw.draw_crab(self,d.targets[i],p+Vector2(0,12),0.56*sc,time,enemy_flash[i],wind)
			elif is_furnace and d.creatures[i]==0:
				enemy_draw.draw_hound(self,d.targets[i],p+Vector2(0,18),0.82*sc,time,enemy_flash[i],wind,false)
			elif is_furnace and d.creatures[i]==1:
				enemy_draw.draw_sentinel(self,d.targets[i],p+Vector2(0,10),0.84*sc,time,enemy_flash[i],wind)
			elif is_bell or is_furnace or is_spire or is_chamber or is_endless:draw_bell_creature(d.creatures[i],p,sc,d.targets[i].shell<=0,enemy_flash[i],wind)
			else:creature(d.creatures[i],p,sc,d.targets[i].shell<=0,enemy_flash[i],wind)
	# 飞脱的可破拆器官与打击粒子
	for fl in flying_limbs:
		var alpha=clampf(fl.life*1.4,0.0,1.0)
		var bp=int(fl.part)
		if is_bell and bp in [4,5] and overseer_tex:
			var r=OVERSEER_HAMMER if bp==4 else OVERSEER_PLATE
			draw_set_transform(fl.p,fl.rot,Vector2.ONE*.36)
			draw_texture_rect_region(overseer_tex,Rect2(-r.size*.5,r.size),r,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
		elif not is_bell and bp>=0 and bp<4 and enemy_tex:
			var lr:Rect2=ENEMY_LIMB[bp]
			draw_set_transform(fl.p,fl.rot,Vector2.ONE*.55)
			draw_texture_rect_region(enemy_tex,Rect2(-lr.size*.5,lr.size),lr,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
		elif not is_bell and bp in [4,5] and boss_tex:
			var r=WARDEN_DRILL if bp==4 else WARDEN_SHIELD
			draw_set_transform(fl.p,fl.rot,Vector2.ONE*.34)
			draw_texture_rect_region(boss_tex,Rect2(-r.size*.5,r.size),r,Color(1,1,1,alpha))
			draw_set_transform(Vector2.ZERO)
	for pt in fx_particles:
		var al=clampf(pt.life/pt.max,0.0,1.0)
		glow(pt.p,pt.r*2.8,Color(pt.c.r,pt.c.g,pt.c.b,al*.5))
		disk(pt.p,pt.r*al,Color(pt.c.r,pt.c.g,pt.c.b,al))

func draw_body():
	super.draw_body()
	var base=diver.joints[0]
	if d.reversed_at>=0:
		auger(base+Vector2(44,0),-.14,280,.7,time*3,0,true)
		meter(340,324,303,12,1.0-(d.reversed_at-d.clock)/350.,A)
		txt("逆钻蓄力   %.1f 秒"%((d.reversed_at-d.clock)*.01),340,310,23,A)
	if demo==0:
		for j in 3:arc(base+Vector2(57+22*j,-3),45,-1.6,1.1,ROSE,6)
	if d.molted:
		for j in 6:arc(HERO-Vector2(0,128),174+j*3,-1.22+j*.4,-.86+j*.4,H,10)
	if d.ward>0:
		var center=HERO-Vector2(0,149)
		for k in 4:
			arc(center,190-k*3,-1.31,1.26,Color(A,.085),6)
		arc(center,192,-1.31,1.26,Color(A,.74),2)
		var phase=fposmod(time*.44,1.0)
		glow(center+Vector2.from_angle(1.26-phase*2.57)*192,30,Color(A,sin(PI*phase)*.84))
	if demo==2 and d.targets[0].weak>d.clock:
		for i in 13:glow(ENEMY+Vector2(127*sin(i*17),-104+38*sin(time*3+i)),94,Color(LIME,.28),.53)
	if d.clock-d.flash_tick<52 and d.flash_part in [0,2]:
		arc(point(0),100+(d.clock-d.flash_tick)*2,2.1,4.1,ROSE if d.flash_part==0 else LIME,9)

func emblem(id,p,c):
	if id==3:
		super.emblem(id,p,c)
		return
	disk(p,24,BLACK)
	ring(p,23,Color(c,.65),1.2)
	glow(p,23,Color(c,.19))
	diver.icon(self,"helmet" if id==6 else id,p,42 if id!=0 else 46)

func heads_up():
	# 绘制于投射物、武器和跳字上方，冲刺期间也能读出蓄力时间。
	for i in overhead_positions:draw_enemy_overhead(i,overhead_positions[i])
	reef_hud()

func reef_hud():
	show_slots()
	# 顶部柔和渐变暗幕 + 古铜装饰细边（取代生硬纯黑矩形）
	var top_a=Color("071218f4")
	var top_b=Color("071218ca")
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(1600,0),Vector2(1600,148),Vector2(0,148)]),PackedColorArray([top_a,top_a,top_b,top_b]))
	ln(Vector2(0,148),Vector2(1600,148),Color("8c6639aa"),2.0)
	ln(Vector2(0,151),Vector2(1600,151),Color(0,0,0,.45),2.0)
	txt(journey.zone_title(),40,52,30,H,0,true)
	var wave_tag=(" · %d/%d"%[d.wave_idx,d.wave_total]) if d.wave_total>1 else ""
	var depth_lbl=("无尽#%d"%trip.depth if d.zone=="endless" else ("常压" if trip.depth==1 else "加压"))
	txt(depth_lbl+" / "+journey.room_name(d.room)+wave_tag if demo<0 else TRIALS[demo]+" · 试样",40,101,18,A)
	var show_n=1 if d.room=="H" else d.creatures.size()
	var card_step=448.0 if show_n<=2 else 910.0/show_n
	var card_w=card_step-30
	for i in show_n:
		var t=d.targets[i]
		var x=285+card_step*i
		var selected=d.victim()==i
		var tint=H if selected else (P if d.active(i) else MUTED)
		if selected:
			glow(Vector2(x+card_w*.5,69),card_w*.8,Color("edb34a38"),.53)
			ln(Vector2(x,145),Vector2(x+card_w,145),H,2.2)
		var nm=_unit_display_name(i)
		if show_n<=2:nm+="   /   "+d.limb_name(d.part_at(i))
		txt(nm,x,40,20 if show_n<=2 else 16,tint)
		txt(str(maxi(0,t.hp)),x+card_w,40,17,P,2)
		meter(x,53,card_w,9,float(t.hp)/maxf(1,t.maximum),R)
		_shell_bar(t,x,70,card_w,5 if d.room=="H" else (4 if d.creatures[i]==3 else 3))
		var defense="已破拆" if t.shell<=0 else ("韧性 %d"%t.shell if t.get("shell_stage",1)>=2 else "甲壳 %d"%t.shell)
		txt(defense if d.active(i) else "击破",x,100,15,tint)
		if not d.active(i):continue
		var tags=[]
		for pair in [["burn","火"],["blood","血"],["blight","孢"],["stasis","麻"],["brand_hex","咒"]]:
			if float(t.get(pair[0],0))>0.0:tags.append(pair[1]+str(int(round(float(t[pair[0]])))))
		var tmap:Dictionary=t.get("traits",{})
		for tk in tmap:
			if Fight.ENEMY_TRAITS.has(tk):tags.append(str(Fight.ENEMY_TRAITS[tk][0]).substr(0,2)+str(int(tmap[tk])))
		if t.windup>0 and t.windup_max>0:
			txt(t.windup_label+"  %.1fs"%(t.windup*.01),x,124,14,EMBER)
			meter(x,130,card_w,4,1.0-float(t.windup)/t.windup_max,EMBER)
			txt(" ".join(tags),x+card_w,100,13,MUTED,2)
		else:
			txt(" ".join(tags),x,124,14,MUTED)
			if selected:txt("锁定",x+card_w,100,15,H,2)
	if d.room=="H" and demo<0:
		var phase_txt=["一阶段","一阶段","二阶段","三阶段"][clampi(d.boss_phase,0,3)]
		if d.zone=="chamber":
			if d.hijack_active:txt("三阶段 · 管路接管中 · 放压/破韧/借招倒灌！",794,72,19,ROSE)
			elif d.grafted_active:txt("二阶段 · 反向嫁接 (%d) · 击破夺回主臂"%d.grafted_shell,794,72,19,H)
			else:txt(phase_txt+" · 自断换装 [%s]"%{"mech":"机巧","bio":"虫群","sacred":"圣骸"}[d.boss_swap_kind],794,72,19,Color("f4ca72"))
		elif d.zone=="endless":
			txt(phase_txt+" · 无尽深渊第 %d 层 · 回响「%s」"%[d.run_depth,{"bell":"钟摆","furnace":"血池","spire":"潮汐"}.get(d.echo_mode,"")],794,72,19,Color("e29cff"))
		elif d.zone=="bell":
			txt(phase_txt+" · "+("拆钟槌停震荡 · 留槌超频" if 4 not in d.torn else "钟槌已断 · 震荡解除"),794,72,19,G)
		elif d.zone in ["furnace","spire"]:
			var b_lbl="灵视菌芽" if d.zone=="spire" else "异化再生芽"
			if d.boss_bud_active:txt("%s · 韧性 %d · 破芽爆伤160"%[b_lbl,d.boss_bud_shell],794,72,19,ROSE)
			elif d.boss_cauterize_end>d.clock:txt("残肢焦封 · %.1f 秒内停长"%((d.boss_cauterize_end-d.clock)*.01),794,72,19,EMBER)
			elif d.boss_regen_tick>0:txt("再生芽酝酿 %d%% · 灼烧/孢蚀/麻痹抑长"%int(d.boss_regen_tick*100/maxi(1,d.boss_regen_max)),794,72,19,ROSE)
			else:txt(phase_txt+" · 拆肢后警惕"+b_lbl,794,72,19,G)
		else:
			txt(phase_txt+" · 循环韧性可打断震荡",794,72,19,G)
	if d.zone=="bell" and d.next_bell>=0 and (d.room!="H" or 4 not in d.torn):
		txt("肋骨钟响  %.1f 秒 · 机巧 -1.0s + 超频"%maxf(0,(d.next_bell-d.clock)*.01),868,183,17,H,1)
	elif d.zone=="endless" and d.echo_mode=="bell" and d.next_bell>=0:
		txt("深渊回响·钟摆  %.1f 秒"%maxf(0,(d.next_bell-d.clock)*.01),868,183,17,Color("e29cff"),1)
	elif (d.zone=="furnace" or d.echo_mode=="furnace") and d.next_pool>=0:
		txt("沸血地池  %.1f 秒 · 放压引爆 +24"%maxf(0,(d.next_pool-d.clock)*.01),868,183,17,EMBER,1)
	elif (d.zone=="spire" or d.echo_mode=="spire") and d.next_tide>=0:
		txt(("神经潮汐已逆转  %.1f 秒 · 清孢蚀震敌排" if d.tide_break_armed else "孢雾神经潮汐  %.1f 秒 · 破拆可逆转")%maxf(0,(d.next_tide-d.clock)*.01),868,183,17,A if d.tide_break_armed else Color("b89cff"),1)
	if store.contract_active():
		var hc:Dictionary=store.data.hunt_contract
		txt("追猎契约 · "+Lab.NAMES[int(hc.get("part",0))],1138,183,16,Color("f4ca72"))
	btn("target",1204,20,219,47,"Tab  切换部位" if d.room=="H" else "Tab  切换目标",H)
	btn("pause",1434,20,135,47,"暂停 Esc")
	btn("assist",1204,80,219,47,"T  自动接驳 "+("开" if automatic else "关"),A)
	btn("speed",1434,80,135,47,"常速" if current_speed<1 else "快进")
	cut(32,492,248,176,I,M)
	txt("生命 %d/%d   膜 %.0f"%[d.hp,d.max_hp,d.ward],48,530,20,P)
	meter(48,545,212,11,float(d.hp)/maxf(1.0,float(d.max_hp)),A)
	txt("压力 %d"%d.pressure,48,588,20,H)
	meter(48,602,212,9,d.pressure*.01,EMBER)
	var pbuffs=[]
	if d.molt_stacks>0:pbuffs.append("蜕壳×%d"%d.molt_stacks)
	if d.clock<d.overclock_end:pbuffs.append("超频%.2f×"%d.current_haste())
	if d.effective_frenzy()>0:pbuffs.append("狂怒×%d"%d.effective_frenzy())
	if d.mimic_stacks>0:pbuffs.append("拟态×%d"%d.mimic_stacks)
	if d.ichor_enabled and d.ichor>0.5:pbuffs.append("圣膏%.0f"%d.ichor)
	if d.pustules>0:pbuffs.append("脓球×%d"%d.pustules)
	if int(d.player_statuses.get("blight",0))>0:pbuffs.append("孢蚀%d"%int(d.player_statuses["blight"]))
	if int(d.player_statuses.get("bleed",0))>0:pbuffs.append("流血%d"%int(d.player_statuses["bleed"]))
	if not pbuffs.is_empty():
		txt("  ".join(pbuffs.slice(0,3)),48,634,14,LIME)
		if pbuffs.size()>3:txt("  ".join(pbuffs.slice(3)),48,654,14,LIME)
	btn("release",19,746,201,63,"空格  放压",H)
	btn("borrow",1384,746,194,63,"E  借招",A if d.grafts.size() else MUTED)
	if d.reversed_at<0:
		var warns:Array=d.active_warnings()
		var boss_w=null
		for wi in warns:
			if wi.tier=="boss":
				boss_w=wi
				break
		if boss_w!=null:
			# 14 号规则：首领独立猩红预警条 + 反制提示，保持最高优先级
			var bp=1.0-float(boss_w.remaining)/maxf(1.0,float(boss_w.duration))
			cut(490,158,620,40,Color("1a0709ee"),R,8)
			meter(504,185,592,7,bp,R)
			txt("【首领】"+str(boss_w.label)+"  %.1fs · 破韧/拆部位打断"%(boss_w.remaining*.01),800,178,17,Color("ff7070"),1)
		else:
			var danger=d.next_hit-d.clock
			var warning="来袭  "
			if not warns.is_empty():
				var top_w:Dictionary=warns[0]
				if int(top_w.remaining)<danger:
					danger=int(top_w.remaining)
					warning=("精英·" if top_w.tier=="elite" else "")+str(top_w.label)+"  "
			if danger<9999:txt(warning+"%.1f 秒"%maxf(0,danger*.01),548,183,19,EMBER if not warns.is_empty() and warns[0].tier=="elite" else R,1)
		# 有意设计的合击：在参与者之间画连线并标明可阻止目标
		for cl in d.combo_links:
			var ms:Array=cl.get("members",[])
			for k in range(1,ms.size()):
				var p0=point(int(ms[0]))
				var p1=point(int(ms[k]))
				ln(p0,p1,Color(R,0.72),3.0)
				glow((p0+p1)*0.5,20,Color(R,0.4))
	if not d.grafts.is_empty() and not d.assisted:txt("按 E 夺招  %.1f 秒"%((d.grafts[0][1]-d.clock)*.01),800,651,24,H,1)
	if d.room=="G":
		for ei in d.creatures.size():
			if d.active(ei) and d.creatures[ei]==3 and d.targets[ei].shell>0:
				txt(("调律修复  %.1f 秒" if d.zone=="bell" else "母虫修复  %.1f 秒")%(maxf(0,float(d.targets[ei].get("pipe_cd",0)))*.01),1138,183,17,H if d.zone=="bell" else LIME)
				break
	if ago("banner")<1.3:txt(banner,385,296,21,H,1)
	elif d.clock<320 and demo<0:txt(dispatch,385,296,17,P,1)
	for j in d.messages.size():txt(d.messages[j],36,190+31*j,16,P if j==0 else MUTED)
	if demo>=0:
		btn("lab",40,338,230,55,"退出试样 · %.1f"%((1200-d.clock)*.01),H)
	if paused:
		buttons.clear()
		rect(0,0,1600,900,Color("050d16df"))
		txt("战 斗 暂 停",800,304,42,H,1,true)
		btn("pause",570,370,460,67,"继续战斗",A)
		if demo<0:
			btn("menu",570,455,460,67,"回主界面 · 从本波起点续玩")
			btn("abort",570,540,460,67,"放弃本趟",R)
		else:btn("lab",570,455,460,67,"返回工坊")

func map_draw():
	for edge in ["AB","AC","BD","CD","DE","DF","EG","FG","GH"]:
		var a=TRACK[edge[0]]
		var b=TRACK[edge[1]]
		var done=edge[0] in trip.visited and edge[1] in trip.visited
		ln(a,b,I,16)
		ln(a,b,A if done else BR,6)
		ln(a,b,H,1)
		if edge[1] in options():disk(a.lerp(b,fposmod(elapsed*.5,1.)),6,H)
	for key in TRACK:
		var p=TRACK[key]
		var active=key in options()
		var tint=H if active else (A if key in trip.visited else MUTED)
		if active:glow(p,125,G,.78)
		disk(p,65,I)
		ring(p,63,tint,3)
		ring(p,56,BR,1)
		if key=="E":
			rect(p.x-6,p.y-29,12,58,LIME)
			rect(p.x-29,p.y-6,58,12,LIME)
		elif key=="H":
			if journey.zone_id() in ["bell","furnace"] and overseer_tex:
				draw_set_transform(p+Vector2(0,4),0,Vector2.ONE*.145)
				draw_texture_rect_region(overseer_tex,Rect2(-OVERSEER_BODY.size*.5,OVERSEER_BODY.size),OVERSEER_BODY,Color(1.0,.68,.62,1.0) if journey.zone_id()=="furnace" else Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			elif boss_tex:
				draw_set_transform(p+Vector2(2,6),0,Vector2.ONE*.145)
				draw_texture_rect_region(boss_tex,Rect2(-WARDEN_BODY.size*.5,WARDEN_BODY.size),WARDEN_BODY,Color.WHITE)
				draw_set_transform(Vector2.ZERO)
			else:auger(p+Vector2(40,0),PI,87,.42,elapsed,0,false)
		else:
			var sp_idx=({"A":0,"B":0,"C":1,"D":1,"F":2 if trip.path=="C" else 0,"G":3}[key] if journey.zone_id() in ["bell","furnace"] else {"A":0,"B":1,"C":2,"D":0,"F":2 if trip.path=="C" else 1,"G":3}[key])
			if journey.zone_id() in ["bell","furnace"]:draw_bell_creature(sp_idx,p,.36,key in trip.visited)
			else:creature(sp_idx,p,.34,key in trip.visited)
		txt(journey.room_name(key),p.x,p.y+95,23,tint,1,true)
		if active:buttons[key]=Rect2(p-Vector2(77,72),Vector2(154,177))
		if key in trip.visited:txt("✓",p.x+45,p.y-43,25,A)
		if trip.goal=={"B":1,"C":2,"G":3}.get(key,-2):txt("追猎",p.x+80,p.y-44,19,H)

func options():
	return {"start":["A"],"fork":["B","C"],"rest":["E","F"]}.get(page,[page])

func card(key,x,title,subtitle,tone):
	var area=Rect2(x,611,698,130)
	var selected=area.has_point(mouse) or (timeout>0 and auto_room()==key)
	cut(x,611,698,130,I.lerp(tone,.16 if selected else .04),tone if selected else M,14)
	rect(x+17,639,4,72,tone)
	txt(title,x+48,664,30,tone,0,true)
	txt(subtitle,x+48,710,21,P)
	txt("›",x+652,696,49,tone,1)
	buttons["pick"+key]=area

func _draw():
	if page=="":return
	if page=="fight":
		super._draw()
		return
	buttons.clear()
	var map_bg=bell_bg if (journey.zone_id() in ["bell","furnace","spire","chamber","endless"] and bell_bg) else curtain
	if map_bg:draw_texture_rect(map_bg,Rect2(0,0,1600,900),false,Color(1.0,.91,.72,1.0) if journey.zone_id()=="chamber" else (Color(.74,.62,.92,1.0) if journey.zone_id()=="endless" else (Color(1.0,.68,.60,1.0) if journey.zone_id()=="furnace" else Color.WHITE)))
	rect(0,0,1600,900,Color("24150ac4") if journey.zone_id()=="chamber" else (Color("120820ce") if journey.zone_id()=="endless" else (Color("1a090cc8") if journey.zone_id()=="furnace" else (Color("0a1118c8") if journey.zone_id()=="bell" else Color("07151ace")))))
	rect(0,0,1600,129,Color("081015e9"))
	txt(journey.zone_title(),68,67,40,H,0,true)
	var zone_note="   ·   回响循环 · 追猎契约" if journey.zone_id()=="endless" else ("   ·   反向嫁接 · 三阶段终战" if journey.zone_id()=="chamber" else ("   ·   神经潮汐" if journey.zone_id()=="spire" else ("   ·   沸血地池" if journey.zone_id()=="furnace" else ("   ·   肋骨钟摆" if journey.zone_id()=="bell" else ""))))
	txt((("无尽   /   第 %d 层"%trip.depth) if journey.zone_id()=="endless" else ("常压   /   01" if trip.depth==1 else "加压   /   02")) + zone_note,72,106,19,G)
	txt("生命    %d / 100"%trip.hp,410,61,23,P)
	meter(410,83,265,10,trip.hp*.01,A)
	var growing=store.growth_active()
	var info="活性槽为空"
	if growing:
		var o=store.organ(int(store.data.growth.uid))
		info=Lab.NAMES[o.part]+"    生长 %d / 2"%store.data.growth.steps
	txt(info,751,74,22,LIME)
	if page not in ["demo","confirm"]:btn("menu" if page!="start" else "lab",1314,38,219,56,"保存并离开" if page!="start" else "返回实验室",G)
	if page in ["start","fork","rest","D","G","H"]:
		map_draw()
		rect(0,579,1600,321,Color("081015ee"))
		if page=="start":
			card("A",80,"01   开闸下潜","当前六槽配装  ·  自动战斗，Tab 锁定，空格放压",A)
			card("kit",822,"02   整备身体","切换收藏或从已装实物选择活性目标",H)
			btn("route",80,780,295,60,"选路 · "+["手动","保命","追猎"][int(trip.route)],P)
			btn("goal",395,780,300,60,"登记目标 · "+("无" if trip.goal<0 else journey.limb_names()[int(trip.goal)]),LIME)
			btn("side",715,780,290,60,"首领 · 拆"+journey.limb_names()[int(trip.side)],H)
			if store.data.deep_clear:btn("chain",1025,780,495,60,["潜钟停留","自动再潜一段 · 不押生长","自动再潜一段 · 允许押注 ≥50%"][chain],G)
			else:txt("通过加压后可预约自动再潜",1264,818,21,MUTED,1)
		elif page=="fork":
			if journey.zone_id()=="bell":
				card("B",80,"01   齿轮车间","前排拆齿轮盾 · 汇流主轴井机巧开场减半 CD",H)
				card("C",822,"02   悬骨回廊","抢拆发条撞锤与腐翼 · 主轴井敌方开场 3 层流血",ROSE)
			elif journey.zone_id()=="furnace":
				card("B",80,"01   高压血池","沸血猎犬与哨兵齐冲 · 汇流井狂怒预热",EMBER)
				card("C",822,"02   异端育炉","蛛皇母机产卵 · 汇流井开场敌方灼烧",ROSE)
			else:
				card("B",80,"01   剥壳浅滩","前排拆蟹壳 → 换壳闸盾   /   汇流井获得护膜",H)
				card("C",822,"02   毒囊池","后排拆毒囊 → 雾囊跳足   /   汇流井释放毒液",LIME)
		elif page=="rest":
			if journey.zone_id()=="bell":
				card("E",80,"01   静钟室","恢复至 %d%%   /   精英战护膜 +%.1f"%[mini(100,trip.hp+25),maxf(0,(trip.hp-75)*.5)],A)
				card("F",822,"02   共振腔","放弃治疗，再猎"+("齿轮盾卫" if trip.path=="B" else "骨翼秃鹫")+"   /   额外一波掉落",H)
			elif journey.zone_id()=="furnace":
				card("E",80,"01   冷血槽","恢复至 %d%%   /   精英战护膜 +%.1f"%[mini(100,trip.hp+25),maxf(0,(trip.hp-75)*.5)],A)
				card("F",822,"02   二连血槽","放弃治疗，连战两波伏兵   /   额外掉落与渎神变体",EMBER)
			else:
				card("E",80,"01   止血龛","恢复至 %d%%   /   精英战护膜 +%.1f"%[mini(100,trip.hp+25),maxf(0,(trip.hp-75)*.5)],A)
				card("F",822,"02   蜕壳巢","放弃治疗，再猎"+("清理蟹" if trip.path=="B" else "毒蟾")+"   /   额外一波掉落",H)
		else:
			btn(page,318,637,964,74,"前进   /   "+journey.room_name(page)+"    ·    "+{"D":"猎场效果生效","G":"首次修复 %d 秒 · 先拆后排核心"%(3 if trip.depth==2 else 4),"H":"锁定"+journey.limb_names()[int(trip.side)]+" · Tab 切换"}[page],A)
		if page!="start" and trip.log.size():txt("最近收获    "+trip.log[0],85,826,22,P)
	else:draw_result()
	if timeout>0:btn("cancel",975,795,545,55,"%.1f 秒后自动%s    /    点击取消"%[timeout,"下潜" if page=="bell" else "前进"],H)

func draw_result():
	cut(105,172,1390,593,Color("09151cf7"),BR,20)
	if page=="kit":
		txt("六 席 整 备    /    载入后保留生命与生长",180,245,30,H)
		for j in 6:
			var x=179+(j%3)*423
			var y=283+int(j/3)*86
			var label=store.work_label(j)
			if label!="":btn("wear"+str(j),x,y,396,66,label,P)
			else:txt("第 %d 席   ·   未收藏"%(j+1),x+193,y+42,22,MUTED,1)
		txt("选择一件已装实物放入活性槽" if not store.growth_active() else "本趟已绑定活性目标",180,510,24,A)
		if not store.growth_active():
			for j in 6:
				var uid=store.slot_uid(int(store.data.active_preset),j)
				if uid>=0:btn("slot"+str(j),180+202*j,542,190,56,Lab.NAMES[store.organ(uid).part],H)
		btn("back",565,656,470,65,"返回航线",G)
		return
	if page=="confirm" or page=="demo":
		txt("放弃会清空本趟未固化生长，已得实物保留" if page=="confirm" else "试样结束   ·   12 秒伤害  %d"%d.dealt,800,388,32,H,1)
		btn("resume" if page=="confirm" else "again",375,481,390,69,"继续战斗" if page=="confirm" else "再试一次",A)
		btn("lose" if page=="confirm" else "lab",835,481,390,69,"确认放弃" if page=="confirm" else "返回工坊",P)
		return
	var lost=page=="lost"
	txt("潜 钟   /   "+("战败撤离" if lost else "段尾整备"),166,254,42,R if lost else H,0,true)
	txt("永久入库   ·   营养液 +%d    /    已胜 %d 段"%[trip.amount,trip.wins],168,315,24,A)
	for i in mini(7,trip.log.size()-log_offset):txt(trip.log[i+log_offset],169,362+i*43,19,P)
	if log_offset>0:btn("prev",167,658,193,47,"较新收获",G)
	if log_offset+7<trip.log.size():btn("next",393,658,193,47,"更早收获",G)
	ln(Vector2(675,220),Vector2(675,708),M,2)
	if lost:
		txt("未固化生长已清零，实物和样本保留",745,353,28,P)
		btn("finish",746,548,642,71,"返回实验室",A)
		return
	var opts=journey.candidates()
	txt("返航   /   选择一条本能固化",741,251,29,H)
	if opts.is_empty():btn("finish",742,288,645,64,"安全返航  ·  暂无新候选",A)
	for i in opts.size():
		btn("take_"+opts[i],743+i*329,288,313,64,"固化"+Lab.INSTINCTS[opts[i]][0]+"并返航",A)
	if trip.depth==1 or journey.zone_id()=="endless":
		var zid=journey.zone_id()
		var is_bell_z=zid=="bell"
		var is_furnace_z=zid=="furnace"
		var is_spire_z=zid=="spire"
		var is_chamber_z=zid=="chamber"
		var is_endless_z=zid=="endless"
		var sub_txt="无尽深渊 · 下一层敌人强化 + 最高记录 %d 层"%int(store.data.get("endless_best",0)) if is_endless_z else ("加压心室 · 三阶段造物主强化" if is_chamber_z else ("加压菌塔 · 神经潮汐 4.8s · 三阶特性词条" if is_spire_z else ("加压熔炉 · 沸血地池 5.2s · 泵房圣母双波再生芽" if is_furnace_z else ("加压骨钟 · 钟摆 4.5s · 调律虫第 3 秒首次修复" if is_bell_z else "加压肉渠 · 母虫首次修复提前至第 3 秒"))))
		txt(sub_txt,745,420,22,H)
		txt("再败会失去未固化生长" if store.growth_active() and not opts.is_empty() else "生命与伤势延续，永久收获不受影响",745,464,21,P)
		if store.growth_active():
			var part=store.organ(int(store.data.growth.uid)).part
			if "jealous" not in store.species_instincts(part):txt("再胜一段可选「嫉妒」",745,502,20,LIME)
		btn("kit",742,540,248,60,"整备换身",P)
		btn("deeper",1008,540,380,60,("继续下潜 · 第 %d 层 ↓"%(int(trip.depth)+1)) if is_endless_z else "继续下潜 · 加压 ↓",H)
		if zid=="reef" and bool(store.data.bell_unlocked):
			btn("cross_bell",742,614,646,56,"跨区下潜 · Ⅱ 骨钟工坊（肋骨钟摆 · 机巧加速）",A)
		elif is_bell_z and bool(store.data.get("furnace_unlocked",false)):
			btn("cross_furnace",742,614,646,56,"跨区下潜 · Ⅲ 炼血熔炉（沸血地池 · 再生芽 · +8 强化）",EMBER)
		elif is_furnace_z and bool(store.data.get("spire_unlocked",false)):
			btn("cross_spire",742,614,646,56,"跨区下潜 · Ⅳ 灵视菌塔（神经潮汐 · 敌方特性 · +10 终局）",Color("b28cff"))
		elif is_spire_z and bool(store.data.get("chamber_unlocked",false)):
			btn("cross_chamber",742,614,646,56,"跨区下潜 · Ⅴ 造物主心室（反向嫁接 · 三阶段终战）",Color("f4ca72"))
		elif is_chamber_z and bool(store.data.get("endless_unlocked",false)):
			btn("cross_endless",742,614,646,56,"跨区下潜 · ∞ 无尽深渊（回响循环 · 追猎契约）",Color("d46cff"))
		txt(trip.stop,746,704,21,G)
	else:txt(("加压心室已通过" if journey.zone_id()=="chamber" else ("加压菌塔已通过" if journey.zone_id()=="spire" else ("加压熔炉已通过" if journey.zone_id()=="furnace" else ("加压骨钟已通过" if journey.zone_id()=="bell" else "加压已通过"))))+"   ·   本趟抵达最深处",745,509,27,LIME)
